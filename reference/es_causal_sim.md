# Bias, RMSE and coverage of event-study estimators under misspecification

Monte Carlo comparison in the spirit of Goldsmith-Pinkham and Lyu (2025,
Section 3): draw panels from
[`es_simulate_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate_panel.md),
estimate the cumulative effect over `window` with each model, and report
bias, root mean squared error, mean absolute error and the coverage of
the confidence interval from `test`.

## Usage

``` r
es_causal_sim(
  n_sims = 50L,
  models = c("market", "ff3", "control", "did", "synth", "sdid", "gsynth"),
  window = c(0L, 0L),
  inference = c("t", "placebo"),
  test = "t",
  n_placebo = 50L,
  level = 0.95,
  estimation_window = c(-250L, -11L),
  event_window = c(-5L, 10L),
  ...,
  seed = NULL
)
```

## Arguments

- n_sims:

  Number of simulated panels.

- models:

  Named list or character vector of models (names, or `es_model`
  objects).

- window:

  Window `c(start, end)` for the CAR; the true effect is the part of
  `effect` that falls inside it.

- inference:

  How the confidence interval is built:

  - `"t"` (default, fast): per-event abnormal returns from
    [`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
    and the `test` statistic of
    [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).
    With one event date every event shares that date's shocks, so the
    interval is too narrow for models that leave common shocks in the
    abnormal returns; this is part of what the simulation shows.

  - `"placebo"`: the cohort-level ATT of
    [`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md)
    with placebo standard errors, as in Goldsmith-Pinkham and Lyu
    (2025). Slower: each model is re-estimated `n_placebo` times per
    simulation.

- test:

  For `inference = "t"`: the test statistic.

- n_placebo:

  For `inference = "placebo"`: placebo draws.

- level:

  Confidence level.

- estimation_window, event_window:

  Passed to
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

- ...:

  Arguments for
  [`es_simulate_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate_panel.md)
  (e.g. `n_firms`, `selection`, `factor_shock`).

- seed:

  Optional seed.

## Value

An object of class `es_causal_sim`: a list with `summary` (one row per
model: `model`, `n_sims`, `truth`, `mean_estimate`, `bias`, `rmse`,
`mae`, `coverage`, `mean_se`), `raw` (one row per model and simulation)
and `settings`.

## See also

Other simulation:
[`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md),
[`es_exclusion_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exclusion_sim.md),
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md),
[`es_simulate_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate_panel.md)

## Examples

``` r
# \donttest{
s <- es_causal_sim(n_sims = 3, models = c("market", "synth"), n_firms = 100, seed = 1)
s
#> <es_causal_sim> 3 simulations, CAR(0,0), t test interval (95%)
#>   model n_sims truth mean_estimate    bias    rmse     mae coverage mean_se
#>  market      3  0.03        0.0595 0.02952 0.02979 0.02952        0 0.00925
#>   synth      3  0.03        0.0333 0.00333 0.00374 0.00333        1 0.00743
# }
```
