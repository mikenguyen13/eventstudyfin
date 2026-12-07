# Skewness-adjusted t test

The t statistic corrected for the sample skewness of the measure, for
long-run BHARs, whose distribution is skewed to the right.

## Usage

``` r
es_test_skew_adj_t()
```

## Value

An `es_test_method` object for the `test` argument of
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

## Details

Johnson (1978) skewness-adjusted t as used for BHAR by Lyon, Barber and
Tsai (1999). \\S = \bar x / s_x\\ and \\\hat\gamma\\ is the sample
skewness. Their bootstrapped version is
[`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md)
with `method = "skew_adj"`.

## Statistic

Notation as in
[es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md).

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"skew_adj_t"` | \\\sqrt N (S + \hat\gamma S^2/3 + \hat\gamma/(6N))\\ | \\N(0,1)\\ | skewness (BHAR) |

## Size and power

Share of 500 simulated samples of 50 events in which the test rejects at
the 5% level
([bw_results](https://mikenguyen13.github.io/eventstudyfin/reference/bw_results.md):
market model, abnormal return on day 0, test window (0, 0)). With no
abnormal return the share is the size and should be near 0.05, give or
take about 0.01 of Monte Carlo error. The other columns are power.

|  |  |  |  |  |
|----|----|----|----|----|
| scenario | AR = 0% | AR = 0.5% | AR = 1% | AR = 2% |
| normal returns, dispersed dates | 0.048 | 0.416 | 0.908 | 1.000 |
| fat tails (t, 4 df), event-day variance doubled | 0.080 | 0.274 | 0.690 | 0.972 |
| one common date, residual correlation 0.2 | 0.590 | 0.646 | 0.762 | 0.918 |

Check size and power on a design like yours with
`es_brown_warner(test = "skew_adj_t")`, which takes the scenario
arguments of
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
(for example `clustered = TRUE, cross_correlation = 0.2`).

## References

Johnson, N. J. (1978). Modified t tests and confidence intervals for
asymmetrical populations. *Journal of the American Statistical
Association*, 73(363), 536-544.

Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

## See also

[es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md)
compares all tests.
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
checks their assumptions on your sample.

Other test statistics:
[`es_test_adj_patell()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_adj_patell.md),
[`es_test_bmp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_bmp.md),
[`es_test_cluster()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_cluster.md),
[`es_test_corrado()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_corrado.md),
[`es_test_crs()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_crs.md),
[`es_test_crude()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_crude.md),
[`es_test_cz_sign()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_cz_sign.md),
[`es_test_date_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_date_portfolio.md),
[`es_test_dutta()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_dutta.md),
[`es_test_egls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_egls.md),
[`es_test_fama_macbeth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_fama_macbeth.md),
[`es_test_gen_sign()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_gen_sign.md),
[`es_test_grank()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_grank.md),
[`es_test_hall()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_hall.md),
[`es_test_kp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_kp.md),
[`es_test_lamb()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_lamb.md),
[`es_test_patell()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_patell.md),
[`es_test_permutation()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_permutation.md),
[`es_test_pooled()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_pooled.md),
[`es_test_pw()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_pw.md),
[`es_test_sign()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_sign.md),
[`es_test_sq()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_sq.md),
[`es_test_t()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_t.md),
[`es_test_wilcoxon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_wilcoxon.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_test(fit, test = "skew_adj_t", measure = "bhar", window = c(0, 10))
#> # A tibble: 1 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 skew… (0,10)    40   0.0274      2.05  0.0405 **    Skew… bhar               0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
