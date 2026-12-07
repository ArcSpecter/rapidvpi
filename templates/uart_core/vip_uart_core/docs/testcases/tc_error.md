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
