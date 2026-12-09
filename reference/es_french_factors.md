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

  `"us"` (default), `"developed"`, `"developed_ex_us"`, `"europe"`,
  `"japan"`, `"asia_pacific_ex_japan"`, `"north_america"` or
  `"emerging"`.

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

**Regions.** Besides the US factors, the library has factors for
developed markets as a whole, developed markets outside the US, Europe,
Japan, Asia Pacific outside Japan and North America (Fama and French
2012, 2017), daily and monthly, and for emerging markets (monthly
five-factor and momentum only). These are US-dollar returns, and `rf` is
the US one-month Treasury bill rate, so pair them with stock returns in
US dollars
([`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)).

The library is revised about monthly. With `cache`, each dataset is
downloaded once and read from disk afterwards; `refresh = TRUE` fetches
it again. Regional factors use the US one-month Treasury bill as `rf`,
as the library does. Emerging-market factors are monthly only and come
in the five-factor file. Values the library codes as missing (-99.99,
-999) become `NA`.

## References

French, K. R. Data Library.
<https://mba.tuck.dartmouth.edu/pages/faculty/ken.french/data_library.html>

Fama, E. F., & French, K. R. (2012). Size, value, and momentum in
international stock returns. *Journal of Financial Economics*, 105(3),
457-472.

Fama, E. F., & French, K. R. (2017). International tests of a
five-factor asset pricing model. *Journal of Financial Economics*,
123(3), 441-463.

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
[`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md),
[`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md)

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
