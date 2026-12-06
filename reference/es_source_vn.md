# Vietnamese daily prices and corporate events as a data source

An
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
adapter for Vietnamese market data (HOSE, HNX, UPCoM) delivered as two
tables: daily prices with a cumulative adjustment factor, and corporate
events. It computes returns, parses the event dates and returns tables
in the shape of
[`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md),
so `es_data(source = es_source_vn(...))` works like any other input.
Column names are set with
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md),
so files from any vendor fit.

## Usage

``` r
es_source_vn(
  backend,
  event_codes = NULL,
  market = "VNINDEX",
  factors = NULL,
  columns = vn_columns(),
  buffer_days = 420L
)
```

## Arguments

- backend:

  A backend from
  [`vn_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md),
  [`vn_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md)
  or
  [`vn_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md).

- event_codes:

  Event codes to keep from the event table when the user does not supply
  events (e.g. `"DIV"` for cash dividends), or `NULL` for all.

- market:

  Market index: a symbol in the price table (default `"VNINDEX"`), a
  data frame with `date` and `market`, or `NULL`.

- factors:

  Optional date-level table of further roles (`rf`, `mktrf`, `smb`,
  ...), e.g. from
  [`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md).

- columns:

  Column mapping from
  [`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md).

- buffer_days:

  Calendar days of prices kept before the first and after the last
  event.

## Value

An `es_source` whose
`fetch(events = NULL, symbols = NULL, from = NULL, to = NULL)` returns
contract tables. Supplied `events` (`firm` = symbol, `event_date`)
replace the event table; `symbols`, `from` and `to` restrict it.

## Details

**Returns.** The return on day t is \\P_t a_t / (P\_{t-1} a\_{t-1}) -
1\\, with \\P\\ the close price and \\a\\ the cumulative adjustment
factor (splits, stock dividends, rights), computed per symbol over
consecutive trading observations. Non-finite returns are set to missing
and returns are floored at -99% (limited liability). Quote units
(thousand VND for stocks, points for indices) cancel out of returns.

**Market index.** Indices are often stored as symbols in the price
table; `market = "VNINDEX"` uses the HOSE VN-Index, and `"HNXINDEX"` or
`"VN30"` are alternatives (see
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md)).
Index rows are kept out of the stock returns. Vietnamese factors should
be built from Vietnamese data with
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md)
and passed in `factors`, not borrowed from the US.

**Market features** that matter for event studies: daily price limits
(+/-7% HOSE, +/-10% HNX, +/-15% UPCoM) truncate large reactions, so test
windows such as `c(0, 3)` as well as day 0; Tet and national holidays
drop out of the trading calendar automatically because it is built from
index dates; thin trading on UPCoM shows up as missing returns, which
`max_missing_event` and
[`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)'s
`missing` handle.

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
src <- es_source_vn(vn_files(vn_example_files()), event_codes = "DIV")
d <- es_data(source = src, estimation_window = c(-120, -11),
             event_window = c(-5, 10), min_estimation = 60)
es_test(es_fit(d), test = c("t", "bmp"), window = c(0, 3))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,3)     20   0.0278      2.45  0.0240 **    Cros… car                0
#> 2 bmp   (0,3)     20   0.0278      2.44  0.0247 **    Boeh… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```
