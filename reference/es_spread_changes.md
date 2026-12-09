# Spread and yield changes for bond and CDS event studies

Turns levels of credit default swap spreads, bond yield spreads or
yields into changes between consecutive quotes, so the usual pipeline
measures abnormal changes instead of abnormal returns. Pass the changes
to
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
as `ret`, and the change of a matching index (a CDS index, or a rating
and maturity benchmark) as the market: `model = "market_adjusted"` then
gives the abnormal spread change, the firm's change minus the index's
(Hull, Predescu and White 2004; Norden and Weber 2004), and
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
the cumulative abnormal change.

## Usage

``` r
es_spread_changes(
  data,
  cols = "spread",
  firm = "firm",
  date = "date",
  unit = c("bp", "percent", "decimal"),
  change = c("absolute", "relative"),
  level = deprecated()
)
```

## Arguments

- data:

  Quotes in long format: firm-level spreads, or date-level index levels
  (`firm = NULL`).

- cols:

  Columns holding the levels; each gains a column `<col>_change`.

- firm:

  Firm column, or `NULL` when every row is a date of the same series.

- date:

  Date column.

- unit:

  Quote unit of absolute changes: `"bp"` (default), `"percent"` or
  `"decimal"`. Not used for relative changes.

- change:

  `"absolute"` (default) or `"relative"`.

- level:

  **\[deprecated\]** Use `cols`.

## Value

`data` with the change columns.

## Details

- `change = "absolute"`: \\S_t - S\_{t-1}\\, in decimals whatever the
  quote unit (25 basis points become 0.0025), so multiply by 10,000 to
  report basis points.

- `change = "relative"`: \\S_t / S\_{t-1} - 1\\, which scales with the
  spread level and suits samples that mix safe and distressed names.

A change runs from the previous quote of the same series, so a day
without a quote neither breaks the series nor counts as no change.
Changes add up over a window but do not compound, so use CARs, not
BHARs, and keep simple returns (`return_type = "simple"`). Spreads move
opposite to prices: bad news widens them.

For bond *returns* instead (Bessembinder, Kahle, Maxwell and Xu 2009),
build them from dirty prices (clean price plus accrued interest) with
coupons as dividends,
`es_returns_from_prices(price = "dirty", dividend = "coupon")`, and
benchmark each bond against its rating and maturity portfolio with
`es_data(market_by = )`.

## References

Bessembinder, H., Kahle, K. M., Maxwell, W. F., & Xu, D. (2009).
Measuring abnormal bond performance. *Review of Financial Studies*,
22(10), 4219-4258.

Hull, J., Predescu, M., & White, A. (2004). The relationship between
credit default swap spreads, bond yields, and credit rating
announcements. *Journal of Banking and Finance*, 28(11), 2789-2811.

Norden, L., & Weber, M. (2004). Informational efficiency of credit
default swap and stock markets: The impact of credit rating
announcements. *Journal of Banking and Finance*, 28(11), 2813-2843.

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
[`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md),
[`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md),
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md),
[`es_read()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md),
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md),
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)

## Examples

``` r
cds <- data.frame(firm = "A", date = as.Date("2024-03-01") + 0:3, spread = c(120, 125, NA, 150))
es_spread_changes(cds)
#>   firm       date spread spread_change
#> 1    A 2024-03-01    120            NA
#> 2    A 2024-03-02    125        0.0005
#> 3    A 2024-03-03     NA            NA
#> 4    A 2024-03-04    150        0.0025
es_spread_changes(cds, change = "relative")
#>   firm       date spread spread_change
#> 1    A 2024-03-01    120            NA
#> 2    A 2024-03-02    125    0.04166667
#> 3    A 2024-03-03     NA            NA
#> 4    A 2024-03-04    150    0.20000000
```
