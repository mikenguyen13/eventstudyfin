# Build an OLS factor model

Creates an `es_model` for any linear factor model estimated by OLS on
the estimation window: \$\$R\_{it} - \[R\_{ft}\] - \[O_t\] = \alpha_i +
\sum_k \beta\_{ik} F\_{kt} + \varepsilon\_{it}\$\$ where \\R\_{ft}\\ is
subtracted when `excess = TRUE` and \\O_t\\ is an optional `offset` role
with coefficient fixed at one. The expected return in the event window
is the fitted value plus `rf` and the offset.

## Usage

``` r
es_linear_model(
  name,
  regressors = character(),
  intercept = TRUE,
  excess = FALSE,
  offset = NULL,
  label = name,
  reference = ""
)
```

## Arguments

- name:

  Short, unique name (used in output and the registry).

- regressors:

  Character vector of roles used as regressors. Roles come from
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  (`market`, `mktrf`, `smb`, ..., or any factor name you supplied).

- intercept:

  Estimate an intercept (\\\alpha_i\\)?

- excess:

  Model returns in excess of the `rf` role?

- offset:

  Optional role added to expected returns with coefficient one (e.g.
  `"market"` for the market-adjusted model).

- label:

  Human-readable label.

- reference:

  Citation shown by
  [`es_list_models()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_models.md).

## Value

An `es_model` object.

## Details

The prediction-error covariance used to standardise abnormal returns is
the exact OLS formula \\\sigma_i^2 (I + X_0 (X'X)^{-1} X_0')\\
(MacKinlay 1997, eq. 7-8), with \\\sigma_i^2 = RSS/(n - k)\\ and `k` the
number of estimated coefficients.

## See also

Other models:
[`es_beta_path()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_beta_path.md),
[`es_char_benchmark()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_char_benchmark.md),
[`es_control_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md),
[`es_factor_roles()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factor_roles.md),
[`es_list_models()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_models.md),
[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md),
[`es_model_world()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_world.md),
[`es_model_zoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_zoo.md),
[`es_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md),
[`es_models_extra`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md),
[`es_models_tv`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)

## Examples

``` r
# A two-factor model with a user-supplied industry factor
m <- es_linear_model("mkt_ind", regressors = c("market", "industry"))
m
#> <es_model> mkt_ind: mkt_ind
#>   Requires roles: market, industry
#>   OLS with intercept, regressors: market, industry
```
