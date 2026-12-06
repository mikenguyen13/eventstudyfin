# Classify trades as buyer- or seller-initiated

Matches each trade to the quote prevailing just before it and signs it
as a buy (+1) or a sell (-1):

- `"lee_ready"`: quote rule (above the midquote is a buy, below a sell),
  tick test at the midquote (Lee and Ready 1991);

- `"emo"`: at the ask a buy, at the bid a sell, tick test otherwise
  (Ellis, Michaely and O'Hara 2000);

- `"quote"`: quote rule only, unsigned at the midquote;

- `"tick"`: tick test only, needs no quotes: a trade above the last
  different price is a buy, below it a sell.

## Usage

``` r
es_sign_trades(
  trades,
  quotes = NULL,
  firm = "firm",
  time = "time",
  price = "price",
  size = "size",
  bid = "bid",
  ask = "ask",
  method = c("lee_ready", "emo", "quote", "tick"),
  quote_lag = 0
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

- method:

  `"lee_ready"`, `"emo"`, `"quote"` or `"tick"`.

- quote_lag:

  Seconds subtracted from the trade time before matching.

## Value

The trades as a tibble with `firm`, `time`, `date`, `price`, `size`, the
matched `bid`, `ask` and `mid`, and `sign` (1, -1 or `NA`), sorted by
firm and time.

## Details

The prevailing quote is the last quote of the same firm and day strictly
before the trade time minus `quote_lag` seconds. Lee and Ready (1991)
used a five-second lag for the reporting delays of 1980s data; with
modern millisecond timestamps the prior quote with no lag is the
recommended match (Holden and Jacobsen 2014). Quotes with a non-positive
bid or an ask at or below the bid are dropped. The tick test looks back
only within the same firm and day.

## References

Ellis, K., Michaely, R., & O'Hara, M. (2000). The accuracy of trade
classification rules: Evidence from Nasdaq. *Journal of Financial and
Quantitative Analysis*, 35(4), 529-551.

Holden, C. W., & Jacobsen, S. (2014). Liquidity measurement problems in
fast, competitive markets: Expensive and cheap solutions. *Journal of
Finance*, 69(4), 1747-1785.

Lee, C. M. C., & Ready, M. J. (1991). Inferring trade direction from
intraday data. *Journal of Finance*, 46(2), 733-746.

## See also

Other outcome builders:
[`es_bond_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bond_returns.md),
[`es_consensus()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_consensus.md),
[`es_flows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_flows.md),
[`es_implied_move()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_implied_move.md),
[`es_liquidity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_liquidity.md),
[`es_microstructure()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_microstructure.md),
[`es_pin()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pin.md)

## Examples

``` r
t0 <- as.POSIXct("2024-03-01 10:00:00", tz = "America/New_York")
quotes <- data.frame(
  firm = "A", time = t0 + c(0, 60), bid = c(9.99, 10.00),
  ask = c(10.01, 10.02)
)
trades <- data.frame(
  firm = "A", time = t0 + c(30, 40, 90),
  price = c(10.01, 10.00, 10.00), size = c(100, 200, 300)
)
es_sign_trades(trades, quotes)
#> # A tibble: 3 × 9
#>   firm  time                price  size date         bid   ask   mid  sign
#>   <chr> <dttm>              <dbl> <dbl> <date>     <dbl> <dbl> <dbl> <dbl>
#> 1 A     2024-03-01 10:00:30  10.0   100 2024-03-01  9.99  10.0  10       1
#> 2 A     2024-03-01 10:00:40  10     200 2024-03-01  9.99  10.0  10      -1
#> 3 A     2024-03-01 10:01:30  10     300 2024-03-01 10     10.0  10.0    -1
```
