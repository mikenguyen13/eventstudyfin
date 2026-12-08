# Abnormal volatility and event-induced variance

Measures whether the event raised the variance of returns, the
"information content" test of Beaver (1968), and quantifies the
event-induced variance that the BMP test (Boehmer, Musumeci and Poulsen
1991) adjusts for.

## Usage

``` r
es_volatility(fit, window = NULL)
```

## Arguments

- fit:

  An `es_fit` (from returns, or from
  [`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)).

- window:

  Window for the per-event and summary statistics; default `c(-1, 1)`
  (clipped to the event window).

## Value

An object of class `es_volatility` with `daily` (tibble per relative
day: `event_time`, `n`, `mean_u`, `expected_u`, `abnormal_u`,
`statistic`, `p_value`, `cs_var_sar`), `events` (per event: `event_id`,
`firm`, `n_days`, `var_ratio`, `p_value`) and `summary` (one row).
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns
`daily`;
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
plots the mean U by day.

## Details

- **Daily (Beaver U).** \\U\_{it} = SAR\_{it}^2\\, the squared
  standardised abnormal return. Under no volatility effect \\SAR\_{it}\\
  is \\t\_{df_i}\\, so \\E\[U\_{it}\] = df_i/(df_i-2)\\; the column
  `abnormal_u` is the mean excess over that, tested with a
  cross-sectional t. `cs_var_sar` is the cross-sectional variance of
  SARs on the day, the variance ratio BMP divide by (1 under the null).

- **Per event.** The variance ratio \\VR_i =
  s^2\_{i,window}/\hat\sigma_i^2\\ of event-window ARs to the
  estimation-window residual variance, with an F test on \\(L_i-1,
  df_i)\\ degrees of freedom.

- **Window summary.** Mean and median \\VR_i\\, the share of events with
  a significant increase at 5%, the mean \\U\\ over the window with its
  t test, and the cross-sectional variance of SCARs (the BMP variance
  ratio for the window).

A single day's \\U\\ is a squared, right-skewed quantity, so its t test
over-rejects in small samples (about 9% at the 5% level with 40 events
and no effect in simulations). Averaging over a window first makes it
close to normal; prefer the window summary.

**Against a GARCH benchmark.** Fit with `model = "garch"` (or
`"gjr_garch"`, `"egarch"`, `"dcc"`) and the SARs are scaled by the
forecast conditional variance \\h\_{t\|T}\\ rather than a constant
\\\hat\sigma_i^2\\, so \\U\_{it}\\ measures volatility above what
volatility clustering already predicts (Savickas 2003). This is the
abnormal volatility measure that eventstudytools.com calls AVyC.

## References

Beaver, W. H. (1968). The information content of annual earnings
announcements. *Journal of Accounting Research*, 6, 67-92.

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.

Landsman, W. R., & Maydew, E. L. (2002). Has the information content of
quarterly earnings announcements declined in the past three decades?
*Journal of Accounting Research*, 40(3), 797-808.

Savickas, R. (2003). Event-induced volatility and tests for abnormal
performance. *Journal of Financial Research*, 26(2), 165-178.

## See also

Other analyses:
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md),
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md),
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md),
[`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md),
[`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md),
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md),
[`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md),
[`es_model_check()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_check.md),
[`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md),
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md),
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md),
[`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md),
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
sim <- es_simulate(
  n_events = 40, event_variance = 3,
  abnormal_window = c(0, 1), seed = 2
)
fit <- es_fit(es_data(sim$returns, sim$events, market = "mkt"))
vol <- es_volatility(fit, window = c(0, 1))
vol
#> <es_volatility> Market model, window (0,1), 40 events
#>   Variance ratio (event / estimation): mean 2.51, median 1.54; 15% of events significant at 5%
#>   Abnormal Beaver U over the window: 2.287 (t = 4.97, p = <0.001)
#>   Cross-sectional variance of SCAR (BMP variance ratio): 4.14
```
