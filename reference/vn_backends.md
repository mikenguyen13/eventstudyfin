# Backends for Vietnamese price and event tables

A backend is a function of one argument, `"prices"` or `"events"`,
returning that table as a data frame. Tables may be split over several
CSV or XLSX files (partitions); all files whose path contains the
table's file pattern are read and stacked.

## Usage

``` r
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
```

## Arguments

- dir:

  Local folder.

- tables:

  Named list: file-name pattern (local), key prefix (S3) or dataset id
  (DataCore) of the `prices` and `events` tables; any other table name
  (e.g. `"fundamentals"`) defaults to its own name.

- bucket:

  Bucket name.

- list_keys, read_object:

  Functions listing keys under a prefix and reading one object into a
  data frame; default aws.s3. Replace them in tests.

- start, end, symbols:

  Optional date range and tickers sent to the API, so only that slice is
  downloaded. Index symbols
  ([`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md))
  are always added for the price table, which holds the market index.

- collect:

  Function of a dataset id and a symbol vector (or `NULL`) returning the
  rows; default
  [`datacore::dc_collect()`](https://rdrr.io/pkg/datacore/man/dc_collect.html).
  Replace it in tests.

## Value

A backend function.

## Details

- `vn_files()` reads from a local folder.

- `vn_s3()` reads from S3-compatible object storage with aws.s3.
  Credentials come only from the standard environment variables
  `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_S3_ENDPOINT` and
  optionally `AWS_DEFAULT_REGION`, set in `~/.Renviron`; they are never
  stored in objects or printed.

- `vn_datacore()` queries the [DataCore](https://datacore.vn) API with
  the datacore client (`pak::pak("DataCore-VietNam/datacore-r")`). Its
  `dataset_historical_price` and `dataset_stock_events` tables already
  use the default
  [`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md)
  names. The API key comes only from `DATACORE_API_KEY` in
  `~/.Renviron`.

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
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md),
[`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md),
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md),
[`vn_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_limit_hits.md),
[`vn_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_prices.md)

## Examples

``` r
be <- vn_files(vn_example_files())
head(be("prices"))
#>   symbol       date close_price adj_ratio unit
#> 1    S01 2021-01-04       40.71       0.5 1000
#> 2    S01 2021-01-05        39.9       0.5 1000
#> 3    S01 2021-01-06       38.14       0.5 1000
#> 4    S01 2021-01-07       39.48       0.5 1000
#> 5    S01 2021-01-08       39.61       0.5 1000
#> 6    S01 2021-01-11       38.83       0.5 1000
```
