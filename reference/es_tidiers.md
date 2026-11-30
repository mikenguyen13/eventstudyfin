# Tidy and glance methods

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns the
main table of an object as a tibble;
[`glance()`](https://generics.r-lib.org/reference/glance.html) returns a
one-row summary. Both follow the broom conventions.

## Usage

``` r
# S3 method for class 'es_calendar_time'
tidy(x, ...)

# S3 method for class 'es_calendar_time'
glance(x, ...)

# S3 method for class 'es_fit'
tidy(
  x,
  what = c("aar", "car", "ar", "params", "events"),
  window = c(-1L, 1L),
  ...
)

# S3 method for class 'es_fit'
glance(x, ...)

# S3 method for class 'event_study'
tidy(x, ...)

# S3 method for class 'event_study'
glance(x, ...)

# S3 method for class 'es_brown_warner'
tidy(x, ...)
```

## Arguments

- x:

  An `es_fit`, `event_study` or `es_calendar_time` object.

- ...:

  Unused.

- what:

  Which table (for `es_fit`).

- window:

  Window for `what = "car"`.

## Value

A tibble.

## Details

- `tidy(<es_fit>, what = "aar")` (default) AAR/CAAR by relative day;
  `what = "car"` per-event CARs over `window`; `"ar"` abnormal returns;
  `"params"` per-event model parameters; `"events"` the event table with
  status and drop reasons.

- `tidy(<event_study>)` the test results.

- `glance(<es_fit>)`, `glance(<event_study>)` sample sizes, model and
  windows.

## Examples

``` r
es <- event_study(sim_returns, sim_events, market = "mkt")
tidy(es)
#> # A tibble: 7 × 14
#>   test     label measure window window_start window_end     n estimate statistic
#>   <chr>    <chr> <chr>   <chr>         <int>      <int> <int>    <dbl>     <dbl>
#> 1 t        Cros… car     (-1,1)           -1          1    40   0.0186      3.14
#> 2 patell   Pate… car     (-1,1)           -1          1    40   0.0186      3.73
#> 3 bmp      Boeh… car     (-1,1)           -1          1    40   0.0186      3.46
#> 4 kp       Kola… car     (-1,1)           -1          1    40   0.0186      3.45
#> 5 corrado  Corr… car     (-1,1)           -1          1    40   0.0186      3.28
#> 6 gen_sign Gene… car     (-1,1)           -1          1    40   0.0186      2.82
#> 7 grank    Kola… car     (-1,1)           -1          1    40   0.0186      3.12
#> # ℹ 5 more variables: df <dbl>, distribution <chr>, p_value <dbl>,
#> #   alternative <chr>, stars <chr>
glance(es)
#> # A tibble: 1 × 11
#>   model  n_events n_dropped n_firms estimation_window event_window
#>   <chr>     <int>     <int>   <int> <chr>             <chr>       
#> 1 market       40         0      40 (-250,-11)        (-10,10)    
#> # ℹ 5 more variables: median_n_estimation <dbl>, median_sigma <dbl>,
#> #   window <chr>, measure <chr>, caar_window <dbl>
tidy(es$fit, what = "car", window = c(0, 1))
#> # A tibble: 40 × 13
#>    event_id  firm  window_start window_end n_days      car var_car sd_car   scar
#>    <chr>     <chr>        <int>      <int>  <int>    <dbl>   <dbl>  <dbl>  <dbl>
#>  1 F001_201… F001             0          1      2  0.0423  5.06e-4 0.0225  1.88 
#>  2 F002_201… F002             0          1      2 -0.0134  1.53e-3 0.0392 -0.342
#>  3 F003_201… F003             0          1      2  0.00905 3.96e-4 0.0199  0.455
#>  4 F004_201… F004             0          1      2 -0.0149  1.26e-3 0.0356 -0.419
#>  5 F005_201… F005             0          1      2  0.00396 2.14e-4 0.0146  0.271
#>  6 F006_201… F006             0          1      2  0.0141  1.02e-3 0.0320  0.440
#>  7 F007_201… F007             0          1      2  0.0143  1.56e-3 0.0394  0.362
#>  8 F008_201… F008             0          1      2  0.0186  1.60e-3 0.0400  0.466
#>  9 F009_201… F009             0          1      2  0.0174  9.28e-4 0.0305  0.570
#> 10 F010_201… F010             0          1      2  0.00817 6.94e-4 0.0263  0.310
#> # ℹ 30 more rows
#> # ℹ 4 more variables: df <int>, n_estimation <int>, size <dbl>, true_beta <dbl>
```
