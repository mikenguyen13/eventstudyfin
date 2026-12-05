# List available tests

List available tests

## Usage

``` r
es_list_tests()
```

## Value

A tibble with one row per test: `name`, `label`, `measures`, `source`,
`reference`.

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
#> # A tibble: 22 × 5
#>    name       label                           measures  source   reference      
#>    <chr>      <chr>                           <chr>     <chr>    <chr>          
#>  1 t          Cross-sectional t               car, bhar built-in Brown and Warn…
#>  2 crude      Crude dependence adjustment     car       built-in Brown and Warn…
#>  3 patell     Patell standardised residual    car       built-in Patell (1976)  
#>  4 cluster    Event-date clustered t          car, bhar built-in Goldsmith-Pink…
#>  5 bmp        Boehmer-Musumeci-Poulsen        car       built-in Boehmer, Musum…
#>  6 kp         Kolari-Pynnonen adjusted BMP    car       built-in Kolari and Pyn…
#>  7 adj_patell Kolari-Pynnonen adjusted Patell car       built-in Kolari and Pyn…
#>  8 corrado    Corrado rank                    car       built-in Corrado (1989)…
#>  9 cz_sign    Corrado-Zivney sign             car       built-in Corrado and Zi…
#> 10 sign       Sign                            car, bhar built-in Cowan (1992)   
#> # ℹ 12 more rows
```
