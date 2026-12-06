# Check a data-source adapter against the input contract

A conformance kit for adapter authors: runs an
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
(or a registered source name) and checks, one by one, that its output
meets the input contract and goes through
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).
Use it in the adapter package's tests, with small `events` and offline
`source_args` (for example a fixture file or a mocked connection):

## Usage

``` r
es_check_source(source, events = NULL, source_args = list(), strict = FALSE)
```

## Arguments

- source:

  An `es_source` object or the name of a registered source.

- events:

  Optional `events` passed to `fetch()`.

- source_args:

  List of further arguments for `fetch()`.

- strict:

  If `TRUE`, raise an error listing the failed checks.

## Value

An object of class `es_source_check`: a tibble with columns `check`,
`status` (`"pass"`, `"fail"`, `"skip"`) and `message`, returned
invisibly when `strict = TRUE` and every check passes.

## Details

    test_that("adapter conforms", expect_no_error(es_check_source(my_source, strict = TRUE)))

Checks, in order: the object is an `es_source` with a compatible
contract version; `fetch()` runs; it returns a list with `returns` and
`events`; each table passes
[`es_validate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_validate.md);
ids are character (not factors) and dates are `Date`; every event firm
has returns; event dates fall inside the return history; `market_data`,
when supplied, has a `market` column covering the return dates; given
`events`, the source returns no firms beyond them; and
`es_data(source = )` builds. If one of the first three fails, the rest
are skipped.

## See also

Other contract:
[`es_classes`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md),
[`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md),
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md),
[`es_validate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_validate.md)

## Examples

``` r
src <- es_source("demo", fetch = function(events = NULL, ...) {
  list(
    returns = sim_returns[c("firm", "date", "ret")],
    events = if (is.null(events)) sim_events else events,
    market_data = data.frame(date = sim_factors$date, market = sim_factors$mkt)
  )
})
es_check_source(src)
#> <es_source_check> 12 passed, 0 failed, 0 skipped
#>   [ok  ] is an es_source with a compatible contract
#>   [ok  ] fetch() runs
#>   [ok  ] returns a list with `returns` and `events`
#>   [ok  ] `returns` meets the contract
#>   [ok  ] `events` meets the contract
#>   [ok  ] `market_data` meets the contract
#>   [ok  ] ids are character and dates are Date
#>   [ok  ] every event firm has returns
#>   [ok  ] event dates fall inside the return history
#>   [ok  ] `market_data` has `market` covering the return dates
#>   [ok  ] honours the `events` it is given
#>   [ok  ] es_data(source = ) builds
```
