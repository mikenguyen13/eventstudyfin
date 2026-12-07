# Factor roles of a model

The factor roles a built-in or registered linear model regresses on,
ready for the `factors` argument of
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

## Usage

``` r
es_factor_roles(model)
```

## Arguments

- model:

  One or more model names or `es_model` objects.

## Value

A character vector of role names, each once.

## See also

Other models:
[`es_beta_path()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_beta_path.md),
[`es_char_benchmark()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_char_benchmark.md),
[`es_control_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md),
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
es_factor_roles("q5")
#> [1] "mktrf" "me"    "ia"    "roe"   "eg"   
es_factor_roles(c("ff3", "dhs3"))
#> [1] "mktrf" "smb"   "hml"   "pead"  "fin"  
```
