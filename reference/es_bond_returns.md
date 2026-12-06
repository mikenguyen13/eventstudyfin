# Bond returns and matched-portfolio benchmarks

Daily corporate bond returns with the matched-portfolio benchmark that
Bessembinder, Kahle, Maxwell and Xu (2009) found best specified for bond
event studies, aggregated to the issuer, ready for an event study of
bondholder wealth effects.

## Usage

``` r
es_bond_returns(
  data,
  bond = "bond",
  issuer = "issuer",
  date = "date",
  price = "price",
  accrued = NULL,
  coupon = NULL,
  rating = "rating",
  maturity = "maturity",
  amount = NULL,
  maturity_breaks = c(0, 3, 7, Inf),
  max_gap = 1L,
  exclude_issuer = TRUE
)
```

## Arguments

- data:

  Data frame with one row per bond and date.

- bond, issuer, date, price:

  Column names of the bond id, issuer (firm) id, date and clean price.

- accrued, coupon:

  Optional columns of accrued interest and coupon cash flows, per 100 of
  face value like `price`.

- rating:

  Column of the rating class (e.g. letter grade).

- maturity:

  Column of the remaining maturity in years.

- amount:

  Optional column of the amount outstanding, the weights; equal weights
  if `NULL`.

- maturity_breaks:

  Breaks of the maturity buckets in years.

- max_gap:

  Most calendar dates a return may span.

- exclude_issuer:

  Leave the issuer's own bonds out of its benchmark.

## Value

A tibble with one row per issuer and date: `issuer`, `date`, `ret`,
`benchmark`, `abnormal` and `n_bonds`.

## Details

- **Return** of bond \\j\\ from its previous observation: \\r\_{jt} =
  (P_t + AI_t + C_t)/(P\_{t-1} + AI\_{t-1}) - 1\\, with clean price
  \\P\\, accrued interest \\AI\\ and coupon \\C\\ paid since the
  previous observation. Returns spanning more than `max_gap` dates of
  the data's calendar are dropped: bonds trade rarely, and a multi-day
  return is not comparable with a one-day benchmark.

- **Benchmark**: the `amount`-weighted mean return on the same date of
  bonds in the same rating class and maturity bucket, without the
  issuer's own bonds (`exclude_issuer`).

- **Issuer level**: `amount`-weighted means across the issuer's bonds
  with a return that day, the firm-level measure BKMX recommend.

The result works directly with the pipeline:
`d <- es_data(br, events, firm = "issuer", min_estimation = 30)` builds
the windows from bond returns, then
`es_outcome(d, "abnormal", data = br, firm = "issuer", model = "zero")`
tests the benchmark-adjusted returns. For yield or CDS spread changes,
use
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md)
with `transform = "diff"` and a spread index as `market`.

## References

Bessembinder, H., Kahle, K. M., Maxwell, W. F., & Xu, D. (2009).
Measuring abnormal bond performance. *Review of Financial Studies*,
22(10), 4219-4258.

## See also

Other outcome builders:
[`es_consensus()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_consensus.md),
[`es_flows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_flows.md),
[`es_implied_move()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_implied_move.md),
[`es_liquidity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_liquidity.md),
[`es_microstructure()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_microstructure.md),
[`es_pin()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pin.md),
[`es_sign_trades()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sign_trades.md)

## Examples

``` r
set.seed(1)
days <- as.Date("2024-01-01") + 0:39
b <- expand.grid(bond = sprintf("b%d", 1:8), date = days, stringsAsFactors = FALSE)
b$issuer <- sprintf("i%d", (as.integer(factor(b$bond)) + 1) %/% 2)
b$rating <- ifelse(as.integer(factor(b$bond)) <= 4, "A", "BBB")
b$maturity <- 5
b$price <- ave(rnorm(nrow(b), 0, 0.2), b$bond, FUN = cumsum) + 100
head(es_bond_returns(b, rating = "rating", maturity = "maturity"))
#> # A tibble: 6 × 6
#>   issuer date             ret benchmark  abnormal n_bonds
#>   <chr>  <date>         <dbl>     <dbl>     <dbl>   <int>
#> 1 i1     2024-01-02  0.000271  0.00190  -0.00163        2
#> 2 i1     2024-01-03  0.000928  0.00141  -0.000484       2
#> 3 i1     2024-01-04  0.000564 -0.00162   0.00218        2
#> 4 i1     2024-01-05  0.000334 -0.00179   0.00212        2
#> 5 i1     2024-01-06 -0.000417  0.00125  -0.00167        2
#> 6 i1     2024-01-07  0.000768 -0.000213  0.000981       2
```
