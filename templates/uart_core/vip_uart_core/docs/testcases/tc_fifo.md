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
