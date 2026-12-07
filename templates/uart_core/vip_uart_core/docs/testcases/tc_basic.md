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
