# Yahoo Finance data source (free)

An
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
adapter that downloads adjusted daily closes from Yahoo Finance with
quantmod and computes simple returns, using an index as the market.
Yahoo covers most of the world's exchanges: with `exchange` (see
[`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md))
the market defaults to the exchange's Yahoo index and the exchange's
Yahoo suffix is added to tickers that lack it, so `firm = "7203"` with
`exchange = "XTKS"` downloads `"7203.T"`. Where Yahoo has no index for
the exchange, give the index from another source as `market` (see
[`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md)).
Free and convenient for teaching and quick checks. For research, Yahoo
data have survivorship bias (delisted firms are missing) and occasional
errors, and Yahoo's terms limit automated use, so prefer a research
database.

## Usage

``` r
es_source_yahoo(
  market = NULL,
  buffer_days = 420L,
  get = NULL,
  cache = NULL,
  refresh = FALSE,
  exchange = NULL
)
```

## Arguments

- market:

  The market index: a Yahoo ticker, a data frame of index levels (`date`
  and `adjusted` or `close`) or a function `(from, to)` returning one.
  Default: the Yahoo index of `exchange`, or the S&P 500 (`"^GSPC"`).

- buffer_days:

  Calendar days fetched before the first and after the last event.

- get:

  Function `(symbol, from, to)` returning a data frame with `date` and
  `adjusted`. Default: quantmod. Replace it in tests.

- cache:

  `NULL` (default, nothing is stored) or a folder for cached downloads,
  such as
  [`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md).
  Each symbol and date range is stored once. An index given as a data
  frame or function is not cached.

- refresh:

  Download again even when a cached copy exists?

- exchange:

  Optional exchange (MIC, acronym or
  [`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md))
  of all firms.

## Value

An `es_source`. Its `fetch(events)` needs `events` with `firm` (ticker)
and `event_date`.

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
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

## Examples

``` r
if (FALSE) { # \dontrun{
ev <- data.frame(
  firm = c("AAPL", "MSFT"),
  event_date = as.Date(c("2023-08-03", "2023-07-25"))
)
d <- es_data(events = ev, source = es_source_yahoo(cache = es_cache_dir()))

# Tokyo: Toyota and Sony against the Nikkei 225
jp <- data.frame(firm = c("7203", "6758"), event_date = as.Date(c("2024-05-08", "2024-05-14")))
d_jp <- es_data(events = jp, source = es_source_yahoo(exchange = "XTKS"))
} # }
```
