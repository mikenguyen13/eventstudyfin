# Building on eventstudyfin: data sources and downstream packages

eventstudyfin is designed to be an open estimation engine that other
software builds on: data platforms, internal research tools, teaching
packages. This vignette is for people writing that software. (For new
models and tests, see
[`vignette("extending")`](https://mikenguyen13.github.io/eventstudyfin/articles/extending.md).)

``` r

library(eventstudyfin)
```

## Principles

1.  **Data access is separate from estimation.** The engine consumes
    tables in a documented shape (the *input contract*). Where the data
    come from is the business of an *adapter*.
2.  **The core stays small.** eventstudyfin imports only `stats`,
    `utils`, `tibble`, `generics` and `ggplot2`. Database drivers,
    credentials, web downloads and provider-specific logic live in
    adapters, in your own package or behind `Suggests`.
3.  **Stable, versioned interfaces.** The contract has a semantic
    version
    ([`es_contract_version()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md));
    documented object fields are never removed within a major version
    ([`?es_classes`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md));
    constructors and validators are exported so downstream code does not
    reach into internals.

## The input contract

``` r

es_contract_version()
#> [1] "1.0.0"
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
```

Every table can be checked on its own, with the same classed, actionable
errors the engine raises:

``` r

es_validate(sim_events, "events")
es_validate(data.frame(firm = "A", date = Sys.Date(), ret = 3.2), "returns")
#> Error:
#> ! Column `ret` (`ret`) looks like it is in percent (99th percentile of |x| is above 1, i.e. above 100%).
#> i Fix: eventstudyfin expects simple returns in decimal units (0.01 = 1%). Divide by 100 first.
```

## Writing an adapter

An adapter is an
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md):
a `fetch(events = NULL, ...)` function returning `returns`, `events` and
optionally `market_data` in contract shape. Below, a toy adapter reads
CSV files from a directory; a real one might query a database through a
user-supplied DBI connection or call an HTTP API. Credentials stay with
the adapter or are passed by the user through `source_args`;
eventstudyfin never stores them.

``` r

csv_source <- function(dir) {
  es_source(
    "csv_dir",
    label = "CSV files in a directory",
    version = "0.1.0",
    description = "Reads returns.csv, events.csv and market.csv.",
    fetch = function(events = NULL, start = NULL, ...) {
      r <- utils::read.csv(file.path(dir, "returns.csv"))
      r$date <- as.Date(r$date)
      if (!is.null(start)) r <- r[r$date >= as.Date(start), ]
      ev <- events
      if (is.null(ev)) {
        ev <- utils::read.csv(file.path(dir, "events.csv"))
        ev$event_date <- as.Date(ev$event_date)
      }
      md <- utils::read.csv(file.path(dir, "market.csv"))
      md$date <- as.Date(md$date)
      list(returns = r, events = ev, market_data = md)
    }
  )
}

# write a small example directory in contract shape
dir <- file.path(tempdir(), "es_csv_demo")
dir.create(dir, showWarnings = FALSE)
write_csv <- function(x, name) {
  utils::write.csv(x, file.path(dir, name), row.names = FALSE)
}
write_csv(sim_returns[c("firm", "date", "ret")], "returns.csv")
write_csv(sim_events[c("firm", "event_date", "size")], "events.csv")
mk <- sim_factors
write_csv(data.frame(date = mk$date, market = mk$mkt, rf = mk$rf,
                     smb = mk$smb, hml = mk$hml), "market.csv")

src <- csv_source(dir)
src
#> <es_source> csv_dir: CSV files in a directory (version 0.1.0, contract 1.0.0)
#>   Reads returns.csv, events.csv and market.csv.
d <- es_data(source = src, source_args = list(start = "2015-01-01"))
d
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            40 usable of 40 (40 firms)
#>   Estimation window: (-250,-11), min 100 obs
#>   Event window:      (-10,10)
#>   Returns:           simple
#>   Roles available:   market, rf, smb, hml, mktrf
#>   Trading calendar:  568 days, 2015-01-02 to 2017-03-07
es_test(es_fit(d, "ff3"), test = c("t", "bmp"))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (-1,1)    40   0.0183      3.07 0.00385 ***   Cros… car               -1
#> 2 bmp   (-1,1)    40   0.0183      3.43 0.00143 ***   Boeh… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

Roles come from canonical column names (`market`, `rf`, `smb`, …), so
the user never maps columns by hand. The adapter’s name, version and
contract version are recorded in `d$spec$source` for provenance.

### Shipping an adapter package

A provider package typically:

- depends on eventstudyfin in `Imports`, and on its own client
  libraries;
- exports a constructor such as `my_source(connection, ...)` that
  returns an
  [`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md);
- optionally registers a default instance in `.onLoad()` with
  [`es_register_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md),
  so users can write `es_data(source = "my_source")`;
- tests that its output passes
  [`es_validate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_validate.md)
  for all three tables and that `es_data(source = )` succeeds on a small
  fixture;
- declares the contract version it targets (`es_source(contract = )`);
  eventstudyfin refuses adapters built for a different major version.

``` r

es_register_source(src)
es_list_sources()
#> # A tibble: 1 × 5
#>   name    label                    version contract description                 
#>   <chr>   <chr>                    <chr>   <chr>    <chr>                       
#> 1 csv_dir CSV files in a directory 0.1.0   1.0.0    Reads returns.csv, events.c…
es_unregister("csv_dir", "source")
```

## Building on the result objects

Everything the engine returns is a documented S3 object with stable
fields
([`?es_classes`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md)).
Downstream code should use the accessors
([`es_ar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`tidy()`](https://generics.r-lib.org/reference/tidy.html),
[`glance()`](https://generics.r-lib.org/reference/glance.html)) rather
than internal fields where possible, and can add behaviour by prepending
a class:

``` r

fit <- es_fit(d)
class(fit) <- c("my_fit", class(fit))
# register the method (in a package, roxygen's @export does this)
.S3method("print", "my_fit", function(x, ...) {
  cat("Custom report for", nrow(x$params), "events\n")
  invisible(x)
})
fit
#> Custom report for 40 events
validate_es_fit(fit)            # still satisfies the contract
es_test(fit, test = "bmp")      # and works with every engine function
#> # A tibble: 1 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 bmp   (-1,1)    40   0.0186      3.46 0.00133 ***   Boeh… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

Classed errors let a service map failures to user-facing messages
without parsing text:

``` r

res <- tryCatch(es_fit(d, "ff5"), eventstudyfin_error = function(e) {
  list(error_class = class(e)[1], message = conditionMessage(e))
})
res$error_class
#> [1] "eventstudyfin_error_missing_role"
```

## Stability promise

- Function names and argument names in the reference index are stable
  within a major version; deprecations go through a warning period.
- Output tibble columns are only ever added.
- The input contract follows semantic versioning
  ([`es_contract_version()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md)).
- Numerical results change only to fix documented bugs, recorded in
  `NEWS.md`.
