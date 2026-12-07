# tc_cfg_no_flow_ctrl

## Objective

Verify that runtime flow-control enable cannot introduce CTS/RTS behavior when hardware flow control is absent.

## Applicable DUT profiles

`P0`. See the [coverage matrix](coverage_matrix.md).

## Preconditions

Use P0 (`HAS_RTS_CTS=0`). Reset and apply the basic 8N1 configuration with TX, RX, the core and `cfg_hw_flow_enable` enabled.

## Verification scenarios

- Drive CTS inactive using the serial peer.
- Push TX byte `0x5C` and observe its matching serial frame despite inactive CTS.
- Sample flow-control status and restore CTS active at the end.

## Pass criteria

The TX byte is transmitted correctly; `cts_blocked` and `rts_active` remain deasserted. The testcase must not pass merely because no TX was attempted.

## Scope

This is the existing `subcase_cfg_hw_flow_enable` scenario from the archived `tc_cfg.cpp`, documented as its own testcase under the agreed refactor. No additional P1 coverage is implied.
