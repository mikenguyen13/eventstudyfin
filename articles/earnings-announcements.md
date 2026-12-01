# Worked example: earnings announcements

This guide walks through a complete study in the style of the classic
earnings-announcement papers (Ball and Brown 1968; Beaver 1968;
MacKinlay 1997): sample construction, the average price reaction, which
firms react more, trading volume and volatility, and robustness. Every
step runs offline on simulated data with a known truth, so you can see
each tool recover it. Swap in your own `returns` and `events` (CRSP,
Yahoo or local files, see the Data guides) and the code is unchanged.

``` r

library(eventstudyfin)
```

## 1. Data

We simulate 200 quarterly announcements. Each has a standardised
unexpected earnings (SUE) score; the two-day price reaction is 1.5% per
unit of SUE, and the market reacts more to small firms. Announcements
raise return variance by half and trading volume by about 80% on days 0
and 1.

``` r

set.seed(2024)
n <- 200
sue <- round(rnorm(n), 2)
size <- round(rnorm(n, 7, 1.5), 2)
sim <- es_simulate(n_events = n, abnormal = 0.015 * sue * (1 + 0.3 * (size < 6)),
                   abnormal_window = c(0, 1), event_variance = 1.5,
                   volume = TRUE, abnormal_volume = 0.6, post_days = 150, seed = 12)
returns <- sim$returns
events <- data.frame(firm = sim$events$firm, sue = sue, size = size,
                     btm = round(exp(rnorm(n, -0.5, 0.5)), 2))
```

**Announcement timing.** Many firms announce after the close, so the
market can only react the next trading day. Here 40% of announcements
are stamped 16:30 on the previous trading day; the rest at 08:00 on the
event day. `es_data(after_close = "16:00")` moves late announcements to
the next day.

``` r

cal <- sort(unique(returns$date))
day0 <- sim$events$event_date
late <- runif(n) < 0.4
stamp <- ifelse(late, format(cal[match(day0, cal) - 1]), format(day0))
events$announced <- as.POSIXct(paste(stamp, ifelse(late, "16:30", "08:00")),
                               tz = "America/New_York")
head(events)
#>   firm   sue size  btm           announced
#> 1 F001  0.98 7.00 1.65 2017-07-17 16:30:00
#> 2 F002  0.47 7.71 0.90 2016-07-04 16:30:00
#> 3 F003 -0.11 5.83 0.67 2019-01-31 08:00:00
#> 4 F004 -0.21 7.31 0.40 2017-02-15 08:00:00
#> 5 F005  1.16 8.53 0.98 2018-06-15 08:00:00
#> 6 F006  1.29 5.48 0.22 2018-06-12 08:00:00
```

## 2. Sample construction

``` r

d <- es_data(returns, events, event_date = "announced", after_close = "16:00",
             market = "mkt", rf = "rf", factors = c(smb = "smb", hml = "hml"),
             volume = "turnover", estimation_window = c(-250, -21),
             event_window = c(-20, 20), min_estimation = 120,
             max_zero_returns = 0.2, quiet = TRUE)
d
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            200 usable of 200 (200 firms)
#>   Estimation window: (-250,-21), min 120 obs
#>   Event window:      (-20,20)
#>   Returns:           simple
#>   Roles available:   market, rf, smb, hml, mktrf
#>   Trading calendar:  1408 days, 2015-01-05 to 2020-05-27
es_attrition(d)
#> # A tibble: 2 × 3
#>   step            n_dropped n_remaining
#>   <chr>               <int>       <int>
#> 1 Events in input        NA         200
#> 2 Final sample           NA         200
```

## 3. The average reaction

Earnings news can be good or bad, so the *average* reaction is close to
zero; the information shows up in the sign-adjusted reaction and in the
cross-section. A standard first table splits by the sign of the
surprise:

``` r

fit <- es_fit(d, "market")
fit$events$news <- ifelse(fit$events$sue > 0, "Good news", "Bad news")
by_news <- es_split(fit, by = "news", test = c("t", "bmp", "corrado"),
                    window = list(c(0, 1), c(-1, 1), c(-20, -2), c(2, 20)),
                    compare = c("Good news", "Bad news"))
es_table(by_news, test = c("t", "bmp", "corrado"))
#>  Group     Window   N   CAAR (%) Median (%) % positive t        BMP t   
#>  Bad news  (0,1)     97 -1.448   -1.527     29.9       -3.66*** -4.07***
#>  Bad news  (-1,1)    97 -1.550   -1.856     30.9       -3.44*** -3.90***
#>  Bad news  (-20,-2)  97 0.033    0.188      50.5       0.03     -0.24   
#>  Bad news  (2,20)    97 -0.243   -0.955     45.4       -0.26    -0.36   
#>  Good news (0,1)    103 1.601    1.855      69.9       4.60***  4.95*** 
#>  Good news (-1,1)   103 1.473    1.835      68.0       3.66***  4.02*** 
#>  Good news (-20,-2) 103 0.919    0.705      51.5       1.09     0.64    
#>  Good news (2,20)   103 1.036    0.904      58.3       1.34     1.26    
#>  Corrado z
#>  -5.00*** 
#>  -4.56*** 
#>  -0.23    
#>  -0.06    
#>  5.50***  
#>  4.10***  
#>  0.73     
#>  0.87     
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Good news earns about +1.5% over days (0,1), bad news about -1.5%, and
the difference is highly significant; there is no reaction before the
announcement (-20,-2) and no drift after it (2,20), as simulated.

``` r

