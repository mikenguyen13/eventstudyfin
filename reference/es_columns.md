# Column mapping for price and event tables

Names of the columns
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
reads. The defaults are the DataCore names, common among Vietnamese
vendors; change any of them to match your files.

## Usage

``` r
es_columns(
  symbol = "symbol",
  date = "date",
  close = "close_price",
  adj = "adj_ratio",
  event_symbol = "symbol",
  event_date = "date",
  event_code = "event_code",
  event_title = "event_title",
  ex_date = "date_exr",
  record_date = "date_record",
  exchange = "exchange",
  date_format = "%Y-%m-%d",
  event_date_format = "%Y-%m-%d",
  ex_date_format = "%d/%m/%Y"
)
```

## Arguments

- symbol, date, close, adj:

  Price table: ticker, trading date, close price and cumulative
  adjustment factor that divides the close (`NULL` if prices are already
  adjusted).

- event_symbol, event_date, event_code, event_title, ex_date,
  record_date, exchange:

  Event table columns; `NULL` skips an optional one.

- date_format, event_date_format, ex_date_format:

  Date formats ([`strptime()`](https://rdrr.io/r/base/strptime.html)
  codes). Ex-dates and record dates are often `dd/mm/yyyy` while trading
  dates are ISO, so each has its own format. Dates that do not match
  their format are read as ISO `yyyy-mm-dd`.

## Value

A named list.

## See also

Other data sources:
[`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md),
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md),
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md),
[`es_cz_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cz_factors.md),
[`es_edgar_filings()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_edgar_filings.md),
[`es_event_types()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_types.md),
[`es_events_earnings`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md),
[`es_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_example_files.md),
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
es_columns(close = "close", adj = NULL)
#> $symbol
#> [1] "symbol"
#> 
#> $date
#> [1] "date"
#> 
#> $close
#> [1] "close"
#> 
#> $adj
#> NULL
#> 
#> $event_symbol
#> [1] "symbol"
#> 
#> $event_date
#> [1] "date"
#> 
#> $event_code
#> [1] "event_code"
#> 
#> $event_title
#> [1] "event_title"
#> 
#> $ex_date
#> [1] "date_exr"
#> 
#> $record_date
#> [1] "date_record"
#> 
#> $exchange
#> [1] "exchange"
#> 
#> $date_format
#> [1] "%Y-%m-%d"
#> 
#> $event_date_format
#> [1] "%Y-%m-%d"
#> 
#> $ex_date_format
#> [1] "%d/%m/%Y"
#> 
```
