# Model accessors for event-study regressions

[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
and
[`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md)
fits support the usual accessors, so packages built on them (lmtest,
car, marginaleffects, modelsummary) work directly.
[`nobs()`](https://rdrr.io/r/stats/nobs.html) also works on
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
and
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
objects (the number of fitted events).

## Usage

``` r
# S3 method for class 'es_cross_section'
coef(object, ...)

# S3 method for class 'es_cross_section'
vcov(object, ...)

# S3 method for class 'es_cross_section'
confint(object, parm, level = 0.95, ...)

# S3 method for class 'es_cross_section'
residuals(object, ...)

# S3 method for class 'es_cross_section'
fitted(object, ...)

# S3 method for class 'es_cross_section'
df.residual(object, ...)

# S3 method for class 'es_cross_section'
nobs(object, ...)

# S3 method for class 'es_cross_section'
augment(x, data = NULL, ...)
```

## Arguments

- object, x:

  An `es_cross_section` or `es_calendar_time` object.

- ...:

  Unused.

- parm, level:

  As in [`stats::confint()`](https://rdrr.io/r/stats/confint.html).

- data:

  For [`augment()`](https://generics.r-lib.org/reference/augment.html):
  ignored (the stored data are used).

## Value

As for [`stats::lm()`](https://rdrr.io/r/stats/lm.html) fits.

## Details

[`augment()`](https://generics.r-lib.org/reference/augment.html) returns
the data used in the fit with `.fitted` and `.resid`: for an `es_fit`,
the abnormal-return panel (`.fitted` is the expected return, `.resid`
the abnormal return); for an `es_cross_section`, the event table; for an
`es_calendar_time`, the portfolio days used.

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
cs <- es_cross_section(fit, car ~ size)
coef(cs)
#> (Intercept)        size 
#> 0.006626984 0.001651059 
confint(cs)
#>                    2.5 %     97.5 %
#> (Intercept) -0.075381891 0.08863586
#> size        -0.009866364 0.01316848
nobs(cs)
#> [1] 40
head(augment(cs))
#> # A tibble: 6 × 16
#>   event_id     firm  window_start window_end n_days     car var_car sd_car  scar
#>   <chr>        <chr>        <int>      <int>  <int>   <dbl>   <dbl>  <dbl> <dbl>
#> 1 F001_2016-1… F001            -1          1      3 0.0556  7.58e-4 0.0275 2.02 
#> 2 F002_2016-0… F002            -1          1      3 0.0341  2.31e-3 0.0481 0.710
#> 3 F003_2016-0… F003            -1          1      3 0.00695 5.98e-4 0.0245 0.284
#> 4 F004_2016-1… F004            -1          1      3 0.0131  1.88e-3 0.0434 0.301
#> 5 F005_2016-0… F005            -1          1      3 0.0384  3.24e-4 0.0180 2.13 
#> 6 F006_2016-0… F006            -1          1      3 0.0241  1.54e-3 0.0393 0.613
#> # ℹ 7 more variables: df <int>, n_estimation <int>, size <dbl>,
#> #   true_beta <dbl>, trading_date <date>, .fitted <dbl>, .resid <dbl>
```
