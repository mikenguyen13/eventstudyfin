# Column mapping for Vietnamese price and event tables

Names of the columns
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md)
reads. The defaults are common Vietnamese data-vendor names; change any
of them to match your files.

## Usage

``` r
vn_columns(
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
  adjustment factor (`NULL` if prices are already adjusted).

- event_symbol, event_date, event_code, event_title, ex_date,
  record_date, exchange:

  Event table columns; `NULL` skips an optional one.

- date_format, event_date_format, ex_date_format:

  Date formats ([`strptime()`](https://rdrr.io/r/base/strptime.html)
  codes). Ex-dates and record dates are often `dd/mm/yyyy` while trading
  dates are ISO, so each has its own format.

## Value

A named list.

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md),
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md),
[`es_events_earnings`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md),
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md),
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md),
[`vn_backends`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md),
[`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md),
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md),
[`vn_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_limit_hits.md),
[`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_prices.md)

## Examples

``` r
vn_columns(close = "close", adj = NULL)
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
