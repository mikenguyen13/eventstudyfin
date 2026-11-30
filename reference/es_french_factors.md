# Fama-French factors from the Kenneth French data library

Downloads factor returns with frenchdata and returns them as a
date-level table in the package's role names and units: `mktrf`, `smb`,
`hml`, `rmw`, `cma`, `umd`, `rf` and `market` (= `mktrf + rf`), all
converted from percent to decimals. Pass the result to
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
as `market_data`, or to a source's `factors`.

## Usage

``` r
es_french_factors(dataset = "ff3_daily", download = NULL)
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

## Value

A tibble with `date` and one column per role.

## References

French, K. R. Data Library.
<https://mba.tuck.dartmouth.edu/pages/faculty/ken.french/data_library.html>

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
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
ff <- es_french_factors(c("ff5_daily", "mom_daily"))
d <- es_data(my_returns, my_events, market_data = ff, market = "market",
             rf = "rf", factors = c(smb = "smb", hml = "hml", rmw = "rmw",
                                    cma = "cma", umd = "umd"))
} # }
```
