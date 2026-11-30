# Build a custom test statistic

Build a custom test statistic

## Usage

``` r
es_test_method(name, fn, measures = "car", label = name, reference = "")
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

- measures:

  Measures the test applies to: `"car"`, `"bhar"` or both.

- label:

  Human-readable label.

- reference:

  Citation string.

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
#> # A tibble: 2 × 14
#>   test     label measure window window_start window_end     n estimate statistic
#>   <chr>    <chr> <chr>   <chr>         <int>      <int> <int>    <dbl>     <dbl>
#> 1 wilcoxon Wilc… car     (-1,1)           -1          1    40   0.0186      3.08
#> 2 bmp      Boeh… car     (-1,1)           -1          1    40   0.0186      3.46
#> # ℹ 5 more variables: df <dbl>, distribution <chr>, p_value <dbl>,
#> #   alternative <chr>, stars <chr>
```
