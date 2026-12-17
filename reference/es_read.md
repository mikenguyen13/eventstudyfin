# Read tables and adjusted prices from a table source

`es_read()` returns any table of a source built with
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
(or
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md))
as the vendor delivers it, e.g. `"listings"` or `"fundamentals"`.
`es_prices()` returns daily `firm`, `date`, `adj_close` (close divided
by the adjustment factor) and the simple return `ret`, computed as for
the event study. Use them to build stock universes, market
capitalisation and inputs for
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md).

## Usage

``` r
es_read(source, table)

es_prices(source, indices = FALSE)
```

## Arguments

- source:

  A table source.

- table:

  Table name.

- indices:

  Keep index symbols?

## Value

A data frame (`es_read()`) or a tibble (`es_prices()`).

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
[`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md),
[`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md),
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)

## Examples

``` r
src <- es_source_files(es_example_files("VN"), exchange = "HOSE")
head(es_read(src, "listings"))
#>   symbol exchange shares
#> 1    S01     HOSE  392.6
#> 2    S02     HOSE  108.6
#> 3    S03     HOSE  114.2
#> 4    S04     HOSE    9.9
#> 5    S05     HOSE  156.4
#> 6    S06      HNX  167.9
head(es_prices(src))
#> # A tibble: 6 × 4
#>   firm  date       adj_close      ret
#>   <chr> <date>         <dbl>    <dbl>
#> 1 S01   2021-01-05      20.0 -0.0199 
#> 2 S01   2021-01-06      19.1 -0.0441 
#> 3 S01   2021-01-07      19.7  0.0351 
#> 4 S01   2021-01-08      19.8  0.00329
#> 5 S01   2021-01-11      19.4 -0.0197 
#> 6 S01   2021-01-12      19.4  0.00129
```
