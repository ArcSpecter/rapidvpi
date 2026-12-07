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

# tc_stress_no_cts

## Objective

Exercise concurrent and mixed UART behavior without synthesized RTS/CTS, using bounded deterministic scenarios.

## Applicable DUT profiles

`P0`. See the [coverage matrix](coverage_matrix.md).

## Preconditions

Use P0 and legal UART formats. Reset or reconfigure at the existing scenario boundaries; prepare peer and DUT timing consistently.

## Verification scenarios

- Run simultaneous small RX and TX bursts.
- Apply RX-ready backpressure and delay popping queued bytes.
- Introduce TX-valid gaps and TX-enable pause/resume.
- Exercise several legal UART format changes while idle.
- Combine moderate near-FIFO pressure with parallel RX and TX traffic.

## Pass criteria

Concurrent traffic and backpressure/pause mechanisms actually activate; expected RX/TX data and frame ordering are preserved, event counts match the scenario, and the DUT returns to the expected idle state without stale work.

## Scope

A compact directed stress case, not long randomized traffic, error injection, reset stress or RTS/CTS coverage.
