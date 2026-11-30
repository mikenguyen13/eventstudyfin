# Synthetic Vietnamese example files

Writes small synthetic tables in the default
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md)
layout to a temporary folder, for examples and tests that must run
offline:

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

## Details

- `prices.csv`: daily `symbol`, `date`, `close_price` (thousand VND),
  `adj_ratio`, `unit`, from January 2021 to December 2023, plus a
  `VNINDEX` series. The calendar skips Tet, returns respect a +/-7%
  price limit, and each stock has one 2-for-1 split handled by
  `adj_ratio`.

- `events.csv`: one cash-dividend announcement (`DIV`) per stock in
  2023, with a positive abnormal return, and `dd/mm/yyyy` ex- and record
  dates.

- `listings.csv`: `symbol`, `exchange` (HOSE, HNX, UPCOM) and `shares`
  (millions, split-adjusted to the latest share count, so market
  capitalisation is adjusted close times shares).

- `fundamentals.csv`: `symbol`, `fiscal_year` (2020 to 2022),
  `book_equity` (same units as market capitalisation), operating
  profitability `op` and asset growth `inv`.

- `yields.csv`: `date` and a one-year government bond yield `yield_1y`
  (annual, decimal).

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`vn_backends`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md),
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md),
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md),
[`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_prices.md)

## Examples

``` r
list.files(vn_example_files())
#> [1] "events.csv"       "fundamentals.csv" "listings.csv"     "prices.csv"      
#> [5] "yields.csv"      
```
