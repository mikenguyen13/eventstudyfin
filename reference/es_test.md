# Test for abnormal returns

Step three of the pipeline
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
-\>
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
-\> `es_test()`. Runs one or more test statistics (see
[es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md))
on cumulative (`measure = "car"`) or buy-and-hold (`measure = "bhar"`)
abnormal returns over one or more windows.

## Usage

``` r
es_test(
  fit,
  test = NULL,
  window = NULL,
  alternative = c("two.sided", "greater", "less"),
  measure = c("car", "bhar"),
  benchmark = c("model", "market"),
  winsorize = NULL,
  trim = NULL,
  p_adjust = "none"
)
```

## Arguments

- fit:

  An `es_fit` object.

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

- winsorize, trim:

  Optional tail proportion(s) applied to the cross-section of CARs (or
  BHARs) in each window before testing: one number for both tails or
  `c(lower, upper)`. Winsorizing clips values to the percentiles
  (standardised CARs are recomputed from the clipped CARs); trimming
  drops the events. Tests that rank daily abnormal returns (`"corrado"`)
  are unaffected. Daily returns are winsorized in
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  instead.

- p_adjust:

  Multiple-testing adjustment of the p-values across the windows of each
  test, any method of
  [`stats::p.adjust()`](https://rdrr.io/r/stats/p.adjust.html) (e.g.
  `"holm"`, `"BH"`). Default `"none"`. Adjusted values go to
  `p_adjusted`; `stars` then follow them.

## Value

A tibble with one row per test and window: `test`, `window`, `n`,
`estimate` (mean CAR or BHAR), `statistic`, `p_value`, `stars` (`*` p \<
0.10, `**` p \< 0.05, `***` p \< 0.01), then `label`, `measure`,
`window_start`, `window_end`, `df`, `distribution`, `alternative`,
`median` (median CAR or BHAR) and `pct_positive` (share of events with a
positive measure). See
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md)
and
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
for comparison and publication tables.

## Details

Which test? In short: report the cross-sectional `"t"` and `"bmp"` for
short windows; prefer `"kp"` when events cluster in calendar time; add
`"corrado"`, `"gen_sign"` or `"grank"` when returns are fat-tailed or
samples small; use `"skew_adj_t"` for BHARs. See
[`vignette("complete-guide", package = "eventstudyfin")`](https://mikenguyen13.github.io/eventstudyfin/articles/complete-guide.md),
section 6.

## See also

Other pipeline:
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
[`es_event_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_time.md),
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md),
[`es_read_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read_arc.md),
[`es_write_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_write_arc.md),
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_test(fit, window = c(-1, 1))
#> # A tibble: 7 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (-1,1)    40   0.0186      3.14 3.22e-3 ***   Cros… car               -1
#> 2 pate… (-1,1)    40   0.0186      3.73 1.90e-4 ***   Pate… car               -1
#> 3 bmp   (-1,1)    40   0.0186      3.46 1.33e-3 ***   Boeh… car               -1
#> 4 kp    (-1,1)    40   0.0186      3.45 1.37e-3 ***   Kola… car               -1
#> 5 corr… (-1,1)    40   0.0186      3.28 1.05e-3 ***   Corr… car               -1
#> 6 gen_… (-1,1)    40   0.0186      2.82 4.83e-3 ***   Gene… car               -1
#> 7 grank (-1,1)    40   0.0186      3.12 2.04e-3 ***   Kola… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
es_test(fit, test = c("bmp", "kp"), window = list(c(0, 0), c(-1, 1), c(-5, 5)))
#> # A tibble: 6 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 bmp   (0,0)     40  0.0166      6.23  2.46e-7 "***" Boeh… car                0
#> 2 kp    (0,0)     40  0.0166      6.21  2.61e-7 "***" Kola… car                0
#> 3 bmp   (-1,1)    40  0.0186      3.46  1.33e-3 "***" Boeh… car               -1
#> 4 kp    (-1,1)    40  0.0186      3.45  1.37e-3 "***" Kola… car               -1
#> 5 bmp   (-5,5)    40  0.00957     0.797 4.30e-1 ""    Boeh… car               -5
#> 6 kp    (-5,5)    40  0.00957     0.795 4.32e-1 ""    Kola… car               -5
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
es_test(fit, measure = "bhar", window = c(0, 10))
#> # A tibble: 3 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,10)    40   0.0274      2.07  0.0453 "**"  Cros… bhar               0
#> 2 skew… (0,10)    40   0.0274      2.05  0.0405 "**"  Skew… bhar               0
#> 3 sign  (0,10)    40   0.0274      1.26  0.206  ""    Sign  bhar               0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
