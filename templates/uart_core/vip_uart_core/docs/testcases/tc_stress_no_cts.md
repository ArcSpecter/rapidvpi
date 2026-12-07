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
