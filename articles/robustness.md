# Robustness checks and inference

A headline CAAR with three stars is the start of the argument, not the
end. This guide covers the checks referees ask for:

| Question | Tool |
|----|----|
| Does inference rely on normality? | [`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md) |
| Do same-day events make standard errors too small? | `es_bootstrap(cluster = "date")`, tests `"kp"`, `"cluster"` |
| Would random dates for the same firms also “find” an effect? | [`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md) |
| Do the estimation-window choices matter? | [`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md) |
| Do the tests have the right size and enough power here? | `es_placebo(abnormal = )`, [`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md) |
| Does the model, test or window matter? | [`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md) (see “Comparing models and tests”) |

``` r

library(eventstudyfin)
d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf",
             estimation_window = c(-150, -11), min_estimation = 100,
             quiet = TRUE)
fit <- es_fit(d, "market")
es_test(fit, test = c("t", "bmp"), window = c(-1, 1))[c("test", "estimate", "statistic", "p_value")]
#> # A tibble: 2 × 4
#>   test  estimate statistic p_value
#>   <chr>    <dbl>     <dbl>   <dbl>
#> 1 t       0.0180      2.99 0.00484
#> 2 bmp     0.0180      3.25 0.00238
```

## Bootstrap inference

The cross-sectional t test assumes the mean CAR is close to normal. With
few events or skewed CARs that can fail.
[`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md)
resamples events with replacement. The default bootstrap-t compares
$`t = \bar x/se`$ with the distribution of the re-centred $`t^*`$ (Efron
and Tibshirani 1993):

``` r

b <- es_bootstrap(fit, window = list(c(0, 0), c(-1, 1), c(-5, 5)),
                  n_boot = 999, seed = 1)
b
#> <es_bootstrap> Bootstrap-t of the mean CAR, 999 draws, resampling events
#>  window n  clusters estimate statistic p_boot ci                 
#>  (0,0)  40 40       0.01650  5.91      0.001  [0.01127, 0.02186] 
#>  (-1,1) 40 40       0.01798  2.99      0.007  [0.00612, 0.02970] 
#>  (-5,5) 40 40       0.00686  0.54      0.586  [-0.01920, 0.03245]
```

``` r

autoplot(b)
```

![Histograms of bootstrap t statistics under the null for three windows,
with the observed statistic marked in red far in the right tail for the
short windows.](robustness_files/figure-html/unnamed-chunk-4-1.png)

**Clustered events.** If several events fall on the same day, resample
whole dates (`cluster = "date"`): same-day events share market shocks
and must stay together (Cameron, Gelbach and Miller 2008).

``` r

es_bootstrap(fit, window = c(-1, 1), cluster = "date", n_boot = 999, seed = 1)
#> <es_bootstrap> Bootstrap-t of the mean CAR, 999 draws, resampling dates
#>  window n  clusters estimate statistic p_boot ci                
#>  (-1,1) 40 34       0.01798  3.12      0.004  [0.00634, 0.02990]
```

For long-horizon BHARs, `method = "skew_adj"` gives the bootstrapped
skewness-adjusted t of Lyon, Barber and Tsai (1999); see “Long-horizon
event studies”.

## Placebo (pseudo-event) tests

Draw random dates for the same firms, rerun the study, and see how often
the tests reject. With no true effect, a well-specified test rejects
about 5% of the time at the 5% level. This is Brown and Warner’s (1985)
simulation, run on *your* firms, market and period:

``` r

pl <- es_placebo(d, n_sims = 20, abnormal = c(0, 0.01),
                 test = c("t", "bmp", "corrado"), window = c(-1, 1), seed = 2)
pl
#> <es_placebo> 20 placebo samples (same firms, random dates) x 40 events, model `market`, window (-1,1), alpha = 0.05
#> Rejection rates (size at AR=0, power otherwise):
#>     test  AR=0 AR=0.01
#>        t 0.100   0.450
#>      bmp 0.100   0.600
#>  corrado 0.100   0.600
#> Actual events, with empirical p-values from the placebo distribution:
#>  test    window statistic p_value empirical_p
#>  t       (-1,1) 2.99      0.005   0.095      
#>  bmp     (-1,1) 3.25      0.002   0.048      
#>  corrado (-1,1) 2.93      0.003   0.048
```

