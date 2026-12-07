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
