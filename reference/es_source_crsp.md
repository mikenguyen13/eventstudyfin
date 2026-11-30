# CRSP data source via a DBI connection (e.g. WRDS)

An
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
adapter that reads daily stock returns, the CRSP value-weighted market
return and delisting returns through any DBI connection, such as the
WRDS PostgreSQL server. You create and own the connection; the adapter
never sees or stores credentials.

## Usage

``` r
es_source_crsp(
  con,
  stock_table = "crsp.dsf",
  index_table = "crsp.dsi",
  delist_table = "crsp.dsedelist",
  market = c("vwretd", "ewretd"),
  buffer_days = 420L,
  factors = NULL
)
```

## Arguments

- con:

  A DBI connection, e.g.
  `DBI::dbConnect(RPostgres::Postgres(), host = "wrds-pgdata.wharton.upenn.edu", port = 9737, dbname = "wrds", sslmode = "require", user = Sys.getenv("WRDS_USER"))`.

- stock_table, index_table, delist_table:

  Table names.

- market:

  Column of `index_table` used as the market return (`"vwretd"`
  value-weighted, `"ewretd"` equal-weighted).

- buffer_days:

  Calendar days fetched before the first and after the last event.

- factors:

  Optional date-level factor table, e.g. from
  [`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md).

## Value

An `es_source`; `fetch(events)` needs `events` with `firm` (PERMNO) and
`event_date`.

## Details

Delisting returns are merged in as \\(1 + r)(1 + r\_{dl}) - 1\\ on the
delisting date (Shumway 1997), so delisted firms do not silently drop
out. Table names default to the legacy WRDS CRSP schema (`crsp.dsf`,
`crsp.dsi`, `crsp.dsedelist`); point them elsewhere for the CIZ format
or a local copy.

## References

Shumway, T. (1997). The delisting bias in CRSP data. *Journal of
Finance*, 52(1), 327-340.

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`vn_backends`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md),
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md),
[`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md),
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md),
[`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_prices.md)

## Examples

``` r
if (FALSE) { # \dontrun{
con <- DBI::dbConnect(RPostgres::Postgres(),
                      host = "wrds-pgdata.wharton.upenn.edu",
                      port = 9737, dbname = "wrds", sslmode = "require",
                      user = Sys.getenv("WRDS_USER"))
ev <- data.frame(firm = c(14593, 10107),
                 event_date = as.Date(c("2020-09-15", "2020-10-22")))
d <- es_data(events = ev, source = es_source_crsp(con))
} # }
```
