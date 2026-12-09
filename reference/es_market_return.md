# Market return built from stock returns

A market index from the stocks themselves: the value-weighted (default),
equal-weighted or capped value-weighted mean return across firms on each
date. A firm's value weight on date t is its market capitalisation at
its previous observation, so the index uses no information from t. Use
it where no published index fits the sample, for example a Vietnamese
market from adjusted closes times shares outstanding.

## Usage

``` r
es_market_return(
  returns,
  weights = c("value", "equal", "capped"),
  firm = "firm",
  date = "date",
  ret = "ret",
  mktcap = "mktcap",
  cap = NULL,
  float = NULL
)
```

## Arguments

- returns:

  Data frame of firm returns: `firm`, `date`, `ret` (simple, decimal)
  and `mktcap` (market capitalisation on that date, any units). The
  weight for date t is the firm's market cap on its previous
  observation, so no portfolio uses information from t.

- weights:

  `"value"` (default), `"equal"` or `"capped"` (value weights with no
  firm above `cap`).

- firm, date, ret:

  Column names.

- mktcap:

  Column of market capitalisation; not needed with `weights = "equal"`.

- cap:

  For `weights = "capped"`: the largest weight any firm may have,
  strictly between 0 and 1, e.g. `0.1` for 10 percent.

- float:

  Optional column of free-float factors between 0 and 1 that multiply
  `mktcap`, for `"value"` or `"capped"` weights.

## Value

A tibble with `date`, `n_firms` and `market`, ready for the
`market_data` argument of
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).
With `weights = "capped"` it also has `n_capped`, the number of firms
held at the cap (all of them on an equal-weighted date), and the
attribute `"weights"`, a tibble with each firm's index weight on each
date (`date`, `firm`, `weight`) for auditing the index.

## Details

**Capped weights.** In a concentrated market one or two firms can drive
a value-weighted index. `weights = "capped"` starts from the value
weights of the firms in the index on each date, holds every weight above
`cap` at `cap` and spreads the excess over the other firms in proportion
to their value weights, repeating until no weight exceeds `cap`. The
result is \\w_i = \min(c, \lambda v_i)\\, with \\c\\ = `cap`, value
weights \\v_i\\ and \\\lambda\\ set so the weights sum to one, reached
in at most as many rounds as there are firms. On a date with fewer than
\\1/c\\ firms no weights can respect the cap, so that date is
equal-weighted (no weights have a smaller largest weight), with a
warning. The cap is imposed afresh on every date, as if the index were
rebalanced daily. Weights that drift between periodic reviews are not
modelled.

**Free float.** `float` names a column of free-float factors, the share
of a firm's shares that trade freely. The factor multiplies market
capitalisation and the product is lagged, so the weight on date t is
market capitalisation times free float at the firm's previous
observation. A factor of zero or `NA` leaves the firm out on its next
date, as a missing market capitalisation does.

## See also

Other data sources:
[`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md),
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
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
r <- expand.grid(firm = c("A", "B"), date = as.Date("2024-01-01") + 0:3)
r$ret <- c(0.01, 0.03, -0.02, 0.00, 0.01, 0.01, 0.02, -0.01)
r$mktcap <- ifelse(r$firm == "A", 300, 100)
es_market_return(r)
#> # A tibble: 3 × 3
#>   date       n_firms  market
#>   <date>       <int>   <dbl>
#> 1 2024-01-02       2 -0.015 
#> 2 2024-01-03       2  0.01  
#> 3 2024-01-04       2  0.0125
es_market_return(r, weights = "equal")
#> # A tibble: 4 × 3
#>   date       n_firms market
#>   <date>       <int>  <dbl>
#> 1 2024-01-01       2  0.02 
#> 2 2024-01-02       2 -0.01 
#> 3 2024-01-03       2  0.01 
#> 4 2024-01-04       2  0.005
# A holds 75% of the market, so cap every firm at 60%
m <- es_market_return(r, weights = "capped", cap = 0.6)
m
#> # A tibble: 3 × 4
#>   date       n_firms market n_capped
#>   <date>       <int>  <dbl>    <int>
#> 1 2024-01-02       2 -0.012        1
#> 2 2024-01-03       2  0.01         1
#> 3 2024-01-04       2  0.008        1
attr(m, "weights")
#> # A tibble: 6 × 3
#>   date       firm  weight
#>   <date>     <chr>  <dbl>
#> 1 2024-01-02 A        0.6
#> 2 2024-01-02 B        0.4
#> 3 2024-01-03 A        0.6
#> 4 2024-01-03 B        0.4
#> 5 2024-01-04 A        0.6
#> 6 2024-01-04 B        0.4
# only 40% of A's shares trade freely
r$float <- ifelse(r$firm == "A", 0.4, 1)
es_market_return(r, float = "float")
#> # A tibble: 3 × 3
#>   date       n_firms   market
#>   <date>       <int>    <dbl>
#> 1 2024-01-02       2 -0.0109 
#> 2 2024-01-03       2  0.01   
#> 3 2024-01-04       2  0.00636
```
