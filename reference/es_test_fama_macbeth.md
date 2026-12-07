# Fama-MacBeth test over calendar periods

Averages the abnormal returns of the events in each calendar period and
tests the mean of those averages with its time-series standard error.
Each period counts once however many events it holds.

## Usage

``` r
es_test_fama_macbeth()
```

## Value

An `es_test_method` object for the `test` argument of
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

## Details

The abnormal returns of the events on each calendar date are averaged,
and the time-series mean of these \\G\\ averages is tested with its
time-series standard error (Fama and MacBeth 1973). Each period counts
once however many events it holds, while
[`es_test_pooled()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_pooled.md)
gives busy periods more weight. Bessembinder, Cooper and Zhang (2019)
report both.

`estimate` is the mean abnormal return per period (e.g. per month), not
a CAR. The test needs calendar dates.

## Statistic

Notation as in
[es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md).

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"fama_macbeth"` | \\\bar a/(s_a/\sqrt{G})\\, \\a_g\\ the mean AR of the events on calendar date \\g\\ | \\t\_{G-1}\\ | cross-correlation, heteroskedasticity (long horizons) |

## Size and power

Not part of the stored simulation
[bw_results](https://mikenguyen13.github.io/eventstudyfin/reference/bw_results.md),
which covers the default battery and a few classics. Check size and
power on a design like yours with
`es_brown_warner(test = "fama_macbeth")`, which takes the scenario
arguments of
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
(for example `clustered = TRUE, cross_correlation = 0.2`).

## References

Bessembinder, H., Cooper, M. J., & Zhang, F. (2019).
Characteristic-based benchmark returns and corporate events. *Review of
Financial Studies*, 32(1), 75-125.
[doi:10.1093/rfs/hhy037](https://doi.org/10.1093/rfs/hhy037)

Fama, E. F., & MacBeth, J. D. (1973). Risk, return, and equilibrium:
Empirical tests. *Journal of Political Economy*, 81(3), 607-636.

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
[`es_test_skew_adj_t()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_skew_adj_t.md),
[`es_test_sq()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_sq.md),
[`es_test_t()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_t.md),
[`es_test_wilcoxon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_wilcoxon.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_test(fit, test = "fama_macbeth", window = c(0, 10))
#> # A tibble: 1 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 fama… (0,10)    40  0.00257      2.08  0.0383 **    Fama… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
