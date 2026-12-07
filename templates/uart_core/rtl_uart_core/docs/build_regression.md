<!--
MIT License

Copyright (c) 2024 Rovshan Rustamov

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
-->

# RTL simulation regression

## Prepare the VIP artifacts

Build the matching VIP artifacts independently in the associated VIP project.
Use `vip_questa_regression` for Questa and `vip_verilator_regression` for
Verilator. Repeat that step after relevant VIP source or profile changes.
RTL-only changes reuse the published libraries. Finish VIP artifact publication
before starting an RTL regression that consumes those artifacts.

The RTL targets read only the backend's published
`vip_regression_manifest.json` from the sibling project's
`cmake-build-questa-regression/` or `cmake-build-verilator-regression/`
directory. They verify the backend, selected profile, successful build status,
and availability of the declared shared library within that directory. RTL
regression uses the prebuilt library as supplied. The developer is responsible
for keeping the VIP and RTL parameter configurations aligned.

## Configure and run

Configure the RTL project normally, then invoke either regression target.
Regression requires Python 3.8 or later and uses only its standard library.
Ordinary single-profile targets can be configured and used without Python.

```sh
cmake -S . -B build
cmake --build build --target sim_questa_regression_run
cmake --build build --target sim_verilator_regression_run
```

| Root CMake setting | Default | Meaning |
| --- | --- | --- |
| `REGRESSION_PROFILE_JOBS` | `2` | Maximum concurrent profile chains, including compilation and simulation |
| `REGRESSION_COMPILE_JOBS` | `4` | Maximum nested compiler jobs per Verilator profile. Questa runs each vmake-generated incremental build serially. |
| `REGRESSION_TIMEOUT_SEC` | `600` | Wall-clock limit per simulator process, measured after compilation |
| `REGRESSION_PROFILES` | `ALL` | Every profile in manifest order, or an explicit ordered subset |

The root `CMakeLists.txt` supplies ordinary project variables. A value
already in the CMake cache takes precedence, followed by the root project
variable and then the shared fallback shown above. The regression module
does not create cache entries for defaults. Use a CMake list for a
multi-profile subset.

```sh
cmake -S . -B build -DREGRESSION_PROFILES=P1
cmake --build build --target sim_verilator_regression_run
cmake -S . -B build -UREGRESSION_PROFILES
```

Earlier versions may have stored project defaults in an existing build
cache. To resume using the root project value, remove only the unwanted
key with CMake's `-U` option, as shown above. Leave intentional cache
overrides in place.

`RTL_PROFILE` still selects the normal development profile. Regression assigns
each child its own `RTL_PROFILE`. `VERILATOR_THREADS` continues to control model
execution threads. The regression compile limit controls Verilator build jobs
inside regression children. Reduce the profile worker count if Questa license
capacity is lower than the desired concurrency.

## Build and simulation lifecycle

Each profile gets a persistent CMake child tree per backend. A worker configures
it, initializes Questa when required, and invokes the existing backend
`sim_questa_run` or `sim_verilator_run` target. That target performs its normal
incremental compile dependency before starting the simulator. Other profiles
can start simulation while a worker is still compiling. The console records
compilation and simulation boundaries with UTC timestamps.

Questa uses independent work libraries, local simulator mappings, and vmake
makefiles per profile. A successful initialization records the ordered
compilation commands and local library state. A missing or externally changed
library, mapping or makefile invalidates that record. Changes to source
membership or compilation options can require initialization. Ordinary source
edits go through incremental compilation.
Verilator retains each profile's model and object files. Selected profiles
simulate on every invocation. Regression disables Questa waveform recording
and preserves normal single-profile waveform settings.

## Logs and results

The roots are `build/questa/regression/` and `build/verilator/regression/`.
Under each root, `<profile>/` holds the child build, `build.log`, the simulator
`run.log` when simulation starts, and `result.json`. The controller replaces
the selected profiles' run results and preserves compiled artifacts. Unselected
profiles keep their child builds. One invocation can own each backend root at
a time.

Open `regression_summary.md` for the profile summary, testcase matrix, and
failure details. `regression_results.json` records the same current outcomes.
Testcase results come from the VIP runner's runtime table and totals. The
controller retains individually established outcomes if a run is interrupted.
Scoreboard counters identify observed cases. A final runner verdict is
required to classify a testcase as PASS or FAIL.

| Testcase result | Meaning |
| --- | --- |
| PASS or FAIL | The runner established the testcase outcome. |
| N/A | The runner selected the testcase and reported it unqualified for the profile. |
| NOT RUN | The runner reported `NOT_RUN` or `NOT RUN` for a selected applicable testcase that did not execute. |
| UNKNOWN | Runtime evidence does not establish an outcome. |
| — | The completed plan omitted this testcase. |

An artifact, build, license, simulator, timeout, or incomplete-result problem
classifies the affected profile as ERROR. A completed profile with all cases
reported N/A also records ERROR because no applicable testcase ran. The
report retains its N/A results and exact counts. Other profiles continue.
The target publishes the current report and returns success only when every
selected profile passes.

## Reuse in another RTL project

Keep the shared CMake modules and `scripts/sim/regression/` files unchanged.
Set the project and VIP identity, explicit dependency imports, and regression
defaults in the root `CMakeLists.txt`. Maintain the project-owned RTL source
and profile manifests. Regression discovers profiles from `RTL_PROFILES`
and uses the existing profile helper to configure each simulation top.
