# Validate a table against the input contract

Checks a `returns`, `events` or `market_data` table for the canonical
columns, types and units of
[`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md),
raising the same classed, actionable errors as
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).
Adapter authors can call it in their own tests;
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
calls it on everything an
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
returns.

## Usage

``` r
es_validate(x, table = c("returns", "events", "market_data"))
```

## Arguments

- x:

  A data frame.

- table:

  Which contract table `x` should satisfy.

## Value

`x` as a tibble, invisibly, if valid; otherwise an error of class
`eventstudyfin_error`.

## See also

Other contract:
[`es_check_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_source.md),
[`es_classes`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md),
[`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md),
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)

## Examples

``` r
es_validate(sim_events, "events")
es_validate(data.frame(date = sim_factors$date, market = sim_factors$mkt),
            "market_data")
try(es_validate(data.frame(firm = "A", ret = 1.5), "returns"))
#> Error in es_validate(data.frame(firm = "A", ret = 1.5), "returns") : 
#>   Column `date` not found in `returns` (requested via `date`).
#> i Fix: Available columns: `firm`, `ret`. Set the matching argument to the right column name.
```
