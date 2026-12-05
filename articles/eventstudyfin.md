# Quick start

An event study asks one question: **did an event move a stock’s price by
more than it would normally have moved?** You estimate each stock’s
normal return before the event, subtract it from the actual return
around the event, and test whether the difference (the *abnormal
return*) is zero.

This page gets you from data to a result in five minutes. For the
theory, every option and every analysis a paper needs, read
[`vignette("complete-guide")`](https://mikenguyen13.github.io/eventstudyfin/articles/complete-guide.md).

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))   # autoplot() uses your theme
```

## 1. Your data: two tables

``` r

head(sim_returns, 3)   # one row per firm and trading day
#> # A tibble: 3 × 10
#>   firm  date            ret      mkt     rf      smb       hml      rmw      cma
#>   <chr> <date>        <dbl>    <dbl>  <dbl>    <dbl>     <dbl>    <dbl>    <dbl>
#> 1 F001  2015-11-27 -0.00265 -0.00109 0.0001 0.00144  -0.00673   5.05e-3  1.48e-4
#> 2 F001  2015-11-30  0.00525  0.00954 0.0001 0.00603   0.00107  -1.23e-4 -4.12e-3
#> 3 F001  2015-12-01  0.00707 -0.00408 0.0001 0.000509 -0.000504  4.97e-5  6.14e-4
#> # ℹ 1 more variable: umd <dbl>
head(sim_events, 3)    # one row per event
#> # A tibble: 3 × 4
#>   firm  event_date  size true_beta
#>   <chr> <date>     <dbl>     <dbl>
#> 1 F001  2016-11-25  5.81     0.679
#> 2 F002  2016-02-05  6.02     1.27 
#> 3 F003  2016-06-21  8.2      1.32
```

- `returns`: firm id, date, the firm’s **simple return in decimals**
  (0.01 = 1%), and the market return.
- `events`: firm id and event date. Any other columns (here `size`) are
  kept and can be used later.

## 2. One call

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

Read the output as: across 40 events, the CAAR line is the average
cumulative abnormal return from the day before to the day after the
event, and each row below it is a different test of whether that average
is zero.

``` r

autoplot(es)
```

![Cumulative average abnormal return by trading day around the event,
with a confidence band; it jumps on day
0.](eventstudyfin_files/figure-html/unnamed-chunk-5-1.png)

## 3. The same thing in three steps

[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
is shorthand for three steps. Use the steps when you want to change one
thing without redoing the rest.

``` r

d   <- es_data(sim_returns, sim_events, market = "mkt")  # build windows, check data
fit <- es_fit(d, model = "market")                       # estimate normal returns
es_test(fit, window = list(c(0, 0), c(-1, 1)))           # test abnormal returns
#> # A tibble: 14 × 16
#>    test     window     n estimate statistic      p_value stars label     measure
#>    <chr>    <chr>  <int>    <dbl>     <dbl>        <dbl> <chr> <chr>     <chr>  
#>  1 t        (0,0)     40   0.0166      5.91 0.000000690  ***   Cross-se… car    
#>  2 patell   (0,0)     40   0.0166      5.48 0.0000000418 ***   Patell s… car    
#>  3 bmp      (0,0)     40   0.0166      6.23 0.000000246  ***   Boehmer-… car    
#>  4 kp       (0,0)     40   0.0166      6.21 0.000000261  ***   Kolari-P… car    
#>  5 corrado  (0,0)     40   0.0166      5.04 0.000000472  ***   Corrado … car    
#>  6 gen_sign (0,0)     40   0.0166      4.40 0.0000108    ***   Generali… car    
#>  7 grank    (0,0)     40   0.0166      5.54 0.0000000807 ***   Kolari-P… car    
#>  8 t        (-1,1)    40   0.0186      3.14 0.00322      ***   Cross-se… car    
#>  9 patell   (-1,1)    40   0.0186      3.73 0.000190     ***   Patell s… car    
#> 10 bmp      (-1,1)    40   0.0186      3.46 0.00133      ***   Boehmer-… car    
#> 11 kp       (-1,1)    40   0.0186      3.45 0.00137      ***   Kolari-P… car    
#> 12 corrado  (-1,1)    40   0.0186      3.28 0.00105      ***   Corrado … car    
#> 13 gen_sign (-1,1)    40   0.0186      2.82 0.00483      ***   Generali… car    
#> 14 grank    (-1,1)    40   0.0186      3.12 0.00204      ***   Kolari-P… car    
#> # ℹ 7 more variables: window_start <int>, window_end <int>, df <dbl>,
#> #   distribution <chr>, alternative <chr>, median <dbl>, pct_positive <dbl>
```

## 4. The numbers you will want

``` r

es_car(fit, c(-1, 1))          # one CAR per event, with event columns attached
#> # A tibble: 40 × 14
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
#> # ℹ 5 more variables: df <int>, n_estimation <int>, size <dbl>,
#> #   true_beta <dbl>, p_value <dbl>
es_aar(fit)                    # average abnormal return by day
#> # A tibble: 21 × 14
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
#> # ℹ 5 more variables: caar <dbl>, caar_se <dbl>, caar_low <dbl>,
#> #   caar_high <dbl>, band <chr>
```

Which firms reacted more? Regress CARs on event characteristics:

``` r

es_cross_section(fit, car ~ size, window = c(-1, 1))
#> <es_cross_section> CAR(-1,1) on 40 events: OLS, HC3 standard errors
#>  term        estimate std_error t    p_value sig
#>  (Intercept) 0.00663  0.04051   0.16 0.871      
#>  size        0.00165  0.00569   0.29 0.773      
#>   R-squared 0.004, adjusted -0.023; largest VIF 1.0 (size)
```

A table for the paper (also `format = "latex"`, `"markdown"` or `"gt"`):

``` r

es_table(es_test(fit, test = c("t", "bmp", "corrado"), window = es_windows(d)))
#>  Window   N  CAAR (%) Median (%) % positive t       BMP t   Corrado z
#>  (-1,1)   40 1.855    1.591      72.5       3.14*** 3.46*** 3.28***  
#>  (0,1)    40 1.346    1.095      65.0       2.94*** 3.38*** 3.13***  
#>  (0,0)    40 1.659    1.692      85.0       5.91*** 6.23*** 5.04***  
#>  (-5,5)   40 0.957    -0.299     45.0       0.82    0.80    0.37     
#>  (-10,10) 40 1.935    1.357      57.5       1.17    1.36    1.06     
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

## 5. Defaults, in one line each

| Choice | Default | Change with |
|----|----|----|
| Estimation window | trading days -250 to -11 | `es_data(estimation_window = )` |
| Event window | -10 to +10 | `es_data(event_window = )` |
| Model | market model | `es_fit(model = "ff3")`, see [`es_list_models()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_models.md) |
| Tests | t, BMP, Kolari-Pynnonen, rank, sign | `es_test(test = )`, see [`es_list_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_tests.md) |
| Test window | -1 to +1 | `es_test(window = )` |

Nothing is dropped silently: `es_attrition(d)` lists every event removed
and why.

## Next

- [`vignette("complete-guide")`](https://mikenguyen13.github.io/eventstudyfin/articles/complete-guide.md):
  the full method, written like a paper. Design, models, inference,
  dollar value created, heterogeneity, mechanisms, causal estimators,
  robustness, long horizons, reporting and data sources.
- [`?es_data`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
  [`?es_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md),
  [`?es_tests`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md):
  every option, with citations.
