#!/usr/bin/env python3
# MIT License
#
# Copyright (c) 2024 Rovshan Rustamov
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.

"""Drive the existing single-profile CMake targets and collect VIP runner results."""

import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import fcntl
import hashlib
import html
import json
import math
import os
from pathlib import Path
import re
import signal
import subprocess
import sys
from threading import Event, Lock
from time import monotonic, sleep


REPORT = "regression_summary.md"
RESULTS = "regression_results.json"
EVENTS = "CMakeFiles/rtl-regression-events.jsonl"
STATUSES = ("PASS", "FAIL", "N/A", "NOT RUN", "UNKNOWN")
PROFILE_ID = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
CONSOLE_LOCK = Lock()

RUNNER_TOTAL = re.compile(
    r"\[RUNNER\]\[TOTAL\] profile=(\S+) selected=(\d+) executed=(\d+) passed=(\d+) "
    r"failed=(\d+) not_applicable=(\d+) not_run=(\d+) result=(\S+)"
)
RUNNER_ROW = re.compile(r"\[RUNNER\]\s+(.+?)\s+(PASS|FAIL|N/A|NOT[_ ]RUN|UNKNOWN)")
RUNNER_FOOTER = re.compile(r"\[RUNNER\]\s+Selected:\s+\d+\s+Executed:\s+\d+\b")
CASE_START = re.compile(r"\[runner\]\[INFO\]\[[^\]]+\] case \d+/\d+ start: (.+)")
CASE_SCORE = re.compile(
    r"\[SCB\]\[CASE\] '([^']+)' info=\d+ pass=(\d+) warn=\d+ fail=(\d+)(?:\s+.*)?"
)
CASE_DIAGNOSTIC = re.compile(r"\[FAIL\](?:\[tick=[^\]]+\])?\s+(.+)")
TOOL_ERROR = re.compile(
    r"^(?:(?:\*\* )?(?:Error|Fatal):|%Error[: -])"
    r"|(?:cannot|could not|unable to|failed to)\s+(?:check\s*out|obtain)\s+(?:a\s+)?license"
    r"|license\s+checkout\s+failed",
    re.IGNORECASE,
)


class RegressionError(Exception):
    """A diagnosed infrastructure failure."""


