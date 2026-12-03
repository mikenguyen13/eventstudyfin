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
[`es_tests`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md),
[`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md)

## Examples

``` r
es_list_tests()
#> # A tibble: 11 × 5
#>    name       label                            measures  source   reference     
#>    <chr>      <chr>                            <chr>     <chr>    <chr>         
#>  1 t          Cross-sectional t                car, bhar built-in Brown and War…
#>  2 crude      Crude dependence adjustment      car       built-in Brown and War…
#>  3 patell     Patell standardised residual     car       built-in Patell (1976) 
#>  4 cluster    Event-date clustered t           car, bhar built-in Goldsmith-Pin…
#>  5 bmp        Boehmer-Musumeci-Poulsen         car       built-in Boehmer, Musu…
#>  6 kp         Kolari-Pynnonen adjusted BMP     car       built-in Kolari and Py…
#>  7 corrado    Corrado rank                     car       built-in Corrado (1989…
#>  8 sign       Sign                             car, bhar built-in Cowan (1992)  
#>  9 gen_sign   Generalized sign                 car       built-in Cowan (1992)  
#> 10 grank      Kolari-Pynnonen generalized rank car       built-in Kolari and Py…
#> 11 skew_adj_t Skewness-adjusted t              car, bhar built-in Johnson (1978…
```