autoplot(by_news)
```

![CAAR paths for good-news and bad-news announcements; flat before day
0, then diverging by about three percentage
points.](earnings-announcements_files/figure-html/unnamed-chunk-7-1.png)

Did the after-close adjustment matter? Without it, late announcements
are dated a day early and the reaction spreads over days 0 and 1 of the
*wrong* clock:

``` r

d_naive <- es_data(returns, transform(events, announced = as.Date(stamp)),
                   event_date = "announced", market = "mkt", event_window = c(-20, 20),
                   estimation_window = c(-250, -21), quiet = TRUE)
f_naive <- es_fit(d_naive, "market")
f_naive$events$news <- ifelse(f_naive$events$sue > 0, "Good news", "Bad news")
es_table(es_split(f_naive, by = "news", test = "t", window = list(c(0, 0), c(0, 1)),
                  compare = c("Good news", "Bad news")))
#>  Group     Window N   CAAR (%) Median (%) % positive t       
#>  Bad news  (0,0)   97 -0.482   -0.494     42.3       -2.06** 
#>  Bad news  (0,1)   97 -0.973   -1.393     33.0       -2.70***
#>  Good news (0,0)  103 0.504    0.415      56.3       2.33**  
#>  Good news (0,1)  103 1.362    1.482      70.9       4.11*** 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

## 4. Robustness of the main result

Good and bad news cancel in the full-sample average, so check models,
tests and bootstrap inference on the good-news subsample (the slope
across all events is in the next section):

``` r

d_good <- es_data(returns, events[events$sue > 0, ], event_date = "announced",
                  after_close = "16:00", market = "mkt", rf = "rf",
                  factors = c(smb = "smb", hml = "hml"),
                  estimation_window = c(-250, -21), event_window = c(-20, 20),
                  min_estimation = 120, quiet = TRUE)
cmp_good <- es_compare(d_good, models = c("mean", "market", "ff3"),
                       test = c("t", "bmp", "kp", "grank"),
                       windows = list(c(0, 1), c(-1, 1)))
es_table(cmp_good)
#>  Model  Window N   CAAR (%) Median (%) % positive t       BMP t   KP t   
#>  mean   (0,1)  103 1.421    1.964      66.0       3.55*** 3.81*** 1.29   
#>  mean   (-1,1) 103 1.235    2.136      62.1       2.72*** 3.02*** 1.02   
#>  market (0,1)  103 1.601    1.855      69.9       4.60*** 4.95*** 5.33***
#>  market (-1,1) 103 1.473    1.835      68.0       3.66*** 4.02*** 4.33***
#>  ff3    (0,1)  103 1.562    1.836      70.9       4.41*** 4.87*** 5.26***
#>  ff3    (-1,1) 103 1.440    1.959      68.9       3.53*** 3.98*** 4.31***
#>  GRANK t
#>  4.09***
#>  3.23***
#>  5.03***
#>  4.36***
#>  4.99***
#>  4.33***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
es_bootstrap(es_fit(d_good, "market"), window = c(0, 1), cluster = "date",
             n_boot = 999, seed = 1)
#> <es_bootstrap> Bootstrap-t of the mean CAR, 999 draws, resampling dates
#>  window n   clusters estimate statistic p_boot ci                
#>  (0,1)  103 96       0.01601  4.53      0.002  [0.00844, 0.02295]
```

## 5. Which firms react more?

