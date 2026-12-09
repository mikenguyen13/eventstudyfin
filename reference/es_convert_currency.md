# Convert returns to another currency

Turns local-currency returns into returns to an investor in currency
`to`: \$\$1 + R^{to}\_t = (1 + R_t) \\ S_t / S\_{t-1}\$\$ with \\S_t\\
the price of one unit of the local currency in `to` (US dollars per yen,
say) at date t, and \\S\_{t-1}\\ the rate at the series' previous
observation, so the currency return spans the same days as the stock
return. The latest rate on or before a date is used when a date has
none.

## Usage

``` r
es_convert_currency(
  data,
  fx,
  ret = "ret",
  currency = "currency",
  to = "USD",
  firm = NULL,
  date = "date"
)
```

## Arguments

- data:

  Data frame of returns: firm-level `returns` or date-level
  `market_data`.

- fx:

  Exchange rates with columns `date`, `currency` and `rate` (units of
  `to` per unit of `currency`).

- ret:

  Return columns to convert.

- currency:

  Column of `data` with each row's currency, or one currency code for
  every row.

- to:

  Target currency; rows already in it are left unchanged.

- firm:

  Optional firm column, so each firm's previous observation sets its own
  interval.

- date:

  Date column.

## Value

`data` with the `ret` columns in currency `to`.

## Details

Convert every firm and index to one currency for a study in
common-currency terms; keep local returns with local indices to leave
currency noise out of the abnormal returns (Campbell, Cowan and Salotti
2010).

## References

Campbell, C. J., Cowan, A. R., & Salotti, V. (2010). Multi-country
event-study methods. *Journal of Banking and Finance*, 34(12),
3078-3090.

## See also

Other data sources:
[`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md),
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md),
[`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md),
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

## Examples

``` r
r <- data.frame(
  firm = "7203.T", date = as.Date("2024-01-04") + 0:2, ret = c(0.01, 0, -0.02),
  currency = "JPY"
)
fx <- data.frame(
  date = as.Date("2024-01-03") + 0:3, currency = "JPY",
  rate = c(0.00700, 0.00707, 0.00700, 0.00700)
)
es_convert_currency(r, fx, firm = "firm")
#>     firm       date         ret currency
#> 1 7203.T 2024-01-04  0.02010000      JPY
#> 2 7203.T 2024-01-05 -0.00990099      JPY
#> 3 7203.T 2024-01-06 -0.02000000      JPY
```
