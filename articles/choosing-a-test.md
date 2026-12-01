# Choosing a test statistic

``` r

library(eventstudyfin)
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
```

## Three problems tests must survive

1.  **Event-induced variance.** Events make returns more volatile, so
    the estimation-window variance understates event-window variance.
    Tests that use only estimation-window variance (Patell 1976)
    over-reject. Cross-sectional tests (`t`, `bmp`) re-estimate the
    variance from the event-window cross-section (Boehmer, Musumeci and
    Poulsen 1991).
2.  **Cross-sectional correlation.** When events share calendar dates
    (industry regulation, market-wide news), abnormal returns are
    correlated and the effective sample is smaller than $`N`$. Kolari
    and Pynnonen (2010) show BMP over-rejects badly even with small
    correlations; `kp` scales BMP by
    $`\sqrt{(1-\bar r)/(1+(N-1)\bar r)}`$. The `crude` test and
    calendar-time portfolios are other answers.
3.  **Non-normality.** Daily returns are fat-tailed and skewed, which
    matters in small samples. Rank (`corrado`, `grank`) and sign
    (`gen_sign`) tests are robust (Corrado 1989; Cowan 1992; Kolari and
    Pynnonen 2011).

| test         | event-induced variance | cross-correlation |  non-normality  |
|--------------|:----------------------:|:-----------------:|:---------------:|
| `t`          |          yes           |        no         | moderate (CLT)  |
| `crude`      |           no           |        yes        |    moderate     |
| `patell`     |           no           |        no         |    moderate     |
| `bmp`        |          yes           |        no         |    moderate     |
| `kp`         |          yes           |        yes        |    moderate     |
| `corrado`    |           no           |        yes        |       yes       |
| `gen_sign`   |          yes           |        no         |       yes       |
| `grank`      |          yes           |        yes        |       yes       |
| `skew_adj_t` |          yes           |        no         | skewness (BHAR) |

The rank tests (`corrado`, `grank`) and `crude` estimate their variance
from the time series of daily cross-sectional averages, so correlation
between events on the same date is already in that variance (Corrado
1989; Kolari and Pynnonen 2011).

## A practical default

Report a parametric and a nonparametric test that agree on the problems
your sample has. The default battery
([`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md))
is:

``` r

es_default_tests()
#> [1] "t"        "patell"   "bmp"      "kp"       "corrado"  "gen_sign" "grank"
```

For clustered event dates, lead with `kp`; for long-horizon BHARs, use
`skew_adj_t` or a calendar-time portfolio.

## Seeing the problems in a simulation

[`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md)
measures each test’s rejection rate when the null is true (size) or
false (power). Here events are fully clustered on one date with residual
correlation 0.2, and the event doubles the variance:

``` r

bw <- es_brown_warner(n_sims = 50, n_events = 40, abnormal = 0,
                      clustered = TRUE, cross_correlation = 0.2,
                      test = c("t", "patell", "bmp", "kp", "crude",
                               "corrado", "grank"),
                      seed = 1)
bw$summary[c("test", "rejection_rate", "mc_se")]
#> # A tibble: 7 × 3
#>   test    rejection_rate  mc_se
#>   <chr>            <dbl>  <dbl>
#> 1 t                 0.62 0.0686
#> 2 patell            0.54 0.0705
#> 3 bmp               0.58 0.0698
#> 4 kp                0.06 0.0336
#> 5 crude             0.06 0.0336
#> 6 corrado           0.08 0.0384
#> 7 grank             0.12 0.0460
```

The nominal size is 5%. With correlated, clustered events, the tests
that ignore correlation (t, Patell, BMP) reject more than half the time,
while `kp`, `crude`, `corrado` and `grank` stay near 5%. Fifty
replications keep this vignette fast but leave a Monte Carlo standard
error of 3 to 5 percentage points;
[`vignette("validation")`](https://mikenguyen13.github.io/eventstudyfin/articles/validation.md)
has 500-replication results for every test, including the
event-induced-variance case where `crude` and `corrado` over-reject.

## Multi-day windows

All CAR tests accept any window inside the event window, and several
windows at once:

``` r

fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_test(fit, test = c("bmp", "grank"),
        window = list(c(0, 0), c(-1, 1), c(-5, 5)))
#> # A tibble: 6 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 bmp   (0,0)     40  0.0166      6.23  2.46e-7 "***" Boeh… car                0
#> 2 grank (0,0)     40  0.0166      5.54  8.07e-8 "***" Kola… car                0
#> 3 bmp   (-1,1)    40  0.0186      3.46  1.33e-3 "***" Boeh… car               -1
#> 4 grank (-1,1)    40  0.0186      3.12  2.04e-3 "***" Kola… car               -1
#> 5 bmp   (-5,5)    40  0.00957     0.797 4.30e-1 ""    Boeh… car               -5
#> 6 grank (-5,5)    40  0.00957     0.652 5.15e-1 ""    Kola… car               -5
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

## References

Boehmer, E., Musumeci, J., and Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.

Corrado, C. J. (1989). A nonparametric test for abnormal security-price
performance in event studies. *Journal of Financial Economics*, 23(2),
385-395.

Cowan, A. R. (1992). Nonparametric event study tests. *Review of
Quantitative Finance and Accounting*, 2(4), 343-358.

Kolari, J. W., and Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Kolari, J. W., and Pynnonen, S. (2011). Nonparametric rank tests for
event studies. *Journal of Empirical Finance*, 18(5), 953-971.

Patell, J. M. (1976). Corporate forecasts of earnings per share and
stock price behavior. *Journal of Accounting Research*, 14(2), 246-276.
