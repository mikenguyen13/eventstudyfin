# Build daily returns from prices

Computes simple returns from closing prices, adding cash dividends and
undoing splits and other share adjustments: \$\$R\_{it} =
\frac{P\_{it}/A\_{it} + D\_{it}/A\_{it}}{P\_{i,t-1}/A\_{i,t-1}} - 1,\$\$
where \\P\\ is the price, \\D\\ the cash dividend paid on day \\t\\
(ex-date) and \\A\\ a cumulative adjustment factor. \\A\\ follows the
CRSP convention (`cfacpr`): dividing a raw price by it gives a series
that a split does not break, so \\A\\ halves on the date of a 2-for-1
split. With `adjust = NULL` prices are assumed already adjusted (e.g. an
"adjusted close"), and with `dividend = NULL` the return is the price
return only. Negative prices (CRSP bid-ask midpoints) are used in
absolute value.

## Usage

``` r
es_returns_from_prices(
  data,
  firm = "firm",
  date = "date",
  price = "price",
  dividend = NULL,
  adjust = NULL,
  calendar = NULL,
  trade_to_trade = FALSE
)
```

## Arguments

- data:

  Data frame with one row per firm and date.

- firm, date, price:

  Column names of the firm id, the date and the closing price.

- dividend:

  Optional column of cash dividends per share, recorded on the
  ex-dividend date (missing means no dividend).

- adjust:

  Optional column of the cumulative price adjustment factor (CRSP
  `cfacpr` convention: adjusted price = price / adjust).

- calendar:

  Optional vector of trading dates. Default: every date in `data`.

- trade_to_trade:

  If `TRUE`, a missing price marks a day without a trade and the next
  return runs from the last traded price, spanning the gap (Maynes and
  Rumsey 1993). Default `FALSE`: the return after a missing price is
  `NA`. Pair with `es_data(trade_to_trade = TRUE)`.

## Value

`data` with a numeric column `ret` added, rows in their original order.
The first date of each firm has `ret = NA`.

## Details

\\t-1\\ is the previous date on the trading `calendar`, not the firm's
previous row: if a stock has no price on \\t-1\\ (it did not trade),
\\R\_{it}\\ is missing rather than a multi-day return booked on one day,
so a non-trading day never shifts the event clock or inflates one day's
variance. Thin-trading rules in
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
(`max_missing_event`, `max_zero_returns`) then decide what to do with
such events.

[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
calls this function when you pass `price =` instead of `ret =`; use it
directly to inspect the returns, or to build a market index return from
index levels.

## References

Center for Research in Security Prices (CRSP). *Data Descriptions Guide:
CRSP US Stock and Index Databases*, "Returns" and "Factor to Adjust
Price".

Maynes, E., & Rumsey, J. (1993). Conducting event studies with thinly
traded stocks. *Journal of Banking and Finance*, 17(1), 145-157.

Campbell, J. Y., Lo, A. W., & MacKinlay, A. C. (1997). *The Econometrics
of Financial Markets*, chapter 1. Princeton University Press.

## Examples

``` r
p <- data.frame(firm = "A", date = as.Date("2024-01-01") + 0:4,
                price = c(100, 102, 51, 52, 52),
                dividend = c(0, 0, 0, 1, 0),
                adjust = c(2, 2, 1, 1, 1))   # 2-for-1 split on day 3
es_returns_from_prices(p, dividend = "dividend", adjust = "adjust")
#>   firm       date price dividend adjust        ret
#> 1    A 2024-01-01   100        0      2         NA
#> 2    A 2024-01-02   102        0      2 0.02000000
#> 3    A 2024-01-03    51        0      1 0.00000000
#> 4    A 2024-01-04    52        1      1 0.03921569
#> 5    A 2024-01-05    52        0      1 0.00000000
```
