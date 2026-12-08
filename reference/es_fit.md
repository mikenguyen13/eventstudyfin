# Estimate expected returns and abnormal returns

Step two of the pipeline
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
-\> `es_fit()` -\>
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).
For every usable event, fits the expected-return `model` on the
estimation window and computes abnormal returns (AR) in the event window
together with their prediction-error variance, which the standardised
tests use.

## Usage

``` r
es_fit(x, model = "market", quiet = FALSE)
```

## Arguments

- x:

  An `es_data` object from
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

- model:

  Expected-return model: a name (`"market"`, `"mean"`,
  `"market_adjusted"`, `"capm"`, `"ff3"`, `"carhart"`, `"ff5"`, or a
  registered name) or an `es_model` object. Default `"market"`; see
  [es_models](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  for the reasoning and references.

- quiet:

  If `TRUE`, suppress the message about dropped events.

## Value

An object of class `es_fit`: a list with

- ar:

  tibble with one row per event and relative day: `event_id`, `firm`,
  `event_time`, `date`, `window`, `ret`, `expected`, `ar`, `var_ar`
  (prediction-error variance) and `sar`.

- params:

  tibble with one row per event: `event_id`, `firm`, `n_estimation`,
  `df`, `sigma` and the estimated coefficients.

- events:

  event table from
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
  with `status`/`reason` updated for events dropped at this stage.

- model:

  the `es_model` used.

- cov:

  named list of event-window prediction-error matrices \\C\\ (one per
  event; rows/columns are relative days).

- spec:

  settings inherited from
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

## Details

Events are dropped (and listed in `$events` with a reason) if fewer than
`min_estimation` estimation-window rows have the return *and* every role
the model needs, if the regressors are collinear, or if more than
`max_missing_event` event-window abnormal returns are missing (both
rules are taken from the
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
settings).

Standardised abnormal returns are \\SAR\_{it} = AR\_{it}/s\_{it}\\ with
\\s\_{it}^2 = \sigma_i^2 C\_{tt}\\, where \\C\\ is the model's
prediction-error matrix (for OLS models \\I + X_0 (X'X)^{-1} X_0'\\,
MacKinlay 1997). In the estimation window, `ar` holds the residuals and
`sar` the residuals divided by \\\sigma_i\\.

## See also

[`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

Other pipeline:
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md),
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
[`es_event_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_time.md),
[`es_read_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read_arc.md),
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`es_write_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_write_arc.md),
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)

## Examples

``` r
d <- es_data(sim_returns, sim_events, market = "mkt")
fit <- es_fit(d, model = "market")
fit
#> <es_fit> Market model, 40 events
#>   Estimation window: (-250,-11); event window: (-10,10)
#>   Median estimation obs: 240; median sigma: 0.0192
#>   AAR(0) = 0.01659 (t = 5.91); CAAR(-10,10) = 0.01935
#>   Next: es_test(fit, window = c(-1, 1)), es_car(), es_aar(), autoplot()
head(es_aar(fit))
#> # A tibble: 6 × 14
#>   event_time     n       aar     sd      se      t p_value conf_low conf_high
#>        <int> <int>     <dbl>  <dbl>   <dbl>  <dbl>   <dbl>    <dbl>     <dbl>
#> 1        -10    40  0.000737 0.0205 0.00324  0.227  0.821  -0.00582  0.00729 
#> 2         -9    40  0.00115  0.0186 0.00294  0.392  0.697  -0.00479  0.00710 
#> 3         -8    40 -0.00477  0.0224 0.00355 -1.34   0.187  -0.0119   0.00241 
#> 4         -7    40  0.00117  0.0204 0.00323  0.363  0.718  -0.00536  0.00771 
#> 5         -6    40  0.000661 0.0214 0.00338  0.196  0.846  -0.00618  0.00750 
#> 6         -5    40 -0.00718  0.0201 0.00318 -2.26   0.0298 -0.0136  -0.000740
#> # ℹ 5 more variables: caar <dbl>, caar_se <dbl>, caar_low <dbl>,
#> #   caar_high <dbl>, band <chr>
```
