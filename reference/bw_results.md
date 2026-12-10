# Precomputed Brown-Warner simulation

Output of
[`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md)
with 500 replications of 50 events for abnormal returns of 0, 0.5%, 1%
and 2% on day 0, market model and all ten CAR tests, in three scenarios:
`"normal"` (normal shocks, dispersed event dates),
`"t4 + 2x event variance"` (fat tails, event-day variance doubled) and
`"clustered, correlation 0.2"` (one common event date, residual
correlation 0.2). Used in the validation vignette; regenerate with
`data-raw/datasets.R`.

## Usage

``` r
bw_results
```

## Format

A tibble with columns `scenario`, `abnormal`, `test`, `n_sims`,
`rejection_rate`, `mc_se`, `mean_statistic`, `sd_statistic`.

## See also

Other datasets:
[`causal_sim_results`](https://mikenguyen13.github.io/eventstudyfin/reference/causal_sim_results.md),
[`es_8k_items`](https://mikenguyen13.github.io/eventstudyfin/reference/es_8k_items.md),
[`sim_event_time`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_event_time.md),
[`sim_events`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_events.md),
[`sim_factors`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_factors.md),
[`sim_returns`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_returns.md)
