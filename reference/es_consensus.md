# Analyst consensus, dispersion and revisions

Turns individual analyst forecasts (IBES detail style) into a daily
consensus per firm, the input for event studies of analyst coverage,
forecast dispersion and revisions (Womack 1996; Kelly and Ljungqvist
2012). On each date the consensus uses each analyst's latest forecast
issued within the last `horizon` days, so stale forecasts drop out as
IBES does.

## Usage

``` r
es_consensus(
  forecasts,
  dates,
  firm = "firm",
  analyst = "analyst",
  date = "date",
  value = "value",
  target = NULL,
  horizon = 90
)
```

## Arguments

- forecasts:

  Data frame with one row per forecast.

- dates:

  Dates to report (e.g. the trading calendar). Each firm gets the dates
  from its first forecast to `horizon` days after its last.

- firm, analyst, date, value:

  Column names of the firm, analyst id, forecast (announcement) date and
  forecast value.

- target:

  Optional column of the forecast target (e.g. fiscal period end);
  consensus is then built per firm and target.

- horizon:

  Days a forecast stays active.

## Value

A tibble with `firm`, `target` (if given), `date` and the columns above.

## Details

Columns: `n_analysts`, the consensus `mean` and `median`, `sd`,
`dispersion` (\\sd/\|mean\|\\, missing at a zero mean; scale `sd` by
price yourself when the mean can be near zero, as for EPS), `revision`
(change of the mean from the previous date), and `n_up` / `n_down`, the
number of analysts raising or cutting their own forecast that day
(forecasts dated between two output dates count on the next one).

## References

Kelly, B., & Ljungqvist, A. (2012). Testing asymmetric-information asset
pricing models. *Review of Financial Studies*, 25(5), 1366-1413.

Womack, K. L. (1996). Do brokerage analysts' recommendations have
investment value? *Journal of Finance*, 51(1), 137-167.

## See also

Other outcome builders:
[`es_bond_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bond_returns.md),
[`es_flows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_flows.md),
[`es_implied_move()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_implied_move.md),
[`es_liquidity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_liquidity.md),
[`es_microstructure()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_microstructure.md),
[`es_pin()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pin.md),
[`es_sign_trades()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sign_trades.md)

## Examples

``` r
fc <- data.frame(firm = "A", analyst = c("x", "y", "x", "z"),
                 date = as.Date(c("2024-01-02", "2024-01-05", "2024-01-10", "2024-01-10")),
                 value = c(1.00, 1.20, 1.10, 0.90))
es_consensus(fc, dates = as.Date("2024-01-01") + 0:14)
#> # A tibble: 14 × 10
#>    firm  date       n_analysts  mean median     sd dispersion revision  n_up
#>    <chr> <date>          <dbl> <dbl>  <dbl>  <dbl>      <dbl>    <dbl> <int>
#>  1 A     2024-01-02          1  1       1   NA         NA      NA          0
#>  2 A     2024-01-03          1  1       1   NA         NA       0          0
#>  3 A     2024-01-04          1  1       1   NA         NA       0          0
#>  4 A     2024-01-05          2  1.1     1.1  0.141      0.129   0.100      0
#>  5 A     2024-01-06          2  1.1     1.1  0.141      0.129   0          0
#>  6 A     2024-01-07          2  1.1     1.1  0.141      0.129   0          0
#>  7 A     2024-01-08          2  1.1     1.1  0.141      0.129   0          0
#>  8 A     2024-01-09          2  1.1     1.1  0.141      0.129   0          0
#>  9 A     2024-01-10          3  1.07    1.1  0.153      0.143  -0.0333     1
#> 10 A     2024-01-11          3  1.07    1.1  0.153      0.143   0          0
#> 11 A     2024-01-12          3  1.07    1.1  0.153      0.143   0          0
#> 12 A     2024-01-13          3  1.07    1.1  0.153      0.143   0          0
#> 13 A     2024-01-14          3  1.07    1.1  0.153      0.143   0          0
#> 14 A     2024-01-15          3  1.07    1.1  0.153      0.143   0          0
#> # ℹ 1 more variable: n_down <int>
```
