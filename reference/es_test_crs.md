# Canay-Romano-Shaikh randomization test over event dates

Treats each event date as one cluster and compares the t statistic of
the date means with its values under sign changes. Valid however few the
dates, provided the date means are independent across dates and roughly
symmetric about zero under the null.

## Usage

``` r
es_test_crs(n_perm = 9999L, seed = 1L)
```

## Arguments

- n_perm:

  Number of sign changes. All \\2^q\\ are enumerated when there are no
  more than `n_perm` of them, otherwise `n_perm` are drawn at random.

- seed:

  Seed for the draws (restored afterwards), so results are reproducible.

## Value

An `es_test_method` object for the `test` argument of
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

## Details

Canay, Romano and Shaikh (2017) randomization test with event dates as
clusters. Events on one date share market shocks, so each of the \\q\\
dates gives one estimate \\S_j\\, the mean CAR of its events, and \\t =
\sqrt q\\ \bar S / s_S\\ is compared with its values over all \\2^q\\
sign changes of the \\S_j\\ (enumerated when \\2^q \le\\ `n_perm`,
otherwise `n_perm` random sign changes drawn with `seed`). The variances
of the date estimates may differ. The two-sided p-value \\p\\ is
reported as \\z = \mathrm{sign}(t)\\\Phi^{-1}(1 - p/2)\\, so every
alternative works. As the smallest attainable p-value is \\2/2^q\\
(\\1/2^q\\ one-sided), a 5% test can reject only with at least 6 dates
(5 one-sided). Its `estimate` is the mean of the date means. `NA` (with
a warning) for one date.

## Statistic

Notation as in
[es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md).

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"crs"` | t statistic of the \\q\\ event-date mean CARs, against its \\2^q\\ sign changes | exact randomization (as normal z) | cross-correlation of same-date events, few event dates, heteroskedasticity across dates |

## Size and power

Not part of the stored simulation
[bw_results](https://mikenguyen13.github.io/eventstudyfin/reference/bw_results.md),
which covers the default battery and a few classics. Check size and
power on a design like yours with `es_brown_warner(test = "crs")`, which
takes the scenario arguments of
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
(for example `clustered = TRUE, cross_correlation = 0.2`).

## References

Canay, I. A., Romano, J. P., & Shaikh, A. M. (2017). Randomization tests
under an approximate symmetry assumption. *Econometrica*, 85(3),
1013-1030. [doi:10.3982/ECTA13081](https://doi.org/10.3982/ECTA13081)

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
es_test(fit, test = es_test_crs(n_perm = 999), window = c(-1, 1))
#> # A tibble: 1 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 crs   (-1,1)    40   0.0185      2.58  0.0100 **    Cana… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
