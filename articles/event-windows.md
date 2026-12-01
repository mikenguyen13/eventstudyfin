# Event windows

An event study has three kinds of window, all counted in **trading
days** relative to the event (day 0):

- the **estimation window**, where normal returns are estimated (default
  `c(-250, -11)`);
- the **event window**, the span over which abnormal returns are
  computed and plotted (default `c(-10, 10)`);
- one or more **test windows** inside the event window, over which CARs
  are summed and tested (default `c(-1, 1)`).

``` r

library(eventstudyfin)
```

## Choosing the test window

Power falls as the window grows, because each extra day adds variance
but no signal (Brown and Warner 1985). So:

- when the event date is known precisely (earnings, dividends), test
  `(0,0)` or `(0,1)`; `(0,1)` catches announcements after the close;
- when news may arrive a day early or late (press dates, filing dates),
  the three-day `(-1,1)` is the standard;
- wider windows `(-5,5)`, `(-10,10)`, `(-20,20)` check for leakage
  before the event and drift after it; treat them as robustness checks,
  not the main test.

[`es_windows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_windows.md)
returns this standard set, keeping the windows that fit inside your
event window:

``` r

es_windows(c(-20, 20))
#> $`(-1,1)`
#> [1] -1  1
#> 
#> $`(0,1)`
#> [1] 0 1
#> 
#> $`(0,0)`
#> [1] 0 0
#> 
#> $`(-5,5)`
#> [1] -5  5
#> 
#> $`(-10,10)`
#> [1] -10  10
#> 
#> $`(-20,20)`
#> [1] -20  20
es_windows(c(-20, 20), set = "pre_post")   # adds pre-event and post-event windows
#> $`(-1,1)`
#> [1] -1  1
#> 
#> $`(0,1)`
#> [1] 0 1
#> 
#> $`(0,0)`
#> [1] 0 0
#> 
#> $`(-5,5)`
#> [1] -5  5
#> 
#> $`(-10,10)`
#> [1] -10  10
#> 
#> $`(-20,20)`
#> [1] -20  20
#> 
#> $`(-20,-2)`
#> [1] -20  -2
#> 
#> $`(-10,-2)`
#> [1] -10  -2
#> 
#> $`(2,10)`
#> [1]  2 10
#> 
#> $`(2,20)`
#> [1]  2 20
```

A multi-window table on the simulated data (40 events, a 1.5% abnormal
return on day 0):

``` r

d <- es_data(sim_returns, sim_events, market = "mkt",
             estimation_window = c(-250, -21), event_window = c(-20, 20),
             quiet = TRUE)
fit <- es_fit(d, "market")
tt <- es_test(fit, test = c("t", "bmp", "corrado"), window = es_windows(d))
es_table(tt)
#>  Window   N  CAAR (%) Median (%) % positive t       BMP t   Corrado z
#>  (-1,1)   40 1.856    1.645      72.5       3.15*** 3.48*** 3.18***  
#>  (0,1)    40 1.351    1.154      65.0       2.95*** 3.39*** 3.06***  
#>  (0,0)    40 1.659    1.684      85.0       5.89*** 6.22*** 4.95***  
#>  (-5,5)   40 0.977    0.050      52.5       0.83    0.84    0.30     
#>  (-10,10) 40 1.966    0.888      57.5       1.18    1.41    0.96     
#>  (-20,20) 40 3.604    2.078      57.5       1.54    2.03**  1.45     
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

The true effect (1.5% on day 0) is the same in every window that
contains day 0, but the estimate gets noisier and the test statistics
shrink as the window widens: that is the power loss.

``` r

autoplot(fit)
```

![CAAR from day -20 to +20 with a confidence band; a jump on day 0 and a
widening band.](event-windows_files/figure-html/unnamed-chunk-5-1.png)

## Pre-event and post-event windows

Leakage shows up as a significant CAR before day 0; slow incorporation
of news (drift) as a significant CAR after day 1. Test them separately
rather than inside one wide window:

``` r

es_table(es_test(fit, test = c("t", "bmp"),
                 window = list(c(-20, -2), c(-10, -2), c(2, 10), c(2, 20))))
#>  Window   N  CAAR (%) Median (%) % positive t     BMP t
#>  (-20,-2) 40 -1.032   0.014      50.0       -0.58 -0.21
#>  (-10,-2) 40 -1.273   -0.282     50.0       -0.99 -0.68
#>  (2,10)   40 1.383    1.435      52.5       1.18  0.81 
#>  (2,20)   40 2.780    2.305      65.0       1.68  1.58 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

## The estimation window

- **Length.** Longer windows estimate the model more precisely but risk
  structural change; 120 to 250 days is standard (MacKinlay 1997 uses
  250; Brown and Warner 1985 use 239). `min_estimation` (default 100)
  drops events with too few returns.
- **Gap.** Ending the estimation window ten days before the event (the
  default `-11`) keeps pre-event leakage out of the benchmark.
- **Post-event estimation.** For IPOs or events that change risk, a
  post-event window such as `c(11, 250)` is allowed, as long as it does
  not overlap the event window.

The robustness guide shows how to check sensitivity to the length and
the gap.

## Event dates

- Non-trading event dates roll to the next trading day
  (`nontrading_event = "next"`), or to the previous one, or are dropped.
- Announcements after the close belong to the next trading day: store
  date-times and set `after_close = "16:00"`.
- Overlapping events of the same firm are flagged in `$events$overlap`
  (`overlap = "flag"`), or dropped with `overlap = "drop"`.

``` r

d$events[1:3, c("event_id", "event_date", "trading_date", "overlap", "status")]
#> # A tibble: 3 × 5
#>   event_id        event_date trading_date overlap status
#>   <chr>           <date>     <date>       <chr>   <chr> 
#> 1 F001_2016-11-25 2016-11-25 2016-11-25   none    ok    
#> 2 F002_2016-02-05 2016-02-05 2016-02-05   none    ok    
#> 3 F003_2016-06-21 2016-06-21 2016-06-21   none    ok
```

## References

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.
