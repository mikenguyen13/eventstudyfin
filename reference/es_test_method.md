# Build a custom test statistic

Build a custom test statistic

## Usage

``` r
es_test_method(
  name,
  fn,
  measures = "car",
  label = name,
  reference = "",
  weighted = FALSE
)
```

## Arguments

- name:

  Short, unique name.

- fn:

  `function(ctx)` returning a list with `statistic`, `distribution`
  (`"normal"` or `"t"`) and, for `"t"`, `df`. Optionally `estimate`
  (defaults to the mean of `ctx$values`) and `n`. `ctx` is a list with:

  values

  :   numeric vector of the measure per event (CARs or BHARs).

  table

  :   the full per-event tibble from
      [`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
      or
      [`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md).

  ar

  :   `fit$ar`: abnormal returns and residuals for all windows.

  window

  :   the test window `c(start, end)`.

  measure

  :   `"car"` or `"bhar"`.

  fit

  :   the `es_fit` object.

  weights

  :   only when
      [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
      is called with `weights`: the event weights, aligned with `values`
      and summing to one.

- measures:

  Measures the test applies to: `"car"`, `"bhar"` or both.

- label:

  Human-readable label.

- reference:

  Citation string.

- weighted:

  Does `fn` use `ctx$weights`? Default `FALSE`, and
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
  then refuses `weights` for this test instead of ignoring them.

## Value

An `es_test_method` object.

## See also

Other extending:
[`es_register_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_register_model.md)

## Examples

``` r
# Wilcoxon signed-rank test on CARs, normal approximation
wilcoxon <- es_test_method("wilcoxon", function(ctx) {
  x <- ctx$values
  n <- length(x)
  w <- sum(rank(abs(x))[x > 0])
  z <- (w - n * (n + 1) / 4) / sqrt(n * (n + 1) * (2 * n + 1) / 24)
  list(statistic = z, distribution = "normal")
}, measures = c("car", "bhar"), label = "Wilcoxon signed-rank")
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_test(fit, test = list(wilcoxon, "bmp"))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 wilc… (-1,1)    40   0.0186      3.08 0.00208 ***   Wilc… car               -1
#> 2 bmp   (-1,1)    40   0.0186      3.46 0.00133 ***   Boeh… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
