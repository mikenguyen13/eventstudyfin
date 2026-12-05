# The eventstudyfin input contract

eventstudyfin separates **data access** from **estimation**. Anything
that produces data in the shape described here (a CSV reader, a database
query, a data provider's own adapter package) can feed the estimation
engine, either directly through
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
or as an
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
adapter passed to `es_data(source = )`.

## Usage

``` r
es_contract()

es_contract_version()
```

## Value

`es_contract()` returns a tibble with one row per column: `table`,
`column`, `type`, `required`, `description`.

## Details

The contract has three tables. Column names below are the **canonical
names**; when you call
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
yourself you may use any names and map them with its arguments, but
adapters must return canonical names.

- `returns` (required): one row per security and trading date. `firm`
  (character id), `date` (Date), `ret` (numeric simple return in
  decimals, 0.01 = 1%, missing allowed). May also carry role columns.

- `events` (required for calendar data): one row per event. `firm`,
  `event_date` (Date), optional unique `event_id`; any other columns are
  event covariates and are passed through to
  [`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  /
  [`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md).

- `market_data` (optional): one row per trading date. `date` plus
  numeric role columns: `market` (total market return), `rf`, and
  factors `mktrf`, `smb`, `hml`, `rmw`, `cma`, `umd`, or any other
  numeric factor column (its name becomes the role name).

All returns are simple, decimal, and per trading period. Dates are
trading dates in the provider's exchange calendar; the trading calendar
is the set of `market_data` dates with a non-missing `market` value.

The contract is versioned by `es_contract_version()` using semantic
versioning: adding optional columns is a minor change; renaming or
removing columns, or changing types or units, is a major change.

## See also

Other contract:
[`es_check_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_source.md),
[`es_classes`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md),
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md),
[`es_validate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_validate.md)

## Examples

``` r
es_contract()
#> # A tibble: 17 × 5
#>    table       column     type      required description                        
#>    <chr>       <chr>      <chr>     <lgl>    <chr>                              
#>  1 returns     firm       character TRUE     Security identifier.               
#>  2 returns     date       Date      TRUE     Trading date.                      
#>  3 returns     ret        double    TRUE     Simple return in decimals (0.01 = …
#>  4 events      firm       character TRUE     Security identifier matching retur…
#>  5 events      event_date Date      TRUE     Event (announcement) date; rolled …
#>  6 events      event_id   character FALSE    Unique event id; default '<firm>_<…
#>  7 events      <other>    any       FALSE    Event covariates, passed through t…
#>  8 market_data date       Date      TRUE     Trading date (defines the trading …
#>  9 market_data market     double    FALSE    Total market return (role `market`…
#> 10 market_data rf         double    FALSE    Risk-free rate per period (role `r…
#> 11 market_data mktrf      double    FALSE    Market excess return; derived as m…
#> 12 market_data smb        double    FALSE    Size factor.                       
#> 13 market_data hml        double    FALSE    Value factor.                      
#> 14 market_data rmw        double    FALSE    Profitability factor.              
#> 15 market_data cma        double    FALSE    Investment factor.                 
#> 16 market_data umd        double    FALSE    Momentum factor.                   
#> 17 market_data <other>    double    FALSE    Any other factor; its column name …
es_contract_version()
#> [1] "1.0.0"
```
