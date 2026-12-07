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

"""Discover DUT profiles and produce independent, compilation-only VIP builds."""

import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import fcntl
import json
from pathlib import Path
import re
import shlex
import subprocess
import sys
import tempfile


MANIFEST_NAME = "vip_regression_manifest.json"
TOKEN = re.compile(
    r'(?P<comment>//[^\n]*|/\*.*?\*/)'
    r'|(?:u8|u|U|L)?R"(?P<delimiter>[^ ()\\\s]{0,16})\(.*?\)(?P=delimiter)"'
    r'|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\''
    r"|(?:[0-9]|\.[0-9])(?:[A-Za-z_0-9.]|'[A-Za-z_0-9]|(?<=[eEpP])[+-])*"
    r'|(?P<invalid>/\*|["\'])|[A-Za-z_][A-Za-z_0-9]*|::|\S',
    re.DOTALL,
)
IDENTIFIER = re.compile(r"[A-Za-z_][A-Za-z_0-9]*")


def discover_profiles(header):
    tokens = []
    source = re.sub(r"\\[ \t]*\n", "", header.read_text(encoding="utf-8"))
    for match in TOKEN.finditer(source):
        if match.lastgroup == "invalid":
            raise ValueError(f"{header}: unterminated comment or quoted literal")
        if match.lastgroup != "comment":
            tokens.append(match[0])

    namespace_starts = []
    for index, token in enumerate(tokens):
        if token != "namespace":
            continue
        end = index + 1
        while tokens[end + 1:end + 2] == ["::"]:
            end += 2
        if "profiles" in tokens[index + 1:end + 1:2]:
            if tokens[index + 1:end + 2] != ["profiles", "{"]:
                raise ValueError(f"{header}: expected an unqualified 'namespace profiles {{' block")
            namespace_starts.append(end + 2)
    if len(namespace_starts) != 1:
        raise ValueError(f"{header}: expected exactly one 'namespace profiles' block")

    names = set()
    index = namespace_starts[0]
    while tokens[index:index + 1] != ["}"]:
        declaration = tokens[index:index + 5]
        if (len(declaration) != 5 or declaration[:3] != ["inline", "constexpr", "DutProfile"]
                or not IDENTIFIER.fullmatch(declaration[3]) or declaration[4] != "{"):
            raise ValueError(
                f"{header}: unsupported profile declaration near {' '.join(declaration)!r}; "
                "expected 'inline constexpr DutProfile NAME{...};'"
            )
        name = declaration[3]
        if name in names or name == "ALL":
            raise ValueError(f"{header}: duplicate or reserved profile name {name!r}")
        names.add(name)

        depth = 1
        index += 5
        while depth and index < len(tokens):
            token = tokens[index]
            if token == "#":
                raise ValueError(f"{header}: preprocessor directives are unsupported in profile {name}")
            depth += (token == "{") - (token == "}")
            index += 1
        if depth or tokens[index:index + 1] != [";"]:
            raise ValueError(f"{header}: expected a complete brace initializer for profile {name}")
        index += 1

    if not names:
        raise ValueError(f"{header}: no DUT profiles defined")

    def natural_key(name):
        parts = re.split(r"([0-9]+)", name)
        return ([int(part) if index % 2 else part for index, part in enumerate(parts)], name)

    return sorted(names, key=natural_key)


def select_profiles(request, discovered):
    if request == "ALL":
        return discovered
    selection = request.split(";")
    if "" in selection:
        raise ValueError("REGRESSION_PROFILES contains an empty profile selection")
    if "ALL" in selection:
        raise ValueError("REGRESSION_PROFILES=ALL cannot be combined with explicit profiles")
    if len(selection) != len(set(selection)):
        raise ValueError("REGRESSION_PROFILES contains duplicate profile selections")
    unknown = set(selection).difference(discovered)
    if unknown:
        raise ValueError(f"unknown REGRESSION_PROFILES entries: {', '.join(sorted(unknown))}")
    return [profile for profile in discovered if profile in selection]


def positive_jobs(value, setting):
    if not re.fullmatch(r"[0-9]+", value) or int(value) < 1:
        raise ValueError(f"{setting} must be a positive integer, got {value!r}")
    return int(value)


def timestamp():
    return datetime.now(timezone.utc).isoformat(timespec="microseconds")


def run_logged(command, log):
    print(f"\n{timestamp()} $ {shlex.join(command)}", file=log, flush=True)
    completed = subprocess.run(command, stdout=log, stderr=log, check=False)
    if completed.returncode:
        raise RuntimeError(f"{command[0]} exited with status {completed.returncode}")


