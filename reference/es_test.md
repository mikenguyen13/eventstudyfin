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
  benchmark = c("model", "market")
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

- alternative:

  `"two.sided"` (default), `"greater"` or `"less"`.

- measure:

  `"car"` (default) or `"bhar"`.

- benchmark:

  For `measure = "bhar"`: `"model"` or `"market"`; see
  [`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md).

## Value

A tibble with one row per test and window: `test`, `label`, `measure`,
`window`, `window_start`, `window_end`, `n`, `estimate` (mean CAR or
BHAR), `statistic`, `df`, `distribution`, `p_value`, `alternative`,
`stars` (`*` p \< 0.10, `**` p \< 0.05, `***` p \< 0.01).

## Details

Which test? In short: report the cross-sectional `"t"` and `"bmp"` for
short windows; prefer `"kp"` when events cluster in calendar time; add
`"corrado"`, `"gen_sign"` or `"grank"` when returns are fat-tailed or
samples small; use `"skew_adj_t"` for BHARs. See
[`vignette("choosing-a-test", package = "eventstudyfin")`](https://mikenguyen13.github.io/eventstudyfin/articles/choosing-a-test.md).

## See also

Other pipeline:
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md),
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_test(fit, window = c(-1, 1))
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
es_test(fit, test = c("bmp", "kp"), window = list(c(0, 0), c(-1, 1), c(-5, 5)))
#> # A tibble: 6 × 14
#>   test  label    measure window window_start window_end     n estimate statistic
#>   <chr> <chr>    <chr>   <chr>         <int>      <int> <int>    <dbl>     <dbl>
#> 1 bmp   Boehmer… car     (0,0)             0          0    40  0.0166      6.23 
#> 2 kp    Kolari-… car     (0,0)             0          0    40  0.0166      6.21 
#> 3 bmp   Boehmer… car     (-1,1)           -1          1    40  0.0186      3.46 
#> 4 kp    Kolari-… car     (-1,1)           -1          1    40  0.0186      3.45 
#> 5 bmp   Boehmer… car     (-5,5)           -5          5    40  0.00957     0.797
#> 6 kp    Kolari-… car     (-5,5)           -5          5    40  0.00957     0.795
#> # ℹ 5 more variables: df <dbl>, distribution <chr>, p_value <dbl>,
#> #   alternative <chr>, stars <chr>
es_test(fit, measure = "bhar", window = c(0, 10))
#> # A tibble: 3 × 14
#>   test     label measure window window_start window_end     n estimate statistic
#>   <chr>    <chr> <chr>   <chr>         <int>      <int> <int>    <dbl>     <dbl>
#> 1 t        Cros… bhar    (0,10)            0         10    40   0.0274      2.07
#> 2 skew_ad… Skew… bhar    (0,10)            0         10    40   0.0274      2.05
#> 3 sign     Sign  bhar    (0,10)            0         10    40   0.0274      1.26
#> # ℹ 5 more variables: df <dbl>, distribution <chr>, p_value <dbl>,
#> #   alternative <chr>, stars <chr>
```
