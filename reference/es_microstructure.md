# Daily market-quality measures from trade and quote data

Aggregates intraday trades and quotes (TAQ-style) to one row per firm
and day: trading activity, quoted and effective spreads, the realized
spread and price impact, depth, order imbalance overall and by trade
size, retail order imbalance, and Kyle's lambda. Feed the result to
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md)
to test, for example, whether spreads widen or informed trading rises
around announcements (Lee, Mucklow and Ready 1993; Krinsky and Lee
1996).

## Usage

``` r
es_microstructure(
  trades,
  quotes = NULL,
  firm = "firm",
  time = "time",
  price = "price",
  size = "size",
  bid = "bid",
  ask = "ask",
  bid_size = NULL,
  ask_size = NULL,
  exchange = NULL,
  retail_venue = "D",
  method = c("lee_ready", "emo", "quote", "tick"),
  quote_lag = 0,
  horizon = 300,
  size_cutoffs = c(5000, 50000),
  interval = 300
)
```

## Arguments

- trades:

  Data frame of trades: firm, time (POSIXct), price, size.

- quotes:

  Data frame of quotes: firm, time, bid, ask. `NULL` only for
  `method = "tick"`.

- firm, time, price, size, bid, ask:

  Column names (the same `firm` and `time` names in both tables).

- bid_size, ask_size:

  Optional quote size columns, for `depth`.

- exchange:

  Optional trade venue column, for retail trades.

- retail_venue:

  Venue code of off-exchange trades.

- method:

  `"lee_ready"`, `"emo"`, `"quote"` or `"tick"`.

- quote_lag:

  Seconds subtracted from the trade time before matching.

- horizon:

  Seconds after the trade for the realized spread.

- size_cutoffs:

  Dollar trade sizes separating small, medium and large trades.

- interval:

  Seconds per period for Kyle's lambda.

## Value

A tibble with one row per firm and day: `firm`, `date`, `n_trades`,
`volume`, `dollar_volume`, `trade_size` and, when the inputs allow,
`quoted_spread`, `depth`, `effective_spread`, `realized_spread`,
`price_impact`, `buy_volume`, `sell_volume`, `oib`, `oib_trades`,
`n_small`, `n_large`, `oib_small`, `oib_large`, `retail_buy`,
`retail_sell`, `retail_oib`, `kyle_lambda`.

## Details

