# Build Fama-French style factors from stock-level data

Constructs market, size, value, profitability, investment and momentum
factors from firm returns and sorting characteristics, following Fama
and French (1993, 2015): stocks are split at the median of `size` and at
the 30th/70th percentiles of each characteristic, value-weighted 2 x 3
portfolio returns are formed with *lagged* market capitalisation, and
each factor is a long-short combination of those portfolios. Use it for
markets without a published factor library, such as Vietnam (see
[`vignette("complete-guide")`](https://mikenguyen13.github.io/eventstudyfin/articles/complete-guide.md),
Appendix A.2), instead of borrowing US factors.

## Usage

``` r
es_build_factors(
  returns,
  characteristics,
  rf = NULL,
  firm = "firm",
  date = "date",
  ret = "ret",
  mktcap = "mktcap",
  formation_date = "formation_date",
  size = "size",
  bm = NULL,
  op = NULL,
  inv = NULL,
  mom = NULL,
  breakpoints = c(0.3, 0.7),
  size_breakpoint = 0.5,
  sort = c("independent", "dependent"),
  breakpoint_universe = NULL
)
```

## Arguments

- returns:

  Data frame of firm returns: `firm`, `date`, `ret` (simple, decimal)
  and `mktcap` (market capitalisation on that date, any units). The
  weight for date t is the firm's market cap on its previous
  observation, so no portfolio uses information from t.

- characteristics:

  Data frame with `firm`, `formation_date`, `size` and any of the
  characteristic columns named in `bm`, `op`, `inv`, `mom`.

- rf:

  Optional data frame with columns `date` and `rf` (per-period risk-free
  rate) to compute `mktrf`.

- firm, date, ret, mktcap, formation_date, size:

  Column names.

- bm, op, inv, mom:

  Column names in `characteristics` of book-to-market, operating
  profitability, investment and prior-return momentum, or `NULL` to skip
  that factor.

- breakpoints:

  Characteristic percentiles, default `c(0.3, 0.7)`.

- size_breakpoint:

  Size percentile, default `0.5` (median).

- sort:

  `"independent"` (characteristic breakpoints over all stocks, as in
  Fama and French 1993) or `"dependent"` (within each size group).

- breakpoint_universe:

  Optional logical column in `characteristics` marking the stocks used
  to compute breakpoints, the analogue of NYSE breakpoints (e.g.
  main-board stocks only). Default: all stocks.

## Value

A tibble with one row per return date: `date`, `n_firms`, `market`, `rf`
and `mktrf` (when `rf` is given), and one column per factor built. The
names match the package's factor roles, so the result can be passed to
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
as `market_data` directly.

## Details

Timing is set by `characteristics`: each row says which group a firm
belongs to from `formation_date` until the next formation date of that
characteristic. The standard Fama-French timing (portfolios formed each
July from June size and fiscal-year t-1 accounting data over December
market equity) is the user's choice of `formation_date` and inputs; the
function only sorts and aggregates, so it works for annual
(size/value/profitability/investment) and monthly (momentum) schedules
in the same table.

Factor definitions, with S/B small/big and L/M/H the 30/70 groups:

- `smb`: average over the available `bm`, `op`, `inv` sorts of mean(S
  portfolios) - mean(B portfolios) (Fama and French 2015); with none of
  them, small minus big from the size split alone.

- `hml`: (SH + BH)/2 - (SL + BL)/2 on `bm`.

- `rmw`: robust minus weak, the same on `op`.

- `cma`: conservative minus aggressive, (SL + BL)/2 - (SH + BH)/2 on
  `inv`.

- `umd`: up minus down, the same as `hml` on `mom` (Carhart 1997).

- `market`: value-weighted return of all stocks with a return and a
  lagged weight; `mktrf = market - rf`.

## References

Carhart, M. M. (1997). On persistence in mutual fund performance.
*Journal of Finance*, 52(1), 57-82.

Fama, E. F., & French, K. R. (1993). Common risk factors in the returns
on stocks and bonds. *Journal of Financial Economics*, 33(1), 3-56.

Fama, E. F., & French, K. R. (2015). A five-factor asset pricing model.
*Journal of Financial Economics*, 116(1), 1-22.

## See also

Other data sources:
[`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md),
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
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

## Examples

``` r
set.seed(1)
firms <- sprintf("F%02d", 1:40)
dates <- seq(as.Date("2020-01-01"), by = "month", length.out = 36)
returns <- expand.grid(firm = firms, date = dates, stringsAsFactors = FALSE)
returns$ret <- rnorm(nrow(returns), 0.01, 0.08)
returns$mktcap <- exp(rnorm(nrow(returns), 5, 1))
july <- as.Date(c("2020-07-01", "2021-07-01", "2022-07-01"))
chars <- expand.grid(
  firm = firms, formation_date = july,
  stringsAsFactors = FALSE
)
chars$size <- exp(rnorm(nrow(chars), 5, 1))
chars$bm <- exp(rnorm(nrow(chars)))
f <- es_build_factors(returns, chars, bm = "bm")
head(f)
#> # A tibble: 6 × 5
#>   date       n_firms  market     smb      hml
#>   <date>       <int>   <dbl>   <dbl>    <dbl>
#> 1 2020-02-01      40  0.0108 NA      NA      
#> 2 2020-03-01      40  0.0243 NA      NA      
#> 3 2020-04-01      40 -0.0137 NA      NA      
#> 4 2020-05-01      40  0.0363 NA      NA      
#> 5 2020-06-01      40  0.0180 NA      NA      
#> 6 2020-07-01      40  0.0200  0.0128 -0.00472
```
