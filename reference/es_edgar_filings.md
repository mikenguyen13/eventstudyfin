# Filings of U.S. firms from SEC EDGAR, as event dates

Downloads the filing history of U.S. listed firms from the SEC's free
EDGAR submissions API and returns one row per Form 8-K item, with the
date the market could first react. Form 8-K items are a free, official
record of corporate events: results of operations (2.02), departures and
appointments of officers (5.02), material agreements (1.01),
acquisitions and disposals (2.01), and others. Most must be filed within
four business days of the event.

## Usage

``` r
es_edgar_filings(
  firms,
  forms = "8-K",
  items = NULL,
  from = NULL,
  to = NULL,
  user_agent = Sys.getenv("EDGAR_USER_AGENT"),
  cache = NULL,
  refresh = FALSE,
  get = NULL
)
```

## Arguments

- firms:

  Tickers (`"AAPL"`) or SEC CIK numbers (`"320193"`). The SEC maps
  today's tickers only: when a ticker has passed to a new registrant, as
  `XOM` did to Exxon Mobil's new holding company in 2026, the older
  filings are under the old CIK, so pass that number.

- forms:

  Form types to keep. Amendments have their own type, such as `"8-K/A"`.

- items:

  Form 8-K item codes to keep, such as `"2.02"`. Default: all.

- from, to:

  Optional first and last filing dates.

- user_agent:

  Name and email that identify you to the SEC.

- cache, refresh:

  As in
  [`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md).

- get:

  Function `(url)` returning the parsed JSON, as
  [`jsonlite::fromJSON()`](https://rdrr.io/pkg/jsonlite/man/fromJSON.html)
  does. Default: a download with `user_agent`. Replace it in tests.

## Value

A tibble with one row per item of each filing (one row with `item = NA`
for filings without items): `firm` as given, `cik`, `name`, `form`,
`filing` (accession number), `file_date`, `report_date`, `accepted`
(date-time in New York), `event_date`, `item` and `url`.

## Details

`event_date` is the trading day the news could first move the price: the
date of acceptance in New York, or the next day for filings accepted at
or after 4 p.m., when the exchanges have closed.
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
moves weekends and holidays to the next trading day. `report_date` is
the date of the earliest event the filing reports, from its cover page,
which can be up to four business days earlier.

## Access

EDGAR is free and needs no key, but the SEC asks every program to
declare who is calling, in the form `"Name email"`, and to send at most
ten requests a second (<https://www.sec.gov/os/accessing-edgar-data>).
Set `EDGAR_USER_AGENT` once, for example in `~/.Renviron`. Each firm
takes one request, plus one per older page of its history that reaches
`from`.

## See also

Other data sources:
[`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md),
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md),
[`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md),
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md),
[`es_cz_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cz_factors.md),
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
if (FALSE) { # \dontrun{
Sys.setenv(EDGAR_USER_AGENT = "Jane Doe jane.doe@university.edu")
# Earnings releases (Item 2.02) of three firms since 2022
ev <- es_edgar_filings(c("AAPL", "MSFT", "NVDA"), items = "2.02", from = as.Date("2022-01-01"))
d <- es_data(events = ev, source = es_source_yahoo())
es_test(es_fit(d))
} # }
```
