# AQR factors by country

Downloads factor returns from the AQR data library: betting against beta
(BAB, Frazzini and Pedersen 2014), quality minus junk (QMJ, Asness,
Frazzini and Pedersen 2019) and value measured with the current price
(HML Devil, Asness and Frazzini 2013), each with the market, size,
value, momentum and risk-free series that come in the same file. They
cover the US and 23 other developed countries (from 1926 for the US
market) and five aggregates, daily or monthly, built the same way in
every country. The result is a date-level table for
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)'s
`market_data`.

## Usage

``` r
es_aqr_factors(
  dataset = "bab_daily",
  country = "USA",
  download = NULL,
  cache = NULL,
  refresh = FALSE
)
```

## Arguments

- dataset:

  `"bab_daily"` (default), `"bab_monthly"`, `"qmj_daily"`,
  `"qmj_monthly"`, `"hml_devil_daily"` or `"hml_devil_monthly"`. Monthly
  dates are month ends.

- country:

  One or more AQR columns: ISO 3166-1 alpha-3 codes (`"USA"`, `"JPN"`,
  `"DEU"`), or `"Global"`, `"Global Ex USA"`, `"Europe"`,
  `"North America"` or `"Pacific"`. Case is ignored.

- download:

  Function taking a file URL and returning a named list of the file's
  sheets as data frames, each with `DATE` (`mm/dd/yyyy`) and one column
  per country (`RF`: one rate column). Replace it in tests.

- cache:

  `NULL` (default, nothing is stored) or a folder for cached downloads,
  such as
  [`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md).

- refresh:

  Download again even when a cached copy exists?

## Value

A tibble with `date`, `mktrf`, `smb`, `hml`, `umd`, `bab`, `qmj` or
`hml_devil` (those in the file), `rf` and `market`. With several
countries, columns other than `date` and `rf` are named
`<country>_<role>`, with the country in lower case and spaces turned
into underscores (`global_ex_usa_mktrf`).

## Details

**Units.** Returns are decimal US-dollar excess returns of long-short
portfolios. `mktrf` is the market in excess of the US Treasury bill
`rf`, and `market` is `mktrf + rf`. Pair them with stock returns in US
dollars
([`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)).
Files are about 30 MB (daily) and are rebuilt in full at each monthly
update, so use `cache`.

## References

AQR Capital Management. Data Sets.
<https://www.aqr.com/Insights/Datasets>

Asness, C., & Frazzini, A. (2013). The devil in HML's details. *Journal
of Portfolio Management*, 39(4), 49-68.

Asness, C. S., Frazzini, A., & Pedersen, L. H. (2019). Quality minus
junk. *Review of Accounting Studies*, 24(1), 34-112.

Frazzini, A., & Pedersen, L. H. (2014). Betting against beta. *Journal
of Financial Economics*, 111(1), 1-25.

## See also

Other data sources:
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
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

Other factor libraries:
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md)

## Examples

``` r
if (FALSE) { # \dontrun{
aqr <- es_aqr_factors("qmj_daily", country = c("JPN", "Global"), cache = es_cache_dir())
} # }
```
