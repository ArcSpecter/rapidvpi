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

# tc_phase

## Objective

Verify reception when serial start edges occur at different offsets relative to the DUT clock.

## Applicable DUT profiles

`P0`, `P1`. See the [coverage matrix](coverage_matrix.md).

## Preconditions

Use basic 8N1 reception at the shared baud setting and the nominal 100 MHz clock. The archived directed offsets are expressed in picoseconds relative to the 10 ns clock period.

## Verification scenarios

- Establish baseline reception, then sweep representative start-edge phase offsets.
- Repeat the phase sweep with different byte patterns.
- Send back-to-back frames at a fixed nonzero phase.
- Send a sequence with changing phase offsets, including near-edge offsets.
- Follow near-edge receptions with ordinary safe-phase frames to demonstrate recovery.

## Pass criteria

Each expected RX byte is received in order without unexpected error metadata or error events; FIFO and activity state return to the expected condition. Directed phase scenarios must deliver the intended frames.

## Scope

This is a finite directed phase sweep, not exhaustive jitter, metastability or CDC qualification. Malformed frames, FIFO-full stress and flow control are outside its scope.
