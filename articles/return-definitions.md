# Return definitions: simple, log, excess, prices and outliers

Before any model is fitted you decide what a “return” is. The choice
changes the numbers in your tables, so state it in the paper. This guide
shows each option of
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
and how it carries through abnormal returns (AR), cumulative abnormal
returns (CAR) and buy-and-hold abnormal returns (BHAR).

``` r

library(eventstudyfin)
base <- list(sim_returns, sim_events, market = "mkt", rf = "rf", quiet = TRUE)
```

## Simple or log returns

Inputs are always simple decimal returns, $`R = P_t/P_{t-1} - 1`$.
`return_type = "log"` converts firm, market and risk-free returns to
$`r = \log(1 + R)`$ before anything else happens.

``` r

d_simple <- do.call(es_data, base)
d_log <- do.call(es_data, c(base, return_type = "log"))
d_log
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            40 usable of 40 (40 firms)
#>   Estimation window: (-250,-11), min 100 obs
#>   Event window:      (-10,10)
#>   Returns:           log
#>   Roles available:   market, rf, mktrf
#>   Trading calendar:  568 days, 2015-01-02 to 2017-03-07
```

What changes downstream:

| Quantity | Simple returns | Log returns |
|----|----|----|
| AR | $`R_{it} - E[R_{it}]`$ | $`r_{it} - E[r_{it}]`$ |
| CAR | $`\sum_t AR_{it}`$, an approximation to the multi-day abnormal return | $`\sum_t AR_{it}`$, exact: $`\exp(CAR)-1`$ is the gross abnormal ratio minus one |
| BHAR | $`\prod_t(1+R_{it}) - \prod_t(1+E[R_{it}])`$ | compounded on the simple scale, $`\exp(\sum_t r_{it}) - \exp(\sum_t E[r_{it}])`$ |
| Calendar-time portfolios | supported | not allowed (a portfolio return averages simple returns) |

So log CARs add up, simple CARs are sums of simple ARs, and BHARs always
compound. Against the market benchmark the BHAR is identical on both
scales:

``` r

f_s <- es_fit(d_simple, "market")
f_l <- es_fit(d_log, "market")
b_s <- es_bhar(f_s, c(0, 10), benchmark = "market")
b_l <- es_bhar(f_l, c(0, 10), benchmark = "market")
all.equal(b_s$bhar, b_l$bhar)
#> [1] TRUE
```

CARs differ a little because daily log returns are smaller than simple
returns when returns are volatile (Jensen’s inequality):

``` r

cmp <- rbind(
  cbind(returns = "simple", es_test(f_s, test = c("t", "bmp"), window = c(-1, 1))),
  cbind(returns = "log", es_test(f_l, test = c("t", "bmp"), window = c(-1, 1)))
)
cmp[c("returns", "test", "estimate", "statistic", "p_value")]
#>   returns test   estimate statistic     p_value
#> 1  simple    t 0.01855382  3.139471 0.003221252
#> 2  simple  bmp 0.01855382  3.458609 0.001327930
#> 3     log    t 0.01850753  3.149842 0.003131695
#> 4     log  bmp 0.01850753  3.470791 0.001282838
```

Which to use? Short-window studies are almost insensitive to the choice.
Log returns are closer to normal and add over time, which helps tests
that assume normality over long windows; simple returns aggregate across
firms, which portfolio-based measures need (Campbell, Lo and MacKinlay
1997, ch. 1 and 4; Barber and Lyon 1997).

## Raw or excess returns

`excess = TRUE` subtracts the risk-free rate from firm and market
returns. The `rf` role is then zero, so CAPM and Fama-French models
(which already work in excess returns) give the same abnormal returns,
while the constant mean and market models become their excess-return
versions (Jensen’s alpha).

``` r

d_x <- do.call(es_data, c(base, excess = TRUE))
all.equal(es_fit(d_x, "capm")$ar$ar, es_fit(d_simple, "capm")$ar$ar)
#> [1] TRUE
```

With daily data the risk-free rate is tiny, so the choice rarely matters
for short windows; it matters for long horizons and for the
constant-mean model in high-rate periods.

## Building returns from prices

