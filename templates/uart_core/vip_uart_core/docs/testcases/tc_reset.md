# tc_reset

## Objective

Verify synchronous reset effects on UART state, pending traffic and subsequent operation.

## Applicable DUT profiles

`P0`, `P1`. See the [coverage matrix](coverage_matrix.md).

## Preconditions

Use the existing reset owner and keep the clock running while reset is asserted/released. Reapply the appropriate configuration after reset.

## Verification scenarios

- Reset while idle, with a nonempty RX FIFO, and with a nonempty TX FIFO.
- Reset during active TX serialization and active RX reception.
- Reset during an RX low/start-like condition.
- Exercise repeated reset and normal RX/TX recovery.

## Pass criteria

Reset clears FIFO and activity state, restores TX idle high, and prevents stale receive records or spurious TX frames/events after reset. After reconfiguration, fresh RX and TX traffic completes correctly; all reset activation and recovery checks pass.

## Scope

No claim of exhaustive reset timing or clock-domain-crossing coverage.
