# Event-study test statistics

Test statistics are objects of class `es_test_method`, passed to
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
by name (`test = "bmp"`) or as objects. Each returns a statistic and its
reference distribution, and
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
computes the p-value for the requested alternative. Every test has its
own page with its assumptions, references, and size and power in
simulation. Write your own with
[`es_test_method()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_method.md).

## Details

Notation: \\N\\ events, \\CAR_i\\ over a window of \\L\\ days, \\SCAR_i
= CAR_i/\hat\sigma(CAR_i)\\ using the exact prediction-error variance
(see
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)),
\\df_i\\ residual degrees of freedom of the event's estimation
regression, \\T\\ the estimation-window length.

Every test is valid only under some assumptions. The tables group the
tests by the problem they address.
[`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md)
is a battery that covers the main ones,
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
checks which assumptions your sample violates, and
[`es_advise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md)
turns those checks into advice on the choice of test.
[bw_results](https://mikenguyen13.github.io/eventstudyfin/reference/bw_results.md)
holds the size and power of the default battery in simulation.

### Cross-sectional and standardised tests

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"t"` [`es_test_t()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_t.md) | \\\overline{CAR}/(s\_{CAR}/\sqrt N)\\ | \\t\_{N-1}\\ | event-induced variance |
| `"patell"` [`es_test_patell()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_patell.md) | \\\sum_i SCAR_i / \sqrt{\sum_i df_i/(df_i-2)}\\ | \\N(0,1)\\ | heteroskedasticity across firms |
| `"bmp"` [`es_test_bmp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_bmp.md) | \\\overline{SCAR}/(s\_{SCAR}/\sqrt N)\\ | \\t\_{N-1}\\ | heteroskedasticity across firms, event-induced variance |
| `"pw"` [`es_test_pw()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_pw.md) | precision-weighted CAAR over its cross-sectional standard error | \\t\_{N-1}\\ | heteroskedasticity across firms, event-induced variance |
| `"egls"` [`es_test_egls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_egls.md) | EGLS mean \\\widehat{CAR}\\ over \\\sqrt{\sum_i w_i(CAR_i-\widehat{CAR})^2/((N-1)\sum_i w_i)}\\, \\w_i = 1/\hat\sigma^2(CAR_i)\\ | \\t\_{N-1}\\ | heteroskedasticity across firms, event-induced variance |
| `"egls_z"` [`es_test_egls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_egls.md) | \\\widehat{CAR}\sqrt{\sum_i w_i}\\ | \\N(0,1)\\ | heteroskedasticity across firms |

### Events that share calendar dates

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"crude"` [`es_test_crude()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_crude.md) | \\\overline{CAR}/(\sqrt L\\ s\_{AAR})\\, \\s\_{AAR}\\ from estimation-window AARs | \\t\_{T-1}\\ | cross-correlation (same-date events) |
| `"kp"` [`es_test_kp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_kp.md) | BMP \\\times\sqrt{(1-\bar r)/(1+(N-1)\bar r)}\\ | \\t\_{N-1}\\ | heteroskedasticity, event-induced variance, cross-correlation |
| `"kp_overlap"` [`es_test_kp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_kp.md) | as `"kp"`, \\\bar r\\ over the days event windows share | \\t\_{N-1}\\ | as `"kp"`, plus partially overlapping windows |
| `"adj_patell"` [`es_test_adj_patell()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_adj_patell.md) | Patell \\/\sqrt{1+(N-1)\bar r}\\ | \\N(0,1)\\ | heteroskedasticity across firms, cross-correlation |
| `"cluster"` [`es_test_cluster()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_cluster.md) | \\\overline{CAR}/se\_{CR}\\, \\se\_{CR}\\ clustered by event date | \\t\_{G-1}\\ | cross-correlation of same-date events |
| `"date_portfolio"` [`es_test_date_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_date_portfolio.md) | \\\sum_g SCAR_g/\sqrt{\sum_g df_g/(df_g-2)}\\, one portfolio per event date | \\N(0,1)\\, \\t\_{T-1}\\ for one date | cross-correlation of same-date events, heteroskedasticity across dates |
| `"crs"` [`es_test_crs()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_crs.md) | t statistic of the \\q\\ event-date mean CARs, against its \\2^q\\ sign changes | exact randomization (as normal z) | cross-correlation of same-date events, few event dates, heteroskedasticity across dates |
| `"lamb"` [`es_test_lamb()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_lamb.md) | \\\sum\_{t\in w} z_t/\sqrt L\\, \\z_t = \overline{AR}\_t/(s\_{AAR}\sqrt{\bar c_t})\\ | \\N(0,1)\\ | cross-correlation (same-date events) |

### Rank and sign tests

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"corrado"` [`es_test_corrado()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_corrado.md) | \\\sum\_{t\in w}\bar U_t/(\sqrt L\\ S_U)\\ | \\N(0,1)\\ | non-normality, cross-correlation (same-date events) |
| `"cz_sign"` [`es_test_cz_sign()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_cz_sign.md) | \\\sum\_{t\in w}\bar G_t/(\sqrt L\\ S_G)\\, \\G\_{it}=\mathrm{sign}(U\_{it})\\ | \\N(0,1)\\ | non-normality, outliers, cross-correlation (same-date events) |
| `"sign"` [`es_test_sign()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_sign.md) | \\(w - N/2)/\sqrt{N/4}\\ | \\N(0,1)\\ | non-normality |
| `"gen_sign"` [`es_test_gen_sign()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_gen_sign.md) | \\(w - N\hat p)/\sqrt{N\hat p(1-\hat p)}\\ | \\N(0,1)\\ | non-normality, skewness, event-induced variance |
| `"grank"` [`es_test_grank()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_grank.md) | \\Z\sqrt{(T-2)/(T-1-Z^2)}\\ | \\t\_{T-2}\\ | non-normality, event-induced variance, cross-correlation, multi-day CARs |
| `"grank_z"` [`es_test_grank()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_grank.md) | \\Z\\ of `"grank"` | \\N(0,1)\\ | as `"grank"` |
| `"wilcoxon"` [`es_test_wilcoxon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_wilcoxon.md) | signed-rank \\(W^+ - N(N+1)/4)/\sigma_W\\ | \\N(0,1)\\ | non-normality (symmetric) |

### Few events

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"permutation"` [`es_test_permutation()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_permutation.md) | sign-flip permutation of the t statistic | exact (as normal z) | non-normality (symmetric) |
| `"sq"` [`es_test_sq()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_sq.md) | rank of \\\overline{CAR}\\ among estimation-window portfolio CARs of the same length | empirical (as normal z) | non-normality, few events, a single event |

### Skewed measures such as BHAR

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"skew_adj_t"` [`es_test_skew_adj_t()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_skew_adj_t.md) | \\\sqrt N (S + \hat\gamma S^2/3 + \hat\gamma/(6N))\\ | \\N(0,1)\\ | skewness (BHAR) |
| `"hall"` [`es_test_hall()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_hall.md) | \\\sqrt N (S + \hat\gamma S^2/3 + \hat\gamma^2 S^3/27 + \hat\gamma/(6N))\\ | \\N(0,1)\\ | skewness |

### Long horizons

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"dutta"` [`es_test_dutta()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_dutta.md) | pooled mean abnormal standardised return, two-way (date, firm) clustered | \\t\_{G-1}\\ | cross-correlation, volatility clustering (long horizons) |
| `"pooled"` [`es_test_pooled()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_pooled.md) | mean of the event-period ARs in the window over its standard error clustered by calendar date | \\t\_{G-1}\\ | cross-correlation, heteroskedasticity (long horizons) |
| `"fama_macbeth"` [`es_test_fama_macbeth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_fama_macbeth.md) | \\\bar a/(s_a/\sqrt{G})\\, \\a_g\\ the mean AR of the events on calendar date \\g\\ | \\t\_{G-1}\\ | cross-correlation, heteroskedasticity (long horizons) |

Only `"t"`, `"crude"` and `"cluster"` accept `es_test(weights = )`, the
tests whose statistic is a CAAR over its standard error. `"pw"`,
`"egls"` and `"egls_z"` already weight by precision, and the rank, sign
and standardised tests have no agreed weighted form.

## See also

Other tests:
[`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md),
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md),
[`es_joint`](https://mikenguyen13.github.io/eventstudyfin/reference/es_joint.md),
[`es_list_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_tests.md),
[`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md)

## Examples

``` r
es_list_tests()
#> # A tibble: 28 × 6
#>    name       label                           measures source reference weighted
#>    <chr>      <chr>                           <chr>    <chr>  <chr>     <lgl>   
#>  1 t          Cross-sectional t               car, bh… built… Brown an… TRUE    
#>  2 crude      Crude dependence adjustment     car      built… Brown an… TRUE    
#>  3 patell     Patell standardised residual    car      built… Patell (… FALSE   
#>  4 cluster    Event-date clustered t          car, bh… built… Goldsmit… TRUE    
#>  5 bmp        Boehmer-Musumeci-Poulsen        car      built… Boehmer,… FALSE   
#>  6 kp         Kolari-Pynnonen adjusted BMP    car      built… Kolari a… FALSE   
#>  7 adj_patell Kolari-Pynnonen adjusted Patell car      built… Kolari a… FALSE   
#>  8 corrado    Corrado rank                    car      built… Corrado … FALSE   
#>  9 cz_sign    Corrado-Zivney sign             car      built… Corrado … FALSE   
#> 10 sign       Sign                            car, bh… built… Cowan (1… FALSE   
#> # ℹ 18 more rows
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_test(fit, test = c("t", "bmp", "kp", "grank"), window = c(-1, 1))
#> # A tibble: 4 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (-1,1)    40   0.0186      3.14 0.00322 ***   Cros… car               -1
#> 2 bmp   (-1,1)    40   0.0186      3.46 0.00133 ***   Boeh… car               -1
#> 3 kp    (-1,1)    40   0.0186      3.45 0.00137 ***   Kola… car               -1
#> 4 grank (-1,1)    40   0.0186      3.12 0.00204 ***   Kola… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
