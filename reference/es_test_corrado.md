# Corrado rank test

Ranks each firm's abnormal returns over the estimation and event windows
and tests whether event-window ranks are unusually high or low. Ranks do
not depend on the shape of the return distribution, so it holds up under
fat tails. It ignores event-induced variance, which
[`es_test_grank()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_grank.md)
handles.

## Usage

``` r
es_test_corrado()
```

## Value

An `es_test_method` object for the `test` argument of
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

## Details

Corrado (1989) rank test using the Corrado and Zivney (1992) uniform
ranks \\U\_{it} = rank\_{it}/(T_i+1) - 1/2\\ over the estimation and
event windows, \\\bar U_t\\ the cross-sectional mean on day \\t\\ and
\\S_U = \sqrt{T^{-1}\sum_t (N_t/N)\bar U_t^2}\\ (the \\N_t/N\\ weight
only matters for unbalanced data). Multi-day windows follow Cowan
(1992).

It is also the cumulative rank test of Campbell and Wasley (1993) and
Cowan (1992) with the Corrado and Zivney (1992) scaling for missing
returns, as written by Kolari and Pynnonen (2011), so that test is not
offered twice.

## Statistic

Notation as in
[es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md).

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"corrado"` | \\\sum\_{t\in w}\bar U_t/(\sqrt L\\ S_U)\\ | \\N(0,1)\\ | non-normality, cross-correlation (same-date events) |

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
| normal returns, dispersed dates | 0.042 | 0.448 | 0.962 | 1.000 |
| fat tails (t, 4 df), event-day variance doubled | 0.102 | 0.438 | 0.922 | 1.000 |
| one common date, residual correlation 0.2 | 0.044 | 0.090 | 0.200 | 0.594 |

Check size and power on a design like yours with
`es_brown_warner(test = "corrado")`, which takes the scenario arguments
of
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
(for example `clustered = TRUE, cross_correlation = 0.2`).

## References

Corrado, C. J. (1989). A nonparametric test for abnormal security-price
performance in event studies. *Journal of Financial Economics*, 23(2),
385-395.

Corrado, C. J., & Zivney, T. L. (1992). The specification and power of
the sign test in event study hypothesis tests using daily stock returns.
*Journal of Financial and Quantitative Analysis*, 27(3), 465-478.

Cowan, A. R. (1992). Nonparametric event study tests. *Review of
Quantitative Finance and Accounting*, 2(4), 343-358.

Campbell, C. J., & Wasley, C. E. (1993). Measuring security price
performance using daily NASDAQ returns. *Journal of Financial
Economics*, 33(1), 73-92.

Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event
studies. *Journal of Empirical Finance*, 18(5), 953-971.

## See also

[es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md)
compares all tests.
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
checks their assumptions on your sample.

Other test statistics:
[`es_test_adj_patell()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_adj_patell.md),
[`es_test_bmp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_bmp.md),
[`es_test_cluster()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_cluster.md),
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
[`es_test_skew_adj_t()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_skew_adj_t.md),
[`es_test_sq()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_sq.md),
[`es_test_t()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_t.md),
[`es_test_wilcoxon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_wilcoxon.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_test(fit, test = "corrado", window = c(-1, 1))
#> # A tibble: 1 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 corr… (-1,1)    40   0.0186      3.28 0.00105 ***   Corr… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
