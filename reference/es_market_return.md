# Market return built from stock returns

A market index from the stocks themselves: the value-weighted (default)
or equal-weighted mean return across firms on each date. A firm's value
weight on date t is its market capitalisation at its previous
observation, so the index uses no information from t. Use it where no
published index fits the sample, for example a Vietnamese market from
adjusted closes times shares outstanding.

## Usage

``` r
es_market_return(
  returns,
  weights = c("value", "equal"),
  firm = "firm",
  date = "date",
  ret = "ret",
  mktcap = "mktcap"
)
```

## Arguments

- returns:

  Data frame of firm returns: `firm`, `date`, `ret` (simple, decimal)
  and `mktcap` (market capitalisation on that date, any units). The
  weight for date t is the firm's market cap on its previous
  observation, so no portfolio uses information from t.

- weights:

  `"value"` (default) or `"equal"`.

- firm, date, ret:

  Column names.

- mktcap:

  Column of market capitalisation; not needed with `weights = "equal"`.

## Value

A tibble with `date`, `n_firms` and `market`, ready for the
`market_data` argument of
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md),
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md),
[`es_events_earnings`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md),
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md),
[`vn_backends`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md),
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md),
[`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md),
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md),
[`vn_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_limit_hits.md),
[`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_prices.md)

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
```
