# Earnings announcement dates from IBES and Compustat

Event tables of quarterly (or annual) earnings announcements, keyed by
CRSP PERMNO, ready for
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
with
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md).
Both read through a DBI connection you open, such as WRDS, and never see
credentials.

## Usage

``` r
es_events_ibes(
  con,
  from,
  to,
  permno = NULL,
  period = c("quarterly", "annual"),
  actuals_table = "ibes.actu_epsus",
  link_table = "wrdsapps.ibcrsphist",
  max_score = 1,
  tz = "America/New_York"
)

es_events_compustat(
  con,
  from,
  to,
  permno = NULL,
  fundq_table = "comp.fundq",
  link_table = "crsp.ccmxpf_linktable"
)
```

## Arguments

- con:

  A DBI connection, e.g. to WRDS (see
  [`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md)).

- from, to:

  First and last announcement dates.

- permno:

  Optional PERMNOs to keep; `NULL` for all.

- period:

  `"quarterly"` (default) or `"annual"` earnings (IBES only).

- actuals_table, link_table, fundq_table:

  Table names.

- max_score:

  Worst IBES-CRSP link score kept. The table scores links from 0 or 1
  (CUSIP, ticker and name agree) to 6; the default 1 keeps only the
  best.

- tz:

  Time zone of the IBES announcement times.

## Value

A tibble with `firm` (PERMNO), `event_date` (date-time for IBES, date
for Compustat) and source columns: `ticker`, `period_end`, `eps` and
`time_known` (IBES); `gvkey`, `period_end`, `fiscal_year` and
`fiscal_quarter` (Compustat). One row per firm and announcement date.

## Details

- `es_events_ibes()` reads announcement dates *and times* from the IBES
  actuals file and returns `event_date` as a date-time in US Eastern
  time. Pass `after_close = "16:00"` to
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  so announcements after the close move to the next trading day, the day
  the market can react. Announcements without a time are kept at
  midnight, which leaves them on their own date; `time_known` marks
  them.

- `es_events_compustat()` reads the report date of quarterly earnings
  (`rdq`), which has no time.

IBES times are when IBES recorded the release, which can be after it
went out, and the two sources disagree on some dates; DellaVigna and
Pollet (2009) take the earlier of the two dates. With either source a
`c(0, 1)` window guards against an announcement dated a day early.

Links are point-in-time: an IBES ticker maps to a PERMNO through
`wrdsapps.ibcrsphist` only within the link's start and end dates and
with a match score of at most `max_score` (lower is better); a GVKEY
maps through the CRSP-Compustat link table only with link types `LU` and
`LC`, primary links `P` and `C`, and the report date inside the link's
dates.

## References

DellaVigna, S., & Pollet, J. M. (2009). Investor inattention and Friday
earnings announcements. *Journal of Finance*, 64(2), 709-749.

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
con <- DBI::dbConnect(RPostgres::Postgres(),
  host = "wrds-pgdata.wharton.upenn.edu", port = 9737,
  dbname = "wrds", sslmode = "require",
  user = Sys.getenv("WRDS_USER")
)
ev <- es_events_ibes(con, "2023-01-01", "2023-12-31", permno = c(14593, 10107))
d <- es_data(events = ev, source = es_source_crsp(con), after_close = "16:00")
es_test(es_fit(d), window = list(c(0, 1), c(-1, 1)))
} # }
```
