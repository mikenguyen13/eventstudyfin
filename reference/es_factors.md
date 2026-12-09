# Factors of the published factor models

Downloads the factors a model needs from their authors' own libraries
and returns one date-level table in the package's role names, in
decimals, ready for
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md):

## Usage

``` r
es_factors(
  model = "ff3",
  frequency = c("daily", "monthly"),
  region = "US",
  cache = NULL,
  refresh = FALSE
)
```

## Arguments

- model:

  One or more names of linear factor models, e.g. `"ff3"`, `"ff6"`,
  `"q5"`, `"sy4"`, `"dhs3"`, `"bs6"`. See
  [es_models](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md).

- frequency:

  `"daily"` or `"monthly"` (dates are month ends).

- region:

  French-library region for the Fama-French roles (see
  [`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md)).
  The other families cover the US only.

- cache:

  `NULL` (default, nothing is stored) or a folder for cached downloads,
  such as
  [`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md).

- refresh:

  Download again even when a cached copy exists?

## Value

A tibble with `date`, `market`, `rf` and the model's factor roles.

## Details

|  |  |
|----|----|
| roles | source |
| `mktrf`, `smb`, `hml`, `rmw`, `cma`, `umd`, `rf`, `market` | French data library, [`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md) |
| `me`, `ia`, `roe`, `eg` | Hou, Xue and Zhang, <https://global-q.org/factors.html> |
| `smb_sy`, `mgmt`, `perf` | Robert Stambaugh's website (to December 2016) |
| `pead`, `fin` | Kent Daniel's website (monthly, to December 2018) |
| `hml_m` | AQR, "The Devil in HML's Details" data set |

Every model takes `mktrf` and `rf` from the French library, so the
tables of several models merge and compare on one
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).
When any requested model needs `rmw` or `cma`, all Fama-French roles
come from the five-factor file, whose `smb` differs slightly from the
three-factor file's (Fama and French 2015). Request `"ff3"` on its own
for the three-factor file. Sources are joined by date and keep their own
sample periods: a role is `NA` outside its source's coverage, and
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
drops events whose estimation window lacks it. The q-factors are updated
each February under a new file name, read from the global-q.org factor
page.

## References

Asness, C., & Frazzini, A. (2013). The devil in HML's details. *Journal
of Portfolio Management*, 39(4), 49-68.

Daniel, K., Hirshleifer, D., & Sun, L. (2020). Short- and long-horizon
behavioral factors. *Review of Financial Studies*, 33(4), 1673-1736.

Fama, E. F., & French, K. R. (2015). A five-factor asset pricing model.
*Journal of Financial Economics*, 116(1), 1-22.

Hou, K., Mo, H., Xue, C., & Zhang, L. (2021). An augmented q-factor
model with expected growth. *Review of Finance*, 25(1), 1-41.

Stambaugh, R. F., & Yuan, Y. (2017). Mispricing factors. *Review of
Financial Studies*, 30(4), 1270-1315.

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
fac <- es_factors(c("ff5", "q5", "sy4"), cache = es_cache_dir())
d <- es_data(my_returns, my_events,
  market_data = fac, market = "market", rf = "rf",
  factors = es_factor_roles(c("ff5", "q5", "sy4"))
)
es_compare(d, models = c("market", "ff5", "q5", "sy4"))
} # }
```
