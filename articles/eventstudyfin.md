# Getting started with eventstudyfin

A finance event study asks whether an event (an earnings announcement, a
merger bid, a regulatory change) moved stock prices by more than they
would normally have moved. You estimate each stock’s *normal* (expected)
return on a quiet **estimation window**, measure the **abnormal return**
(actual minus expected) in the **event window** around the event,
aggregate across events, and test whether the average is different from
zero (Fama, Fisher, Jensen and Roll 1969; Brown and Warner 1985;
MacKinlay 1997).

``` r

library(eventstudyfin)
```

## The data you need

Two tables in long format:

- `returns`: one row per firm and trading date, with the firm’s **simple
  return in decimals** (0.01 = 1%) and the market return (and any
  factors).
- `events`: one row per event, with the firm id and the event date.

The package ships simulated examples:

``` r

head(sim_returns)
#> # A tibble: 6 × 10
#>   firm  date            ret      mkt     rf       smb      hml      rmw      cma
#>   <chr> <date>        <dbl>    <dbl>  <dbl>     <dbl>    <dbl>    <dbl>    <dbl>
#> 1 F001  2015-11-27 -0.00265 -0.00109 0.0001  0.00144  -6.73e-3  5.05e-3  1.48e-4
#> 2 F001  2015-11-30  0.00525  0.00954 0.0001  0.00603   1.07e-3 -1.23e-4 -4.12e-3
#> 3 F001  2015-12-01  0.00707 -0.00408 0.0001  0.000509 -5.04e-4  4.97e-5  6.14e-4
#> 4 F001  2015-12-02 -0.00259  0.00191 0.0001  0.00212  -1.96e-3  8.25e-3  1.69e-3
#> 5 F001  2015-12-03  0.0178  -0.0101  0.0001 -0.00677  -1.65e-3 -2.14e-3  4.82e-3
#> 6 F001  2015-12-04 -0.00871 -0.00803 0.0001 -0.00572   8.65e-3 -5.31e-3 -3.24e-3
#> # ℹ 1 more variable: umd <dbl>
head(sim_events)
#> # A tibble: 6 × 4
#>   firm  event_date  size true_beta
#>   <chr> <date>     <dbl>     <dbl>
#> 1 F001  2016-11-25  5.81     0.679
#> 2 F002  2016-02-05  6.02     1.27 
#> 3 F003  2016-06-21  8.2      1.32 
#> 4 F004  2016-10-11  8.86     1.46 
#> 5 F005  2016-08-18  5.92     1.35 
#> 6 F006  2016-06-13  7.09     0.551
```

## One call

``` r

es <- event_study(sim_returns, sim_events, market = "mkt",
                  model = "market", window = c(-1, 1))
es
#> <event_study> 40 events, Market model
#>   Estimation (-250,-11), event window (-10,10)
#>   CAAR(-1,1) = 0.0186 (1.86%), median CAR = 0.0159, 72% positive
#> 
#>  test     window statistic p_value sig
#>  t        (-1,1) 3.139     0.00322 ***
#>  patell   (-1,1) 3.732     0.00019 ***
#>  bmp      (-1,1) 3.459     0.00133 ***
#>  kp       (-1,1) 3.448     0.00137 ***
#>  corrado  (-1,1) 3.276     0.00105 ***
#>  gen_sign (-1,1) 2.818     0.00483 ***
#>  grank    (-1,1) 3.118     0.00204 ***
```

