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
```

## Arguments

- dir:

  Local folder.

- tables:

  Named list: file-name pattern (local) or key prefix (S3) of the
  `prices` and `events` tables.

- bucket:

  Bucket name.

- list_keys, read_object:

  Functions listing keys under a prefix and reading one object into a
  data frame; default aws.s3. Replace them in tests.

## Value

A backend function.

## Details

- `vn_files()` reads from a local folder.

- `vn_s3()` reads from S3-compatible object storage with aws.s3.
  Credentials come only from the standard environment variables
  `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_S3_ENDPOINT` and
  optionally `AWS_DEFAULT_REGION`, set in `~/.Renviron`; they are never
  stored in objects or printed.

## See also

Other data sources:
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md),
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`vn_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_columns.md),
[`vn_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_example_files.md),
[`vn_index_symbols()`](https://mikenguyen13.github.io/eventstudyfin/reference/vn_index_symbols.md)

## Examples

``` r
be <- vn_files(vn_example_files())
head(be("prices"))
#>   symbol       date close_price adj_ratio unit
#> 1    S01 2022-01-03       39.89       0.5 1000
#> 2    S01 2022-01-04          41       0.5 1000
#> 3    S01 2022-01-05       39.94       0.5 1000
#> 4    S01 2022-01-06       40.24       0.5 1000
#> 5    S01 2022-01-07       39.22       0.5 1000
#> 6    S01 2022-01-10       40.11       0.5 1000
```
