# Yahoo Finance data source (free)

An
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
adapter that downloads adjusted daily closes from Yahoo Finance with
quantmod and computes simple returns, using an index (default the S&P
500, `"^GSPC"`) as the market. Free and convenient for teaching and
quick checks; for research, Yahoo data have survivorship bias (delisted
firms are missing) and occasional errors, so prefer CRSP.

## Usage

``` r
es_source_yahoo(market = "^GSPC", buffer_days = 420L, get = NULL)
```

## Arguments

- market:

  Ticker of the market index.

- buffer_days:

  Calendar days fetched before the first and after the last event.

- get:

  Function `(symbol, from, to)` returning a data frame with `date` and
  `adjusted`. Default: quantmod. Replace it in tests.

## Value

An `es_source`; `fetch(events)` needs `events` with `firm` (ticker) and
`event_date`.

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md),
[`vn_backends`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_backends.md),
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md),
[`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md),
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md),
[`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_prices.md)

## Examples

``` r
if (FALSE) { # \dontrun{
ev <- data.frame(firm = c("AAPL", "MSFT"),
                 event_date = as.Date(c("2023-08-03", "2023-07-25")))
d <- es_data(events = ev, source = es_source_yahoo())
} # }
```
