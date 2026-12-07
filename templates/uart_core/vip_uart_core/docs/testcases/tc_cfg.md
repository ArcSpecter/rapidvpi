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
