# Flag daily price-limit hits

Many exchanges cap each day's move at a share of the reference price
(Vietnam, mainland China, Taiwan, Korea, Thailand and others). A stock
that closes at its limit has not finished reacting, so its event-day
return understates the news and the rest arrives on later days. Use the
flags to count such events, to widen the event window for them, or to
report results with and without them.

## Usage

``` r
es_limit_hits(prices, exchange, limits = NULL, tolerance = 0.005)
```

## Arguments

- prices:

  Data frame with `firm`, `date` and `ret`, e.g. from
  [`es_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md).

- exchange:

  Exchange of each firm (MIC or acronym): one for all firms, or a vector
  named by firm, e.g. `setNames(listings$exchange, listings$symbol)`.

- limits:

  Optional daily limits (decimal) named by exchange, used instead of the
  profiles, e.g. `c(HOSE = 0.07, HNX = 0.10)`.

- tolerance:

  How close to the limit a return must be to count as a hit.

## Value

`prices` with logical columns `limit_up` and `limit_down` (`NA` when the
return, the exchange or its limit on that date is missing).

## Details

By default the limit is the one in force on each date in the exchange's
profile
([`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md)),
for exchanges with a single (`"flat"`) main-board limit; pass `limits`
for other boards, tiered regimes or limits of your own. A day is flagged
when its close-to-close return is within `tolerance` of the limit. The
flag is approximate: rounding to the price tick keeps the largest
possible move a little under the limit, some exchanges set the reference
price from something other than the previous close, and newly listed or
long-suspended stocks often trade under wider limits on their first day.
If your data have ceiling and floor prices, compare the close with those
instead.

## See also

Other exchanges:
[`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md),
[`es_exchange_profile()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md)

## Examples

``` r
src <- es_source_files(es_example_files("VN"), exchange = "HOSE")
listings <- es_read(src, "listings")
hits <- es_limit_hits(es_prices(src), setNames(listings$exchange, listings$symbol))
table(hits$limit_up)
#> 
#> FALSE  TRUE 
#> 15252    28 
```
