# List available tests

List available tests

## Usage

``` r
es_list_tests()
```

## Value

A tibble with one row per test: `name`, `label`, `measures`, `source`,
`reference` and `weighted` (does it accept `es_test(weights = )`?).

## See also

Other tests:
[`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md),
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md),
[`es_joint`](https://mikenguyen13.github.io/eventstudyfin/reference/es_joint.md),
[`es_tests`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md),
[`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md)

## Examples

``` r
es_list_tests()
#> # A tibble: 28 × 6
#>    name       label                           measures source reference weighted
#>    <chr>      <chr>                           <chr>    <chr>  <chr>     <lgl>   
#>  1 t          Cross-sectional t               car, bh… built… Brown an… TRUE    
#>  2 crude      Crude dependence adjustment     car      built… Brown an… TRUE    
#>  3 patell     Patell standardised residual    car      built… Patell (… FALSE   
#>  4 cluster    Event-date clustered t          car, bh… built… Goldsmit… TRUE    
#>  5 bmp        Boehmer-Musumeci-Poulsen        car      built… Boehmer,… FALSE   
#>  6 kp         Kolari-Pynnonen adjusted BMP    car      built… Kolari a… FALSE   
#>  7 adj_patell Kolari-Pynnonen adjusted Patell car      built… Kolari a… FALSE   
#>  8 corrado    Corrado rank                    car      built… Corrado … FALSE   
#>  9 cz_sign    Corrado-Zivney sign             car      built… Corrado … FALSE   
#> 10 sign       Sign                            car, bh… built… Cowan (1… FALSE   
#> # ℹ 18 more rows
```
