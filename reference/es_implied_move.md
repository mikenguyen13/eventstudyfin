# Option-implied announcement move

The market's expected price move on an event day, from the term
structure of implied volatility before a scheduled announcement (Patell
and Wolfson 1979; Dubinsky, Johannes, Kaeck and Seeger 2019). With two
expiries after the event, \\\tau_1 \< \tau_2\\ trading days away and
annualised implied volatilities \\\sigma_1, \sigma_2\\, total variances
\\V_i = \sigma_i^2\tau_i/N\\ split into a daily diffusive part and one
event-day jump: \$\$\sigma_d^2 = \frac{V_2 - V_1}{\tau_2 - \tau_1},
\qquad \sigma_E^2 = V_1 - \sigma_d^2(\tau_1 - 1).\$\$ `event_vol` is
\\\sigma_E\\ (missing when the estimate is negative, i.e. no event
premium in the term structure); `ratio` is \\\sigma_E/\sigma_d\\, how
many normal days the event is worth. With an at-the-money straddle
price, `straddle_move` is straddle over spot, the expected absolute move
to expiry.

## Usage

``` r
es_implied_move(
  data,
  iv1,
  tau1,
  iv2,
  tau2,
  firm = "firm",
  date = "date",
  straddle = NULL,
  spot = NULL,
  days_per_year = 252
)
```

## Arguments

- data:

  Data frame with one row per firm and date.

- iv1, tau1, iv2, tau2:

  Columns of the implied volatilities (annualised, decimal) and trading
  days to expiry of the near and far expiries.

- firm, date:

  Column names.

- straddle, spot:

  Optional columns of the ATM straddle price and the stock price.

- days_per_year:

  Trading days per year \\N\\.

## Value

A tibble with `firm`, `date`, `event_var`, `event_vol`, `diffusive_vol`
(daily), `ratio` and, if given, `straddle_move`.

## Details

For implied volatility itself around events (the rise before and the
crush after), pass the IV column to
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md)
with `transform = "log"`.

## References

Dubinsky, A., Johannes, M., Kaeck, A., & Seeger, N. J. (2019). Option
pricing of earnings announcement risks. *Review of Financial Studies*,
32(2), 646-687.

Patell, J. M., & Wolfson, M. A. (1979). Anticipated information releases
reflected in call option prices. *Journal of Accounting and Economics*,
1(2), 117-140.

## See also

Other outcome builders:
[`es_bond_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bond_returns.md),
[`es_consensus()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_consensus.md),
[`es_flows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_flows.md),
[`es_liquidity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_liquidity.md),
[`es_microstructure()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_microstructure.md),
[`es_pin()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pin.md),
[`es_sign_trades()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sign_trades.md)

## Examples

``` r
iv <- data.frame(firm = "A", date = as.Date("2024-04-20"),
                 iv1 = 0.60, tau1 = 5, iv2 = 0.40, tau2 = 25)
es_implied_move(iv, "iv1", "tau1", "iv2", "tau2")
#> # A tibble: 1 × 6
#>   firm  date       event_var event_vol diffusive_vol ratio
#>   <chr> <date>         <dbl>     <dbl>         <dbl> <dbl>
#> 1 A     2024-04-20   0.00540    0.0735        0.0209  3.52
```
