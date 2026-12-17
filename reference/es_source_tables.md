# Daily prices and corporate events from tables, as a data source

Most data vendors deliver two tables: daily prices with a cumulative
adjustment factor, and corporate events. `es_source_tables()` turns them
into the tables of
[`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md),
so `es_data(source = )` works on any vendor's files in any country. It
computes returns, parses event dates with their own formats, takes the
market index from the price table and keeps index rows out of the stock
returns. Column names are set with
[`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md).

## Usage

``` r
es_source_tables(
  read,
  columns = es_columns(),
  exchange = NULL,
  event_codes = NULL,
  event_types = NULL,
  market = NULL,
  index_symbols = NULL,
  factors = NULL,
  buffer_days = 420L,
  name = "tables",
  label = "Price and event tables"
)
```

## Arguments

- read:

  Function of a table name returning that table as a data frame.

- columns:

  Column mapping from
  [`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md).

- exchange:

  Optional exchange (MIC, acronym or
  [`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md))
  that supplies the defaults for `market` and `index_symbols`.

- event_codes:

  Event codes to keep from the event table when the user does not supply
  events (e.g. `"DIV"`), or `NULL` for all.

- event_types:

  Optional named character vector mapping the vendor's event codes to
  the standard types of
  [`es_event_types()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_types.md),
  e.g. `c(DIV = "dividend_cash")`; adds an `event_type` column to the
  events.

- market:

  Market index: a symbol in the price table, a data frame with `date`
  and `market`, or `NULL` (no market return; models then need
  `factors`).

- index_symbols:

  Symbols in the price table that are indices, not stocks.

- factors:

  Optional date-level table of further roles (`rf`, `mktrf`, `smb`,
  ...), e.g. from
  [`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md).

- buffer_days:

  Calendar days of prices kept before the first and after the last
  event.

- name, label:

  Short name and label of the source.

## Value

An `es_source` whose
`fetch(events = NULL, symbols = NULL, from = NULL, to = NULL)` returns
contract tables. Supplied `events` (`firm` = symbol, `event_date`)
replace the event table; `symbols`, `from` and `to` restrict it.

## Details

The tables come from a `read` function of one argument, the table name
(`"prices"`, `"events"` or any other, such as `"listings"`), returning a
data frame.
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
and
[`es_source_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
supply it for local files, object storage and the DataCore API; for
another vendor, write `read` and call `es_source_tables()`.
[`es_read()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md)
and
[`es_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md)
read further tables from the source.

**Returns.** The return on day t is \\(P_t / a_t) / (P\_{t-1} /
a\_{t-1}) - 1\\, with \\P\\ the close price and \\a\\ the cumulative
adjustment factor (cash and stock dividends, splits, rights), computed
per symbol over consecutive trading observations. As with DataCore's
`adj_ratio` and CRSP's `cfacpr`, prices are divided by the factor, which
steps down on each ex-date (it halves at a 2-for-1 split). For a vendor
whose factor multiplies, pass its reciprocal. Non-finite returns are set
to missing and returns are floored at -99% (limited liability). Quote
units cancel out of returns.

**Exchange.** With `exchange` (see
[`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md)),
`market` defaults to the first of the exchange's index symbols and
`index_symbols` to those of every exchange in its country, so Vietnamese
data need only `exchange = "HOSE"`. Local factors should be built from
local data with
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md)
and passed in `factors`.

**Market features** that matter for event studies, such as daily price
limits
([`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)),
holidays (the trading calendar is built from index dates) and thin
trading (`max_missing_event` in
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
and `missing` in
[`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)),
are handled downstream.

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
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

## Examples

``` r
src <- es_source_files(es_example_files("VN"), exchange = "HOSE", event_codes = "DIV")
d <- es_data(
  source = src, estimation_window = c(-120, -11),
  event_window = c(-5, 10), min_estimation = 60
)
es_test(es_fit(d), test = c("t", "bmp"), window = c(0, 3))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,3)     20   0.0278      2.45  0.0240 **    Cros… car                0
#> 2 bmp   (0,3)     20   0.0278      2.44  0.0247 **    Boeh… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>

# Any vendor: write a read() function
dir <- es_example_files("VN")
read <- function(table) read.csv(file.path(dir, paste0(table, ".csv")))
es_source_tables(read, exchange = "HOSE")
#> <es_source> tables: Price and event tables (version 1.0.0, contract 1.0.0)
#>   Adjusted-close returns and corporate events from a price table and an event table.
```