[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
used the defaults documented in
[`?es_data`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md):
an estimation window of trading days -250 to -11, an event window of -10
to +10, at least 100 estimation observations, the market model, and a
battery of tests on the three-day CAR(-1, +1).

``` r

autoplot(es)
```

![Cumulative average abnormal return by trading day around the event,
with a confidence band; it jumps on day
0.](eventstudyfin_files/figure-html/unnamed-chunk-5-1.png)

## The same thing, step by step

[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
is three composable steps. Each returns an object you can inspect, and
each step can be swapped without redoing the others.

``` r

d <- es_data(sim_returns, sim_events, market = "mkt",
             estimation_window = c(-250, -11), event_window = c(-10, 10))
d
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            40 usable of 40 (40 firms)
#>   Estimation window: (-250,-11), min 100 obs
#>   Event window:      (-10,10)
#>   Returns:           simple
#>   Roles available:   market
#>   Trading calendar:  568 days, 2015-01-02 to 2017-03-07

fit <- es_fit(d, model = "market")
fit
#> <es_fit> Market model, 40 events
#>   Estimation window: (-250,-11); event window: (-10,10)
#>   Median estimation obs: 240; median sigma: 0.0192
#>   AAR(0) = 0.01659 (t = 5.91); CAAR(-10,10) = 0.01935
#>   Next: es_test(fit, window = c(-1, 1)), es_car(), es_aar(), autoplot()

es_test(fit, test = c("t", "bmp", "kp"),
        window = list(c(0, 0), c(-1, 1), c(0, 5)))
#> # A tibble: 9 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,0)     40   0.0166      5.91 6.90e-7 ***   Cros… car                0
#> 2 bmp   (0,0)     40   0.0166      6.23 2.46e-7 ***   Boeh… car                0
#> 3 kp    (0,0)     40   0.0166      6.21 2.61e-7 ***   Kola… car                0
#> 4 t     (-1,1)    40   0.0186      3.14 3.22e-3 ***   Cros… car               -1
#> 5 bmp   (-1,1)    40   0.0186      3.46 1.33e-3 ***   Boeh… car               -1
#> 6 kp    (-1,1)    40   0.0186      3.45 1.37e-3 ***   Kola… car               -1
#> 7 t     (0,5)     40   0.0163      1.77 8.41e-2 *     Cros… car                0
#> 8 bmp   (0,5)     40   0.0163      1.72 9.28e-2 *     Boeh… car                0
#> 9 kp    (0,5)     40   0.0163      1.72 9.38e-2 *     Kola… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

Tidy outputs for your own tables and plots:

``` r

es_aar(fit)              # AAR and CAAR by day, with confidence bands
#> # A tibble: 21 × 13
#>    event_time     n       aar     sd      se      t p_value conf_low conf_high
#>         <int> <int>     <dbl>  <dbl>   <dbl>  <dbl>   <dbl>    <dbl>     <dbl>
#>  1        -10    40  0.000737 0.0205 0.00324  0.227  0.821  -0.00582  0.00729 
#>  2         -9    40  0.00115  0.0186 0.00294  0.392  0.697  -0.00479  0.00710 
#>  3         -8    40 -0.00477  0.0224 0.00355 -1.34   0.187  -0.0119   0.00241 
#>  4         -7    40  0.00117  0.0204 0.00323  0.363  0.718  -0.00536  0.00771 
#>  5         -6    40  0.000661 0.0214 0.00338  0.196  0.846  -0.00618  0.00750 
#>  6         -5    40 -0.00718  0.0201 0.00318 -2.26   0.0298 -0.0136  -0.000740
#>  7         -4    40 -0.00215  0.0224 0.00354 -0.607  0.547  -0.00930  0.00501 
#>  8         -3    40 -0.00412  0.0195 0.00308 -1.34   0.189  -0.0103   0.00211 
#>  9         -2    40  0.00157  0.0240 0.00379  0.415  0.680  -0.00610  0.00925 
#> 10         -1    40  0.00510  0.0230 0.00364  1.40   0.169  -0.00226  0.0125  
#> # ℹ 11 more rows
#> # ℹ 4 more variables: caar <dbl>, caar_se <dbl>, caar_low <dbl>,
#> #   caar_high <dbl>
es_car(fit, c(-1, 1))    # one row per event, plus event covariates
#> # A tibble: 40 × 13
#>    event_id  firm  window_start window_end n_days     car var_car sd_car    scar
#>    <chr>     <chr>        <int>      <int>  <int>   <dbl>   <dbl>  <dbl>   <dbl>
#>  1 F001_201… F001            -1          1      3 5.56e-2 7.58e-4 0.0275 2.02   
#>  2 F002_201… F002            -1          1      3 3.41e-2 2.31e-3 0.0481 0.710  
#>  3 F003_201… F003            -1          1      3 6.95e-3 5.98e-4 0.0245 0.284  
#>  4 F004_201… F004            -1          1      3 1.31e-2 1.88e-3 0.0434 0.301  
#>  5 F005_201… F005            -1          1      3 3.84e-2 3.24e-4 0.0180 2.13   
#>  6 F006_201… F006            -1          1      3 2.41e-2 1.54e-3 0.0393 0.613  
#>  7 F007_201… F007            -1          1      3 3.87e-4 2.35e-3 0.0484 0.00799
#>  8 F008_201… F008            -1          1      3 4.80e-2 2.41e-3 0.0491 0.977  
#>  9 F009_201… F009            -1          1      3 3.95e-2 1.40e-3 0.0374 1.06   
#> 10 F010_201… F010            -1          1      3 2.91e-3 1.04e-3 0.0323 0.0900 
#> # ℹ 30 more rows
#> # ℹ 4 more variables: df <int>, n_estimation <int>, size <dbl>, true_beta <dbl>
es_bhar(fit, c(0, 10))   # buy-and-hold abnormal returns
#> # A tibble: 40 × 10
#>    event_id   firm  window_start window_end n_days     bhr benchmark_bhr    bhar
#>    <chr>      <chr>        <int>      <int>  <int>   <dbl>         <dbl>   <dbl>
#>  1 F001_2016… F001             0         10     11  0.0949       0.00208  0.0928
#>  2 F002_2016… F002             0         10     11 -0.0749      -0.0282  -0.0467
#>  3 F003_2016… F003             0         10     11 -0.0552       0.00875 -0.0639
#>  4 F004_2016… F004             0         10     11  0.201        0.104    0.0976
#>  5 F005_2016… F005             0         10     11 -0.0284      -0.0833   0.0549
#>  6 F006_2016… F006             0         10     11  0.118       -0.0317   0.150 
#>  7 F007_2016… F007             0         10     11  0.0438      -0.0100   0.0538
#>  8 F008_2016… F008             0         10     11  0.185        0.00800  0.177 
#>  9 F009_2016… F009             0         10     11 -0.0567       0.0241  -0.0808
#> 10 F010_2016… F010             0         10     11 -0.0189       0.0489  -0.0679
#> # ℹ 30 more rows
#> # ℹ 2 more variables: size <dbl>, true_beta <dbl>
```

Event covariates (here `size`) travel with the CARs, so a
cross-sectional regression is one line:

``` r

car <- es_car(fit, c(-1, 1))
summary(lm(car ~ size, data = car))
#> 
#> Call:
#> lm(formula = car ~ size, data = car)
#> 
#> Residuals:
#>       Min        1Q    Median        3Q       Max 
#> -0.104449 -0.018501 -0.003619  0.025717  0.085492 
#> 
#> Coefficients:
#>             Estimate Std. Error t value Pr(>|t|)
#> (Intercept) 0.006627   0.032596   0.203    0.840
#> size        0.001651   0.004436   0.372    0.712
#> 
#> Residual standard error: 0.0378 on 38 degrees of freedom
#> Multiple R-squared:  0.003633,   Adjusted R-squared:  -0.02259 
#> F-statistic: 0.1385 on 1 and 38 DF,  p-value: 0.7118
```

## Which events were used?

Nothing is dropped silently.
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
and
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
print a one-line message and record a reason for every dropped event:

``` r

ev <- sim_events
ev$firm[1] <- "NOT_A_FIRM"
d2 <- es_data(sim_returns, ev, market = "mkt")
#> Dropped 1 of 40 events (firm not found in returns: 1). See `$events` for details.
d2$events[d2$events$status == "dropped", c("event_id", "reason")]
#> # A tibble: 1 × 2
#>   event_id              reason                   
#>   <chr>                 <chr>                    
#> 1 NOT_A_FIRM_2016-11-25 firm not found in returns
```

Errors say what to fix:

``` r

es_fit(d, model = "ff3")
#> Error:
#> ! Model `ff3` needs roles `mktrf`, `smb`, `hml`, `rf`, but the data only provide `market`.
#> i Fix: Supply `rf = "<risk-free column>"` and `mktrf` (from `market` and `rf`, or `factors = c(mktrf = "Mkt-RF")`) and `factors = c(smb = "<column>", hml = "<column>")` in es_data().
```

## Factor models

Give
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
the risk-free rate and factor columns, either on the `returns` rows or
in a separate date-level table:

``` r

d_ff <- es_data(sim_returns[c("firm", "date", "ret")], sim_events,
                market_data = sim_factors, market = "mkt", rf = "rf",
                factors = c(smb = "smb", hml = "hml", rmw = "rmw",
                            cma = "cma", umd = "umd"))
fit_ff3 <- es_fit(d_ff, model = "ff3")
es_test(fit_ff3, test = c("t", "bmp"))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (-1,1)    40   0.0183      3.07 0.00385 ***   Cros… car               -1
#> 2 bmp   (-1,1)    40   0.0183      3.43 0.00143 ***   Boeh… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

## Where next

- [`vignette("choosing-a-model")`](https://mikenguyen13.github.io/eventstudyfin/articles/choosing-a-model.md):
  which expected-return model and why.
- [`vignette("choosing-a-test")`](https://mikenguyen13.github.io/eventstudyfin/articles/choosing-a-test.md):
  which test statistic for which problem.
- [`vignette("extending")`](https://mikenguyen13.github.io/eventstudyfin/articles/extending.md):
  your own models and tests.
- [`vignette("building-on-eventstudyfin")`](https://mikenguyen13.github.io/eventstudyfin/articles/building-on-eventstudyfin.md):
  data-source adapters and downstream packages.
- [`vignette("vietnam")`](https://mikenguyen13.github.io/eventstudyfin/articles/vietnam.md):
  a Vietnamese event study with locally built factors.
- [`vignette("us-data-sources")`](https://mikenguyen13.github.io/eventstudyfin/articles/us-data-sources.md):
  CRSP, the Kenneth French library and Yahoo.
- [`vignette("validation")`](https://mikenguyen13.github.io/eventstudyfin/articles/validation.md):
  how the package is checked (hand computations, `estudy2` reference
  values, size and power simulations).

## References

Brown, S. J., and Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Fama, E. F., Fisher, L., Jensen, M. C., and Roll, R. (1969). The
adjustment of stock prices to new information. *International Economic
Review*, 10(1), 1-21.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.
