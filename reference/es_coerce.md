# Coerce event-study objects to data frames

`as_tibble()` /
[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) return
the long panel of an `es_data` object and the abnormal-return panel of
an `es_fit` (one row per event and relative day), so dplyr verbs apply
directly. `fortify()` gives ggplot2 the AAR/CAAR table, so
`ggplot(fit, aes(event_time, caar))` works.

## Usage

``` r
# S3 method for class 'es_data'
as_tibble(x, ...)

# S3 method for class 'es_data'
as.data.frame(x, row.names = NULL, optional = FALSE, ...)

# S3 method for class 'es_fit'
fortify(model, data, ...)
```

## Arguments

- x, model:

  An `es_data`, `es_fit` or `event_study` object.

- ...:

  Unused.

- row.names, optional, data:

  Unused, as in the generics.

## Value

A tibble (`as_tibble`, `fortify`) or data frame.

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
head(tibble::as_tibble(fit))
#> # A tibble: 6 × 14
#>   event_id firm  event_time date       window      ret expected       ar  var_ar
#>   <chr>    <chr>      <int> <date>     <chr>     <dbl>    <dbl>    <dbl>   <dbl>
#> 1 F001_20… F001         -10 2016-11-11 event  -0.0118  -8.56e-3 -3.24e-3 2.51e-4
#> 2 F001_20… F001          -9 2016-11-14 event   0.00827 -1.80e-3  1.01e-2 2.50e-4
#> 3 F001_20… F001          -8 2016-11-15 event   0.0229   8.42e-3  1.45e-2 2.53e-4
#> 4 F001_20… F001          -7 2016-11-16 event   0.00260  9.65e-4  1.63e-3 2.51e-4
#> 5 F001_20… F001          -6 2016-11-17 event  -0.00208 -3.06e-3  9.78e-4 2.50e-4
#> 6 F001_20… F001          -5 2016-11-18 event   0.0232   2.65e-3  2.06e-2 2.51e-4
#> # ℹ 5 more variables: market <dbl>, sar <dbl>, p_value <dbl>, size <dbl>,
#> #   true_beta <dbl>
library(ggplot2)
ggplot(fit, aes(event_time, caar)) +
  geom_line()
```
