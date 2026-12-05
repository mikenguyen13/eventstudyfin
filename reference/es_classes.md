# eventstudyfin S3 classes: stable fields and extension rules

Downstream packages may build on the objects eventstudyfin returns. The
fields listed here are part of the public API: within a major version
they are never removed, renamed or changed in type (new fields may be
added). Fields not listed are internal and may change.

## Usage

``` r
is_es_data(x)

is_es_fit(x)

is_event_study(x)

is_es_model(x)

is_es_test_method(x)

is_es_source(x)

validate_es_data(x)

validate_es_fit(x)
```

## Arguments

- x:

  An object.

## Value

`is_*()` return `TRUE`/`FALSE`. `validate_*()` return `x` invisibly or
raise an `eventstudyfin_error_class` error naming the missing fields or
columns.

## Details

|  |  |  |
|----|----|----|
| class | created by | stable fields |
| `es_data` | [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md) | `panel`, `events`, `spec`, `calendar` |
| `es_fit` | [`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md) | `ar`, `params`, `events`, `model`, `cov`, `spec` |
| `event_study` | [`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md) | `data`, `fit`, `tests`, `aar`, `car`, `window` |
| `es_calendar_time` | [`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md) | `coef`, `portfolio`, `model`, `window`, `sigma`, `r_squared`, `n_days` |
| `es_brown_warner` | [`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md) | `summary`, `raw`, `settings` |
| `es_model` | [`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md), [`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md) | `name`, `label`, `fit`, `predict`, `requires`, `forecast_cov`, `reference` |
| `es_test_method` | [`es_test_method()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_method.md) | `name`, `label`, `fn`, `measures`, `reference` |
| `es_source` | [`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md) | `name`, `label`, `fetch`, `description`, `version`, `contract` |

Column sets of the tibbles (`panel`, `ar`, `params`, ...) are documented
on the functions that create them; columns are only ever added.

**Extending.** To add behaviour, *prepend* a class and keep the object's
fields, e.g. `class(fit) <- c("my_fit", class(fit))`, then write methods
for `my_fit`; all eventstudyfin code tests classes with
[`inherits()`](https://rdrr.io/r/base/class.html), so subclasses keep
working with
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) and friends.
Call `validate_es_fit()` (etc.) in your constructor to check that an
object still satisfies the contract.

## See also

Other contract:
[`es_check_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_source.md),
[`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md),
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md),
[`es_validate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_validate.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
is_es_fit(fit)
#> [1] TRUE
validate_es_fit(fit)

# A downstream subclass keeps working with every eventstudyfin function
class(fit) <- c("my_fit", class(fit))
es_test(fit, test = "bmp")
#> # A tibble: 1 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 bmp   (-1,1)    40   0.0186      3.46 0.00133 ***   Boeh… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
