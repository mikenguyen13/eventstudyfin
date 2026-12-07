# Sanders-Robins EGLS test

The same precision-weighted CAAR as
[`es_test_pw()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_pw.md).
`type = "t"` (`"egls"`) estimates its variance from the weighted
cross-section, so a variance increase on the event day is not read as a
shift in the mean. `type = "z"` (`"egls_z"`) assumes the event leaves
each firm's variance unchanged.

## Usage

``` r
es_test_egls(type = c("t", "z"))
```

## Arguments

- type:

  `"t"` (unconditional, default, `"egls"`) or `"z"` (conditional,
  `"egls_z"`).

## Value

An `es_test_method` object for the `test` argument of
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

## Details

Sanders and Robins (1991) estimated generalised least squares mean, with
the formulas restated by Ryan, Besley and Lee (2000). `"egls_z"`
(conditional) takes \\1/\sum_i w_i\\ as its variance. `"egls"`
(unconditional) estimates the variance from the weighted cross-section
of CARs, so a variance increase on the event day (Sanders and Robins'
information effect) is not mistaken for a shift in the mean (their
wealth effect).
[`es_test_pw()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_pw.md)
differs only in using a heteroskedasticity-robust standard error instead
of one proportional to \\1/\sum_i w_i\\.

## Statistic

Notation as in
[es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md).

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"egls"` | EGLS mean \\\widehat{CAR}\\ over \\\sqrt{\sum_i w_i(CAR_i-\widehat{CAR})^2/((N-1)\sum_i w_i)}\\, \\w_i = 1/\hat\sigma^2(CAR_i)\\ | \\t\_{N-1}\\ | heteroskedasticity across firms, event-induced variance |
| `"egls_z"` | \\\widehat{CAR}\sqrt{\sum_i w_i}\\ | \\N(0,1)\\ | heteroskedasticity across firms |

## Size and power

Not part of the stored simulation
[bw_results](https://mikenguyen13.github.io/eventstudyfin/reference/bw_results.md),
which covers the default battery and a few classics. Check size and
power on a design like yours with `es_brown_warner(test = "egls")`,
which takes the scenario arguments of
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
(for example `clustered = TRUE, cross_correlation = 0.2`).

## References

Sanders, R. W., Jr., & Robins, R. P. (1991). Discriminating between
wealth and information effects in event studies in accounting and
finance research. *Review of Quantitative Finance and Accounting*, 1(3),
307-329. [doi:10.1007/BF02408383](https://doi.org/10.1007/BF02408383)

Ryan, P. A., Besley, S., & Lee, H. W. (2000). An empirical analysis of
reactions to dividend policy changes for NASDAQ firms. *Journal of
Financial and Strategic Decisions*, 13(1), 35-44.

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
es_test(fit, test = c("egls", "egls_z"), window = c(-1, 1))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 egls  (-1,1)    40   0.0192      3.82 4.70e-4 ***   EGLS… car               -1
#> 2 egls… (-1,1)    40   0.0192      4.04 5.45e-5 ***   EGLS… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
