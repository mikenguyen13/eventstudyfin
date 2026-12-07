# Conformal inference for event and synthetic-control effects

The exact and robust conformal inference of Chernozhukov, Wuthrich and
Zhu (2021) for one treated unit: an event firm, the equal-weighted
portfolio of the event firms that share an event date, or the treated
unit of an
[`es_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md)
fit. It tests the sharp null that the effect on each day of `window`
equals `theta0` by permuting, over time, the residuals of a control-firm
counterfactual refitted with the null imposed, and inverts the test into
confidence intervals. It assumes nothing about how events were assigned
to firms, only that the treated unit's residuals are exchangeable or
stationary over time, and it works with a single event day.

## Usage

``` r
es_conformal(
  x,
  model = "synth",
  window = NULL,
  theta0 = 0,
  q = 1,
  permutation = c("moving_block", "iid"),
  n_perm = 9999L,
  theta = NULL,
  level = 0.95,
  by = c("cohort", "event"),
  seed = NULL
)

# S3 method for class 'es_conformal'
tidy(x, what = c("tests", "path", "curve", "residuals"), ...)

# S3 method for class 'es_conformal'
glance(x, ...)

# S3 method for class 'es_conformal'
autoplot(object, type = c("path", "pvalue", "residuals"), units = NULL, ...)
```

## Arguments

- x:

  For `es_conformal()`: an `es_data` object (calendar layout) whose
  `returns` include control firms, or an
  [`es_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md)
  fit. For the methods: an `es_conformal` object.

- model:

  A control-firm model (name or `es_model`). Default `"synth"`.

- window:

  Days `c(start, end)` under test. For `es_data`, relative to the event
  and inside the event window; default its post-event part. For
  `es_synth`, post-treatment periods counted from 0 at `treat_time`;
  default all of them.

- theta0:

  The effect under the null: one value for every day, or one per day of
  `window`. Default 0.

- q:

  Exponent of the statistic \\S_q\\: a number \\\ge 1\\, or `Inf`.

- permutation:

  `"moving_block"` or `"iid"`.

- n_perm:

  For `permutation = "iid"`: number of random permutations.

- theta:

  `NULL` (no intervals) or a grid of effect values to invert the test
  over, in the units of the outcome per day (decimal returns).

- level:

  Confidence level.

- by:

  For `es_data`: `"cohort"` or `"event"`.

- seed:

  Optional seed for the iid permutations; the global random state is
  restored.

- what:

  For [`tidy()`](https://generics.r-lib.org/reference/tidy.html):
  `"tests"` (one row per unit), `"path"` (one row per unit and day of
  `window`), `"curve"` (p-value of each constant effect in `theta`) or
  `"residuals"`.

- ...:

  Unused.

- object:

  An `es_conformal` object.

- type:

  For
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html):
  `"path"` (daily effects with pointwise intervals), `"pvalue"` (the
  p-value curve) or `"residuals"` (residuals under the null).

- units:

  For
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html):
  units to show; default the first six.

## Value

An object of class `es_conformal`, a list with

- tests:

  one row per unit: `unit`, `n_treated` (firms in the portfolio),
  `n_controls`, `n_pre` (\\T_0\\), `n_post` (\\T_1\\), `n_perm`
  (permutations behind the p-value, the identity included), `estimate`
  (mean daily effect over `window`), `statistic` (\\S_q\\ under the
  null), `p_value`, and `conf_low`, `conf_high` for a constant daily
  effect (`NA` without `theta`).

- path:

  one row per unit and day of `window`: `unit`, `event_time`, `time`
  (date or period), `treated`, `counterfactual`, `estimate` (their
  difference), `theta0`, and pointwise `conf_low`, `conf_high`.

- curve:

  `unit`, `theta` and `p_value` of a constant daily effect `theta`;
  `NULL` without `theta`.

- residuals:

  `unit`, `event_time`, `time`, `post` (in `window`) and `residual`: the
  residuals under the null, to check that they look exchangeable.

- settings:

  the arguments used.

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns one
of the tables with broom names (`term` for the unit),
[`glance()`](https://generics.r-lib.org/reference/glance.html) one row
with `nobs` (units), the settings, `mean_estimate` and `share_rejected`
(share of units with \\p \le 1 - \\ `level`), and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) a
ggplot.

## Procedure

The treated unit has \\T_0\\ pre-event days (the estimation window of
`x`, or the periods before `treat_time` of an `es_synth` fit; days are
periods there) and \\T_1\\ days in `window`, \\T = T_0 + T_1\\; days
between the two are not used. To test \\H_0: \theta_t = \theta^0_t\\ for
the days in `window`:

1.  subtract \\\theta^0_t\\ from the treated unit's outcomes in
    `window`;

2.  fit `model` on all \\T\\ days, so that the counterfactual is
    estimated under the null, which is what makes the test exact;

3.  compute the residuals \\\hat u_t\\ and \$\$S_q(\hat u) =
    \Big(T_1^{-1/2} \sum\_{t \> T_0} \|\hat u_t\|^q\Big)^{1/q},\$\$ the
    largest \\\|\hat u_t\|\\ in `window` for `q = Inf`;

4.  the p-value is the share of permutations \\\pi\\ of the residuals,
    the identity included, with \\S_q(\hat u\_\pi) \ge S_q(\hat u)\\.

`permutation = "moving_block"` (default) uses the \\T\\ cyclic shifts
\\\pi_j(i) = i + j\\ modulo \\T\\, \\j = 0, \dots, T - 1\\, which keep
neighbouring days together; the smallest attainable p-value is \\1/T\\.
`"iid"` draws `n_perm` permutations at random, once per unit (shared by
every null tested), and \\p = (1 + \\\\S_q(\hat u\_\pi) \ge S_q(\hat
u)\\) / (n\_{perm} + 1)\\. With one day in `window` the \\T\\ distinct
iid permutations are enumerated, which gives the moving-block p-value.