def build_profile(args, profile, compile_jobs):
    directory = args.root / profile
    transcript = directory / "build.log"
    result = {
        "profile": profile,
        "library_path": None,
        "build_log_path": None,
        "status": "BUILD_FAILED",
    }
    label = f"[{args.backend}] {profile}"
    start = f"{timestamp()} {label} started"
    print(start, flush=True)
    stage = "transcript"
    try:
        if directory.is_symlink() or transcript.is_symlink():
            raise ValueError(f"profile directory and transcript must be local to {args.root}")
        directory.mkdir(exist_ok=True)
        with transcript.open("w", encoding="utf-8") as log:
            result["build_log_path"] = transcript.relative_to(args.root).as_posix()
            print(start, file=log)
            try:
                stage = "configure"
                run_logged([
                    args.cmake, "-S", str(args.source), "-B", str(directory),
                    *args.configure_args,
                    "-DCMAKE_BUILD_TYPE:STRING=Release",
                    "-DVIP_REGRESSION_CHILD:BOOL=ON",
                    f"-DVIP_PROFILE_OVERRIDE:STRING={profile}",
                    f"-DVIP_VPI_FLAVOR:STRING={args.flavor}",
                ], log)

                stage = "build"
                run_logged([
                    args.cmake, "--build", str(directory), "--config", "Release",
                    "--target", args.target, "--parallel", str(compile_jobs),
                ], log)

                stage = "artifact"
                path_file = directory / "vip-regression-library-Release.txt"
                library = Path(path_file.read_text(encoding="utf-8").rstrip("\n"))
                if (library.parent != directory or library.resolve().parent != directory
                        or not library.is_file() or not library.stat().st_size):
                    raise ValueError(f"expected a nonempty shared library in {directory}, got {library}")
            except (OSError, ValueError, RuntimeError) as error:
                print(f"\n{stage}: {error}", file=log)
                raise
            finally:
                print(f"{timestamp()} {label} finished", file=log)
    except (OSError, ValueError, RuntimeError) as error:
        print(f"{timestamp()} {label} BUILD_FAILED ({stage}: {error})", flush=True)
    else:
        result.update(library_path=library.relative_to(args.root).as_posix(), status="BUILD_OK")
        print(f"{timestamp()} {label} BUILD_OK", flush=True)
    return result


def publish_manifest(path, manifest):
    stream = tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent,
                                         prefix=f".{path.name}.", delete=False)
    temporary = Path(stream.name)
    try:
        with stream:
            json.dump(manifest, stream, indent=2)
            stream.write("\n")
        temporary.replace(path)
    finally:
        temporary.unlink(missing_ok=True)


def build_regression(args):
    args.root = args.root.absolute()
    if args.root.is_symlink():
        raise ValueError(f"regression build root must be a directory: {args.root}")
    args.root.mkdir(parents=True, exist_ok=True)
    manifest_path = args.root / MANIFEST_NAME
    # Keep the lock file so competing invocations always lock the same inode.
    with (args.root / ".vip-regression.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError as error:
            raise RuntimeError(f"another regression build owns {args.root}") from error
        manifest_path.unlink(missing_ok=True)

        discovered = discover_profiles(args.profile_header)
        selected = select_profiles(args.profiles, discovered)
        build_jobs = positive_jobs(args.build_jobs, "REGRESSION_PROFILE_JOBS")
        compile_jobs = positive_jobs(args.compile_jobs, "REGRESSION_COMPILE_JOBS")
        print(f"[{args.backend}] {len(selected)} profiles, up to {build_jobs} profile builds "
              f"and {compile_jobs} compiler jobs per profile", flush=True)

        with ThreadPoolExecutor(max_workers=min(build_jobs, len(selected))) as pool:
            pending = [pool.submit(build_profile, args, profile, compile_jobs) for profile in selected]
            profiles = [job.result() for job in pending]

        successful = sum(result["status"] == "BUILD_OK" for result in profiles)
        failed = len(selected) - successful
        status = "BUILD_FAILED" if failed else "BUILD_OK"
        publish_manifest(manifest_path, {
            "backend": args.backend,
            "selected_profiles": selected,
            "status": status,
            "profiles": profiles,
        })
        summary = ", ".join(f"{result['profile']} {result['status']}" for result in profiles)
        print(f"[{args.backend}] {status} | selected {len(selected)}, successful {successful}, "
              f"failed {failed} | {summary}\n[{args.backend}] Manifest {manifest_path}", flush=True)
        return int(failed != 0)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("discover").add_argument("profile_header", type=Path)
    build = commands.add_parser("build")
    for name in ("cmake", "target", "backend", "flavor", "profiles", "build-jobs", "compile-jobs"):
        build.add_argument(f"--{name}", required=True)
    for name in ("source", "root", "profile-header"):
        build.add_argument(f"--{name}", type=Path, required=True)
    build.add_argument("configure_args", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    try:
        if args.command == "discover":
            print(";".join(discover_profiles(args.profile_header)))
            return 0
        if args.configure_args[:1] == ["--"]:
            args.configure_args = args.configure_args[1:]
        return build_regression(args)
    except (OSError, ValueError, RuntimeError) as error:
        print(f"VIP regression: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
