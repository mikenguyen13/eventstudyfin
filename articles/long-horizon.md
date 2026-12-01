# Long-horizon event studies: BHAR versus calendar time

Do firms that issue equity, split their stock or get acquired earn
abnormal returns over the *next year*? Long-horizon studies are much
harder than announcement studies: small errors in expected returns
compound, BHARs are skewed, and events overlap in calendar time (Barber
and Lyon 1997; Kothari and Warner 2007). Two approaches dominate:

- **Event time, buy-and-hold:**
  [`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
  tested with the skewness-adjusted t (`"skew_adj_t"`) or its bootstrap
  (`es_bootstrap(method = "skew_adj")`; Lyon, Barber and Tsai 1999).
- **Calendar time:**
  [`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md),
  the alpha of a rolling portfolio of event firms (Fama 1998; Mitchell
  and Stafford 2000), equal- or value-weighted, with robust or
  Newey-West standard errors.

``` r

library(eventstudyfin)
```

We simulate 80 events followed by a year of returns, with a 10% abnormal
return spread evenly over days 1 to 250 (about 4 basis points a day):

``` r

sim <- es_simulate(n_events = 80, abnormal = 0.10, abnormal_window = c(1, 250),
                   pre_days = 260, post_days = 260, seed = 4)
d <- es_data(sim$returns, sim$events, market = "mkt", rf = "rf",
             factors = c(smb = "smb", hml = "hml"),
             estimation_window = c(-260, -21), event_window = c(-20, 250),
             quiet = TRUE)
fit <- es_fit(d, "market")
```

## Buy-and-hold abnormal returns

$`BHAR_i = \prod_t (1 + R_{it}) - \prod_t (1 + E[R_{it}])`$ is what an
investor would have earned over the benchmark. It compounds, so it is
the economically natural long-run measure, but its distribution is
skewed to the right:

``` r

bh <- es_bhar(fit, window = c(1, 250), benchmark = "market")
summary(bh$bhar)
#>      Min.   1st Qu.    Median      Mean   3rd Qu.      Max. 
#> -0.643679 -0.242847  0.001049  0.077223  0.309505  1.600550
```

``` r

es_test(fit, test = c("t", "skew_adj_t"), window = list(c(1, 125), c(1, 250)),
        measure = "bhar", benchmark = "market")[c("test", "window", "estimate", "statistic", "p_value")]
#> # A tibble: 4 × 5
#>   test       window  estimate statistic p_value
#>   <chr>      <chr>      <dbl>     <dbl>   <dbl>
#> 1 t          (1,125)   0.0237     0.735  0.465 
#> 2 skew_adj_t (1,125)   0.0237     0.775  0.439 
#> 3 t          (1,250)   0.0772     1.64   0.105 
#> 4 skew_adj_t (1,250)   0.0772     1.79   0.0742
```

The bootstrapped skewness-adjusted t of Lyon, Barber and Tsai (1999):

``` r

es_bootstrap(fit, window = c(1, 250), measure = "bhar", method = "skew_adj",
             benchmark = "market", n_boot = 999, seed = 1)
#> <es_bootstrap> Skewness-adjusted bootstrap of the mean BHAR, 999 draws, resampling events
#>  window  n  clusters estimate statistic p_boot ci      
#>  (1,250) 80 80       0.07722  1.79      0.098  [NA, NA]
```

**Compare CARs.** CARs sum daily abnormal returns and do not compound;
they are less skewed and, for causal claims, easier to interpret:
Goldsmith-Pinkham and Lyu (2025) show that BHARs against a diversified
index can be non-zero without any effect, because a single stock is far
more volatile than the index.

``` r

es_test(fit, test = c("t", "bmp"), window = c(1, 250))[c("test", "estimate", "statistic", "p_value")]
#> # A tibble: 2 × 4
#>   test  estimate statistic p_value
#>   <chr>    <dbl>     <dbl>   <dbl>
#> 1 t       0.0945      1.68  0.0967
#> 2 bmp     0.0945      1.74  0.0860
```

## Calendar-time portfolios

