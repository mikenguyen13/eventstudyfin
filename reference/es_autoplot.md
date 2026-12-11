# Plot event-study results

ggplot2 plots of an
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
or
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
result, and of the other result objects listed under Usage.

## Usage

``` r
# S3 method for class 'es_adjustment'
autoplot(object, type = c("path", "wpc", "unbiased"), ...)

# S3 method for class 'es_att'
autoplot(object, cumulative = TRUE, ...)

# S3 method for class 'es_robustness'
autoplot(object, ...)

# S3 method for class 'es_calendar_time'
autoplot(object, ...)

# S3 method for class 'es_compare'
autoplot(object, ...)

# S3 method for class 'es_cross_section'
autoplot(object, level = 0.95, intercept = FALSE, ...)

# S3 method for class 'es_cross_section_days'
autoplot(object, intercept = FALSE, ...)

# S3 method for class 'es_honest'
autoplot(object, ...)

# S3 method for class 'es_intraday_test'
autoplot(object, bars = NULL, ...)

# S3 method for class 'es_pseudo'
autoplot(object, ...)

# S3 method for class 'es_operating'
autoplot(object, ...)

# S3 method for class 'es_panel'
autoplot(object, ...)

# S3 method for class 'es_bacon'
autoplot(object, ...)

# S3 method for class 'es_fit'
autoplot(
  object,
  type = c("caar", "aar", "car_dist", "ar", "car", "residuals", "qq", "acf"),
  window = NULL,
  level = 0.95,
  band = "pointwise",
  car_window = c(-1L, 1L),
  events = NULL,
  ...
)

# S3 method for class 'event_study'
autoplot(
  object,
  type = c("caar", "aar", "car_dist", "ar", "car", "residuals", "qq", "acf"),
  window = NULL,
  level = 0.95,
  band = "pointwise",
  car_window = object$window,
  events = NULL,
  ...
)

# S3 method for class 'es_data'
autoplot(object, type = c("cumulative", "returns"), firms = NULL, ...)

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

# S3 method for class 'es_market_event'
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

  A result object: an `es_fit`, `event_study`, `es_data` or any other
  class with a method listed under Usage.

- type:

  For fits: `"caar"`, `"aar"`, `"car_dist"`, `"ar"`, `"car"`,
  `"residuals"`, `"qq"` or `"acf"`. For `es_data`: `"cumulative"` or
  `"returns"`. For `es_adjustment`: `"path"`, `"wpc"` or `"unbiased"`.

- ...:

  Passed from [`plot()`](https://rdrr.io/r/graphics/plot.default.html)
  to
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html).

- cumulative:

  For `es_att`: plot the cumulative ATT (default) or the daily ATT.

- level:

  Confidence level for bands.

- intercept:

  For `es_cross_section` and `es_cross_section_days`: show the intercept
  (default `FALSE`).

- bars:

  For an `es_intraday_test`: show only the first `bars` bars after each
  event (default: until the day's end or the next event).

- window:

  Relative days to show (default: the whole event window).

- band:

  `"pointwise"` or `"uniform"` (sup-t) bands; see
  [`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md).
  Pass `seed`, `n_boot` through `...`.

- car_window:

  Window for `type = "car_dist"`. For an `event_study` the default is
  its test window.

- events:

  Event ids for the per-event plots. Default: the first six.

- firms:

  For `es_data`: firms to plot. Default: the first six.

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

Per-event plots, one panel per event in `events`:

- `type = "ar"`: abnormal returns with \\t\_{df}\\ intervals from the
  prediction-error variance \\\sigma_i^2 C\_{tt}\\.

- `type = "car"`: cumulative AR from the start of `window` with
  intervals from \\\sigma_i^2 \iota'C\iota\\ over the days cumulated
  (MacKinlay 1997).

- `type = "residuals"`: estimation-window residuals over relative days,
  with \\\pm 2\sigma_i\\.

- `type = "qq"`: normal quantile plot of the standardised residuals.

- `type = "acf"`: residual autocorrelations up to lag 20 with the \\\pm
  z/\sqrt n\\ band.

For an `es_data` object,
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws each firm's cumulative (`type = "cumulative"`, compounded) or
daily (`type = "returns"`) returns, with dotted lines at its event
dates.

## References

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
autoplot(fit)

autoplot(fit, type = "aar")

autoplot(fit, type = "car_dist", car_window = c(-1, 1))

autoplot(fit, type = "car", events = fit$params$event_id[1:4])

autoplot(fit, type = "qq", events = fit$params$event_id[1:4])

autoplot(es_data(sim_returns, sim_events, market = "mkt"), firms = c("F001", "F002"))
```
