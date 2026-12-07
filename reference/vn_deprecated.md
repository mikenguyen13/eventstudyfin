# Deprecated Vietnam-specific data functions

**\[deprecated\]**

These functions were deprecated in eventstudyfin 1.0.0 in favour of
country-neutral equivalents that work for any exchange:

- `es_source_vn()` -\>
  [`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
  (or
  [`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
  [`es_source_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
  [`es_source_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
  with `exchange = "HOSE"`)

- `vn_files()`, `vn_s3()`, `vn_datacore()` -\>
  [`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
  [`es_source_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
  [`es_source_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)

- `vn_prices()` -\>
  [`es_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md)

- `vn_columns()` -\>
  [`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md)

- `vn_index_symbols()` -\> `es_exchange("HOSE")$index_symbols` and
  [`es_exchanges()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md)

- `vn_example_files()` -\>
  [`es_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_example_files.md)

- `vn_limit_hits()` -\>
  [`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)

The old backends (`vn_files()` and friends) still return a function of a
table name, which
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
accepts as `read`.

## Usage

``` r
es_source_vn(
  backend,
  event_codes = NULL,
  market = "VNINDEX",
  factors = NULL,
  columns = es_columns(),
  buffer_days = 420L
)

vn_files(dir, tables = list(prices = "prices", events = "events"))

vn_s3(
  bucket,
  tables = list(prices = "prices/", events = "events/"),
  list_keys = NULL,
  read_object = NULL
)

vn_datacore(
  tables = list(prices = "dataset_historical_price", events = "dataset_stock_events"),
  start = NULL,
  end = NULL,
  symbols = NULL,
  collect = NULL
)

vn_prices(backend, columns = es_columns(), indices = FALSE)

vn_columns(...)

vn_index_symbols()

vn_example_files(...)

vn_limit_hits(
  prices,
  exchange,
  limits = c(HOSE = 0.07, HNX = 0.1, UPCOM = 0.15),
  tolerance = 0.005
)
```

## Arguments

- backend:

  A function of a table name, e.g. from `vn_files()`.

- event_codes, market, factors, columns, buffer_days:

  See
  [`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md).

- dir, bucket, tables, list_keys, read_object, start, end, symbols,
  collect:

  See
  [`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md).

- indices:

  Keep index symbols?

- ...:

  Passed to the replacement.

- prices, exchange, limits, tolerance:

  See
  [`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md).

## Value

As the replacement.
