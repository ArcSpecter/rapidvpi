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

# tc_cfg

## Objective

Verify the common runtime configuration inputs of the UART core.

## Applicable DUT profiles

`P0`, `P1`. See the [coverage matrix](coverage_matrix.md).

## Preconditions

Use local reset and the shared UART configuration helpers before each independent scenario. Keep peer framing and timing synchronized with the active DUT configuration.

## Verification scenarios

- Exercise global `cfg_enable` and independent `cfg_rx_enable` / `cfg_tx_enable` gating.
- Change `cfg_baud_inc` between the basic and slow rates; verify operation and timing with the corresponding serial peer settings.
- Exercise 5-, 6-, 7-, and 8-bit data modes, including the appropriate data masking.
- Exercise none/even/odd parity, including parity-error reporting.
- Exercise one and two stop bits, including a bad-stop frame-error scenario.

## Pass criteria

Enabled paths transfer the expected data using the selected format and rate; disabled paths obey their gating contract. Error metadata and event changes match the injected errors. Scoreboard end checks report no failures.

## Scope

The original no-synthesized-flow-control scenario is assigned to [tc_cfg_no_flow_ctrl](tc_cfg_no_flow_ctrl.md). Detailed enabled RTS/CTS behavior belongs to [tc_flow_ctrl](tc_flow_ctrl.md).
