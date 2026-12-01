# Volume and volatility event studies

Prices respond to the *average* revision in beliefs; trading volume and
return volatility respond to *any* revision, including disagreement
among investors. Beaver (1968) used both to show that earnings
announcements carry information even when the average price change is
small. This guide shows abnormal trading volume
([`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md))
and abnormal volatility
([`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md)).

``` r

library(eventstudyfin)
```

We simulate 60 announcements with a 1% average price reaction, a
doubling of return variance on days 0 and 1, and log turnover up 0.8
(about 120% more trading) on those days:

``` r

sim <- es_simulate(n_events = 60, abnormal = 0.01, abnormal_window = c(0, 1),
                   event_variance = 2, volume = TRUE, abnormal_volume = 0.8,
                   seed = 7)
head(sim$returns[c("firm", "date", "ret", "turnover")])
#> # A tibble: 6 × 4
#>   firm  date            ret turnover
#>   <chr> <date>        <dbl>    <dbl>
#> 1 F001  2015-02-03 -0.0346   0.00356
#> 2 F001  2015-02-04  0.0129   0.00748
#> 3 F001  2015-02-05 -0.00403  0.00363
#> 4 F001  2015-02-06  0.0268   0.0107 
#> 5 F001  2015-02-09  0.00616  0.00532
#> 6 F001  2015-02-10  0.00706  0.00248
d <- es_data(sim$returns, sim$events, market = "mkt", volume = "turnover",
             quiet = TRUE)
```

`volume =` names the turnover column (shares traded divided by shares
outstanding; raw share volume also works with the mean-adjusted model).

## Abnormal trading volume

Daily volume is very skewed, so the standard measure is log turnover,
$`v_{it} = \log(TO_{it} + c)`$, with a small $`c = 0.000255`$ for
zero-volume days (Ajinkya and Jain 1989; Campbell and Wasley 1996).
Normal volume comes from the estimation window:

- `model = "mean"`: $`AV_{it} = v_{it} - \bar v_i`$;
- `model = "market"`: $`v_{it} = \alpha_i + \beta_i v_{mt} + e_{it}`$,
  with $`v_{mt}`$ the average log turnover of all firms that day, which
  removes market-wide volume waves.

``` r

av_mean <- es_volume(d, model = "mean")
av_mkt <- es_volume(d, model = "market")
av_mkt
#> <es_fit> Market model (log turnover), 60 events
#>   Estimation window: (-250,-11); event window: (-10,10)
#>   Median estimation obs: 240; median sigma: 0.3630
#>   AAR(0) = 0.74197 (t = 16.08); CAAR(-10,10) = 0.88315
#>   Next: es_test(fit, window = c(-1, 1)), es_car(), es_aar(), autoplot()
```

The result is an ordinary `es_fit`, so every tool works. Abnormal log
volume by day:

``` r

autoplot(av_mkt)
```

![Cumulative average abnormal log turnover by day; flat before the event
and a step up on days 0 and
1.](volume-and-volatility_files/figure-html/unnamed-chunk-5-1.png)

Tests and a comparison table, exactly as for returns:

``` r

es_table(es_compare(list(Mean = av_mean, Market = av_mkt),
                    test = c("t", "bmp", "corrado"),
                    windows = list(c(0, 0), c(0, 1), c(-5, -2), c(2, 5))),
         percent = FALSE)
#>  Model  Window  N  CAAR   Median % positive t        BMP t    Corrado z
#>  Mean   (0,0)   60 0.756  0.739  98.3       14.77*** 14.89*** 8.08***  
#>  Mean   (0,1)   60 1.461  1.398  98.3       20.20*** 19.99*** 11.18*** 
#>  Mean   (-5,-2) 60 -0.122 0.008  50.0       -1.37    -1.31    -0.95    
#>  Mean   (2,5)   60 -0.096 0.051  51.7       -0.85    -0.84    -0.81    
#>  Market (0,0)   60 0.742  0.719  98.3       16.08*** 16.08*** 8.00***  
#>  Market (0,1)   60 1.436  1.465  100.0      22.35*** 21.63*** 11.10*** 
#>  Market (-5,-2) 60 -0.080 -0.003 50.0       -0.88    -0.86    -0.44    
#>  Market (2,5)   60 -0.086 -0.284 41.7       -0.87    -0.84    -0.74    
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Here “CAAR” is cumulative abnormal *log* turnover: about 1.45 over two
days, or about 0.73 a day, so turnover ran roughly
$`e^{0.73} - 1 \approx 100\%`$ above normal (the simulation injected
0.8). Rank tests are popular for volume because turnover stays skewed
even in logs (Campbell and Wasley 1996).

## Abnormal volatility

[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md)
asks whether returns were more variable than normal.

``` r

