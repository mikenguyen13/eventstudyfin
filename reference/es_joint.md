# Joint tests: pre-event trends and all-event hypotheses

Tests that a single CAAR statistic cannot express.

## Usage

``` r
es_pretrend(fit, window = NULL, standardize = FALSE)

es_joint_test(fit, window = c(-1L, 1L))
```

## Arguments

- fit:

  An `es_fit` or `event_study` object.

- window:

  For `es_pretrend()`, the pre-event days (default: from the start of
  the event window to day -1). For `es_joint_test()`, the CAR window
  (default `c(-1, 1)`).

- standardize:

  For `es_pretrend()`: test standardised abnormal returns (each day
  divided by its prediction-error standard deviation), so volatile firms
  weigh less? Default `FALSE`.

## Value

A tibble: `test`, `n` (events), `statistic`, `df1`, `df2` (`NA` for
\\\chi^2\\ and normal tests), `distribution`, `p_value`, `window`.
`es_joint_test()` adds `estimate` (the CAAR, or the GLS mean; `NA` for
`"all_zero"`).

## Details

**`es_pretrend()`** asks whether abnormal returns before the event are
zero on *every* day jointly, the event-study analogue of a
parallel-trends check: leakage, anticipation or a misspecified model
show up as pre-event drift. With the \\N \times k\\ matrix of pre-event
abnormal returns (complete events only), mean vector \\\bar a\\ and
sample covariance \\S\\, Hotelling's \\T^2 = N \bar a' S^{-1} \bar a\\
gives \\F = (N-k)/(k(N-1))\\T^2 \sim F(k, N-k)\\ under normality
(Hotelling 1931). \\S\\ is estimated across events, so the test allows
any correlation between days and event-induced variance; it treats
events as independent and needs \\N \> k\\. A pooled test of the
pre-event CAR is
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
on the same window.

**`es_joint_test()`** tests two hypotheses about the CARs over `window`
while allowing residuals of different events to be correlated on the
days their windows share, in the spirit of Binder's (1985) multivariate
regression model (MVRM). The covariance of the CARs is \\V\_{ii} =
\hat\sigma^2(CAR_i)\\ (the prediction-error variance of
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md))
and \\V\_{ij} = s\_{ij}\tau\_{ij}\\, with \\s\_{ij}\\ the covariance of
the two events' estimation-window residuals over their common calendar
dates (zero when they share fewer than `min(30, estimation length)`
dates) and \\\tau\_{ij}\\ the number of calendar days the two test
windows share. Without dates (event-time layout) every window is taken
to share all its days.

- `"all_zero"`: \\H_0: CAR_i = 0\\ for every event, \\W = CAR' V^{-1}
  CAR \sim \chi^2_N\\. It detects effects of either sign across firms
  (e.g. a regulation that helps some and hurts others), which a mean
  test averages away.

- `"mean_zero"`: \\H_0: \overline{CAR} = 0\\, \\z = \sum_i CAR_i /
  \sqrt{\iota' V \iota} \sim N(0,1)\\; with full clustering on one date
  it is the portfolio (crude dependence) test.

- `"gls_mean"`: the generalised least squares mean (Aitken 1935)
  \\\widehat{CAR}\_{GLS} = \iota' V^{-1} CAR / \iota' V^{-1} \iota\\,
  \\z = \widehat{CAR}\_{GLS} \sqrt{\iota' V^{-1} \iota}\\. With \\V\\
  estimated this is an estimated GLS (EGLS) mean-effect test, the class
  of estimator Sanders and Robins (1991) recommend: it weighs noisy and
  strongly correlated events down, so it has more power than
  `"mean_zero"` when precision differs across events, but it tests a
  precision-weighted mean rather than the equally weighted CAAR.

\\V\\ must be positive definite, which needs more estimation days than
clustered events. Both statistics take \\V\\ as known, so they are
large-sample approximations.

## References

Aitken, A. C. (1935). On least squares and linear combination of
observations. *Proceedings of the Royal Society of Edinburgh*, 55,
42-48.
[doi:10.1017/S0370164600014346](https://doi.org/10.1017/S0370164600014346)

Binder, J. J. (1985). Measuring the effects of regulation with stock
price data. *RAND Journal of Economics*, 16(2), 167-183.

Binder, J. J. (1998). The event study methodology since 1969. *Review of
Quantitative Finance and Accounting*, 11(2), 111-137.

Hotelling, H. (1931). The generalization of Student's ratio. *Annals of
Mathematical Statistics*, 2(3), 360-378.

Sanders, R. W., & Robins, R. P. (1991). Discriminating between wealth
and information effects in event studies in accounting and finance
research. *Review of Quantitative Finance and Accounting*, 1(3),
307-329. [doi:10.1007/BF02408383](https://doi.org/10.1007/BF02408383)

## See also

Other tests:
[`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md),
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md),
[`es_list_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_tests.md),
[`es_tests`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md),
[`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_pretrend(fit, window = c(-5, -1))
#> # A tibble: 1 × 8
#>   test          n statistic   df1   df2 distribution p_value window 
#>   <chr>     <int>     <dbl> <int> <int> <chr>          <dbl> <chr>  
#> 1 hotelling    40      2.39     5    35 F             0.0578 (-5,-1)
es_joint_test(fit, window = c(-1, 1))
#> # A tibble: 3 × 9
#>   test          n estimate statistic   df1   df2 distribution   p_value window
#>   <chr>     <int>    <dbl>     <dbl> <int> <dbl> <chr>            <dbl> <chr> 
#> 1 all_zero     40  NA          59.8     40    NA chisq        0.0230    (-1,1)
#> 2 mean_zero    40   0.0186      3.22    NA    NA normal       0.00128   (-1,1)
#> 3 gls_mean     40   0.0190      4.00    NA    NA normal       0.0000636 (-1,1)
```
