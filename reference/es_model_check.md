# Per-event model diagnostics

Fit statistics and residual checks of each event's estimation-window
regression, the per-firm counterpart of
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md):

## Usage

``` r
es_model_check(fit, lag = NULL)
```

## Arguments

- fit:

  An `es_fit` or `event_study` object.

- lag:

  Newey-West lag for the market-model coefficient tests.

## Value

A tibble with one row per event: `event_id`, `firm`, `n`, `df`, `sigma`,
`r_squared`, `acf1`, `durbin_watson`, `ljung_box`, `ljung_box_p`,
`shapiro_p`, `jarque_bera_p`, `zero_returns` and, for the market model,
`alpha`, `alpha_p`, `beta`, `beta_p`.

## Details

- `r_squared`: \\1 - \sum e_t^2 / \sum (R_t - \bar R)^2\\ over the
  estimation window; negative for models with nothing estimated (the
  market-adjusted model) when they fit worse than the mean.

- `acf1`, `durbin_watson`: lag-1 autocorrelation of the residuals and
  \\DW = \sum (e_t - e\_{t-1})^2 / \sum e_t^2\\ (about 2 without
  autocorrelation).

- `ljung_box`, `ljung_box_p`: Ljung and Box (1978) portmanteau test over
  \\\min(10, \lfloor n/5 \rfloor)\\ lags (`NA` for \\n \le 10\\).

- `shapiro_p`: Shapiro and Wilk (1965) normality test (\\3 \le n \le
  5000\\); `jarque_bera_p`: Jarque and Bera (1987), \\n/6\\(S^2 +
  (K-3)^2/4) \sim \chi^2_2\\.

- `zero_returns`: share of zero returns, a thin-trading flag (Maynes and
  Rumsey 1993).

- For the market model, `alpha`, `beta` and their p-values from Newey
  and West (1987) standard errors (Bartlett kernel, `lag` defaulting to
  \\\lfloor 4(n/100)^{2/9} \rfloor\\), which stay valid under the
  autocorrelation and heteroskedasticity daily residuals often have. The
  abnormal returns themselves are unaffected.

Rows follow the order of `fit$params`. Days missing inside the
estimation window are skipped, so lagged statistics treat the observed
days as consecutive.

## References

Jarque, C. M., & Bera, A. K. (1987). A test for normality of
observations and regression residuals. *International Statistical
Review*, 55(2), 163-172.

Ljung, G. M., & Box, G. E. P. (1978). On a measure of lack of fit in
time series models. *Biometrika*, 65(2), 297-303.

Maynes, E., & Rumsey, J. (1993). Conducting event studies with thinly
traded stocks. *Journal of Banking and Finance*, 17(1), 145-157.

Newey, W. K., & West, K. D. (1987). A simple, positive semi-definite,
heteroskedasticity and autocorrelation consistent covariance matrix.
*Econometrica*, 55(3), 703-708.

Shapiro, S. S., & Wilk, M. B. (1965). An analysis of variance test for
normality (complete samples). *Biometrika*, 52(3-4), 591-611.

## See also

Other analyses:
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md),
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md),
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md),
[`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md),
[`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md),
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md),
[`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md),
[`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md),
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md),
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md),
[`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md),
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
head(es_model_check(fit))
#> # A tibble: 6 × 17
#>   event_id   firm      n    df  sigma r_squared     acf1 durbin_watson ljung_box
#>   <chr>      <chr> <int> <int>  <dbl>     <dbl>    <dbl>         <dbl>     <dbl>
#> 1 F001_2016… F001    240   238 0.0158    0.158  -0.0123           2.02      6.77
#> 2 F002_2016… F002    240   238 0.0276    0.147   0.0837           1.82     11.6 
#> 3 F003_2016… F003    240   238 0.0140    0.507   0.0318           1.94     10.2 
#> 4 F004_2016… F004    240   238 0.0249    0.227  -0.0400           2.08      9.53
#> 5 F005_2016… F005    240   238 0.0102    0.668   0.0400           1.90      6.30
#> 6 F006_2016… F006    240   238 0.0225    0.0569 -0.00627          2.01     11.6 
#> # ℹ 8 more variables: ljung_box_p <dbl>, shapiro_p <dbl>, jarque_bera_p <dbl>,
#> #   zero_returns <dbl>, alpha <dbl>, alpha_p <dbl>, beta <dbl>, beta_p <dbl>
```
