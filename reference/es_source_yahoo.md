# Yahoo Finance data source (free)

An
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
adapter that downloads adjusted daily closes from Yahoo Finance with
quantmod and computes simple returns, using an index (default the S&P
500, `"^GSPC"`) as the market. Free and convenient for teaching and
quick checks; for research, Yahoo data have survivorship bias (delisted
firms are missing) and occasional errors, so prefer CRSP.

## Usage

``` r
es_source_yahoo(
  market = "^GSPC",
  buffer_days = 420L,
  get = NULL,
  cache = NULL,
  refresh = FALSE
)
```

## Arguments

- market:

  Ticker of the market index.

- buffer_days:

  Calendar days fetched before the first and after the last event.

- get:

  Function `(symbol, from, to)` returning a data frame with `date` and
  `adjusted`. Default: quantmod. Replace it in tests.

- cache:

  `NULL` (default, nothing is stored) or a folder for cached downloads,
  such as
  [`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md).
  Each symbol and date range is stored once.

- refresh:

  Download again even when a cached copy exists?

## Value

An `es_source`; `fetch(events)` needs `events` with `firm` (ticker) and
`event_date`.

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
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md),
[`vn_backends`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md),
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md),
[`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md),
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md),
[`vn_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_limit_hits.md),
[`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_prices.md)

## Examples

``` r
if (FALSE) { # \dontrun{
ev <- data.frame(firm = c("AAPL", "MSFT"),
                 event_date = as.Date(c("2023-08-03", "2023-07-25")))
d <- es_data(events = ev, source = es_source_yahoo(cache = es_cache_dir()))
} # }
```
