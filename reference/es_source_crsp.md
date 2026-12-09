# CRSP data source via a DBI connection (e.g. WRDS)

An
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
adapter that reads stock returns, a market return and delisting returns
through any DBI connection, such as the WRDS PostgreSQL server. You
create and own the connection; the adapter never sees or stores
credentials.

## Usage

``` r
es_source_crsp(
  con,
  stock_table = NULL,
  index_table = NULL,
  delist_table = NULL,
  market = c("vwretd", "ewretd"),
  buffer_days = NULL,
  factors = NULL,
  format = c("siz", "ciz"),
  frequency = c("daily", "monthly"),
  common_stock = TRUE,
  exchanges = c("NYSE", "AMEX", "NASDAQ"),
  names_table = NULL
)
```

## Arguments

- con:

  A DBI connection, e.g.
  `DBI::dbConnect(RPostgres::Postgres(), host = "wrds-pgdata.wharton.upenn.edu", port = 9737, dbname = "wrds", sslmode = "require", user = Sys.getenv("WRDS_USER"))`.

- stock_table, index_table, delist_table, names_table:

  Table names. `NULL` uses the defaults for `format` and `frequency`
  described above. `delist_table` is not used with `"ciz"`.

- market:

  Column of `index_table` used as the market return (`"vwretd"`
  value-weighted, `"ewretd"` equal-weighted).

- buffer_days:

  Calendar days fetched before the first and after the last event.
  Default 420 for daily and 1900 (about five years) for monthly data.

- factors:

  Optional date-level factor table, e.g. from
  [`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md).

- format:

  `"siz"` (legacy, default) or `"ciz"` (flat file format 2.0).

- frequency:

  `"daily"` (default) or `"monthly"`.

- common_stock:

  Keep only events on ordinary common stock of US companies?

- exchanges:

  Exchanges an event firm must be listed on at the event date, any of
  `"NYSE"`, `"AMEX"`, `"NASDAQ"`; `NULL` for no restriction.

## Value

An `es_source`; `fetch(events)` needs `events` with `firm` (PERMNO) and
`event_date`.

## Details

**Formats.** `format = "siz"` reads the legacy tables (`crsp.dsf`,
`crsp.dsi`, `crsp.dsedelist`, `crsp.dsenames`, or their monthly `m*`
counterparts). Delisting returns are merged in as \\(1 + r)(1 +
r\_{dl}) - 1\\ on the delisting date, or in the delisting month for
monthly files (Shumway 1997), so delisted firms do not silently drop
out. `format = "ciz"` reads the flat file format 2.0 that replaced it
from 2025 (`crsp.dsf_v2` or `crsp.msf_v2`, and
`crsp.stksecurityinfohist`), whose returns already include delisting
returns. The CIZ format has no `vwretd` column, so with `"ciz"` the
market comes from `factors` (the `market` column of
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md)
is the CRSP value-weighted return of eligible US stocks) unless you name
an `index_table`.

**Sample filters.** With `common_stock = TRUE` (default) and
`exchanges = c("NYSE", "AMEX", "NASDAQ")`, an event is kept only if, on
its event date, the security is ordinary common stock of a US company
listed on one of those exchanges: share codes 10 and 11 and exchange
codes 1, 2 and 3 in the legacy format; share type `NS`, security type
`EQTY`, subtype `COM`, US incorporation, issuer type `ACOR` or `CORP`
and primary exchange `N`, `A` or `Q` in CIZ. Dropped events are counted
in a message. Set `common_stock = FALSE` and `exchanges = NULL` to skip
the filter.

## References

Shumway, T. (1997). The delisting bias in CRSP data. *Journal of
Finance*, 52(1), 327-340.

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
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md),
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

## Examples

``` r
if (FALSE) { # \dontrun{
con <- DBI::dbConnect(RPostgres::Postgres(),
  host = "wrds-pgdata.wharton.upenn.edu",
  port = 9737, dbname = "wrds", sslmode = "require",
  user = Sys.getenv("WRDS_USER")
)
ev <- data.frame(
  firm = c(14593, 10107),
  event_date = as.Date(c("2020-09-15", "2020-10-22"))
)
d <- es_data(events = ev, source = es_source_crsp(con))
# current CIZ tables, with the Fama-French market and factors
ff <- es_french_factors("ff3_daily", cache = es_cache_dir())
d <- es_data(
  events = ev, source = es_source_crsp(con, format = "ciz", factors = ff),
  rf = "rf", factors = c(smb = "smb", hml = "hml")
)
} # }
```
