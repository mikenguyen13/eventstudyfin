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
#> # A tibble: 17 × 5
#>    name        label                            measures  source   reference    
#>    <chr>       <chr>                            <chr>     <chr>    <chr>        
#>  1 t           Cross-sectional t                car, bhar built-in Brown and Wa…
#>  2 crude       Crude dependence adjustment      car       built-in Brown and Wa…
#>  3 patell      Patell standardised residual     car       built-in Patell (1976)
#>  4 cluster     Event-date clustered t           car, bhar built-in Goldsmith-Pi…
#>  5 bmp         Boehmer-Musumeci-Poulsen         car       built-in Boehmer, Mus…
#>  6 kp          Kolari-Pynnonen adjusted BMP     car       built-in Kolari and P…
#>  7 adj_patell  Kolari-Pynnonen adjusted Patell  car       built-in Kolari and P…
#>  8 corrado     Corrado rank                     car       built-in Corrado (198…
#>  9 cz_sign     Corrado-Zivney sign              car       built-in Corrado and …
#> 10 sign        Sign                             car, bhar built-in Cowan (1992) 
#> 11 gen_sign    Generalized sign                 car       built-in Cowan (1992) 
#> 12 grank       Kolari-Pynnonen generalized rank car       built-in Kolari and P…
#> 13 wilcoxon    Wilcoxon signed-rank             car, bhar built-in Wilcoxon (19…
#> 14 skew_adj_t  Skewness-adjusted t              car, bhar built-in Johnson (197…
#> 15 hall        Hall skewness-corrected t        car, bhar built-in Hall (1992)  
#> 16 permutation Sign-flip permutation t          car, bhar built-in Fisher (1935…
#> 17 dutta       Dutta-Knif-Kolari-Pynnonen ASR   car, bhar built-in Dutta, Knif,…
```
