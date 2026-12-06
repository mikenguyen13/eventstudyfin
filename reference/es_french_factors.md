# Fama-French factors from the Kenneth French data library

Downloads factor returns with frenchdata and returns them as a
date-level table in the package's role names and units: `mktrf`, `smb`,
`hml`, `rmw`, `cma`, `umd`, `rf` and `market` (= `mktrf + rf`), all
converted from percent to decimals. Pass the result to
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
as `market_data`, or to a source's `factors`.

## Usage

``` r
es_french_factors(
  dataset = "ff3_daily",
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
it again.

## References

French, K. R. Data Library.
<https://mba.tuck.dartmouth.edu/pages/faculty/ken.french/data_library.html>

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md),
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md),
[`es_events_earnings`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md),
[`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md),
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md),
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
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
ff <- es_french_factors(c("ff5_daily", "mom_daily"), cache = es_cache_dir())
d <- es_data(my_returns, my_events, market_data = ff, market = "market",
             rf = "rf", factors = c(smb = "smb", hml = "hml", rmw = "rmw",
                                    cma = "cma", umd = "umd"))
} # }
```