If the residuals are exchangeable the test is exact in finite samples
with either set of permutations, because every supported model treats
the \\T\\ days symmetrically. Otherwise it is approximately valid, with
an error that vanishes as \\T_0\\ grows, when the model is consistent
or, under misspecification, stable (Chernozhukov et al. 2021, Section
3): moving blocks need stationary, weakly dependent residuals, iid
permutations iid ones. `q = 1` (default, robust to heavy tails) and
`q = 2` have power against effects that last several days, `q = Inf`
against a large effect on one day.

The null is that the event shifts returns by \\\theta^0_t\\ and changes
nothing else about the residuals. An event that raises volatility
without moving the mean also produces large residuals in `window`, so a
rejection can reflect event-induced variance; Chernozhukov et al. (2021)
then read the test as one of a structural break.

## Confidence intervals

Given a grid `theta`, the test is inverted (Chernozhukov et al. 2021,
Algorithm 1) into

- an interval for a constant daily effect, \\\theta_t = c\\ on every day
  of `window`: the values \\c\\ with \\p(c) \> 1 - \\ `level`;

- pointwise intervals for each day's effect, each from the pre-event
  days and that day alone (\\T_1 = 1\\).

Each is reported by the smallest and largest accepted grid value, so it
is as precise as the grid, and a warning flags intervals that reach the
end of the grid or accept none of it. Every grid value costs one refit
per interval, \\(T_1 + 1)\\ times `length(theta)` refits per unit, so
keep the grid short with slow models. The point estimates are the gaps
between the treated unit and `model` fitted on the pre-event days alone:
the abnormal returns
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
gives with that model.

## Models and treated units

`model` is a control-firm model of
[es_control_models](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md):
`"control"`, `"did"` (the difference in differences of Chernozhukov et
al. 2021, Section 2.3.1), `"synth"` (default),
`es_model_synth(sum_to_one = TRUE)` (their canonical synthetic control,
equation 4), `"classo"` (their constrained lasso, equation 6),
`es_model_synth(negative = TRUE)` (penalised regression, Section 2.3.3)
or `"gsynth"` (a factor model, Section 2.3.4). Its `controls` and
`min_controls` choose each event's clean controls as in
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md);
an `es_synth` fit uses its donors and outcome alone, not its predictors.
`"sdid"` is not supported: its time weights single out the event days,
so it cannot be refitted symmetrically over all of them.

With `by = "cohort"` (default, as in
[`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md))
the event firms of each event date form one equal-weighted portfolio,
the extension to several treated units of Chernozhukov et al. (2021,
Appendix A.2); with `by = "event"` each event is a unit. Each unit is
tested on its own.

## References

Chernozhukov, V., Wuthrich, K., & Zhu, Y. (2021). An exact and robust
conformal inference method for counterfactual and synthetic controls.
*Journal of the American Statistical Association*, 116(536), 1849-1864.
[doi:10.1080/01621459.2021.1920957](https://doi.org/10.1080/01621459.2021.1920957)

## See also

Other causal:
[`es_bacon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bacon.md),
[`es_honest()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_honest.md),
[`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md),
[`es_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_panel.md),
[`es_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md),
[`es_synth_in_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_in_time.md),
[`es_synth_loo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_loo.md)

## Examples

``` r
sim <- es_simulate_panel(n_firms = 60, seed = 1)
d <- es_data(sim$returns, sim$events,
  market = "mkt", event_window = c(-5, 5),
  quiet = TRUE
)
cf <- es_conformal(d, model = "did", window = c(0, 2), theta = seq(-0.06, 0.08, by = 0.005))
cf
#> <es_conformal> Difference in differences (control firms): 1 treated unit (cohort level)
#>   H0: no effect on each day of (0,2); S_1 statistic, moving-block permutations
#>               unit estimate statistic p_value conf_low conf_high
#>  cohort_2015-12-31  0.01022   0.03119  0.0535        0     0.025
#>   95% intervals for a constant effect per day, by inverting the test over 29 theta values
#>   Next: tidy(x), tidy(x, "path"), autoplot(x)
tidy(cf, "path")
#> # A tibble: 3 × 9
#>   unit    event_time time        treated counterfactual estimate theta0 conf.low
#>   <chr>        <int> <date>        <dbl>          <dbl>    <dbl>  <dbl>    <dbl>
#> 1 cohort…          0 2015-12-31  0.0365        0.00569    0.0308      0   0.0100
#> 2 cohort…          1 2016-01-01 -0.0119       -0.000103  -0.0117      0  -0.035 
#> 3 cohort…          2 2016-01-04  0.00779      -0.00380    0.0116      0  -0.0100
#> # ℹ 1 more variable: conf.high <dbl>
autoplot(cf, type = "pvalue")


# one treated unit of a synthetic-control panel
set.seed(1)
panel <- expand.grid(unit = LETTERS[1:8], year = 1971:2015, stringsAsFactors = FALSE)
panel$y <- rnorm(nrow(panel)) + (panel$unit == "A" & panel$year >= 2011) * 3
sc <- es_synth(panel, "unit", "year", "y", treated = "A", treat_time = 2011, inference = "none")
es_conformal(sc, model = es_model_synth(sum_to_one = TRUE))
#> <es_conformal> Synthetic control (w >= 0, sum to one): 1 treated unit
#>   H0: no effect on each period of (0,4); S_1 statistic, moving-block permutations
#>  unit estimate statistic p_value
#>     A    2.806     5.871 0.02222
#>   Next: tidy(x), tidy(x, "path"), autoplot(x)
```
