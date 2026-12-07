# Build a custom expected-return model

Wraps any estimation routine as an `es_model` usable by
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md).

## Usage

``` r
es_model(
  name,
  fit,
  predict,
  requires = character(),
  forecast_cov = NULL,
  label = name,
  reference = ""
)
```

## Arguments

- name:

  Short, unique name.

- fit:

  `function(data)` called once per event on the estimation window rows
  (a data frame with columns `ret` and every role in `requires`,
  complete cases only). Must return a list with elements `coef` (named
  numeric, may be empty), `sigma` (residual standard deviation), `df`
  (residual degrees of freedom) and `residuals` (one per row of `data`).
  Optionally `params`, a named list of scalars reported as extra columns
  of `fit$params`. Any other elements are kept and passed to `predict`.

- predict:

  `function(fitted, newdata)` returning expected returns for the rows of
  `newdata` (event-window rows).

- requires:

  Character vector of roles the model needs.

- forecast_cov:

  Optional `function(fitted, newdata)` returning the \\L \times L\\
  matrix \\C\\ such that \\Cov(AR) = \sigma^2 C\\ over the event-window
  rows. Defaults to the identity (no estimation-error correction).

- label:

  Human-readable label.

- reference:

  Citation string.

## Value

An `es_model` object.

## See also

Other models:
[`es_beta_path()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_beta_path.md),
[`es_char_benchmark()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_char_benchmark.md),
[`es_control_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md),
[`es_factor_roles()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factor_roles.md),
[`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md),
[`es_list_models()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_models.md),
[`es_model_world()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_world.md),
[`es_model_zoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_zoo.md),
[`es_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md),
[`es_models_extra`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md),
[`es_models_tv`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)

## Examples

``` r
# Median-adjusted returns: expected return = estimation-window median
median_model <- es_model(
  "median",
  fit = function(data) {
    m <- stats::median(data$ret)
    e <- data$ret - m
    list(
      coef = c(median = m), sigma = stats::sd(e), df = nrow(data) - 1,
      residuals = e
    )
  },
  predict = function(fitted, newdata) {
    rep(fitted$coef[["median"]], nrow(newdata))
  }
)
d <- es_data(sim_returns, sim_events, market = "mkt")
fit <- es_fit(d, model = median_model)
```
