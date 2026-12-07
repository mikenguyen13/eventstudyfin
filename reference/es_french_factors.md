# Fama-French factors from the Kenneth French data library

Downloads factor returns with frenchdata and returns them as a
date-level table in the package's role names and units: `mktrf`, `smb`,
`hml`, `rmw`, `cma`, `umd`, `rf` and `market` (= `mktrf + rf`), all
converted from percent to decimals. Pass the result to
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
as `market_data`, or to a source's `factors`.
[`es_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factors.md)
calls it for the Fama-French part of any model.

## Usage

``` r
es_french_factors(
  dataset = "ff3_daily",
  region = "US",
  download = NULL,
  cache = NULL,
  refresh = FALSE
)
```

## Arguments

- dataset:

  One or more of `"ff3_daily"`, `"ff5_daily"`, `"mom_daily"`,
  `"ff3_monthly"`, `"ff5_monthly"`, `"mom_monthly"`; several are merged
  by date. Monthly dates are month ends.

- region:

  `"US"` (default), `"Developed"`, `"Developed ex US"`, `"Europe"`,
  `"Japan"`, `"Asia Pacific ex Japan"`, `"North America"` or
  `"Emerging"`.

- download:

  Function taking a library dataset name and returning what
  [`frenchdata::download_french_data()`](https://github.com/nareal/frenchdata/reference/download_french_data.html)
  returns. Replace it in tests.

- cache:

  `NULL` (default, nothing is stored) or a folder for cached downloads,
  such as
  [`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md).

- refresh:

  Download again even when a cached copy exists?

## Value

A tibble with `date` and one column per role.

## Details

The library is revised about monthly. With `cache`, each dataset is
downloaded once and read from disk afterwards; `refresh = TRUE` fetches
it again. Regional factors use the US one-month Treasury bill as `rf`,
as the library does. Emerging-market factors are monthly only and come
in the five-factor file. Values the library codes as missing (-99.99)
become `NA`.

## References

French, K. R. Data Library.
<https://mba.tuck.dartmouth.edu/pages/faculty/ken.french/data_library.html>

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md),
[`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md),
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md),
[`es_cz_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cz_factors.md),
[`es_event_types()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_types.md),
[`es_events_earnings`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md),
[`es_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_example_files.md),
[`es_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factors.md),
[`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md),
[`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md),
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md),
[`es_read()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md),
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

## Examples

``` r
if (FALSE) { # \dontrun{
ff <- es_french_factors(c("ff5_daily", "mom_daily"), cache = es_cache_dir())
d <- es_data(my_returns, my_events,
  market_data = ff, market = "market",
  rf = "rf", factors = es_factor_roles("ff6")
)
eu <- es_french_factors("ff3_daily", region = "Europe")
} # }
```