Many local data sets give prices, not returns. Pass `price =` (and, if
the source has them, `dividend =` for cash dividends on the ex-date and
`adjust =` for the cumulative adjustment factor in the CRSP `cfacpr`
convention).
[`es_returns_from_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_returns_from_prices.md)
does the arithmetic and you can call it directly:

``` r

p <- data.frame(firm = "A", date = as.Date("2024-01-01") + 0:4,
                price = c(100, 102, 51, 52, 52),
                dividend = c(0, 0, 0, 1, 0),
                adjust = c(2, 2, 1, 1, 1))  # 2-for-1 split on 3 January
es_returns_from_prices(p, dividend = "dividend", adjust = "adjust")
#>   firm       date price dividend adjust        ret
#> 1    A 2024-01-01   100        0      2         NA
#> 2    A 2024-01-02   102        0      2 0.02000000
#> 3    A 2024-01-03    51        0      1 0.00000000
#> 4    A 2024-01-04    52        1      1 0.03921569
#> 5    A 2024-01-05    52        0      1 0.00000000
```

The split leaves the return at zero and the dividend adds $`1/51`$. A
day with no price gives a missing return on the next day rather than a
two-day return booked on one day, so thin trading is visible to the
missing-data rules.

Here are prices rebuilt from the simulated returns; the CARs match:

``` r

px <- sim_returns
px$price <- ave(px$ret, px$firm, FUN = function(r) 25 * cumprod(1 + r))
d_px <- es_data(px[c("firm", "date", "price", "mkt")], sim_events,
                market = "mkt", price = "price", quiet = TRUE)
all.equal(es_car(es_fit(d_px), c(-1, 1))$car,
          es_car(es_fit(d_simple), c(-1, 1))$car)
#> [1] TRUE
```

## Outliers: winsorize or trim

Two places, two purposes:

- `es_data(winsorize = , trim = )` acts on **daily firm returns**,
  pooled over all firms and dates. Use it for data errors and extreme
  days that would distort the estimation-window regressions.
- `es_test(winsorize = , trim = )` acts on the **cross-section of CARs
  or BHARs** in each test window, the usual “CARs winsorized at the 1st
  and 99th percentiles” of applied papers.

``` r

d_w <- do.call(es_data, c(base, winsorize = 0.01))
d_w
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            40 usable of 40 (40 firms)
#>   Estimation window: (-250,-11), min 100 obs
#>   Event window:      (-10,10)
#>   Returns:           simple, winsorized at 1%/99%
#>   Roles available:   market, rf, mktrf
#>   Trading calendar:  568 days, 2015-01-02 to 2017-03-07
f <- es_fit(d_simple)
rbind(
  cbind(treatment = "none", es_test(f, test = "t", window = c(-1, 1))),
  cbind(treatment = "winsorized 5%", es_test(f, test = "t", window = c(-1, 1),
                                              winsorize = 0.05)),
  cbind(treatment = "trimmed 5%", es_test(f, test = "t", window = c(-1, 1), trim = 0.05))
)[c("treatment", "n", "estimate", "statistic", "p_value")]
#>       treatment  n   estimate statistic      p_value
#> 1          none 40 0.01855382  3.139471 0.0032212525
#> 2 winsorized 5% 40 0.01893661  3.732963 0.0006029806
#> 3    trimmed 5% 36 0.01864858  3.977464 0.0003332177
```

Report the untreated result too: if a finding needs winsorizing to
appear, a few events drive it.

## Minimum data and thin trading

`min_estimation` (default 100) drops events with too few
estimation-window returns. `max_zero_returns` drops events whose
estimation window has too many zero returns, the usual sign of a stock
that rarely trades (Lesmond, Ogden and Trzcinka 1999). Thin trading
biases market-model betas towards zero (Scholes and Williams 1977) and
makes daily ARs lumpy.

``` r

thin <- sim_returns
thin$ret[thin$firm %in% c("F001", "F002") & seq_len(nrow(thin)) %% 3 != 0] <- 0
d_thin <- es_data(thin, sim_events, market = "mkt", max_zero_returns = 0.5,
                  quiet = TRUE)
d_thin$events[d_thin$events$status == "dropped", c("firm", "zero_share", "reason")]
#> # A tibble: 2 × 3
#>   firm  zero_share reason                                                  
#>   <chr>      <dbl> <chr>                                                   
#> 1 F001       0.667 thin trading (67% zero returns > max_zero_returns = 50%)
#> 2 F002       0.667 thin trading (67% zero returns > max_zero_returns = 50%)
```

## What to report

A methods paragraph should say: simple or log returns; raw or excess;
where returns came from (and how dividends and splits were handled);
winsorizing or trimming, at which level and of what; the minimum
estimation observations and any thin-trading screen, with the number of
events each rule removed (`d$events`).

## References

Barber, B. M., & Lyon, J. D. (1997). Detecting long-run abnormal stock
returns. *Journal of Financial Economics*, 43(3), 341-372.

Campbell, J. Y., Lo, A. W., & MacKinlay, A. C. (1997). *The Econometrics
of Financial Markets*. Princeton University Press.

Lesmond, D. A., Ogden, J. P., & Trzcinka, C. A. (1999). A new estimate
of transaction costs. *Review of Financial Studies*, 12(5), 1113-1141.

Scholes, M., & Williams, J. (1977). Estimating betas from nonsynchronous
data. *Journal of Financial Economics*, 5(3), 309-327.
