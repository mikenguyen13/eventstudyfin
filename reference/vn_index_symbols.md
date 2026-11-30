# Vietnamese market index symbols

Exchange index tickers that often appear as symbols in Vietnamese price
tables: `"VNINDEX"` (HOSE), `"HNXINDEX"` (HNX) and `"VN30"`. Exclude
them when you build a stock universe, e.g. for
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md).

## Usage

``` r
vn_index_symbols()
```

## Value

Character vector.

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`vn_backends`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md),
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md),
[`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md),
[`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_prices.md)

## Examples

``` r
vn_index_symbols()
#> [1] "VNINDEX"  "HNXINDEX" "VN30"    
```
