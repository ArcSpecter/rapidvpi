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

import argparse
from datetime import datetime
import fcntl
import json
from pathlib import Path
import subprocess
import tempfile
import threading
import unittest
from unittest.mock import patch

import build_vip_regression as regression


class RegressionTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.directory = Path(temporary.name)
        self.header = self.directory / "dut_profiles.hpp"

    def write_profiles(self, body):
        self.header.write_text(f"namespace profiles {{\n{body}\n}}\n", encoding="utf-8")

    def arguments(self, selection="ALL"):
        return argparse.Namespace(
            root=self.directory / "build", source=self.directory, profile_header=self.header,
            backend="questa", flavor="EXISTING", target="vip_fixture",
            cmake="mock-cmake", configure_args=[], profiles=selection, build_jobs="2", compile_jobs="3",
        )

    def test_discovery_comments_order_and_opaque_initializers(self):
        self.write_profiles('''
            // inline constexpr DutProfile P1{};
            inline constexpr DutProfile P10{.value = make_value({1'000, 2})};
            inline /* profile */ constexpr DutProfile P0{.name = "} /*"};
            /* inline constexpr DutProfile P3{}; */
            inline constexpr DutProfile P2{.name = R"sample( } " /* )sample"};
        ''')
        self.assertEqual(regression.discover_profiles(self.header), ["P0", "P2", "P10"])

    def test_discovery_rejects_invalid_blocks(self):
        for body in (
            "// empty",
            "inline constexpr DutProfile P0{}; inline constexpr DutProfile P0{};",
            "inline constexpr DutProfile P0{}; constexpr DutProfile P2 = {};",
            "inline constexpr DutProfile P0{};\n#if P1\ninline constexpr DutProfile P1{};\n#endif",
            "inline constexpr DutProfile ALL{};",
        ):
            with self.subTest(body=body):
                self.write_profiles(body)
                with self.assertRaises(ValueError):
                    regression.discover_profiles(self.header)

    def test_invalid_selections_invalidate_previous_manifest(self):
        self.write_profiles("inline constexpr DutProfile P0{}; inline constexpr DutProfile P2{};")
        for selection in ("", "P0;", "P0;P0", "P9", "ALL;P0"):
            with self.subTest(selection=selection):
                args = self.arguments(selection)
                args.root.mkdir(exist_ok=True)
                manifest = args.root / regression.MANIFEST_NAME
                manifest.touch()
                with self.assertRaises(ValueError):
                    regression.build_regression(args)
                self.assertFalse(manifest.exists())
        for value in ("0", "-1", "2.0", ""):
            with self.subTest(value=value), self.assertRaises(ValueError):
                regression.positive_jobs(value, "REGRESSION_PROFILE_JOBS")

    def test_profile_failure_and_parallel_queue(self):
        self.write_profiles("\n".join(f"inline constexpr DutProfile {name}{{}};"
                                      for name in ("P0", "P2", "P10")))
        args = self.arguments()
        args.root.mkdir()
        manifest_path = args.root / regression.MANIFEST_NAME
        manifest_path.touch()
        stale = args.root / "P0/libvip_fixture.so"
        stale.parent.mkdir()
        stale.write_bytes(b"old artifact")
        (stale.parent / "vip-regression-library-Release.txt").write_text(f"{stale}\n", encoding="utf-8")
        first_pair = threading.Barrier(2)
        first_profile_failed = threading.Event()
        final_profile_started = threading.Event()

        def mock_run(command, *, stdout, stderr, check):
            self.assertEqual(command[0], args.cmake)
            if command[1] == "-S":
                directory = Path(command[4])
                self.assertIn(f"-DVIP_PROFILE_OVERRIDE:STRING={directory.name}", command)
                self.assertIn("-DVIP_VPI_FLAVOR:STRING=EXISTING", command)
                self.assertFalse(manifest_path.exists())
                return subprocess.CompletedProcess(command, 0)

            directory = Path(command[2])
            profile = directory.name
            self.assertEqual(command[3:], ["--config", "Release", "--target", args.target, "--parallel", "3"])
            stdout.write(f"{profile} compiler stdout\n")
            stderr.write(f"{profile} compiler stderr\n")
            if profile in ("P0", "P2"):
                first_pair.wait(timeout=5)
            if profile == "P0":
                first_profile_failed.set()
                return subprocess.CompletedProcess(command, 7)
            if profile == "P2":
                self.assertTrue(final_profile_started.wait(timeout=5))
            if profile == "P10":
                self.assertTrue(first_profile_failed.is_set())
                final_profile_started.set()
            library = directory / "libvip_fixture.so"
            library.write_bytes(profile.encode())
            (directory / "vip-regression-library-Release.txt").write_text(f"{library}\n", encoding="utf-8")
            return subprocess.CompletedProcess(command, 0)

        with patch.object(regression.subprocess, "run", side_effect=mock_run):
            self.assertEqual(regression.build_regression(args), 1)
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        self.assertEqual(set(manifest), {"backend", "selected_profiles", "status", "profiles"})
        self.assertEqual(manifest["status"], "BUILD_FAILED")
        self.assertEqual(manifest["selected_profiles"], ["P0", "P2", "P10"])
        failed, *successful = manifest["profiles"]
        self.assertEqual(failed["status"], "BUILD_FAILED")
        self.assertIsNone(failed["library_path"])
        self.assertEqual(stale.read_bytes(), b"old artifact")
        failed_log = args.root / failed["build_log_path"]
        self.assertIn("build: mock-cmake exited with status 7", failed_log.read_text(encoding="utf-8"))
        for result in successful:
            self.assertEqual(result["status"], "BUILD_OK")
            self.assertTrue((args.root / result["library_path"]).is_file())
        windows = {}
        for result in manifest["profiles"]:
            self.assertEqual(set(result), {"profile", "status", "build_log_path", "library_path"})
            log = (args.root / result["build_log_path"]).read_text(encoding="utf-8")
            first, *_, last = log.splitlines()
            self.assertTrue(first.endswith(f"{result['profile']} started"))
            self.assertTrue(last.endswith(f"{result['profile']} finished"))
            windows[result["profile"]] = [datetime.fromisoformat(line.split()[0]) for line in (first, last)]
            for profile in manifest["selected_profiles"]:
                for line in (f"{profile} compiler stdout", f"{profile} compiler stderr"):
                    self.assertEqual(line in log, profile == result["profile"])
        self.assertLess(max(windows["P0"][0], windows["P2"][0]), min(windows["P0"][1], windows["P2"][1]))
        self.assertLessEqual(windows["P0"][1], windows["P10"][0])

    def test_contested_backend_root_preserves_current_owner_manifest(self):
        args = self.arguments()
        args.root.mkdir()
        manifest = args.root / regression.MANIFEST_NAME
        manifest.touch()
        with (args.root / ".vip-regression.lock").open("a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            with self.assertRaisesRegex(RuntimeError, "another regression build"):
                regression.build_regression(args)
        self.assertTrue(manifest.exists())


if __name__ == "__main__":
    unittest.main()
