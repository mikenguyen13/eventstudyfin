# List available models

List available models

## Usage

``` r
es_list_models()
```

## Value

A tibble with one row per model (built-in and registered): `name`,
`label`, `requires`, `source`, `reference`.

## See also

Other models:
[`es_beta_path()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_beta_path.md),
[`es_control_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md),
[`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md),
[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md),
[`es_model_world()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_world.md),
[`es_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md),
[`es_models_extra`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md),
[`es_models_tv`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)

## Examples

``` r
es_list_models()
#> # A tibble: 21 × 5
#>    name            label                               requires source reference
#>    <chr>           <chr>                               <chr>    <chr>  <chr>    
#>  1 mean            Constant mean return                ""       built… MacKinla…
#>  2 market_adjusted Market-adjusted return              "market" built… Brown an…
#>  3 market          Market model                        "market" built… MacKinla…
#>  4 capm            CAPM (zero intercept, excess retur… "mktrf,… built… Sharpe (…
#>  5 ff3             Fama-French three-factor            "mktrf,… built… Fama and…
#>  6 carhart         Carhart four-factor                 "mktrf,… built… Carhart …
#>  7 ff5             Fama-French five-factor             "mktrf,… built… Fama and…
#>  8 control         Difference in means (control firms) ""       built… Goldsmit…
#>  9 did             Difference in differences (control… ""       built… Goldsmit…
#> 10 synth           Synthetic control (w >= 0)          ""       built… Goldsmit…
#> # ℹ 11 more rows
```
