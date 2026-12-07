# Exchange profiles

An exchange profile holds the market conventions an event study depends
on, keyed by the exchange's ISO 10383 market identifier code (MIC):
country (ISO 3166-1 alpha-2), currency (ISO 4217), time zone (IANA),
trading hours, settlement cycle, daily price limits, main indices and
the Yahoo Finance tickers. Functions that need a market rule take an
`exchange` argument and read it from here, so the same code runs on any
exchange:
[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
reads the price limit in force on each date,
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
the index and ticker suffix, and
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
the market index and the index symbols to keep out of stock returns.

## Usage

``` r
es_exchange(x)

es_exchanges(country = NULL)
```

## Arguments

- x:

  A MIC or acronym, or an `es_exchange` object (returned as is).

- country:

  Optional ISO 3166-1 alpha-2 codes to filter by.

## Value

`es_exchange()`: an `es_exchange` object. `es_exchanges()`: a tibble
with one row per exchange and the rules in force today.

## Details

`es_exchange()` returns one profile by MIC or acronym (`"XSTC"` or
`"HOSE"`, any case); `es_exchanges()` lists the built-in and registered
profiles with their current rules. Every built-in value cites a source
(`es_exchange(x)$sources`); a value that could not be verified is `NA`.
Rules change, so check them against your sample period, and correct or
add an exchange with
[`es_exchange_profile()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md)
and
[`es_register_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md).

## See also

Other exchanges:
[`es_exchange_profile()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md),
[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)

## Examples

``` r
es_exchange("HOSE")
#> <es_exchange> XSTC (HOSE): Ho Chi Minh City Stock Exchange
#>   VN, VND, Asia/Ho_Chi_Minh, 09:15-14:45 local
#>   Settlement T+2; price limit 7%
#>   Index: VN-Index (symbols VNINDEX, VN30)
#>   Yahoo: index ^VNINDEX.VN, suffix ".VN"
es_exchanges(country = c("VN", "US"))
#> # A tibble: 5 × 15
#>   mic   acronym name    country currency tz    open  close settlement limit_type
#>   <chr> <chr>   <chr>   <chr>   <chr>    <chr> <chr> <chr>      <int> <chr>     
#> 1 XNAS  Nasdaq  Nasdaq… US      USD      Amer… 09:30 16:00          1 none      
#> 2 XNYS  NYSE    New Yo… US      USD      Amer… 09:30 16:00          1 none      
#> 3 HSTC  HNX     Hanoi … VN      VND      Asia… 09:00 14:45          2 flat      
#> 4 XHNX  UPCoM   Unlist… VN      VND      Asia… 09:00 15:00          2 flat      
#> 5 XSTC  HOSE    Ho Chi… VN      VND      Asia… 09:15 14:45          2 flat      
#> # ℹ 5 more variables: limit <dbl>, index <chr>, index_symbol <chr>,
#> #   yahoo_index <chr>, yahoo_suffix <chr>
```
