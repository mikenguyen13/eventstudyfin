# Daily liquidity measures

Builds firm-day liquidity and trading-cost measures from daily data
(prices, high and low, closing bid and ask, volume), ready for
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md).
Every measure for day \\t\\ uses only data up to \\t\\, so an event-day
value cannot reflect what happens after it.

## Usage

``` r
es_liquidity(
  data,
  firm = "firm",
  date = "date",
  ret = NULL,
  close = NULL,
  high = NULL,
  low = NULL,
  bid = NULL,
  ask = NULL,
  volume = NULL,
  dollar_volume = NULL,
  measures = NULL,
  roll_window = 21L
)
```

## Arguments

- data:

  Data frame with one row per firm and trading day.

- firm, date:

  Column names of the firm id and date.

- ret, close, high, low, bid, ask, volume, dollar_volume:

  Column names of the daily return, closing price, high, low, closing
  bid and ask, share volume and dollar volume; `NULL` if not available.

- measures:

  Measures to build; default every measure the columns allow.

- roll_window:

  Days in the rolling window of `roll`.

## Value

A tibble with `firm`, `date` and one column per measure, sorted by firm
and date.

## Details

- `quoted_spread`: closing relative quoted spread \\(A_t - B_t)/M_t\\
  with \\M_t = (A_t + B_t)/2\\, a good proxy for the intraday effective
  spread (Chung and Zhang 2014).

- `amihud`: \\\|r_t\| / DV_t \times 10^6\\, the price move per million
  of dollar volume (Amihud 2002). `DV` is `dollar_volume`, or `close`
  times `volume`. Missing on days without volume.

- `cs_spread`: the Corwin and Schultz (2012) high-low spread from days
  \\t-1\\ and \\t\\, with their overnight adjustment (day \\t\\'s high
  and low shifted by the gap to the previous close) and negative two-day
  estimates set to zero.

- `ar_spread`: the Abdi and Ranaldo (2017) close-high-low spread,
  \\\sqrt{\max\\4(c\_{t-1} - \eta\_{t-1})(c\_{t-1} - \eta_t), 0\\}\\,
  with \\c\\ the log close and \\\eta\\ the log mid-range. Single-day
  values are noisy; the cumulative abnormal value over a window is the
  quantity to test.

- `roll`: \\2\sqrt{-\mathrm{cov}(r_k, r\_{k-1})}\\ over the
  `roll_window` days ending at \\t\\ (Roll 1984), zero when the
  autocovariance is positive, missing with fewer than half the window.

- `zero_return`: indicator of a zero return, whose mean is the Lesmond,
  Ogden and Trzcinka (1999) zero-return frequency.

- `parkinson`: range-based volatility \\\ln(H_t/L_t)/\sqrt{4\ln 2}\\
  (Parkinson 1980), a daily volatility proxy that needs no intraday
  data.

Spreads are proportions (0.01 = 1%). Spreads, Amihud and the range are
right-skewed: use `transform = "log"` in
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md),
with a small `constant` for the zero-floored `cs_spread`, `ar_spread`
and `roll`.

## References

Abdi, F., & Ranaldo, A. (2017). A simple estimation of bid-ask spreads
from daily close, high, and low prices. *Review of Financial Studies*,
30(12), 4437-4480.

Amihud, Y. (2002). Illiquidity and stock returns: Cross-section and
time-series effects. *Journal of Financial Markets*, 5(1), 31-56.

Chung, K. H., & Zhang, H. (2014). A simple approximation of intraday
spreads using daily data. *Journal of Financial Markets*, 17, 94-120.

Corwin, S. A., & Schultz, P. (2012). A simple way to estimate bid-ask
spreads from daily high and low prices. *Journal of Finance*, 67(2),
719-760.

Lesmond, D. A., Ogden, J. P., & Trzcinka, C. A. (1999). A new estimate
of transaction costs. *Review of Financial Studies*, 12(5), 1113-1141.

Parkinson, M. (1980). The extreme value method for estimating the
variance of the rate of return. *Journal of Business*, 53(1), 61-65.

Roll, R. (1984). A simple implicit measure of the effective bid-ask
spread in an efficient market. *Journal of Finance*, 39(4), 1127-1139.

## See also

[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md)
to test the measures around events;
[`es_microstructure()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_microstructure.md)
for spreads from trade and quote data.

Other outcome builders:
[`es_bond_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bond_returns.md),
[`es_consensus()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_consensus.md),
[`es_flows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_flows.md),
[`es_implied_move()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_implied_move.md),
[`es_microstructure()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_microstructure.md),
[`es_pin()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pin.md),
[`es_sign_trades()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sign_trades.md)

## Examples

``` r
set.seed(1)
n <- 60
close <- 20 * exp(cumsum(rnorm(n, 0, 0.01)))
px <- data.frame(
  firm = "A", date = as.Date("2020-01-01") + 0:(n - 1),
  close = close, high = close * 1.01, low = close * 0.99,
  bid = close - 0.01, ask = close + 0.01,
  volume = rpois(n, 1e5)
)
px$ret <- c(NA, diff(px$close) / px$close[-n])
liq <- es_liquidity(px,
  ret = "ret", close = "close", high = "high",
  low = "low", bid = "bid", ask = "ask", volume = "volume"
)
head(liq)
#> # A tibble: 6 × 9
#>   firm  date       quoted_spread    amihud cs_spread ar_spread  roll zero_return
#>   <chr> <date>             <dbl>     <dbl>     <dbl>     <dbl> <dbl>       <dbl>
#> 1 A     2020-01-01      0.00101  NA        NA         NA          NA          NA
#> 2 A     2020-01-02      0.00100   0.000923  0.0156     0          NA           0
#> 3 A     2020-01-03      0.00101   0.00422   0          0.00130    NA           0
#> 4 A     2020-01-04      0.000997  0.00803   0          0          NA           0
#> 5 A     2020-01-05      0.000994  0.00165   0.0120     0          NA           0
#> 6 A     2020-01-06      0.00100   0.00407   0.000193   0.00128    NA           0
#> # ℹ 1 more variable: parkinson <dbl>
```
