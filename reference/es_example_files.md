# Synthetic example files

Writes small synthetic tables in the default
[`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md)
layout to a temporary folder, for examples and tests that must run
offline. Read them with
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md).
`country = "VN"` writes Vietnamese-style data:

## Usage

``` r
es_example_files(country = "VN", n_firms = 20L, seed = 1L)
```

## Arguments

- country:

  ISO 3166-1 alpha-2 code of the market to imitate; currently `"VN"`.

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
[`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md),
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md),
[`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md),
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md),
[`es_cz_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cz_factors.md),
[`es_edgar_filings()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_edgar_filings.md),
[`es_event_types()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_types.md),
[`es_events_earnings`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md),
[`es_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factors.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md),
[`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md),
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md),
[`es_read()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md),
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md),
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

## Examples

``` r
list.files(es_example_files("VN"))
#> [1] "events.csv"       "fundamentals.csv" "listings.csv"     "prices.csv"      
#> [5] "yields.csv"      
```
