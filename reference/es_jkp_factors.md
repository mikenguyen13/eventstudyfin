# The factor zoo of Jensen, Kelly and Pedersen

Downloads the global factor returns of Jensen, Kelly and Pedersen (2023)
from <https://jkpfactors.com>: 153 long-short factors, each signed so
its expected return is positive, built the same way in every country and
region, daily or monthly. The result is a wide table with one column per
factor, ready for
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
  refresh = FALSE
)
```

## Arguments

- location:

  A country's lower-case ISO 3166 alpha-3 code (`"usa"`, `"jpn"`,
  `"vnm"`, ...) or a region: `"world"`, `"world_ex_us"`, `"developed"`,
  `"emerging"` or `"frontier"`.

- factors:

  `"all_factors"` (default, all 153), `"all_themes"` (the 13 theme
  portfolios), or factor or theme names such as `"be_me"`, `"ret_12_1"`
  or `"value"`.

- frequency:

  `"daily"` or `"monthly"` (dates are month ends).

- weighting:

  `"vw_cap"` (default, value weights capped at the 80th NYSE size
  percentile), `"vw"` (value weights) or `"ew"` (equal weights).

- market:

  Add JKP's market return in excess of the Treasury bill rate, with the
  same `weighting`, as the column `mktrf`?

- cache:

  `NULL` (default, nothing is stored) or a folder for cached downloads,
  such as
  [`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md).

- refresh:

  Download again even when a cached copy exists?

## Value

A tibble with `date` and one column per factor, in decimals.

## Details

The data are licensed CC BY-NC 4.0: cite the paper and do not use them
commercially. Daily files are large (about 50 MB zipped for the US), so
pass a `cache`.

## References

Jensen, T. I., Kelly, B., & Pedersen, L. H. (2023). Is there a
replication crisis in finance? *Journal of Finance*, 78(5), 2465-2518.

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
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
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
zoo <- es_jkp_factors("usa", cache = es_cache_dir())
ff <- es_factors("ff3", cache = es_cache_dir())
md <- merge(ff, zoo[names(zoo) != "mktrf"], by = "date")
d <- es_data(my_returns, my_events,
  market_data = md, market = "market", rf = "rf",
  factors = setdiff(names(md), c("date", "market", "rf"))
)
es_fit(d, es_model_zoo(setdiff(names(zoo), c("date", "mktrf")), k = "er"))
} # }
```
