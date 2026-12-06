# Order and fund flow measures

Builds firm-day (or fund-period) flow outcomes for
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md):

## Usage

``` r
es_flows(
  data,
  firm = "firm",
  date = "date",
  buy = NULL,
  sell = NULL,
  scale = NULL,
  tna = NULL,
  ret = NULL
)
```

## Arguments

- data:

  Data frame with one row per firm (or fund) and date.

- firm, date:

  Column names of the id and date.

- buy, sell:

  Columns of purchase and sale volumes.

- scale:

  Optional column scaling the net flow.

- tna, ret:

  Columns of total net assets and the period return, for fund flows.

## Value

A tibble with `firm`, `date` and the flow columns the inputs allow
(`net`, `imbalance`, `net_scaled`, `dollar_flow`, `flow`), sorted by
firm and date.

## Details

- **Buy and sell volumes** (`buy`, `sell`): any investor group whose
  purchases and sales you observe, such as foreign investors (reported
  daily on many emerging markets, including Vietnam), insiders, short
  sellers or institutions. `net = buy - sell`;
  `imbalance = (buy - sell)/(buy + sell)`, the net purchase ratio of
  Lakonishok and Lee (2001); with `scale` (shares outstanding or market
  value in the same units), `net_scaled = net/scale`.

- **Fund flows** (`tna`, `ret`): the net new money of Sirri and Tufano
  (1998), \\F_t = TNA_t - TNA\_{t-1}(1 + r_t)\\ (`dollar_flow`) and
  \\f_t = F_t/TNA\_{t-1}\\ (`flow`), with \\r_t\\ the fund's return over
  the period. Fund mergers show up as flows; remove them first.

Imbalances and scaled flows are already deviations, so `model = "mean"`
or `"zero"` with `transform = "none"` in
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md)
is natural; dollar flows are heavy-tailed, so use `transform = "asinh"`.

## References

Lakonishok, J., & Lee, I. (2001). Are insider trades informative?
*Review of Financial Studies*, 14(1), 79-111.

Sirri, E. R., & Tufano, P. (1998). Costly search and mutual fund flows.
*Journal of Finance*, 53(5), 1589-1622.

## See also

Other outcome builders:
[`es_bond_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bond_returns.md),
[`es_consensus()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_consensus.md),
[`es_implied_move()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_implied_move.md),
[`es_liquidity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_liquidity.md),
[`es_microstructure()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_microstructure.md),
[`es_pin()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pin.md),
[`es_sign_trades()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sign_trades.md)

## Examples

``` r
foreign <- data.frame(firm = "A", date = as.Date("2024-01-01") + 0:3,
                      buy = c(100, 50, 0, 80), sell = c(20, 50, 10, 0),
                      shares = 1e4)
es_flows(foreign, buy = "buy", sell = "sell", scale = "shares")
#> # A tibble: 4 × 5
#>   firm  date         net imbalance net_scaled
#>   <chr> <date>     <dbl>     <dbl>      <dbl>
#> 1 A     2024-01-01    80     0.667      0.008
#> 2 A     2024-01-02     0     0          0    
#> 3 A     2024-01-03   -10    -1         -0.001
#> 4 A     2024-01-04    80     1          0.008

funds <- data.frame(firm = "F1", date = as.Date("2024-01-31") + c(0, 29, 60),
                    tna = c(100, 112, 110), ret = c(NA, 0.02, -0.03))
es_flows(funds, tna = "tna", ret = "ret")
#> # A tibble: 3 × 4
#>   firm  date       dollar_flow    flow
#>   <chr> <date>           <dbl>   <dbl>
#> 1 F1    2024-01-31       NA    NA     
#> 2 F1    2024-02-29       10     0.1   
#> 3 F1    2024-03-31        1.36  0.0121
```
