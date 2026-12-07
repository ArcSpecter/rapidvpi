# tc_fifo

## Objective

Verify RX/TX FIFO storage, status, ready/valid behavior and independence.

## Applicable DUT profiles

`P0`, `P1`. See the [coverage matrix](coverage_matrix.md).

## Preconditions

Use the selected profile FIFO depths and the shared basic UART configuration; keep flow control disabled for the FIFO scenarios.

## Verification scenarios

- Check reset FIFO status, RX fill to full, ordered RX pop, and RX clear.
- Fill TX to its capacity and check ready/full behavior; drain in order.
- Clear TX while idle and while a character is already active.
- Exercise parallel RX fill and TX drain.
- Exercise cross-clear independence between RX and TX.

## Pass criteria

FIFO levels, empty/full flags and ready/valid behavior match occupancy; accepted bytes preserve ordering. Clear removes queued work as specified by the DUT contract, does not corrupt an already active TX character, and does not clear the opposite FIFO. Concurrent RX/TX traffic must make observable progress.

## Scope

Error metadata stress and RTS/CTS thresholds are covered by other cases.
