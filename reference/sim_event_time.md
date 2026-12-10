# Simulated returns already in event time

The data in
[sim_returns](https://mikenguyen13.github.io/eventstudyfin/reference/sim_returns.md)
re-indexed by trading day relative to each event, illustrating
`es_data(event_time = )`.

## Usage

``` r
sim_event_time
```

## Format

A tibble with columns `firm`, `event_time` (integer, 0 = event day),
`ret` and `mkt`.

## See also

Other datasets:
[`bw_results`](https://mikenguyen13.github.io/eventstudyfin/reference/bw_results.md),
[`causal_sim_results`](https://mikenguyen13.github.io/eventstudyfin/reference/causal_sim_results.md),
[`es_8k_items`](https://mikenguyen13.github.io/eventstudyfin/reference/es_8k_items.md),
[`sim_events`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_events.md),
[`sim_factors`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_factors.md),
[`sim_returns`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_returns.md)
