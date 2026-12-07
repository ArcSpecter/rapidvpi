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

# tc_basic

## Objective

Verify ordinary bidirectional UART traffic and idle status after reset and transmission.

## Applicable DUT profiles

`P0`, `P1`. See the [coverage matrix](coverage_matrix.md).

## Preconditions

Reset the DUT and apply the basic 8N1 configuration at `BASIC_BAUD_RATE` (921600 baud with the current settings).

## Verification scenarios

- Check idle FIFO and activity status after reset.
- Send serial bytes `0x55` and `0xA3` into the DUT; pop the corresponding RX byte records.
- Push bytes `0x3C` and `0xC5` into the TX byte interface; capture the corresponding serial frames.
- Wait for TX to drain and check final idle status.

## Pass criteria

Both paths deliver the expected bytes in order without RX error metadata or unexpected serial frames. DUT-specific byte comparisons and UART stream/rules checks complete without failures or outstanding expectations.

## Scope

Basic smoke coverage only; configuration modes, FIFO boundaries, and errors are covered separately.
