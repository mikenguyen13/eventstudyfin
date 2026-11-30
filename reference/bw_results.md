# Precomputed Brown-Warner simulation

Output of
[`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md)
with 500 replications of 50 events for abnormal returns of 0, 0.5%, 1%
and 2% on day 0, market model, all default CAR tests, normal shocks; and
the same with fat tails (\\t_4\\) and event-induced variance (2x). Used
in the validation vignette; regenerate with `data-raw/datasets.R`.

## Usage

``` r
bw_results
```

## Format

A tibble with columns `scenario`, `abnormal`, `test`, `n_sims`,
`rejection_rate`, `mc_se`, `mean_statistic`, `sd_statistic`.

## See also

Other datasets:
[`sim_event_time`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_event_time.md),
[`sim_events`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_events.md),
[`sim_factors`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_factors.md),
[`sim_returns`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_returns.md)
