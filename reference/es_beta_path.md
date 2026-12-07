# Beta path of a time-varying market model

Refits the model of an
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
result on each event's estimation window and returns its beta path: the
rolling-window slopes of
[`es_model_rolling()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)
(one per window, dated by its last day) or the conditional betas of
[`es_model_dcc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md).

## Usage

``` r
es_beta_path(fit)
```

## Arguments

- fit:

  An `es_fit` object from a model with a beta path.

## Value

A tibble with columns `event_id`, `firm`, `event_time` and `beta`.

## See also

Other models:
[`es_char_benchmark()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_char_benchmark.md),
[`es_control_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md),
[`es_factor_roles()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factor_roles.md),
[`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md),
[`es_list_models()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_models.md),
[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md),
[`es_model_world()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_world.md),
[`es_model_zoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_zoo.md),
[`es_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md),
[`es_models_extra`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md),
[`es_models_tv`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)

## Examples

``` r
d <- es_data(sim_returns, sim_events, market = "mkt")
b <- es_beta_path(es_fit(d, model = es_model_rolling()))
head(b)
#> # A tibble: 6 × 4
#>   event_id        firm  event_time  beta
#>   <chr>           <chr>      <int> <dbl>
#> 1 F001_2016-11-25 F001        -191 0.737
#> 2 F001_2016-11-25 F001        -190 0.799
#> 3 F001_2016-11-25 F001        -189 0.780
#> 4 F001_2016-11-25 F001        -188 0.785
#> 5 F001_2016-11-25 F001        -187 0.804
#> 6 F001_2016-11-25 F001        -186 0.805
```