The first table shows size (`AR=0`) and power against a 1% abnormal
return (`AR=0.01`) on these data. The second compares the actual result
with the placebo distribution: `empirical_p` is the share of placebo
samples at least as extreme as the real one, a p-value that needs no
distributional assumption; with 20 samples it cannot fall below 1/21.
Pseudo-event dates keep a distance from every real event of the firm
(`exclude`, default the event-window length). More replications
(`n_sims = 500`) give tighter rates: with 20 samples a rate of 10% is
well within noise of 5%. The Monte Carlo standard error is in
`pl$summary$mc_se`.

``` r

autoplot(pl)
```

![Rejection rate by injected abnormal return for three tests; all start
near 5 percent and rise with the effect
size.](robustness_files/figure-html/unnamed-chunk-7-1.png)

## Estimation-window sensitivity

Vary the estimation-window length $`L`$ and the gap $`g`$ between it and
the event window. Results that move a lot with these choices are
fragile.
[`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md)
returns an
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md)
object, so
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
formats it:

``` r

sens <- es_sensitivity(d, lengths = c(60, 120, 200), gaps = c(0, 20),
                       test = c("t", "bmp"), windows = list(c(0, 0), c(-1, 1)))
es_table(sens)
#>  Model         Window N  CAAR (%) Median (%) % positive t       BMP t  
#>  L=60, gap=0   (0,0)  40 1.617    1.638      82.5       5.87*** 6.15***
#>  L=60, gap=0   (-1,1) 40 1.646    1.435      70.0       2.67**  2.87***
#>  L=120, gap=0  (0,0)  40 1.643    1.755      85.0       5.94*** 6.15***
#>  L=120, gap=0  (-1,1) 40 1.773    1.480      70.0       2.90*** 3.18***
#>  L=200, gap=0  (0,0)  40 1.642    1.714      85.0       5.91*** 6.19***
#>  L=200, gap=0  (-1,1) 40 1.793    1.554      70.0       3.05*** 3.40***
#>  L=60, gap=20  (0,0)  40 1.601    1.682      82.5       5.66*** 5.99***
#>  L=60, gap=20  (-1,1) 40 1.614    1.478      70.0       2.72*** 2.92***
#>  L=120, gap=20 (0,0)  40 1.640    1.783      85.0       5.80*** 6.03***
#>  L=120, gap=20 (-1,1) 40 1.776    1.657      72.5       2.98*** 3.25***
#>  L=200, gap=20 (0,0)  40 1.633    1.625      85.0       5.84*** 6.18***
#>  L=200, gap=20 (-1,1) 40 1.782    1.560      72.5       3.06*** 3.41***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

By default every specification is evaluated on the same events
(`common_events = TRUE`), so differences come from the windows, not the
sample.

## Power and size by sample size

How many events do you need?
[`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md)
runs Brown-Warner simulations for several sample sizes (returns
simulated from a known model). Use it when planning a study; use
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md)
to check your actual data.

``` r

pw <- es_power(n_events = c(20, 50), abnormal = c(0, 0.005, 0.01),
               n_sims = 20, test = c("t", "bmp"), seed = 3)
pw
#> <es_power> 20 replications per cell; rejection rates (size at AR=0)
#>  n_events test  AR=0 AR=0.005 AR=0.01
#>        20    t 0.150    0.250   0.600
#>        20  bmp 0.100    0.250   0.650
#>        50    t 0.050    0.350   1.000
#>        50  bmp 0.000    0.450   1.000
```

``` r

autoplot(pw)
```

![Power curves for the t and BMP tests; the 50-event curves rise faster
than the 20-event
curves.](robustness_files/figure-html/unnamed-chunk-10-1.png)

With 20 replications per cell these rates are noisy; use 500 or more for
a paper. The package ships a larger precomputed study (`bw_results`, 500
replications, three stress scenarios), discussed in the validation
guide.

## A checklist

1.  Report the parametric and a rank or sign test
    ([`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md)).
2.  Bootstrap the main window; cluster by date if events share dates.
3.  Run a placebo study on your data: size near 5% and the actual result
    in the tail of the placebo distribution.
4.  Show the result survives other estimation windows, models and
    winsorizing
    ([`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md),
    [`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
    `es_test(winsorize = )`).
5.  Check event-induced variance
    ([`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md));
    if large, rely on `bmp`, `t` or rank tests rather than `patell`.

## References

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Cameron, A. C., Gelbach, J. B., & Miller, D. L. (2008). Bootstrap-based
improvements for inference with clustered errors. *Review of Economics
and Statistics*, 90(3), 414-427.

Efron, B., & Tibshirani, R. J. (1993). *An Introduction to the
Bootstrap*. Chapman & Hall.

Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.