def timestamp():
    return datetime.now(timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z")


def say(message):
    with CONSOLE_LOCK:
        print(message, flush=True)


def cancellation_event():
    cancelled = Event()

    def cancel(_signum, _frame):
        cancelled.set()

    for signum in (signal.SIGINT, signal.SIGTERM):
        signal.signal(signum, cancel)
    return cancelled


def remove_file(path):
    try:
        path.unlink()
    except FileNotFoundError:
        pass


def publish_text(path, content):
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_text(content, encoding="utf-8")
    temporary.replace(path)


def publish_json(path, data):
    publish_text(path, json.dumps(data, indent=2, ensure_ascii=False) + "\n")


def stop_process(process, group, grace=1):
    def send(signum):
        try:
            if group:
                os.killpg(process.pid, signum)
            else:
                process.send_signal(signum)
        except ProcessLookupError:
            pass

    send(signal.SIGTERM)
    if group:
        # The group leader can exit before its children finish cleanup. Give
        # the stage wrapper time to stop the simulator's separate session.
        deadline = monotonic() + grace
        while monotonic() < deadline:
            process.poll()
            try:
                os.killpg(process.pid, 0)
            except ProcessLookupError:
                return process.wait()
            sleep(0.02)
        send(signal.SIGKILL)
    else:
        try:
            return process.wait(timeout=grace)
        except subprocess.TimeoutExpired:
            send(signal.SIGKILL)
    return process.wait()


def process_start_ticks(pid):
    try:
        # /proc stat fields following the executable name start at field 3.
        return (Path("/proc") / str(pid) / "stat").read_bytes().rsplit(b") ", 1)[1].split()[19].decode()
    except (OSError, IndexError):
        return None


def stop_orphan_simulator(events):
    start = next((event for event in events if event["event"] == "SIM_START"), None)
    if start is None or any(event["event"] in ("SIM_OK", "SIM_ERROR") for event in events):
        return
    pid, started = start["pid"], start.get("start_ticks")

    def signal_owned_group(signum):
        try:
            if os.getsid(pid) != pid or os.getpgid(pid) != pid:
                return False
            if started is not None and process_start_ticks(pid) != started:
                return False
        except ProcessLookupError:
            # A session leader can exit while descendants still occupy its
            # original process group.
            if started is None:
                return False
        try:
            os.killpg(pid, signum)
        except ProcessLookupError:
            return False
        return True

    if signal_owned_group(signal.SIGTERM):
        sleep(0.25)
        signal_owned_group(signal.SIGKILL)


def run_stage(args):
    """Instrument only the existing command passed by the CMake target."""
    cancelled = cancellation_event()
    base = Path(args.build_dir)
    phase = args.phase.upper()
    command = args.command[1:] if args.command[:1] == ["--"] else args.command
    simulation = args.phase == "sim"
    log_path = base / "run.log"

    def record(event, **fields):
        with (base / EVENTS).open("a", encoding="utf-8") as stream:
            stream.write(json.dumps({"timestamp": timestamp(), "event": event, **fields}) + "\n")

    output = None
    try:
        if simulation:
            output = log_path.open("wb")
        try:
            process = subprocess.Popen(
                command, stdin=subprocess.DEVNULL, stdout=output,
                stderr=subprocess.STDOUT if simulation else None, start_new_session=simulation,
            )
        except OSError as exc:
            if simulation:
                output.close()
                remove_file(log_path)
            record(f"{phase}_LAUNCH_ERROR", reason=str(exc))
            return 1

        try:
            identity = {"start_ticks": process_start_ticks(process.pid)} if simulation else {}
            record(f"{phase}_START", pid=process.pid, **identity)
            deadline = monotonic() + args.timeout if simulation else None
            reason = None
            while True:
                remaining = deadline - monotonic() if deadline is not None else None
                if cancelled.is_set():
                    reason = "Cancelled"
                elif remaining is not None and remaining <= 0:
                    reason = f"Wall-clock timeout ({args.timeout:g} s)"
                if reason is not None:
                    break
                try:
                    process.wait(timeout=0.1 if remaining is None else min(0.1, remaining))
                    break
                except subprocess.TimeoutExpired:
                    continue
        finally:
            if process.poll() is None:
                stop_process(process, group=simulation)

        status = process.returncode
        if reason is not None:
            record(f"{phase}_ERROR", returncode=status, reason=reason)
            return 124 if reason.startswith("Wall-clock") else 130
        record(f"{phase}_{'OK' if status == 0 else 'ERROR'}", returncode=status)
        return status if status >= 0 else 128 - status
    finally:
        if output is not None:
            output.close()


def read_manifest(manifest, backend):
    try:
        root = manifest.parent.resolve()
        manifest = manifest.resolve(strict=True)
        if manifest.parent != root:
            raise ValueError("manifest path escapes the VIP artifact directory")
        data = json.loads(manifest.read_text(encoding="utf-8"))
        if not isinstance(data, dict) or data.get("backend") != backend:
            raise ValueError(f"expected backend '{backend}'")
        selected = data["selected_profiles"]
        entries = data["profiles"]
        if (not isinstance(data.get("status"), str) or not isinstance(selected, list) or
                not selected or not all(isinstance(name, str) and PROFILE_ID.fullmatch(name)
                                        for name in selected) or len(set(selected)) != len(selected) or
                not isinstance(entries, list)):
            raise ValueError("malformed selected profiles, entries or build status")

        by_profile = {}
        for entry in entries:
            if (not isinstance(entry, dict) or entry.get("profile") not in selected or
                    not isinstance(entry.get("status"), str) or entry["profile"] in by_profile):
                raise ValueError("malformed or duplicate profile entry")
            by_profile[entry["profile"]] = entry
        if set(by_profile) != set(selected):
            raise ValueError("selected profiles and build entries disagree")
        if data["status"] == "BUILD_OK" and any(
                entry["status"] != "BUILD_OK" for entry in entries):
            raise ValueError("aggregate BUILD_OK and profile build statuses disagree")
        return root, by_profile
    except (OSError, KeyError, TypeError, ValueError) as exc:
        raise RegressionError(f"Invalid or missing VIP manifest {manifest}: {exc}") from exc


def artifact_path(root, raw_path, resolve=True):
    if not isinstance(raw_path, str) or not raw_path:
        raise RegressionError("VIP manifest omits the artifact path")
    path = Path(os.path.abspath(root / raw_path))
    if root not in path.parents:
        raise RegressionError(f"VIP artifact path escapes its published root: {raw_path}")
    if not resolve:
        return path
    path = path.resolve()
    if root not in path.parents:
        raise RegressionError(f"VIP artifact path escapes its published root: {raw_path}")
    return path


def vip_library(manifest, profile):
    root, profiles = manifest
    entry = profiles.get(profile)
    if not entry:
        raise RegressionError("VIP manifest has no entry for this profile")
    if entry["status"] != "BUILD_OK":
        raise RegressionError(f"VIP build status is {entry['status']}")
    library = artifact_path(root, entry.get("library_path"))
    if not library.is_file():
        raise RegressionError(f"VIP shared library is unavailable: {library}")
    build_log = entry.get("build_log_path")
    return library, artifact_path(root, build_log, resolve=False) if build_log else None


def parse_transcript(path, profile):
    rows, observed, descriptions = {}, {}, {}
    active_case, active_profile, total, tool_error = None, None, None, None
    in_table = False
    invalid_table = False
    with path.open(encoding="utf-8", errors="replace") as stream:
        for line in stream:
            line = re.sub(r"^(?:#\s*)+", "", line.strip())
            if tool_error is None and TOOL_ERROR.search(line):
                tool_error = line
            if match := CASE_START.fullmatch(line):
                active_case = match[1]
                observed.setdefault(active_case, "UNKNOWN")
            elif match := CASE_SCORE.fullmatch(line):
                name, passed, failed = match.groups()
                status = "FAIL" if int(failed) else "PASS" if int(passed) else "UNKNOWN"
                observed[name] = status
            elif match := CASE_DIAGNOSTIC.fullmatch(line):
                if active_case is not None:
                    descriptions.setdefault(active_case, match[1])
            elif match := re.fullmatch(r"\[RUNNER\]\s+Active profile:\s+(\S+)", line):
                active_profile = match[1]
            elif re.fullmatch(r"\[RUNNER\]\s+Case\s+Result", line):
                invalid_table |= in_table or total is not None
                in_table = True
            elif match := RUNNER_TOTAL.fullmatch(line):
                invalid_table |= not in_table or total is not None
                total = match.groups()
                in_table = False
            elif in_table and not RUNNER_FOOTER.match(line):
                if match := RUNNER_ROW.fullmatch(line):
                    name, status = match.groups()
                    invalid_table |= name in rows
                    rows[name] = "NOT RUN" if status == "NOT_RUN" else status

    for reported_profile in (active_profile, total[0] if total else None):
        if reported_profile is not None and reported_profile != profile:
            return [], False, f"VIP runner identified profile '{reported_profile}', expected '{profile}'"
    counts = Counter(rows.values())
    complete = False
    if total is not None:
        _, *numbers, outcome = total
        selected, executed, passed, failed, not_applicable, not_run = map(int, numbers)
        expected_outcome = "FAIL" if failed or not_run else "PASS"
        complete = (
            not invalid_table and selected > 0
            and selected == len(rows) == passed + failed + not_applicable + not_run
            and executed == passed + failed
            and (passed, failed, not_applicable, not_run) == tuple(counts[s] for s in STATUSES[:4])
            and (outcome == expected_outcome or (not_applicable == selected and outcome == "FAIL"))
            and all(name in rows and (status != "FAIL" or rows[name] == "FAIL")
                    for name, status in observed.items() if status in ("PASS", "FAIL"))
        )

    # The scoreboard identifies observed cases. Only a final runner row
    # establishes a verdict, and it must not contradict a recorded failure.
    if complete:
        cases = rows
    else:
        cases = dict.fromkeys(observed, "UNKNOWN")
        if not invalid_table:
            for name, status in rows.items():
                cases[name] = status if observed.get(name) != "FAIL" or status == "FAIL" else "UNKNOWN"

    return [
        {"name": name, "status": status,
         **({"reason": descriptions[name]} if status == "FAIL" and name in descriptions else {})}
        for name, status in cases.items()
    ], complete, tool_error


def init_state(build):
    simulator = build / "questa"
    library_metadata = []
    for path in (simulator / "work" / "_info", simulator / "work" / "_lib.qdb"):
        if not path.is_file():
            return None
        info = path.stat()
        if not info.st_size:
            return None
        library_metadata.append(
            f"{info.st_dev} {info.st_ino} {info.st_size} {info.st_mtime_ns} {info.st_ctime_ns}"
        )
    digest = hashlib.sha256()
    for path in (
        build / "CMakeFiles/rtl-questa-init.fingerprint",
        simulator / "modelsim.ini",
        simulator / "work.mak",
    ):
        if not path.is_file() or not path.stat().st_size:
            return None
        digest.update(path.read_bytes())
    return (digest.hexdigest(), *library_metadata)


def record_init_state(marker, state):
    publish_text(marker, "\n".join(state) + "\n")


def run_cmake(command, directory, log, cancelled, events=None):
    env = os.environ.copy()
    for key in ("MAKEFLAGS", "MFLAGS", "CMAKE_BUILD_PARALLEL_LEVEL"):
        env.pop(key, None)
    for key in ("TMPDIR", "TMP", "TEMP"):
        env[key] = str(directory / ".tmp")
    if cancelled.is_set():
        raise RegressionError("Cancelled")

    event_file = directory / EVENTS
    offset = 0

    def relay_events():
        nonlocal offset
        if events is None or not event_file.exists():
            return
        with event_file.open("rb") as stream:
            stream.seek(offset)
            for line in stream:
                if not line.endswith(b"\n"):
                    break
                offset += len(line)
                event = json.loads(line)
                events.append(event)
                say(f"{event['timestamp']} {directory.name} {event['event']}")

    log.write(("\n$ " + " ".join(command) + "\n").encode("utf-8"))
    log.flush()
    process = subprocess.Popen(
        command, cwd=directory, stdin=subprocess.DEVNULL, stdout=log,
        stderr=subprocess.STDOUT, env=env, start_new_session=True,
    )
    try:
        while process.poll() is None:
            if cancelled.is_set():
                stop_process(process, group=True, grace=3)
                break
            try:
                process.wait(timeout=0.1)
            except subprocess.TimeoutExpired:
                pass
            relay_events()
    finally:
        if process.poll() is None:
            stop_process(process, group=True, grace=3)
        relay_events()
        if events is not None:
            stop_orphan_simulator(events)
    return process.returncode


def run_profile(profile, args, manifest, manifest_error, cancelled):
    directory = args.output / profile
    result = {
        "profile": profile, "backend": args.backend, "status": "ERROR",
        "cases": [], "complete": False, "started_at": timestamp(), "events": [],
        "build_log": f"{profile}/build.log", "run_log": None,
    }
    stage = "VIP artifact validation"
    with (directory / "build.log").open("wb") as log:
        try:
            if manifest_error is not None:
                raise RegressionError(manifest_error)
            library, vip_build_log = vip_library(manifest, profile)
            result["vip_library"] = str(library)
            if vip_build_log is not None:
                result["vip_build_log"] = str(vip_build_log)

            stage = "CMake configure"
            say(f"{timestamp()} {profile} CONFIGURE_START")
            configure = [
                args.cmake, *args.cmake_option, f"-DRTL_PROFILE:STRING={profile}",
                f"-DRTL_REGRESSION_CHILD:STRING={args.backend}",
                f"-DRTL_REGRESSION_PYTHON:FILEPATH={sys.executable}",
                f"-DRTL_REGRESSION_VIP_LIBRARY:FILEPATH={library}",
                f"-DREGRESSION_COMPILE_JOBS:STRING={args.compile_jobs}",
                f"-DREGRESSION_TIMEOUT_SEC:STRING={args.timeout}",
                str(args.source),
            ]
            status = run_cmake(configure, directory, log, cancelled)
            if status:
                result["build_exit_status"] = status
                raise RegressionError(f"CMake configuration exited with status {status}")

            build = [args.cmake, "--build", str(directory)]
            if args.config:
                build.extend(("--config", args.config))
            if args.backend == "questa":
                stage = "Questa initialization"
                marker = directory / "CMakeFiles/rtl-questa-init.complete"
                state = init_state(directory)
                initialize = (
                    state is None or not marker.is_file()
                    or tuple(marker.read_text(encoding="utf-8").splitlines()) != state
                )
                if initialize:
                    remove_file(marker)
                    say(f"{timestamp()} {profile} INIT_START")
                    status = run_cmake(build + ["--target", "sim_questa_init"], directory, log, cancelled)
                    if status:
                        result["build_exit_status"] = status
                        raise RegressionError(f"Questa initialization exited with status {status}")
                    if cancelled.is_set():
                        raise RegressionError("Cancelled")
                    state = init_state(directory)
                    if state is None:
                        raise RegressionError("Questa initialization did not produce valid local artifacts")
                    record_init_state(marker, state)
                    say(f"{timestamp()} {profile} INIT_OK")
                else:
                    say(f"{timestamp()} {profile} INIT_REUSE")
                result["questa_initialized"] = initialize

            stage = "RTL compilation"
            result["target_exit_status"] = run_cmake(
                build + ["--target", f"sim_{args.backend}_run"], directory, log, cancelled,
                result["events"],
            )
            start = next((event for event in result["events"] if event["event"] == "SIM_START"), None)
            end = next((event for event in result["events"] if event["event"] in
                        ("SIM_OK", "SIM_ERROR", "SIM_LAUNCH_ERROR")), None)
            if (args.backend == "questa" and not cancelled.is_set()
                    and any(event["event"] == "BUILD_OK" for event in result["events"])):
                # Successful incremental work can change the work files. Keep
                # the marker current after a clean simulator exit or a failure
                # before launch. A killed simulator can leave work incomplete.
                exit_status = end.get("returncode", -1) if end is not None else -1
                if start is None or (end is not None and not end.get("reason") and 0 <= exit_status < 128):
                    refreshed = init_state(directory)
                    if refreshed is not None and refreshed[0] == state[0]:
                        record_init_state(marker, refreshed)
            if start is not None or end is not None:
                stage = "Simulation"
            transcript = directory / "run.log"
            tool_error = None
            if start is not None and transcript.is_file():
                result["run_log"] = f"{profile}/run.log"
                result["cases"], result["complete"], tool_error = parse_transcript(transcript, profile)
            if cancelled.is_set():
                raise RegressionError("Cancelled")
            if end is None:
                if start is not None:
                    raise RegressionError("Simulator stage did not report completion")
                build = next((event for event in result["events"] if event["event"] in
                              ("BUILD_ERROR", "BUILD_LAUNCH_ERROR")), None)
                if build is not None:
                    raise RegressionError(build.get("reason") or
                                          f"Compiler exited with status {build.get('returncode')}")
                raise RegressionError(f"Simulator was not launched (target {result['target_exit_status']})")
            result["simulation_exit_status"] = end.get("returncode")
            if end.get("reason"):
                raise RegressionError(end["reason"])
            if tool_error:
                raise RegressionError(tool_error)
            stage = "Testcase results"
            case_statuses = {case["status"] for case in result["cases"]}
            functional_fail = result["complete"] and "FAIL" in case_statuses
            sim_status = end.get("returncode")
            # A positive simulator status may propagate an established
            # testcase failure. Signals and tool errors retain ERROR status.
            reported_failure = functional_fail and sim_status is not None and 0 < sim_status < 128
            if not reported_failure and (sim_status != 0 or result["target_exit_status"] != 0):
                stage = "Simulation"
                raise RegressionError(f"Simulator or target exited unsuccessfully "
                                      f"(simulator {sim_status}, target {result['target_exit_status']})")

            if not result["complete"]:
                raise RegressionError("Missing or inconsistent authoritative VIP runner results")
            if "NOT RUN" in case_statuses and not functional_fail:
                raise RegressionError("VIP runner reported selected applicable cases that did not run")
            if case_statuses == {"N/A"}:
                raise RegressionError("VIP runner reported all selected cases as N/A. No applicable testcase ran.")
            result["status"] = "FAIL" if functional_fail else "PASS"
        except (OSError, RegressionError, ValueError) as exc:
            reason = str(exc)
            if stage == "VIP artifact validation":
                reason += f". Prepare the prebuilt artifacts with vip_{args.backend}_regression."
            result["error"] = {"stage": stage, "reason": reason}
            log.write(f"\n{stage}: {reason}\n".encode("utf-8", errors="replace"))

    result["finished_at"] = timestamp()
    outcome = "SIM" if result["run_log"] else "PROFILE"
    say(f"{result['finished_at']} {profile} {outcome}_{result['status']}")
    return result


def markdown_cell(value):
    return html.escape(str(value)).replace("\\", "\\\\").replace("|", "\\|").replace("\n", " ")


def log_link(result):
    path = result["run_log"] or result["build_log"]
    return f"[{Path(path).name}]({path})"


def collect_results(args, profiles):
    names = list(dict.fromkeys(case["name"] for result in profiles for case in result["cases"]))
    matrix = {name: {} for name in names}
    for result in profiles:
        known = {case["name"]: case["status"] for case in result["cases"]}
        observed = Counter()
        for name, cells in matrix.items():
            status = known.get(name, "—" if result["complete"] else "UNKNOWN")
            cells[result["profile"]] = status
            observed[status] += 1
        result["counts"] = {
            status: observed[status] if observed[status] or result["complete"] else None
            for status in STATUSES
        }
    counts = Counter(result["status"] for result in profiles)
    overall = "ERROR" if counts["ERROR"] else "FAIL" if counts["FAIL"] else "PASS"
    return {
        "project": args.project, "backend": args.backend, "status": overall,
        "profile_counts": {status: counts[status] for status in ("PASS", "FAIL", "ERROR")},
        "profiles": profiles, "testcase_matrix": matrix,
    }


def render_report(data):
    profiles = data["profiles"]
    counts = data["profile_counts"]
    overall = data["status"]
    lines = [
        "# RTL regression",
        "",
        f"**Project** {markdown_cell(data['project'])}  ",
        f"**Simulator** {data['backend']}  ",
        f"**Profiles** {len(profiles)} selected, {counts['PASS']} passed, "
        f"{counts['FAIL']} failed, {counts['ERROR']} errors  ",
        f"**Overall result** {overall}",
        "",
        "## Profile summary",
        "",
        "| Profile | PASS | FAIL | N/A | NOT RUN | UNKNOWN | Result | Transcript |",
        "|---|---:|---:|---:|---:|---:|---|---|",
    ]
    for result in profiles:
        values = []
        for status in STATUSES:
            count = result["counts"][status]
            text = "—" if count is None else str(count)
            if count is not None and not result["complete"]:
                text = "≥" + text
            values.append(text)
        lines.append("| " + " | ".join((
            result["profile"], *values, result["status"], log_link(result),
        )) + " |")

    totals = []
    for status in STATUSES:
        known = [result["counts"][status] for result in profiles if result["counts"][status] is not None]
        if any(not result["complete"] for result in profiles):
            totals.append(f"**≥{sum(known)}**" if sum(known) else "—")
        else:
            totals.append(f"**{sum(known)}**")
    lines += [
        "| " + " | ".join(("**Total**", *totals, f"**{overall}**", "")) + " |",
        "",
        "A dash in the summary means the count is unavailable. "
        "A lower bound counts established results from incomplete evidence.",
        "",
        "## Testcase matrix",
        "",
        "| Testcase | " + " | ".join(result["profile"] for result in profiles) + " |",
        "|---|" + "---|" * len(profiles),
    ]
    for name, cases in data["testcase_matrix"].items():
        lines.append("| " + " | ".join((markdown_cell(name), *cases.values())) + " |")
    if not data["testcase_matrix"]:
        lines.extend(("", "No testcase outcomes were observed."))

    lines += [
        "",
        "N/A means the runner reported that a selected testcase was not qualified. "
        "NOT RUN means a known applicable testcase did not execute. "
        "UNKNOWN means the available output did not establish the outcome. "
        "A dash means a completed runner summary omitted the testcase from that profile.",
        "",
        "## Failure details",
        "",
    ]
    failures = []
    for result in profiles:
        for case in result["cases"]:
            if case["status"] == "FAIL":
                failures.append((
                    result["profile"], markdown_cell(case["name"]),
                    markdown_cell(case.get("reason", "VIP runner reported FAIL")[:300]),
                    log_link(result),
                ))
        if error := result.get("error"):
            failures.append((
                result["profile"], markdown_cell(error["stage"]),
                markdown_cell(error["reason"][:500]), log_link(result),
            ))
    if failures:
        lines.extend(("| Profile | Testcase or stage | Failure reason | Evidence |", "|---|---|---|---|"))
        lines.extend("| " + " | ".join(row) + " |" for row in failures)
    else:
        lines.append("No failures were observed.")
    return "\n".join(lines) + "\n"


def run_regression(args):
    if (not args.profile or len(set(args.profile)) != len(args.profile)
            or not all(PROFILE_ID.fullmatch(profile) for profile in args.profile)):
        raise RegressionError("Invalid regression profile selection")
    if args.profile_jobs < 1 or args.compile_jobs < 1 or not math.isfinite(args.timeout) or args.timeout <= 0:
        raise RegressionError("Invalid regression resource limits")
    args.output.mkdir(parents=True, exist_ok=True)
    cancelled = cancellation_event()
    with (args.output / ".regression.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError as exc:
            raise RegressionError(f"An active regression owns {args.output}") from exc

        for filename in (REPORT, RESULTS):
            remove_file(args.output / filename)
        for profile in args.profile:
            directory = args.output / profile
            directory.mkdir(exist_ok=True)
            (directory / ".tmp").mkdir(exist_ok=True)
            for filename in ("build.log", "run.log", "result.json", EVENTS):
                remove_file(directory / filename)

        try:
            manifest, manifest_error = read_manifest(args.manifest, args.backend), None
        except RegressionError as exc:
            manifest, manifest_error = None, str(exc)

        say(f"[{args.backend}] Selected profiles: {', '.join(args.profile)}")
        say(f"[{args.backend}] Concurrent profile jobs: {args.profile_jobs}")
        jobs = args.compile_jobs if args.backend == "verilator" else 1
        say(f"[{args.backend}] Compiler jobs per profile: {jobs}")
        with ThreadPoolExecutor(max_workers=min(args.profile_jobs, len(args.profile))) as workers:
            futures = [
                workers.submit(run_profile, profile, args, manifest, manifest_error, cancelled)
                for profile in args.profile
            ]
            try:
                profiles = [future.result() for future in futures]
            except BaseException:
                cancelled.set()
                raise

        data = collect_results(args, profiles)
        for result in profiles:
            publish_json(args.output / result["profile"] / "result.json", result)
        publish_json(args.output / RESULTS, data)
        publish_text(args.output / REPORT, render_report(data))

        counts = data["profile_counts"]
        say(f"[{args.backend}] {len(profiles)} selected, {counts['PASS']} passed, "
            f"{counts['FAIL']} failed, {counts['ERROR']} errors. Overall: {data['status']}")
        say(str(args.output / REPORT))
        return 0 if data["status"] == "PASS" else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    run = commands.add_parser("run")
    run.add_argument("--project", required=True)
    run.add_argument("--backend", choices=("questa", "verilator"), required=True)
    run.add_argument("--source", type=Path, required=True)
    run.add_argument("--output", type=Path, required=True)
    run.add_argument("--manifest", type=Path, required=True)
    run.add_argument("--cmake", required=True)
    run.add_argument("--config", default="")
    run.add_argument("--cmake-option", action="append", default=[])
    run.add_argument("--profile", action="append", default=[])
    run.add_argument("--profile-jobs", type=int, required=True)
    run.add_argument("--compile-jobs", type=int, required=True)
    run.add_argument("--timeout", type=float, required=True)
    stage = commands.add_parser("stage")
    stage.add_argument("--build-dir", required=True)
    stage.add_argument("--phase", choices=("build", "sim"), required=True)
    stage.add_argument("--timeout", type=float, default=0)
    stage.add_argument("command", nargs=argparse.REMAINDER)

    args = parser.parse_args()
    try:
        return run_regression(args) if args.action == "run" else run_stage(args)
    except (OSError, RegressionError, ValueError) as exc:
        print(f"RTL regression error: {exc}", file=sys.stderr, flush=True)
        return 1


if __name__ == "__main__":
    sys.exit(main())
