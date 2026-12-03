# Event-study test statistics

Test statistics are objects of class `es_test_method`, passed to
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
by name (`test = "bmp"`) or as objects. Each returns a statistic and its
reference distribution;
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
computes the p-value for the requested alternative. Write your own with
[`es_test_method()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_method.md).

## Usage

``` r
es_test_t()

es_test_crude()

es_test_patell()

es_test_bmp()

es_test_kp()

es_test_corrado()

es_test_sign()

es_test_gen_sign()

es_test_grank()

es_test_skew_adj_t()

es_test_cluster()
```

## Value

An `es_test_method` object.

## Details

Notation: \\N\\ events, \\CAR_i\\ over a window of \\L\\ days, \\SCAR_i
= CAR_i/\hat\sigma(CAR_i)\\ using the exact prediction-error variance
(see
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)),
\\df_i\\ residual degrees of freedom of the event's estimation
regression, \\T\\ the estimation-window length.

|  |  |  |  |
|----|----|----|----|
| name | statistic | null distribution | robust to |
| `"t"` | \\\overline{CAR}/(s\_{CAR}/\sqrt N)\\ | \\t\_{N-1}\\ | event-induced variance |
| `"crude"` | \\\overline{CAR}/(\sqrt L\\ s\_{AAR})\\, \\s\_{AAR}\\ from estimation-window AARs | \\t\_{T-1}\\ | cross-correlation (same-date events) |
| `"patell"` | \\\sum_i SCAR_i / \sqrt{\sum_i df_i/(df_i-2)}\\ | \\N(0,1)\\ | heteroskedasticity across firms |
| `"bmp"` | \\\overline{SCAR}/(s\_{SCAR}/\sqrt N)\\ | \\t\_{N-1}\\ | \+ event-induced variance |
| `"kp"` | BMP \\\times\sqrt{(1-\bar r)/(1+(N-1)\bar r)}\\ | \\t\_{N-1}\\ | \+ cross-correlation |
| `"corrado"` | \\\sum\_{t\in w}\bar U_t/(\sqrt L\\ S_U)\\ | \\N(0,1)\\ | non-normality |
| `"sign"` | \\(w - N/2)/\sqrt{N/4}\\ | \\N(0,1)\\ | non-normality |
| `"gen_sign"` | \\(w - N\hat p)/\sqrt{N\hat p(1-\hat p)}\\ | \\N(0,1)\\ | non-normality, skewness |
| `"grank"` | \\Z\sqrt{(T-2)/(T-1-Z^2)}\\ | \\t\_{T-2}\\ | non-normality, event-induced variance, multi-day CARs |
| `"cluster"` | \\\overline{CAR}/se\_{CR}\\, \\se\_{CR}\\ clustered by event date | \\t\_{G-1}\\ | cross-correlation of same-date events |
| `"skew_adj_t"` | \\\sqrt N (S + \hat\gamma S^2/3 + \hat\gamma/(6N))\\ | \\N(0,1)\\ | skewness (BHAR) |

Details:

- **t** (cross-sectional): uses only the cross-section of CARs, so it is
  robust to event-induced variance but not to cross-sectional
  correlation.

- **crude**: Brown and Warner's (1980, 1985) crude dependence
  adjustment; \\s\_{AAR}\\ is the time-series standard deviation of the
  average residual over the estimation window, so it absorbs
  cross-sectional correlation when events share calendar dates.

- **patell**: Patell (1976) standardised-residual test; each \\SCAR_i\\
  is \\t\_{df_i}\\ under the null with variance \\df_i/(df_i-2)\\.

- **bmp**: Boehmer, Musumeci and Poulsen (1991) standardised
  cross-sectional test.

- **kp**: Kolari and Pynnonen (2010) adjustment of BMP for average
  cross-correlation \\\bar r\\ of estimation-window residuals (see
  [`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md)).
  Whenever dates are available, residuals are aligned by calendar date,
  so partially clustered samples get the correlation of the days they
  actually share. Pairs sharing fewer than `min(30, estimation length)`
  dates contribute \\r\_{ij}=0\\. Without dates (event-time layout)
  residuals are aligned by relative day, which treats events as fully
  clustered. If \\1 + (N-1)\bar r \le 0\\ the adjustment is undefined,
  and the statistic is `NA` with a warning.

