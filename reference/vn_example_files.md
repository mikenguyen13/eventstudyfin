# Synthetic Vietnamese example files

Writes small synthetic `prices.csv` and `events.csv` files in the
default
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md)
layout to a temporary folder, for examples and tests that must run
offline. Prices follow a market model against a `VNINDEX` series, the
calendar skips Tet, returns respect a +/-7% price limit, one split per
stock is handled through the adjustment factor, and cash-dividend
announcements carry a positive abnormal return.

## Usage

``` r
vn_example_files(n_firms = 20L, seed = 1L)
```

## Arguments

- n_firms:

  Number of synthetic symbols.

- seed:

  Random seed (the global RNG state is restored).

## Value

The folder path.

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`vn_backends`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md),
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md),
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md)

## Examples

``` r
list.files(vn_example_files())
#> [1] "events.csv" "prices.csv"
```
