# Flag daily price-limit hits on Vietnamese exchanges

Vietnamese exchanges cap each day's move at a share of the reference
price: +/-7% on HOSE, +/-10% on HNX and +/-15% on UPCoM. A stock that
closes at its limit has not finished reacting, so its event-day return
understates the news and the rest arrives on later days. Use the flags
to count such events, to widen the event window for them, or to report
results with and without them.

## Usage

``` r
vn_limit_hits(
  prices,
  exchange,
  limits = c(HOSE = 0.07, HNX = 0.1, UPCOM = 0.15),
  tolerance = 0.005
)
```

## Arguments

- prices:

  Data frame with `firm`, `date` and `ret`, e.g. from
  [`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_prices.md).

- exchange:

  Exchange of each firm: a single name for all firms, or a vector named
  by firm, e.g. `setNames(listings$exchange, listings$symbol)`.

- limits:

  Daily limit by exchange (decimal). The defaults are the current
  limits; limits have changed over time, and newly listed or
  long-suspended stocks trade under wider ones on their first day, so
  set these to match your sample.

- tolerance:

  How close to the limit a return must be to count as a hit.

## Value

`prices` with logical columns `limit_up` and `limit_down` (`NA` when the
return or the exchange is missing).

## Details

A day is flagged when its close-to-close return is within `tolerance` of
the limit. The flag is approximate: rounding to the price tick keeps the
largest possible move a little under the limit, and the UPCoM reference
price is the previous session's average price rather than its close. If
your data have ceiling and floor prices, compare the close with those
instead.

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md),
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md),
[`es_events_earnings`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md),
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md),
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md),
[`vn_backends`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md),
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md),
[`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md),
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md),
[`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_prices.md)

## Examples

``` r
be <- vn_files(vn_example_files())
listings <- be("listings")
hits <- vn_limit_hits(vn_prices(be), setNames(listings$exchange, listings$symbol))
table(hits$limit_up)
#> 
#> FALSE  TRUE 
#> 15252    28 
```
