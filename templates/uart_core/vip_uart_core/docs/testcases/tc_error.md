# tc_error

## Objective

Verify recognition, reporting and preservation of UART receive errors.

## Applicable DUT profiles

`P0`, `P1`. See the [coverage matrix](coverage_matrix.md).

## Preconditions

Reset and configure the peer and DUT for the required format; arm the relevant error injection before sending a frame.

## Verification scenarios

- Establish a clean receive baseline.
- Inject even- and odd-parity errors and check per-byte parity metadata and event increments.
- Inject a framing error and a break condition; check their respective metadata and event reporting.
- Fill the RX FIFO and cause overrun; check the overrun event and retained data.
- Receive a sequence with mixed error metadata and verify FIFO ordering.

## Pass criteria

Clean and malformed frames produce the expected RX records and error flags. Event deltas match the deliberate errors; overrun does not silently corrupt retained records. All required error scenarios actually activate and end-of-case checks pass.

## Scope

Normal TX completion, FIFO clear and RTS/CTS have separate cases.