- **corrado**: Corrado (1989) rank test using the Corrado and
  Zivney (1992) uniform ranks \\U\_{it} = rank\_{it}/(T_i+1) - 1/2\\
  over the estimation and event windows, \\\bar U_t\\ the
  cross-sectional mean on day \\t\\ and \\S_U = \sqrt{T^{-1}\sum_t
  (N_t/N)\bar U_t^2}\\ (the \\N_t/N\\ weight only matters for unbalanced
  data); multi-day windows follow Cowan (1992).

- **sign**: \\w\\ = number of positive CARs, null proportion 1/2.

- **gen_sign**: Cowan (1992) generalized sign test, \\\hat p\\ the
  average fraction of positive estimation-window abnormal returns.

- **grank**: Kolari and Pynnonen (2011) generalized rank test. The CAR
  is treated as one day: \\SCAR_i^\* = SCAR_i/s\_{SCAR}\\ is ranked
  together with the estimation-window standardised residuals; \\Z = \bar
  U_0/S\_{\bar U}\\, \\S\_{\bar U}^2 = T^{-1}\sum_t (N_t/N)\bar U_t^2\\.

- **cluster**: cross-sectional t with CR1 standard errors clustered by
  the event's trading date (\\G\\ dates), so events on the same date,
  which share market and omitted-factor shocks, are not treated as
  independent; Goldsmith-Pinkham and Lyu (2025, Remark 2) recommend
  clustering on event timing. `NA` (with a warning) for one date.

- **skew_adj_t**: Johnson (1978) skewness-adjusted t as used for BHAR by
  Lyon, Barber and Tsai (1999); \\S = \bar x / s_x\\, \\\hat\gamma\\ the
  sample skewness. (Their bootstrapped version is on the roadmap.)

## References

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.

Brown, S. J., & Warner, J. B. (1980). Measuring security price
performance. *Journal of Financial Economics*, 8(3), 205-258.

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Corrado, C. J. (1989). A nonparametric test for abnormal security-price
performance in event studies. *Journal of Financial Economics*, 23(2),
385-395.

Corrado, C. J., & Zivney, T. L. (1992). The specification and power of
the sign test in event study hypothesis tests using daily stock returns.
*Journal of Financial and Quantitative Analysis*, 27(3), 465-478.

Cowan, A. R. (1992). Nonparametric event study tests. *Review of
Quantitative Finance and Accounting*, 2(4), 343-358.

Johnson, N. J. (1978). Modified t tests and confidence intervals for
asymmetrical populations. *Journal of the American Statistical
Association*, 73(363), 536-544.

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event
studies. *Journal of Empirical Finance*, 18(5), 953-971.

Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

Patell, J. M. (1976). Corporate forecasts of earnings per share and
stock price behavior: Empirical tests. *Journal of Accounting Research*,
14(2), 246-276.

## See also

Other tests:
[`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md),
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md),
[`es_list_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_tests.md),
[`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md)

## Examples

``` r
es_list_tests()
#> # A tibble: 11 × 5
#>    name       label                            measures  source   reference     
#>    <chr>      <chr>                            <chr>     <chr>    <chr>         
#>  1 t          Cross-sectional t                car, bhar built-in Brown and War…
#>  2 crude      Crude dependence adjustment      car       built-in Brown and War…
#>  3 patell     Patell standardised residual     car       built-in Patell (1976) 
#>  4 cluster    Event-date clustered t           car, bhar built-in Goldsmith-Pin…
#>  5 bmp        Boehmer-Musumeci-Poulsen         car       built-in Boehmer, Musu…
#>  6 kp         Kolari-Pynnonen adjusted BMP     car       built-in Kolari and Py…
#>  7 corrado    Corrado rank                     car       built-in Corrado (1989…
#>  8 sign       Sign                             car, bhar built-in Cowan (1992)  
#>  9 gen_sign   Generalized sign                 car       built-in Cowan (1992)  
#> 10 grank      Kolari-Pynnonen generalized rank car       built-in Kolari and Py…
#> 11 skew_adj_t Skewness-adjusted t              car, bhar built-in Johnson (1978…
es_test_bmp()
#> <es_test_method> bmp: Boehmer-Musumeci-Poulsen
#>   Measures: car
#>   Reference: Boehmer, Musumeci and Poulsen (1991)
```
