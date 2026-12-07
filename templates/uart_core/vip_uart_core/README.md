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

# vip_uart_core

RapidVPI/C++ coroutine verification project for the `uart_core` RTL top.

`uart_core` is a bare UART PHY core. The project verifies the raw UART pins
with reusable `vip_uart`, and verifies the DUT-specific byte/config/status
interface with local agents and a local scoreboard.

## Table of contents

- [1. Project structure](#1-project-structure)
- [2. VIP usage](#2-vip-usage)
- [3. Local DUT infrastructure](#3-local-dut-infrastructure)
- [4. Testcases](#4-testcases)
- [5. Build](#5-build)
- [6. Simulation policy](#6-simulation-policy)

## 1. Project structure

```text
src/
  init.cpp
  dut_profiles.hpp
  pindefs.hpp
  test_config.hpp
  test.hpp
  test.cpp

  agents/
    uart_core_intf/
      intf.hpp/.cpp
      intf_types.hpp

  scoreboard/
    scb_uart_core.hpp/.cpp

  cases/
    tc_basic.hpp/.cpp
    tc_cfg.hpp/.cpp
    tc_cfg_no_flow_ctrl.hpp/.cpp
    tc_fifo.hpp/.cpp
    tc_error.hpp/.cpp
    tc_flow_ctrl.hpp/.cpp
    tc_reset.hpp/.cpp
    tc_phase.hpp/.cpp
    tc_stress_no_cts.hpp/.cpp
    tc_utils.hpp/.cpp

ext/
  vip_common/
  vip_uart/
```

`src/test.cpp` wires the shared scoreboard, clock/reset helpers, UART serial
agents, local byte-interface agent, local scoreboard, runner hooks, and
testcase registration.

## 2. VIP usage

This project uses:

- `vip_common`
  - runner
  - common scoreboard
  - clock
  - POR/reset
  - coroutine utilities
- `vip_uart`
  - `vip::uart::UartTx` drives the external serial peer into `uart_rx_i`
  - `vip::uart::UartRx` samples `uart_tx_o`
  - UART stream and rules scoreboards for protocol-level serial checks

## 3. Local DUT infrastructure

`src/dut_profiles.hpp` declares the complete DUT generic sets for P0 and P1.
P0 has no synthesized RTS/CTS logic. P1 includes it. Both expose the same
ports. `src/pindefs.hpp` defines the DUT hierarchy, signal names, and
interface widths. `src/test_config.hpp` holds the verification clock and
baud settings, derived timing, timeout defaults, and logical UART peer port
names. The UART-core interface encodings live with `UartCoreConfig` in
`src/agents/uart_core_intf/intf_types.hpp`. The testcase utilities construct
UART parameters, and `src/test.cpp` owns the serial peer wiring.

The right side of `uart_core` is a DUT-specific byte/config/status interface,
not a reusable bus protocol. It stays local:

- `UartCoreIntf` drives `cfg_*`, FIFO clear pulses, `tx_byte_*`, and
  `rx_byte_ready`.
- `UartCoreIntf` samples `tx_byte_ready`, `rx_byte_*`, FIFO status, activity
  status, flow-control status, and event pulses.
- `UartCoreIntf` counts one-cycle `event_*` pulses for configuration/error
  checks.
- `ScbUartCore` compares serial RX stimulus against observed `rx_byte_*`
  records and compares byte-side TX stimulus against observed UART TX frames.

## 4. Testcases

`src/test.cpp` registers every testcase and contains one ordered `set_plan()`
for both profiles. The normal VIP build compiles every testcase. Each
registration header declares its applicable profile names. To exclude a
testcase manually, remove or comment out its plan entry. The Runner skips
selected cases outside the active profile and reports them as `N/A`.
Omitted cases have no summary row. An empty explicit plan selects zero cases.

`tc_basic` is the starter smoke test:

- reset and configure the core for 8N1 at 921600 baud using `cfg_baud_inc`
- send bytes into `uart_rx_i` through `vip_uart::UartTx`
- pop the resulting `rx_byte_*` records through `UartCoreIntf`
- push bytes through `tx_byte_*`
- observe the resulting `uart_tx_o` frames through `vip_uart::UartRx`
- check both directions through the local UART-core scoreboard
- sample idle FIFO/activity status after reset and after TX drain

`tc_cfg` verifies the live configuration inputs of `uart_core`:

- global `cfg_enable` gating
- independent `cfg_rx_enable` and `cfg_tx_enable` behavior
- fractional/NCO `cfg_baud_inc` timing changes
- 5/6/7/8 data-bit modes
- parity none/even/odd behavior, including parity-error reporting
- 1-stop and 2-stop behavior, including frame-error reporting

`tc_cfg_no_flow_ctrl` separately verifies on P0 that runtime flow enable
cannot block TX when CTS is inactive and the DUT lacks synthesized RTS/CTS.

`tc_fifo` verifies RX/TX FIFO-visible behavior:

- reset FIFO status
- RX FIFO level, empty/full, valid, ordering, and clear behavior
- TX FIFO level, empty/full, ready, ordering, idle clear, and active-character clear behavior
- independent RX/TX FIFO operation during parallel RX fill and TX drain
- cross-clear independence between RX and TX FIFOs

It intentionally avoids parity/frame/break error stress and RTS/CTS
flow-control checks.

`tc_error` verifies UART RX error reporting. It checks parity-error metadata
and events, frame-error metadata and events, break-detect metadata and events,
and RX overrun event behavior. It intentionally does not test RTS/CTS flow
control or normal TX completion behavior.

`tc_flow_ctrl` verifies RTS/CTS hardware flow-control behavior using a DUT
build with `HAS_RTS_CTS=1`.

It checks:

- CTS polarity normalization through `cts_active`
- CTS blocking of new TX character launch
- CTS not interrupting an active TX character
- `cts_blocked` asserting only when a queued TX byte is blocked by CTS
- `cfg_hw_flow_enable=0` bypassing CTS behavior
- RTS generation from RX FIFO level using deassert/assert thresholds
- RTS physical polarity through `uart_rts_o`
- RX/TX independence while flow control is active

Detailed parity/frame/break error behavior is covered by `tc_error`; FIFO
clear/full behavior is covered by `tc_fifo`.

`tc_reset` verifies reset behavior of `uart_core`.

It checks reset while idle, with non-empty RX/TX FIFOs, while TX serialization
is active, while RX reception is active, and during RX low/start-like activity.
The case verifies that reset clears FIFO and busy state, returns `uart_tx_o` to
idle high, prevents stale RX/TX records after reset, keeps event outputs quiet
after reset, and confirms normal RX/TX operation after reconfiguration.

`tc_phase` verifies RX start-bit detection and sampling when `uart_rx_i` frames
begin at different offsets relative to `clk`.

It checks representative start-edge phase offsets across one 100 MHz clock
period, multiple byte patterns, back-to-back frames, changing phase offsets,
and recovery after near-edge offsets. The case is RX-focused and intentionally
does not test malformed frames, FIFO full behavior, RTS/CTS, or reset behavior.

`tc_stress_no_cts` is a compact deterministic mixed-stress testcase for
`uart_core` with RTS/CTS disabled.

It checks simultaneous RX/TX activity, RX ready backpressure, TX valid gaps, TX
enable pause/resume, a few legal UART format changes while idle, and moderate
RX/TX FIFO pressure. It intentionally avoids long random runs, malformed
frames, reset stress, and RTS/CTS behavior so UART simulation runtime stays
reasonable.

## 5. Build

### Project setup and templates

The root `CMakeLists.txt` declares the project name and version, sets the default
`VIP_PROFILE`, includes `scripts/cmake/vip_project.cmake`, and calls
`vip_project_setup()`. The setup creates the library named by `project()` and
adds `src/test.cpp` and `src/init.cpp`. The root then adds its dependencies and
verification components with `add_subdirectory()`.

| Standard file | Responsibility |
| --- | --- |
| `scripts/cmake/vip_project.cmake` | Sets C++23, discovers and links RapidVPI and the existing template's ZSTD dependency, creates the library, and invokes the remaining setup. |
| `scripts/cmake/vip_profiles.cmake` | Resolves the default or override and validates the selected profile against the C++ header at configure time. |
| `scripts/cmake/vip_vpi.cmake` | Configures VPI discovery, includes and linking, and derives the `verilator_<name>` convenience target from the project name. |
| `scripts/cmake/vip_regression.cmake` | Registers the regression targets, isolates their child builds, forwards CMake settings, and finds Python at target execution. |
| `scripts/regression/build_vip_regression.py` | Discovers and sorts profile names for regression and coordinates the per-profile builds. |

To start another VIP project, copy `scripts/` unchanged. Set the identity and
default profile in the new root `CMakeLists.txt` and keep the standard entry
points and profile header under `src/`. The header resolves `VIP_DUT_PROFILE`
to the active declaration. DUT definitions and verification sources belong to
the new project. Register dependencies and components with normal CMake commands
such as `add_subdirectory()`, `target_sources()`, and `target_link_libraries()`.
If regression children need a project-specific cache value, pass its variable
name to `vip_project_setup(FORWARD_CACHE ...)`.

### Single-profile compilation

Select the profile in the `DUT profile selection` section near the top of the
root `CMakeLists.txt`. Change `set(VIP_PROFILE P0)` to `set(VIP_PROFILE P1)`
to change the default. To select P1 for a single build directory, configure it
with `-DVIP_PROFILE_OVERRIDE:STRING=P1`. Remove the override with
`-UVIP_PROFILE_OVERRIDE` to use the source default again. CMake rejects unknown
profile names. The Verilator convenience target forwards the resolved profile
on every invocation. Single-profile configuration and builds use CMake and the
C++ toolchain for profile validation.

```sh
cmake --build cmake-build-release --target vip_uart_core --parallel
cmake --build cmake-build-release --target verilator_uart_core --parallel
```

`vip_uart_core` produces the Questa-compatible
`cmake-build-release/libvip_uart_core.so`. `verilator_uart_core` produces
`cmake-build-verilator/libvip_uart_core.so`. Build the target for the simulator
you use and launch simulation externally with the matching DUT generics.

### Multi-profile VIP compilation

Run the regression build targets from a configured VIP project. These targets
require Python 3.8 or later and discover the interpreter when invoked.

```sh
cmake --build cmake-build-release --target vip_questa_regression
cmake --build cmake-build-release --target vip_verilator_regression
```

`vip_questa_regression` uses `VIP_VPI_FLAVOR=EXISTING` and the configured
`vpi_include_dir` from an `EXISTING` parent. From a `VERILATOR` parent, set
`VPI_INCLUDE_DIR` in the environment for the Questa build.
`vip_verilator_regression` uses `VIP_VPI_FLAVOR=VERILATOR` and the project's
Verilator VPI header discovery. Both targets compile the normal VIP library
with the existing testcase plan. Simulation and DUT compatibility checks run
externally as a separate stage.

| CMake setting | Project default | Effect |
| --- | --- | --- |
| `REGRESSION_PROFILES` | `ALL` | Build every discovered profile. An explicit subset uses a semicolon-separated list such as `P0;P1`. |
| `REGRESSION_PROFILE_JOBS` | `4` | Maximum number of profile builds running concurrently. |
| `REGRESSION_COMPILE_JOBS` | `8` | Maximum number of compiler jobs per profile build. |

Edit the job limits in the `Regression performance configuration` section of the
root `CMakeLists.txt`. The shared infrastructure uses `2` and `4` as fallbacks
when a project leaves the settings undefined. A cache override supplied with
`-DREGRESSION_PROFILE_JOBS=<count>` or `-DREGRESSION_COMPILE_JOBS=<count>` takes
precedence for that build directory. Clear an override with `-UREGRESSION_PROFILE_JOBS` or
`-UREGRESSION_COMPILE_JOBS` to use the project value again. Both limits must be
positive integers.

If an existing build directory has an explicit `REGRESSION_JOBS` override,
reconfigure with `-DREGRESSION_PROFILE_JOBS=<count>` to retain its value and
`-UREGRESSION_JOBS` to remove the obsolete cache entry.

Configure `-DREGRESSION_PROFILES=P1` for a P1-only build. Restore
`-DREGRESSION_PROFILES=ALL` for the full set. Explicit profile selections must
be nonempty, known, and unique.

Profiles are discovered in `src/dut_profiles.hpp`. Keep the declarations in one
`namespace profiles { ... }` block containing only declarations of the form
`inline constexpr DutProfile NAME{ ... };`. Use a C++ identifier for `NAME`.
`ALL` is reserved for profile selection. Comments are ignored. Duplicate names,
an empty namespace, and other declaration forms are rejected. The convention
excludes preprocessor directives within the namespace. Initializer values are
evaluated by C++. New declarations are picked up automatically in natural order,
such as `P0`, `P1`, `P2`, `P10`.

Each backend keeps a persistent Release build tree per profile, including its
own CMake cache, generated build files, objects, and `build.log`. Each log
contains configure and build output, diagnostics, and UTC timestamps for the
start, commands, and finish. Overlapping start and finish windows show which
profile builds ran concurrently.
The library keeps the normal filename. For example, the P1 libraries are at
`cmake-build-questa-regression/P1/libvip_uart_core.so` and
`cmake-build-verilator-regression/P1/libvip_uart_core.so`. Repeated invocations
reconfigure the selected trees and reuse up-to-date objects and libraries.
Subset builds leave the other trees available for later use.

Each backend publishes `vip_regression_manifest.json` at its regression root.
The manifest is published atomically after all selected builds finish. It records
`backend`, `selected_profiles`, and the overall `status`. Each entry in `profiles`
records `profile`, `status`, `library_path`, and `build_log_path`. Status is
`BUILD_OK` or `BUILD_FAILED`. Paths are relative to the manifest directory.
Failed entries have a `null` library path, even when an older library exists.

A profile failure leaves the other builds running. The target publishes the
mixed results and exits nonzero. Invalid global settings can stop the build
before a manifest is published. Each invocation takes a per-backend lock and
invalidates the previous manifest before building. An external RTL regression
must wait until VIP compilation finishes for that backend, then use the current
manifest to locate a successful library for the selected profile.

## 6. Simulation policy

The Runner reads each executed case's verdict from the scoreboard after its
end checks. It prints one final table with the active profile and each selected
case's `PASS`, `FAIL`, `N/A`, or `NOT_RUN` result. Cumulative scoreboard totals
and the Runner table and final record appear before simulation finishes.

For example, a P0 full plan with eight passing cases would end with this record.

```text
[RUNNER][TOTAL] profile=P0 selected=9 executed=8 passed=8 failed=0 not_applicable=1 not_run=0 result=PASS
```

Build validation ends at the shared library. Functional qualification requires
external simulation evidence.