``` r

m1 <- es_cross_section(fit, car ~ sue, window = c(0, 1))
m2 <- es_cross_section(fit, car ~ sue * I(size < 6) + log(btm), window = c(0, 1))
m3 <- es_cross_section(fit, car ~ sue * I(size < 6) + log(btm), window = c(0, 1),
                       weights = "wls")
m4 <- es_cross_section(fit, car ~ sue * I(size < 6) + log(btm), window = c(0, 1),
                       se = "cluster", cluster = "date")
es_table(list("(1) OLS" = m1, "(2) OLS" = m2, "(3) WLS" = m3, "(4) Date-clustered" = m4))
#>  Term                (1) OLS  (2) OLS  (3) WLS  (4) Date-clustered
#>  (Intercept)         0.001    0.000    -0.001   0.000             
#>                      (0.33)   (0.08)   (-0.28)  (0.07)            
#>  sue                 0.015*** 0.013*** 0.016*** 0.013***          
#>                      (5.68)   (4.32)   (6.64)   (4.37)            
#>  I(size < 6)TRUE              -0.003   0.001    -0.003            
#>                               (-0.42)  (0.11)   (-0.42)           
#>  log(btm)                     -0.002   -0.002   -0.002            
#>                               (-0.35)  (-0.50)  (-0.34)           
#>  sue:I(size < 6)TRUE          0.009    0.004    0.009             
#>                               (1.55)   (0.78)   (1.56)            
#>  N                   200      200      200      200               
#>  R-squared           0.148    0.157    0.230    0.157             
#> Dependent variable: CAR. Values in parentheses: t statistics. Standard errors: HC1, cluster. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

The earnings response coefficient is close to the simulated 0.015 per
unit of SUE. The small-firm interaction is positive, as simulated
(0.0045), but estimated imprecisely: 200 events cannot pin down a modest
difference in slopes. Book-to-market adds nothing, as simulated, and
clustering by date barely matters here because few announcements share a
day.

## 6. Volume and volatility

``` r

av <- es_volume(d, model = "market")
es_table(es_test(av, test = c("t", "corrado"), window = list(c(0, 1), c(-20, -2))),
         percent = FALSE)
#>  Window   N   CAAR   Median % positive t        Corrado z
#>  (0,1)    200 1.071  1.085  95.5       26.39*** 13.47*** 
#>  (-20,-2) 200 -0.299 -0.436 39.0       -2.57**  -1.81*   
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
es_volatility(fit, window = c(0, 1))
#> <es_volatility> Market model, window (0,1), 200 events
#>   Variance ratio (event / estimation): mean 1.23, median 0.49; 8% of events significant at 5%
#>   Abnormal Beaver U over the window: 0.545 (t = 5.09, p = <0.001)
#>   Cross-sectional variance of SCAR (BMP variance ratio): 1.88
```

Abnormal log turnover over days (0,1) is about 1.1 (the simulated 0.6 a
day). Return variance is clearly higher around the announcement: partly
the simulated 1.5-fold rise, partly the dispersion of the reaction
itself across good and bad news, which is exactly the event-induced
variance that BMP estimates from the event-window cross-section. Because
of the variance increase, rely on `bmp`, `t` or rank tests rather than
`patell`.

## 7. Placebo check

Random dates for the same firms should show no “effect” and correct test
size:

``` r

pl <- es_placebo(d_good, n_sims = 20, test = c("t", "bmp"), window = c(0, 1), seed = 5)
pl$summary[c("test", "rejection_rate", "mc_se")]
#> # A tibble: 2 × 3
#>   test  rejection_rate  mc_se
#>   <chr>          <dbl>  <dbl>
#> 1 t                0.1 0.0671
#> 2 bmp              0.1 0.0671
pl$actual[c("test", "statistic", "p_value", "empirical_p")]
#> # A tibble: 2 × 4
#>   test  statistic    p_value empirical_p
#>   <chr>     <dbl>      <dbl>       <dbl>
#> 1 t          4.60 0.0000120       0.0476
#> 2 bmp        4.95 0.00000296      0.0476
```

With 20 placebo samples a rejection rate of 10% is within noise of 5%
(see `mc_se`), and the actual result is more extreme than every placebo
sample (the smallest possible empirical p-value with 20 samples is
1/21). Use a few hundred samples in a paper.

## 8. Writing it up

A methods paragraph, filled in from the objects above: *We study 200
earnings announcements. Announcements after 16:00 are assigned to the
next trading day. Normal returns come from the market model estimated
over trading days -250 to -21 (at least 120 returns). We report the
cross-sectional t, BMP and Kolari-Pynnonen tests and the generalized
rank test, and regress two-day CARs on SUE with
heteroskedasticity-robust and date-clustered standard errors.* Then: the
attrition table, the news-split table and CAAR figure, the regression
table, volume and volatility, and the robustness checks.

## References

Ball, R., & Brown, P. (1968). An empirical evaluation of accounting
income numbers. *Journal of Accounting Research*, 6(2), 159-178.

Beaver, W. H. (1968). The information content of annual earnings
announcements. *Journal of Accounting Research*, 6, 67-92.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.
