# Data-source adapters

An `es_source` wraps a function that fetches data in the shape of the
input contract
([`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md)).
Pass it to `es_data(source = )` and the estimation engine never needs to
know where the data came from. A data provider can ship adapters in its
own package, built only on `es_source()`, without forking eventstudyfin.

## Usage

``` r
es_source(
  name,
  fetch,
  label = name,
  description = "",
  version = "0.0.0",
  contract = es_contract_version()
)

es_register_source(source, overwrite = FALSE)

es_list_sources()
```

## Arguments

- name:

  Short unique name.

- fetch:

  `function(events = NULL, ...)`, see Details.

- label:

  Human-readable label.

- description:

  One-paragraph description (shown by `es_list_sources()`).

- version:

  Adapter version string.

- contract:

  Contract version the adapter targets; must share the major version of
  [`es_contract_version()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md).

- source:

  An `es_source` object.

- overwrite:

  Replace an existing registration of the same name?

## Value

An object of class `es_source`.

## Details

The `fetch` function is called as `fetch(events = events, ...)`, where
`events` is whatever the user passed to `es_data(events = )` (possibly
`NULL`, e.g. when the source itself defines the events) and `...` are
the `source_args`. It must return a list with

- returns:

  required, contract table `returns`;

- events:

  required, contract table `events`;

- market_data:

  optional, contract table `market_data`.

All three are validated with
[`es_validate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_validate.md)
before use.

Credentials and connections belong to the adapter (or to arguments the
user passes through `source_args`); eventstudyfin never stores them.

## See also

Other contract:
[`es_check_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_source.md),
[`es_classes`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md),
[`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md),
[`es_validate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_validate.md)

## Examples

``` r
# A minimal adapter around in-memory tables
src <- es_source("demo", fetch = function(events = NULL, ...) {
  list(returns = sim_returns[c("firm", "date", "ret")],
       events = if (is.null(events)) sim_events else events,
       market_data = data.frame(date = sim_factors$date,
                                market = sim_factors$mkt))
})
d <- es_data(source = src)
d
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            40 usable of 40 (40 firms)
#>   Estimation window: (-250,-11), min 100 obs
#>   Event window:      (-10,10)
#>   Returns:           simple
#>   Roles available:   market
#>   Trading calendar:  568 days, 2015-01-02 to 2017-03-07
```
