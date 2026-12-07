# Kolari-Pynnonen adjusted BMP test

The BMP test corrected for the average correlation of abnormal returns
across events, which inflates the variance of their mean when events
share calendar dates. With `overlap = TRUE` (`"kp_overlap"`) a pair's
correlation counts only over the days their test windows share.

## Usage

``` r
es_test_kp(overlap = FALSE)
```

## Arguments

- overlap:

  Weight each pair's correlation by the overlap of the two test windows
  (`"kp_overlap"`, Kolari, Pape and Pynnonen 2018)? Default `FALSE`
  (`"kp"`).

## Value

An `es_test_method` object for the `test` argument of
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

## Details

`"kp"` is the Kolari and Pynnonen (2010) adjustment of BMP for the
average cross-correlation \\\bar r\\ of estimation-window residuals (see
[`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md)).
Whenever dates are available, residuals are aligned by calendar date, so
partially clustered samples get the correlation of the days they
actually share. Pairs sharing fewer than `min(30, estimation length)`
dates contribute \\r\_{ij}=0\\. Without dates (event-time layout)
residuals are aligned by relative day, which treats events as fully
clustered. If \\1 + (N-1)\bar r \le 0\\ the adjustment is undefined, and
the statistic is `NA` with a warning.

`"kp_overlap"` follows Kolari, Pape and Pynnonen (2018). Two CARs are
correlated only through the days their windows share, so each pair's
residual correlation is scaled by its overlap, \\\bar r =
\overline{r\_{ij}\\\tau\_{ij}/\sqrt{L_iL_j}}\\ with \\\tau\_{ij}\\ the
calendar days the two test windows have in common (the quantity
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
reports). With all windows on the same dates it equals `"kp"`. With no
overlap it is BMP. `"kp"` instead uses the correlation of all pairs,
which over-corrects when events are spread over time.

## Statistic

Notation as in
[es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md).

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"kp"` | BMP \\\times\sqrt{(1-\bar r)/(1+(N-1)\bar r)}\\ | \\t\_{N-1}\\ | heteroskedasticity, event-induced variance, cross-correlation |
| `"kp_overlap"` | as `"kp"`, \\\bar r\\ over the days event windows share | \\t\_{N-1}\\ | as `"kp"`, plus partially overlapping windows |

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
| normal returns, dispersed dates | 0.044 | 0.470 | 0.954 | 1.000 |
| fat tails (t, 4 df), event-day variance doubled | 0.046 | 0.268 | 0.770 | 0.998 |
| one common date, residual correlation 0.2 | 0.054 | 0.108 | 0.202 | 0.558 |

Check size and power on a design like yours with
`es_brown_warner(test = "kp")`, which takes the scenario arguments of
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
(for example `clustered = TRUE, cross_correlation = 0.2`).

## References

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Kolari, J. W., Pape, B., & Pynnonen, S. (2018). Event study testing with
cross-sectional correlation due to partially overlapping event windows.
SSRN working paper 3167271.
[doi:10.2139/ssrn.3167271](https://doi.org/10.2139/ssrn.3167271)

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
es_test(fit, test = list("kp", es_test_kp(overlap = TRUE)), window = c(-1, 1))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 kp    (-1,1)    40   0.0186      3.45 0.00137 ***   Kola… car               -1
#> 2 kp_o… (-1,1)    40   0.0186      3.46 0.00133 ***   Kola… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