Overlapping holding periods make event-time BHARs cross-correlated,
which event-time t tests ignore. The calendar-time approach puts all
firms in their holding period into one portfolio each day and regresses
its return on factors; the intercept (alpha) is the average daily
abnormal return and its standard error is robust to cross-correlation by
construction.

``` r

ew <- es_calendar_time(d, window = c(1, 250), model = "ff3")
ew
#> <es_calendar_time> Fama-French three-factor, holding window (1,250), equal-weighted, classical standard errors
#>   80 events, 647 portfolio days, mean 30.9 firms per day, R-squared 0.703
#>   Daily alpha = 0.00056 (t = 2.17, p = 0.0305), excess returns
```

**Value weighting.** Long-run anomalies concentrate in small firms, so
Fama (1998) and Mitchell and Stafford (2000) insist on value-weighted
results too. Pass an event column with market capitalisation:

``` r

d$events$mcap <- exp(d$events$size)    # size is log market cap here
vw <- es_calendar_time(d, window = c(1, 250), model = "ff3", weights = "mcap")
```

**Standard errors.** The number of firms in the portfolio changes from
day to day, which makes the residuals heteroskedastic (`se = "HC1"`),
and overlapping holding periods can make them autocorrelated
(`se = "HAC"`, Newey and West 1987):

``` r

hac <- es_calendar_time(d, window = c(1, 250), model = "ff3", se = "HAC")
vw_hac <- es_calendar_time(d, window = c(1, 250), model = "ff3", weights = "mcap",
                           se = "HAC")
rbind(
  cbind(spec = "EW, OLS", glance(ew)[c("alpha", "alpha_statistic", "alpha_p_value")]),
  cbind(spec = "EW, Newey-West", glance(hac)[c("alpha", "alpha_statistic", "alpha_p_value")]),
  cbind(spec = "VW, OLS", glance(vw)[c("alpha", "alpha_statistic", "alpha_p_value")]),
  cbind(spec = "VW, Newey-West", glance(vw_hac)[c("alpha", "alpha_statistic", "alpha_p_value")])
)
#>             spec        alpha alpha_statistic alpha_p_value
#> 1        EW, OLS 0.0005585684        2.167987    0.03052577
#> 2 EW, Newey-West 0.0005585684        1.904024    0.05735319
#> 3        VW, OLS 0.0006785360        1.208636    0.22724688
#> 4 VW, Newey-West 0.0006785360        1.167337    0.24350691
```

The simulated effect is 10% over 250 days, 0.0004 a day; the estimates
scatter around it, and with 80 events a year-long effect is hard to
detect, which is typical of long-horizon studies. Calendar time keeps
events without an estimation window too (IPOs, newly listed firms),
because it needs no firm-level benchmark.

## Which to use?

|  | BHAR | Calendar time |
|----|----|----|
| Measures | investor experience, compounding | average monthly or daily abnormal return |
| Skewness | severe; use skew-adjusted or bootstrap tests | mild (portfolio returns) |
| Cross-correlation | ignored by event-time tests | handled by construction |
| Weighting | equal by event | equal or value; report both |
| Bad-model problem | benchmark errors compound | factor model misspecification still biases alpha |

Report both, with several benchmarks, and treat long-horizon results
with caution: no method fully solves the bad-model problem (Fama 1998).

## References

Barber, B. M., & Lyon, J. D. (1997). Detecting long-run abnormal stock
returns. *Journal of Financial Economics*, 43(3), 341-372.

Fama, E. F. (1998). Market efficiency, long-term returns, and behavioral
finance. *Journal of Financial Economics*, 49(3), 283-306.

Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial
event studies. arXiv:2511.15123.

Kothari, S. P., & Warner, J. B. (2007). Econometrics of event studies.
In B. E. Eckbo (Ed.), *Handbook of Corporate Finance*, Vol. 1, 3-36.

Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

Mitchell, M. L., & Stafford, E. (2000). Managerial decisions and
long-term stock price performance. *Journal of Business*, 73(3),
287-329.

Newey, W. K., & West, K. D. (1987). A simple, positive semi-definite,
heteroskedasticity and autocorrelation consistent covariance matrix.
*Econometrica*, 55(3), 703-708.