fit <- es_fit(d, "market")
vol <- es_volatility(fit, window = c(0, 1))
vol
#> <es_volatility> Market model, window (0,1), 60 events
#>   Variance ratio (event / estimation): mean 2.44, median 0.83; 23% of events significant at 5%
#>   Abnormal Beaver U over the window: 1.232 (t = 4.61, p = <0.001)
#>   Cross-sectional variance of SCAR (BMP variance ratio): 1.95
```

Three measures:

- **Beaver’s U.** $`U_{it} = SAR_{it}^2`$, the squared standardised
  abnormal return. With no volatility effect its mean is
  $`df/(df-2) \approx 1`$; larger values mean unusual price movement in
  either direction (Beaver 1968; Landsman and Maydew 2002).
- **Variance ratio per event.** Event-window variance of abnormal
  returns over estimation-window residual variance, with an F test. With
  a short window each ratio rests on few days, so look at the
  cross-section of ratios rather than single events.
- **Cross-sectional variance of SCARs.** This is the event-induced
  variance that the BMP test corrects for (Boehmer, Musumeci and Poulsen
  1991). It is about 1 without an effect; here it is about the simulated
  doubling.

``` r

autoplot(vol)
```

![Mean squared standardized abnormal return by day; close to 1 except a
spike on days 0 and
1.](volume-and-volatility_files/figure-html/unnamed-chunk-8-1.png)

``` r

vol$daily[vol$daily$event_time %in% -2:3, ]
#> # A tibble: 6 × 8
#>   event_time     n mean_u expected_u abnormal_u statistic  p_value cs_var_sar
#>        <int> <int>  <dbl>      <dbl>      <dbl>     <dbl>    <dbl>      <dbl>
#> 1         -2    60  1.15        1.01     0.137      0.723 0.472         1.14 
#> 2         -1    60  1.19        1.01     0.178      0.715 0.477         1.10 
#> 3          0    60  2.07        1.01     1.06       3.68  0.000511      2.05 
#> 4          1    60  2.41        1.01     1.40       3.39  0.00124       2.36 
#> 5          2    60  1.08        1.01     0.0681     0.390 0.698         1.09 
#> 6          3    60  0.934       1.01    -0.0741    -0.504 0.616         0.914
```

## Why it matters for return tests

Event-induced variance makes the Patell test over-reject when there is
no mean effect, while BMP and the cross-sectional t stay correctly
sized. So report
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md)
alongside the return tests: if the variance ratio is well above one,
rely on `"bmp"`, `"t"` or rank tests rather than `"patell"` (see
“Choosing a test”).

## References

Ajinkya, B. B., & Jain, P. C. (1989). The behavior of daily stock market
trading volume. *Journal of Accounting and Economics*, 11(4), 331-359.

Beaver, W. H. (1968). The information content of annual earnings
announcements. *Journal of Accounting Research*, 6, 67-92.

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.

Campbell, C. J., & Wasley, C. E. (1996). Measuring abnormal daily
trading volume for samples of NYSE/ASE and NASDAQ securities using
parametric and nonparametric test statistics. *Review of Quantitative
Finance and Accounting*, 6(3), 309-326.

Landsman, W. R., & Maydew, E. L. (2002). Has the information content of
quarterly earnings announcements declined in the past three decades?
*Journal of Accounting Research*, 40(3), 797-808.
