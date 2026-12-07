# World market model

The market model of a multi-country study: a firm's return on its home
market index and on a world index, optionally with further regressors
such as currency returns or the previous day's world return, estimated
by OLS on the estimation window (Park 2004): \$\$R\_{it} = \alpha_i +
\beta_i R\_{mt} + \gamma_i R\_{wt} + \sum_j \delta\_{ij} X\_{jt} +
\varepsilon\_{it}\$\$ \\R\_{mt}\\ is the `market` role, which
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)'s
`market_by` sets to each event's home index; \\R\_{wt}\\ is the `world`
role.

## Usage

``` r
es_model_world(world = "world", extra = character())
```

## Arguments

- world:

  Role of the world index.

- extra:

  Further roles used as regressors, e.g. `"world_lag1"` or a currency
  return.

## Value

An `es_model`.

## Details

**Local or world.** The market model on local indices
(`model = "market"` with `market_by`) is the usual choice and works well
in multi-country samples (Campbell, Cowan and Salotti 2010). The world
model adds exposure to global and currency shocks, which matters for
exporters and cross-listed firms (Park 2004).

**Markets that close at different times.** A Tokyo stock on day t has
not seen that day's New York session, which closes later, but its price
reflects the previous one. Add the previous day's world return, built
with
[`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md),
through `extra`.

`es_fit(d, model = "world")` uses the defaults.

## References

Campbell, C. J., Cowan, A. R., & Salotti, V. (2010). Multi-country
event-study methods. *Journal of Banking and Finance*, 34(12),
3078-3090.

Park, N. K. (2004). A guide to using event study methods in
multi-country settings. *Strategic Management Journal*, 25(7), 655-668.

## See also

Other models:
[`es_beta_path()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_beta_path.md),
[`es_char_benchmark()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_char_benchmark.md),
[`es_control_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md),
[`es_factor_roles()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factor_roles.md),
[`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md),
[`es_list_models()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_models.md),
[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md),
[`es_model_zoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_zoo.md),
[`es_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md),
[`es_models_extra`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md),
[`es_models_tv`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)

## Examples

``` r
m <- es_model_world(extra = "world_lag1")
m
#> <es_model> world: World market model
#>   Requires roles: market, world, world_lag1
#>   OLS with intercept, regressors: market, world, world_lag1
#>   Reference: Park (2004)
```
