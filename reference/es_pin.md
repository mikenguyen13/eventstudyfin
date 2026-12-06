# Probability of informed trading (PIN)

Estimates the Easley, Kiefer, O'Hara and Paperman (1996) model from
daily counts of buyer- and seller-initiated trades, by maximum
likelihood, for each firm or each firm and period (`by`, e.g. pre- and
post-event). On a day without news, buys and sells arrive at rates
\\\epsilon_b\\ and \\\epsilon_s\\; with probability \\\alpha\\ there is
news, bad with probability \\\delta\\, and informed traders add rate
\\\mu\\ to the sells (bad news) or buys (good news). The probability
that a trade is informed is \\PIN = \alpha\mu/(\alpha\mu + \epsilon_b +
\epsilon_s)\\.

## Usage

``` r
es_pin(data, buys, sells, firm = "firm", by = NULL)
```

## Arguments

- data:

  Data frame with one row per firm and day.

- buys, sells:

  Columns with the daily counts of buys and sells (e.g. from
  [`es_microstructure()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_microstructure.md)
  trade signs).

- firm:

  Column of the firm id.

- by:

  Optional column(s) defining separate estimation periods.

## Value

A tibble with one row per firm (and `by` group): `n_days`, `alpha`,
`delta`, `mu`, `eps_b`, `eps_s`, `pin`, `loglik` and `converged`.

## Details

The likelihood is computed on the log scale, which avoids the overflow
of the original formula on busy stocks, and maximised from a grid of
starting values in the style of Yan and Zhang (2012), keeping the best
optimum. PIN needs many days (a quarter or more) per estimate.

## References

Easley, D., Kiefer, N. M., O'Hara, M., & Paperman, J. B. (1996).
Liquidity, information, and infrequently traded stocks. *Journal of
Finance*, 51(4), 1405-1436.

Yan, Y., & Zhang, S. (2012). An improved estimation method and empirical
properties of the probability of informed trading. *Journal of Banking &
Finance*, 36(2), 454-467.

## See also

Other outcome builders:
[`es_bond_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bond_returns.md),
[`es_consensus()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_consensus.md),
[`es_flows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_flows.md),
[`es_implied_move()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_implied_move.md),
[`es_liquidity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_liquidity.md),
[`es_microstructure()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_microstructure.md),
[`es_sign_trades()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sign_trades.md)

## Examples

``` r
set.seed(1)
n <- 250
news <- runif(n) < 0.3
bad <- runif(n) < 0.5
d <- data.frame(
  firm = "A",
  buys = rpois(n, 40 + 30 * (news & !bad)),
  sells = rpois(n, 40 + 30 * (news & bad))
)
es_pin(d, "buys", "sells")
#> # A tibble: 1 × 10
#>   firm  n_days alpha delta    mu eps_b eps_s    pin loglik converged
#>   <chr>  <int> <dbl> <dbl> <dbl> <dbl> <dbl>  <dbl>  <dbl> <lgl>    
#> 1 A        250 0.258 0.492  31.2  39.3  40.3 0.0918 -1841. TRUE     
```
