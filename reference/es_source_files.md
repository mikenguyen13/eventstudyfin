# Table sources for files, object storage and DataCore

[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
for three places the price and event tables live. Tables may be split
over several CSV or XLSX files (partitions); all files whose path
contains the table's pattern are read and stacked.

## Usage

``` r
es_source_files(
  dir,
  tables = list(prices = "prices", events = "events"),
  exchange = NULL,
  ...
)

es_source_s3(
  bucket,
  tables = list(prices = "prices/", events = "events/"),
  list_keys = NULL,
  read_object = NULL,
  exchange = NULL,
  ...
)

es_source_datacore(
  tables = list(prices = "dataset_historical_price", events = "dataset_stock_events"),
  start = NULL,
  end = NULL,
  symbols = NULL,
  collect = NULL,
  exchange = "XSTC",
  ...
)
```

## Arguments

- dir:

  Local folder.

- tables:

  Named list: file-name pattern (local), key prefix (S3) or dataset id
  (DataCore) of the `prices` and `events` tables; any other table name
  (e.g. `"listings"`) defaults to its own name.

- exchange, ...:

  Passed to
  [`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
  e.g. `exchange`, `event_codes`, `columns`, `market`, `factors`.

- bucket:

  Bucket name.

- list_keys, read_object:

  Functions listing keys under a prefix and reading one object into a
  data frame; default aws.s3. Replace them in tests.

- start, end, symbols:

  Optional date range and tickers sent to the API, so only that slice is
  downloaded. Index symbols are always added for the price table, which
  holds the market index.

- collect:

  Function of a dataset id and a symbol vector (or `NULL`) returning the
  rows; default
  [`datacore::dc_collect()`](https://rdrr.io/pkg/datacore/man/dc_collect.html).
  Replace it in tests.

## Value

An `es_source`.

## Details

- `es_source_files()` reads a local folder.

- `es_source_s3()` reads S3-compatible object storage with aws.s3.
  Credentials come only from the standard environment variables
  `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_S3_ENDPOINT` and
  optionally `AWS_DEFAULT_REGION`, set in `~/.Renviron`; they are never
  stored in objects or printed.

- `es_source_datacore()` queries the [DataCore](https://datacore.vn) API
  for Vietnamese data with the datacore client
  (`pak::pak("DataCore-VietNam/datacore-r")`). Its price and event
  tables use the default
  [`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md)
  names. The API key comes only from `DATACORE_API_KEY` in the
  environment (e.g. `~/.Renviron`); a free key is available at
  <https://datacore.vn>.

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
[`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md),
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

## Examples

``` r
src <- es_source_files(es_example_files("VN"), exchange = "HOSE", event_codes = "DIV")
head(es_read(src, "listings"))
#>   symbol exchange shares
#> 1    S01     HOSE  392.6
#> 2    S02     HOSE  108.6
#> 3    S03     HOSE  114.2
#> 4    S04     HOSE    9.9
#> 5    S05     HOSE  156.4
#> 6    S06      HNX  167.9
if (FALSE) { # \dontrun{
# DATACORE_API_KEY set in ~/.Renviron
src <- es_source_datacore(start = "2020-01-01", symbols = c("VNM", "FPT"))
d <- es_data(source = src)
} # }
```
