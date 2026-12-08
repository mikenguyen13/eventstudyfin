# Crude dependence adjustment test

Divides the CAAR by the time-series standard deviation of the average
residual over the estimation window. That standard deviation comes from
the portfolio of events, so it absorbs the correlation between events
that share calendar dates. It ignores event-induced variance.

## Usage

``` r
es_test_crude()
```

## Value

An `es_test_method` object for the `test` argument of
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

## Details

Brown and Warner's (1980, 1985) crude dependence adjustment.
\\s\_{AAR}\\ is the time-series standard deviation of the average
residual over the estimation window, so it absorbs cross-sectional
correlation when events share calendar dates. With weights, the average
residual is that of the weighted portfolio of the tested events, over
the members with a residual that day.

## Statistic

Notation as in
[es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md).

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"crude"` | \\\overline{CAR}/(\sqrt L\\ s\_{AAR})\\, \\s\_{AAR}\\ from estimation-window AARs | \\t\_{T-1}\\ | cross-correlation (same-date events) |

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
| normal returns, dispersed dates | 0.046 | 0.390 | 0.916 | 1.000 |
| fat tails (t, 4 df), event-day variance doubled | 0.178 | 0.380 | 0.852 | 0.998 |
| one common date, residual correlation 0.2 | 0.046 | 0.096 | 0.198 | 0.570 |

Check size and power on a design like yours with
`es_brown_warner(test = "crude")`, which takes the scenario arguments of
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
(for example `clustered = TRUE, cross_correlation = 0.2`).

## References

Brown, S. J., & Warner, J. B. (1980). Measuring security price
performance. *Journal of Financial Economics*, 8(3), 205-258.

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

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
es_test(fit, test = "crude", window = c(-1, 1))
#> # A tibble: 1 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 crude (-1,1)    40   0.0186      3.25 0.00131 ***   Crud… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
