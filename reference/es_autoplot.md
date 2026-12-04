# Plot event-study results

ggplot2 plots of an
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
or
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
result.

## Usage

``` r
# S3 method for class 'es_att'
autoplot(object, cumulative = TRUE, ...)

# S3 method for class 'es_calendar_time'
autoplot(object, ...)

# S3 method for class 'es_compare'
autoplot(object, ...)

# S3 method for class 'es_cross_section'
autoplot(object, level = 0.95, intercept = FALSE, ...)

# S3 method for class 'es_pseudo'
autoplot(object, ...)

# S3 method for class 'es_fit'
autoplot(
  object,
  type = c("caar", "aar", "car_dist"),
  window = NULL,
  level = 0.95,
  band = "pointwise",
  car_window = c(-1L, 1L),
  ...
)

# S3 method for class 'event_study'
autoplot(
  object,
  type = c("caar", "aar", "car_dist"),
  window = NULL,
  level = 0.95,
  band = "pointwise",
  car_window = object$window,
  ...
)

# S3 method for class 'es_fit'
plot(x, ...)

# S3 method for class 'event_study'
plot(x, ...)

# S3 method for class 'es_bootstrap'
autoplot(object, ...)

# S3 method for class 'es_power'
autoplot(object, ...)

# S3 method for class 'es_brown_warner'
autoplot(object, ...)

# S3 method for class 'es_split'
autoplot(object, window = NULL, level = 0.95, ...)

# S3 method for class 'es_value'
autoplot(object, ...)

# S3 method for class 'es_volatility'
autoplot(object, ...)
```

## Arguments

- object:

  An `es_fit` or `event_study` object.

- cumulative:

  For `es_att`: plot the cumulative ATT (default) or the daily ATT.

- ...:

  Passed from [`plot()`](https://rdrr.io/r/graphics/plot.default.html)
  to
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html).

- level:

  Confidence level for bands.

- intercept:

  For `es_cross_section`: show the intercept (default `FALSE`).

- type:

  `"caar"`, `"aar"` or `"car_dist"`.

- window:

  Relative days to show (default: the whole event window).

- band:

  `"pointwise"` or `"uniform"` (sup-t) bands; see
  [`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md).
  Pass `seed`, `n_boot` through `...`.

- car_window:

  Window for `type = "car_dist"`. For an `event_study` the default is
  its test window.

- x:

  For [`plot()`](https://rdrr.io/r/graphics/plot.default.html): the
  object to plot.

## Value

A ggplot object (`autoplot`), or the object invisibly (`plot`).

## Details

- `type = "caar"` (default): CAAR by relative day with a pointwise
  confidence band from the cross-sectional standard deviation of
  cumulative ARs (see
  [`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)).

- `type = "aar"`: AAR by relative day with confidence intervals.

- `type = "car_dist"`: histogram of event-level CARs over `car_window`,
  with the mean (solid) and zero (dashed).

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
autoplot(fit)

autoplot(fit, type = "aar")

autoplot(fit, type = "car_dist", car_window = c(-1, 1))
```
