# Precomputed Monte Carlo of causal event-study estimators

Output of
[`es_causal_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_causal_sim.md)
in the design of Goldsmith-Pinkham and Lyu (2025, Section 3): 50
simulated panels of 500 firms from
[`es_simulate_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate_panel.md),
10% treated on one date, a 3% effect on day 0, estimation window (-250,
-11), for the models `market`, `ff3`, `control`, `did`, `synth`, `sdid`
and `gsynth`. Two scenarios: `"misspecified"` (treatment selected on a
latent-factor loading, latent factor two standard deviations on the
event date) and `"well specified"` (random treatment, no latent move).
Two interval methods: `"t"` (per-event cross-sectional t) and
`"placebo"` (cohort-level
[`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md)
with 20 placebo draws). Used in
[`vignette("complete-guide")`](https://mikenguyen13.github.io/eventstudyfin/articles/complete-guide.md)
(section 11.4); regenerate with `data-raw/causal_sim.R`.

## Usage

``` r
causal_sim_results
```

## Format

A tibble with columns `scenario`, `inference`, `model`, `n_sims`,
`truth`, `mean_estimate`, `bias`, `rmse`, `mae`, `coverage`, `mean_se`.

## References

Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial
event studies. arXiv:2511.15123.

## See also

Other datasets:
[`bw_results`](https://mikenguyen13.github.io/eventstudyfin/reference/bw_results.md),
[`es_8k_items`](https://mikenguyen13.github.io/eventstudyfin/reference/es_8k_items.md),
[`sim_event_time`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_event_time.md),
[`sim_events`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_events.md),
[`sim_factors`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_factors.md),
[`sim_returns`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_returns.md)