Trades are signed with
[`es_sign_trades()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sign_trades.md).
With \\q = \pm 1\\ the sign, \\p\\ the price, \\m\\ the prevailing
midquote and \\m\_{+h}\\ the midquote `horizon` seconds later (the last
quote of the day if the day ends first), all relative to \\m\\ and
weighted by dollar volume (Holden and Jacobsen 2014):

- effective spread \\2q(p - m)/m\\;

- realized spread \\2q(p - m\_{+h})/m\\, what the liquidity provider
  keeps;

- price impact \\2q(m\_{+h} - m)/m\\, the permanent, informational part,
  so effective = realized + impact.

The quoted spread \\(A - B)/M\\ and the depth (mean of bid and ask
sizes) are weighted by the time each quote stays in force within the
day. Order imbalance is \\(B - S)/(B + S)\\ of buyer- and
seller-initiated share volume (`oib`) or trade counts (`oib_trades`)
(Chordia, Roll and Subrahmanyam 2002). Trades below and above the two
dollar cutoffs in `size_cutoffs` give the small- and large-trade counts
and imbalances; trade size identified individual investors in older data
(Lee 1992), but after decimalization and order splitting it no longer
does.

**Retail trades** (`exchange` given): off-exchange trades (venue code
`retail_venue`, `"D"` in TAQ) at a price with a fraction of a cent
between 0 and 0.4 are retail sells and between 0.6 and 1 retail buys,
from the price improvement wholesalers give retail orders (Boehmer,
Jones, Zhang and Zhang 2021). The rule misses many retail trades and
misclassifies some (Barber, Huang, Jorion, Odean and Schwarz 2024), so
treat `retail_oib` as a noisy proxy.

**Kyle's lambda**: the slope of \\r_n = \lambda S_n + u_n\\ over the
`interval`-second periods of the day, with \\r_n\\ the change in the log
midquote and \\S_n = \sum_k q_k \sqrt{p_k v_k}\\ the signed square root
of dollar volume (Hasbrouck 2009; Goyenko, Holden and Trzcinka 2009).
Missing with fewer than ten periods.

## References

Barber, B. M., Huang, X., Jorion, P., Odean, T., & Schwarz, C. (2024). A
(sub)penny for your thoughts: Tracking retail investor activity in TAQ.
*Journal of Finance*, 79(4), 2403-2427.

Boehmer, E., Jones, C. M., Zhang, X., & Zhang, X. (2021). Tracking
retail investor activity. *Journal of Finance*, 76(5), 2249-2305.

Chordia, T., Roll, R., & Subrahmanyam, A. (2002). Order imbalance,
liquidity, and market returns. *Journal of Financial Economics*, 65(1),
111-130.

Goyenko, R. Y., Holden, C. W., & Trzcinka, C. A. (2009). Do liquidity
measures measure liquidity? *Journal of Financial Economics*, 92(2),
153-181.

Hasbrouck, J. (2009). Trading costs and returns for U.S. equities:
Estimating effective costs from daily data. *Journal of Finance*, 64(3),
1445-1477.

Krinsky, I., & Lee, J. (1996). Earnings announcements and the components
of the bid-ask spread. *Journal of Finance*, 51(4), 1523-1535.

Lee, C. M. C. (1992). Earnings news and small traders: An intraday
analysis. *Journal of Accounting and Economics*, 15(2-3), 265-302.

Lee, C. M. C., Mucklow, B., & Ready, M. J. (1993). Spreads, depths, and
the impact of earnings information: An intraday analysis. *Review of
Financial Studies*, 6(2), 345-374.

## See also

Other outcome builders:
[`es_bond_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bond_returns.md),
[`es_consensus()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_consensus.md),
[`es_flows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_flows.md),
[`es_implied_move()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_implied_move.md),
[`es_liquidity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_liquidity.md),
[`es_pin()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pin.md),
[`es_sign_trades()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sign_trades.md)

## Examples

``` r
set.seed(1)
t0 <- as.POSIXct("2024-03-01 09:30:00", tz = "America/New_York")
qt <- t0 + sort(runif(400, 0, 23400))
mid <- 50 + cumsum(rnorm(400, 0, 0.01))
quotes <- data.frame(
  firm = "A", time = qt, bid = mid - 0.02, ask = mid + 0.02,
  bid_size = 300, ask_size = 500
)
tt <- t0 + sort(runif(1000, 1, 23400))
m <- findInterval(as.numeric(tt), as.numeric(qt), left.open = TRUE)
side <- sample(c(-1, 1), 1000, replace = TRUE)
trades <- data.frame(
  firm = "A", time = tt,
  price = mid[pmax(m, 1)] + 0.02 * side,
  size = 100 * rpois(1000, 3) + 100
)
es_microstructure(trades, quotes, bid_size = "bid_size", ask_size = "ask_size")
#> # A tibble: 1 × 20
#>   firm  date       n_trades volume dollar_volume trade_size quoted_spread depth
#>   <chr> <date>        <dbl>  <dbl>         <dbl>      <dbl>         <dbl> <dbl>
#> 1 A     2024-03-01     1000 398400     19932683.       398.      0.000799   400
#> # ℹ 12 more variables: effective_spread <dbl>, realized_spread <dbl>,
#> #   price_impact <dbl>, buy_volume <dbl>, sell_volume <dbl>, oib <dbl>,
#> #   oib_trades <dbl>, n_small <dbl>, n_large <dbl>, oib_small <dbl>,
#> #   oib_large <dbl>, kyle_lambda <dbl>
```
