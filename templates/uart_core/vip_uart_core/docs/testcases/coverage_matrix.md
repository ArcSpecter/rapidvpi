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

# UART core testcase coverage matrix

This is the entry point to the directed verification plan. Each testcase has a
matching specification below; its executable applicability is declared in its
registration header under `src/cases/`.

## DUT profiles

| Profile | Configuration distinction |
| --- | --- |
| P0 | `HAS_RTS_CTS=0`: no synthesized hardware flow control |
| P1 | `HAS_RTS_CTS=1`: synthesized hardware flow control |

The complete DUT generic values are defined in `src/dut_profiles.hpp`. Select the
active VIP profile in the root `CMakeLists.txt` and build the matching simulator
plugin. Select the matching RTL profile separately.

## Testcase applicability

| Testcase | Verification objective | P0 | P1 |
| --- | --- | :---: | :---: |
| [`tc_basic`](tc_basic.md) | Basic RX and TX byte paths | Yes | Yes |
| [`tc_cfg`](tc_cfg.md) | Runtime configuration and UART formats | Yes | Yes |
| [`tc_cfg_no_flow_ctrl`](tc_cfg_no_flow_ctrl.md) | Runtime flow-enable without synthesized RTS/CTS | Yes | N/A |
| [`tc_fifo`](tc_fifo.md) | FIFO boundaries, ordering and clearing | Yes | Yes |
| [`tc_error`](tc_error.md) | RX error metadata and event reporting | Yes | Yes |
| [`tc_flow_ctrl`](tc_flow_ctrl.md) | CTS gating, RTS thresholds and hysteresis | N/A | Yes |
| [`tc_reset`](tc_reset.md) | Reset isolation and functional recovery | Yes | Yes |
| [`tc_phase`](tc_phase.md) | RX start-edge phase and sampling tolerance | Yes | Yes |
| [`tc_stress_no_cts`](tc_stress_no_cts.md) | Deterministic mixed no-CTS traffic | Yes | N/A |
| **Applicable testcases** | | **8** | **7** |
| **Not applicable** | | **1** | **2** |

`Yes` means intended applicability, not a passing simulation result. `N/A` means
that a selected testcase is not applicable to that profile. Both totals assume
all nine cases are present in `runner.set_plan()`.

## Selection and reporting

All normal testcase sources and registrations remain in the shared library. The
complete plan in `src/test.cpp` is normally unchanged when switching profiles.
The Runner skips selected cases whose declared profile list excludes the active
profile, without invoking their testcase lifecycle. Manually omitted cases do
not execute and do not appear in the run summary. Actual PASS/FAIL/N/A results
come from the Runner at simulation time, not from this document.

## Maintenance

Keep each specification, this matrix, and its `tc_*.hpp` applicability declaration
consistent. Register new cases in `src/test.cpp`, add their sources to
`src/cases/CMakeLists.txt`, and add their specification and matrix entry here.
Shared scenario helpers stay in `src/cases/tc_utils.hpp/.cpp`; protocol mechanics
stay in the reusable UART VIP and DUT-interface mechanics in project agents and
scoreboards. See [VIP design guide](../vip_design_guide.md) and the
[DUT behavioral contract](../user_guide.md).

This initial matrix and the testcase specifications are back-annotated from the
existing testcase source and former `src/cases/README.md`, with the agreed
profile refactor and extraction of `tc_cfg_no_flow_ctrl` applied to the plan.
The available source snapshot predates that extraction and the final Runner
implementation; verify consistency with the current checkout. No new simulation
qualification is claimed. The matrix is directed testcase coverage, not a
statement of exhaustive functional, code, or formal coverage.
