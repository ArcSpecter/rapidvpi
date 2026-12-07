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

# tc_flow_ctrl

## Objective

Verify synthesized hardware flow control, including physical polarity and logical status.

## Applicable DUT profiles

`P1`. See the [coverage matrix](coverage_matrix.md).

## Preconditions

Use P1 (`HAS_RTS_CTS=1`). Reset between scenarios, configure the runtime flow-enable setting as needed, and use the selected profile polarity and thresholds (P1: active-low CTS/RTS, deassert at RX level 14, assert at level 8).

## Verification scenarios

- Check default flow-control status with CTS active; verify runtime flow-disable bypass with CTS inactive.
- Queue TX with CTS inactive; observe blocking and release on CTS activation, including byte completion.
- Change CTS during an active character and verify it finishes without interruption.
- Check `cts_blocked` only with waiting TX data; clear a blocked queued byte and verify no spurious frame.
- Fill and drain RX across the configured RTS thresholds, checking physical polarity and logical RTS state.
- Exercise hysteresis in both directions between thresholds.
- Exercise independent RX and TX progress while flow control is active.

## Pass criteria

CTS prevents new launch only when applicable; queued bytes resume in order and an active frame is not truncated. `cts_active`, `cts_blocked`, `rts_active` and physical RTS agree with the contract. Both threshold transitions and hysteresis retention must be observed; TX/RX and event expectations must close.

## Scope

Not applicable to P0. Runtime bypass here is distinct from the absent-hardware check in [tc_cfg_no_flow_ctrl](tc_cfg_no_flow_ctrl.md).
