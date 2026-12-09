# Factors of Jensen, Kelly and Pedersen for any country

Downloads the global factor returns of Jensen, Kelly and Pedersen (2023)
from <https://jkpfactors.com>: the market, 153 long-short factors and
the 13 themes that group them, built the same way in more than 90
countries and five regions, daily or monthly. The result is a wide table
with one column per factor, for
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)'s
`market_data` and
[`es_model_zoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_zoo.md).

## Usage

``` r
es_jkp_factors(
  location = "usa",
  factors = "all_factors",
  frequency = c("daily", "monthly"),
  weighting = c("vw_cap", "vw", "ew"),
  market = TRUE,
  cache = NULL,
  refresh = FALSE,
  download = NULL
)
```

## Arguments

- location:

  One or more country or region codes.

- factors:

  `"all_factors"` (default, all 153), `"all_themes"` (the 13 theme
  portfolios), `"mkt"`, or factor or theme names such as `"be_me"`,
  `"ret_12_1"` or `"value"`.

- frequency:

  `"daily"` or `"monthly"` (dates are month ends).

- weighting:

  `"vw_cap"` (default, value weights capped at the 80th NYSE size
  percentile), `"vw"` (value weights) or `"ew"` (equal weights).

- market:

  Add JKP's market return in excess of the Treasury bill rate, with the
  same `weighting`, as the column `mktrf`? Asking for `"mkt"` in
  `factors` adds it as well.

- cache:

  `NULL` (default, nothing is stored) or a folder for cached downloads,
  such as
  [`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md).

- refresh:

  Download again even when a cached copy exists?

- download:

  `NULL` (default) or a function taking a file URL and returning the
  file as a data frame with columns `name`, `date` and `ret`. Replace it
  in tests.

## Value

A tibble with `date` and one column per factor, in decimals.

## Details

**Names.** `location` takes lower-case ISO 3166-1 alpha-3 codes
(`"usa"`, `"jpn"`, `"vnm"`) or the regions `"world"`, `"world_ex_us"`,
`"developed"`, `"emerging"` and `"frontier"`. `factors` takes
`"all_factors"`, `"all_themes"`, `"mkt"` (the market), factor names such
as `"be_me"` (book-to-market) or `"ret_12_1"` (momentum), or theme names
such as `"value"`. Each location and name is one file, listed at
<https://jkpfactors.com/data>. A combination that does not exist fails
with an error. With several locations, columns are named
`<location>_<factor>`, such as `jpn_mktrf`, for
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)'s
`market_by`.

**Units.** Returns are decimal US-dollar returns. `mktrf` is the
market's return in excess of the US one-month Treasury bill. Factors are
signed so their expected return is positive. Pair them with stock
returns in US dollars
([`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)),
and take a risk-free rate from
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md)
or
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md)
for models that need `rf`.

**Weights.** The default capped value weights suit factors but tilt the
market toward smaller stocks. For the market of a market model, ask for
`weighting = "vw"`.

The data are licensed CC BY-NC 4.0: cite the paper and do not use them
commercially. Daily files are large (about 50 MB zipped for the US), so
pass a `cache`.

## References

Jensen, T. I., Kelly, B., & Pedersen, L. H. (2023). Is there a
replication crisis in finance? *Journal of Finance*, 78(5), 2465-2518.
[doi:10.1111/jofi.13249](https://doi.org/10.1111/jofi.13249)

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
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md)

## Examples

``` r
if (FALSE) { # \dontrun{
zoo <- es_jkp_factors("usa", cache = es_cache_dir())
ff <- es_factors("ff3", cache = es_cache_dir())
md <- merge(ff, zoo[names(zoo) != "mktrf"], by = "date")
d <- es_data(my_returns, my_events,
  market_data = md, market = "market", rf = "rf",
  factors = setdiff(names(md), c("date", "market", "rf"))
)
es_fit(d, es_model_zoo(setdiff(names(zoo), c("date", "mktrf")), k = "er"))

# each firm's home market, for es_data(market_by = )
home <- es_jkp_factors(c("jpn", "deu", "usa"), "mkt", weighting = "vw", cache = es_cache_dir())
} # }
```
