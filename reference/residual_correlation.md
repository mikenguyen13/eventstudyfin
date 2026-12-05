# Average pairwise correlation of estimation-window residuals

Used by the Kolari-Pynnonen (2010) adjusted BMP test. Residuals are
aligned by calendar date whenever dates are available (always in the
calendar layout), otherwise by relative day. Pairs with fewer than
`min_overlap` common observations contribute zero correlation.

## Usage

``` r
residual_correlation(fit, event_ids = fit$params$event_id, min_overlap = NULL)
```

## Arguments

- fit:

  An `es_fit` object.

- event_ids:

  Events to include (default: all fitted events).

- min_overlap:

  Minimum common observations for a pair to count. Default `NULL` means
  `min(30, estimation window length)`. A value larger than the
  estimation window gives a warning, because it zeroes every pair and
  turns KP into BMP.

## Value

A single number, the average off-diagonal correlation.

## See also

Other tests:
[`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md),
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md),
[`es_joint`](https://mikenguyen13.github.io/eventstudyfin/reference/es_joint.md),
[`es_list_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_tests.md),
[`es_tests`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
residual_correlation(fit)
#> [1] 0.0001480558
```
