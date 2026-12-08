# Run a complete finance event study in one call

`event_study()` is a convenience front door that runs
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
-\>
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
-\>
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
and bundles the results. It takes exactly the same arguments as those
functions, so moving from the one-liner to the step-by-step pipeline
never requires renaming anything.

## Usage

``` r
event_study(
  returns,
  events = NULL,
  ...,
  model = "market",
  test = NULL,
  window = NULL,
  alternative = c("two.sided", "greater", "less"),
  measure = c("car", "bhar"),
  benchmark = c("model", "market"),
  quiet = FALSE
)
```

## Arguments

- returns:

  Data frame of returns in long format.

- events:

  Data frame of events (calendar layout) with columns `firm` and
  `event_date`; extra columns (e.g. firm characteristics) are kept and
  carried into
  [`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  output. `NULL` for the event-time layout.

- ...:

  Further arguments passed to
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  (e.g. `market`, `rf`, `factors`, `estimation_window`, `event_window`,
  `min_estimation`).

- model:

  Expected-return model (name or `es_model`). Default `"market"`.

- test:

  Character vector of test names, an `es_test_method`, or a list mixing
  both. Default:
  [`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md)
  for the measure.

- window:

  A window `c(start, end)` inside the event window, or a list of
  windows. Default (`NULL`): `c(-1, 1)` for CARs, the conventional
  three-day announcement window; for BHARs the post-event part of the
  event window, as in
  [`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md).
  `"daily"` tests every day of the event window on its own (the AAR
  tests), `"cumulative"` every window from the start of the event window
  to each day (the CAAR path).

- alternative:

  `"two.sided"` (default), `"greater"` or `"less"`.

- measure:

  `"car"` (default) or `"bhar"`.

- benchmark:

  For `measure = "bhar"`: `"model"` or `"market"`; see
  [`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md).

- quiet:

  If `TRUE`, suppress the message that summarises dropped events.

## Value

An object of class `event_study`: a list with `data` (`es_data`), `fit`
(`es_fit`), `tests` (tibble from
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)),
`aar` (tibble from
[`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)),
`car` (tibble from
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
for the first window), `bhar` (tibble from
[`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
when `measure = "bhar"`, else `NULL`), `measure` and `window`.

## Details

**Why a pipeline plus a front door?** Each step returns an inspectable
object (which events were dropped and why, the fitted parameters, the
abnormal returns), and each step can be swapped: re-fit the same data
with another model, or re-test the same fit with other windows, without
rebuilding anything. The front door is for the common case.

## See also

Other pipeline:
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md),
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
[`es_event_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_time.md),
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md),
[`es_read_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read_arc.md),
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`es_write_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_write_arc.md)

## Examples

``` r
es <- event_study(sim_returns, sim_events,
  market = "mkt",
  model = "market", window = c(-1, 1)
)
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
summary(es)
#> Event study summary: model `market`, 40 events (40 firms), 0 dropped
#> Estimation window (-250,-11), event window (-10,10)
#> 
#> Model parameters across events:
#>     parameter      mean        min        q25    median       q75       max
#>  n_estimation 2.400e+02 240.000000  2.400e+02 2.400e+02 2.400e+02 2.400e+02
#>            df 2.380e+02 238.000000  2.380e+02 2.380e+02 2.380e+02 2.380e+02
#>         sigma 1.997e-02   0.010250  1.447e-02 1.922e-02 2.568e-02 2.934e-02
#>         alpha 2.196e-05  -0.002798 -5.054e-04 6.607e-06 6.265e-04 2.526e-03
#>   beta_market 9.248e-01   0.272800  6.698e-01 8.829e-01 1.237e+00 1.590e+00
#> 
#> Average abnormal returns:
#>  event_time  n        aar     t       caar  caar_low caar_high
#>         -10 40  0.0007367  0.23  0.0007367 -0.005821  0.007294
#>          -9 40  0.0011530  0.39  0.0018890 -0.006891  0.010670
#>          -8 40 -0.0047700 -1.34 -0.0028810 -0.015720  0.009961
#>          -7 40  0.0011740  0.36 -0.0017070 -0.014930  0.011520
#>          -6 40  0.0006612  0.20 -0.0010460 -0.017070  0.014970
#>          -5 40 -0.0071820 -2.26 -0.0082280 -0.027520  0.011060
#>          -4 40 -0.0021480 -0.61 -0.0103800 -0.033410  0.012660
#>          -3 40 -0.0041160 -1.34 -0.0144900 -0.038050  0.009066
#>          -2 40  0.0015750  0.42 -0.0129200 -0.038850  0.013010
#>          -1 40  0.0050980  1.40 -0.0078190 -0.034120  0.018480
#>           0 40  0.0165900  5.91  0.0087700 -0.018610  0.036150
#>           1 40 -0.0031340 -0.91  0.0056360 -0.021090  0.032360
#>           2 40  0.0003139  0.10  0.0059500 -0.022110  0.034010
#>           3 40  0.0027300  0.83  0.0086810 -0.022430  0.039790
#>           4 40  0.0012060  0.30  0.0098870 -0.019340  0.039110
#>           5 40 -0.0013650 -0.42  0.0085210 -0.020380  0.037420
#>           6 40 -0.0005508 -0.20  0.0079710 -0.021720  0.037660
#>           7 40  0.0047560  1.65  0.0127300 -0.017540  0.043000
#>           8 40  0.0041210  0.90  0.0168500 -0.013230  0.046920
#>           9 40  0.0047820  1.21  0.0216300 -0.008207  0.051460
#>          10 40 -0.0022780 -0.62  0.0193500 -0.014170  0.052870
#> 
#> Tests:
#>      test window  n estimate statistic p_value stars
#>         t (-1,1) 40  0.01855     3.139 0.00322   ***
#>    patell (-1,1) 40  0.01855     3.732 0.00019   ***
#>       bmp (-1,1) 40  0.01855     3.459 0.00133   ***
#>        kp (-1,1) 40  0.01855     3.448 0.00137   ***
#>   corrado (-1,1) 40  0.01855     3.276 0.00105   ***
#>  gen_sign (-1,1) 40  0.01855     2.818 0.00483   ***
#>     grank (-1,1) 40  0.01855     3.118 0.00204   ***
tidy(es)
#> # A tibble: 7 × 17
#>   term     estimate std.error statistic p.value test  window     n label measure
#>   <chr>       <dbl>     <dbl>     <dbl>   <dbl> <chr> <chr>  <int> <chr> <chr>  
#> 1 t (-1,1)   0.0186   0.00591      3.14 3.22e-3 t     (-1,1)    40 Cros… car    
#> 2 patell …   0.0186   0.00497      3.73 1.90e-4 pate… (-1,1)    40 Pate… car    
#> 3 bmp (-1…   0.0186   0.00536      3.46 1.33e-3 bmp   (-1,1)    40 Boeh… car    
#> 4 kp (-1,…   0.0186   0.00538      3.45 1.37e-3 kp    (-1,1)    40 Kola… car    
#> 5 corrado…   0.0186   0.00566      3.28 1.05e-3 corr… (-1,1)    40 Corr… car    
#> 6 gen_sig…   0.0186   0.00658      2.82 4.83e-3 gen_… (-1,1)    40 Gene… car    
#> 7 grank (…   0.0186   0.00595      3.12 2.04e-3 grank (-1,1)    40 Kola… car    
#> # ℹ 7 more variables: window_start <int>, window_end <int>, df <dbl>,
#> #   distribution <chr>, alternative <chr>, median <dbl>, pct_positive <dbl>
autoplot(es)
```
