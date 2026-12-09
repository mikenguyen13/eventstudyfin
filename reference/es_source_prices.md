# Daily price data source from any provider

An
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
adapter built from two parts you choose: a function that downloads one
symbol's daily prices, and the market index. Use it to take prices from
any R package or web API, such as a country's exchange package or a
keyed data vendor, and to take the index from a different place than the
stocks when the stock provider has no index for that market.
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
is this adapter with Yahoo Finance as `get`. The article "Free stock
market data for event studies" on the package website lists sources
market by market.

## Usage

``` r
es_source_prices(
  get,
  market,
  buffer_days = 420L,
  cache = NULL,
  refresh = FALSE,
  symbol = NULL,
  name = "prices",
  label = "Daily prices"
)
```

## Arguments

- get:

  Function `(symbol, from, to)` returning a data frame with `date` and
  `adjusted` (or `close`), and optionally `volume`, for one symbol.
  `from` and `to` are dates.

- market:

  The market index: a symbol that `get` downloads, a data frame of index
  levels with `date` and `adjusted` (or `close`) from any source, or a
  function `(from, to)` returning such a data frame.

- buffer_days:

  Calendar days fetched before the first and after the last event.

- cache:

  `NULL` (default, nothing is stored) or a folder for cached downloads,
  such as
  [`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md).
  Each symbol and date range is stored once. An index given as a data
  frame or function is not cached.

- refresh:

  Download again even when a cached copy exists?

- symbol:

  Function turning a firm id of `events` into the symbol `get` expects,
  for example by adding an exchange suffix. Default: the id as it is.

- name, label:

  Name and label of the source, as in
  [`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md).
  `name` also starts the names of cached files.

## Value

An `es_source`. Its `fetch(events)` needs `events` with `firm` and
`event_date`.

## Details

Prices become simple close-to-close returns. Rows with a missing price
are dropped, so the next return spans the gap. A day the provider pads
with a stale close and zero volume, on the index or on every stock (two
or more), is dropped for the whole sample, since it is a holiday.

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
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md),
[`es_read()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md),
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

## Examples

``` r
# Stock prices from a function, the index from a data frame
set.seed(1)
days <- seq(as.Date("2022-06-01"), by = "day", length.out = 900)
days <- days[format(days, "%u") < 6]
walk <- function(sd) 100 * cumprod(1 + stats::rnorm(length(days), 0, sd))
prices <- function(symbol, from, to) data.frame(date = days, adjusted = walk(0.02))
index <- data.frame(date = days, close = walk(0.01))
ev <- data.frame(firm = c("AAA", "BBB"), event_date = as.Date(c("2024-01-10", "2024-02-12")))
d <- es_data(events = ev, source = es_source_prices(prices, market = index), quiet = TRUE)
es_test(es_fit(d))
#> # A tibble: 7 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (-1,1)     2   0.0146    0.390    0.763 ""    Cros… car               -1
#> 2 pate… (-1,1)     2   0.0146    0.578    0.563 ""    Pate… car               -1
#> 3 bmp   (-1,1)     2   0.0146    0.398    0.759 ""    Boeh… car               -1
#> 4 kp    (-1,1)     2   0.0146    0.411    0.752 ""    Kola… car               -1
#> 5 corr… (-1,1)     2   0.0146    0.629    0.530 ""    Corr… car               -1
#> 6 gen_… (-1,1)     2   0.0146   -0.0708   0.944 ""    Gene… car               -1
#> 7 grank (-1,1)     2   0.0146    0.367    0.714 ""    Kola… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>

if (FALSE) { # \dontrun{
# Polish stocks from Yahoo, which has no Warsaw index, against WIG20
# levels saved from the exchange's index provider
wig20 <- read.csv("wig20.csv") # columns date, close
pl <- data.frame(firm = c("PKN", "PKO"), event_date = as.Date(c("2024-03-20", "2024-03-14")))
d_pl <- es_data(events = pl, source = es_source_yahoo(exchange = "XWAR", market = wig20))
} # }
```
