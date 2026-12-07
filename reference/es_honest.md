# Sensitivity of an event study to violations of parallel trends

Robust confidence sets of Rambachan and Roth (2023), computed with the
HonestDiD package. Write the event-study estimates relative to the
reference period as \\\hat\beta = (\hat\beta\_{pre},
\hat\beta\_{post})\\ and the bias from differential trends as
\\\delta\\, so that \\\beta\_{pre} = \delta\_{pre}\\ and \\\beta\_{post}
= \tau\_{post} + \delta\_{post}\\. The target is \\\theta =
l'\tau\_{post}\\. Rather than assume \\\delta\_{post} = 0\\, the
post-treatment bias is bounded by what the pre-treatment estimates
reveal:

## Usage

``` r
es_honest(
  x,
  type = c("relative_magnitude", "smoothness"),
  m = NULL,
  target = "average",
  weights = NULL,
  method = NULL,
  level = 0.95,
  base = NULL,
  seed = NULL,
  ...
)
```

## Arguments

- x:

  An `es_panel` or `es_att` object (see Inputs).

- type:

  `"relative_magnitude"` (\\\Delta^{RM}\\) or `"smoothness"`
  (\\\Delta^{SD}\\).

- m:

  Grid of \\\bar M\\ or \\M\\ values. Default: HonestDiD's,
  `seq(0, 2, length.out = 10)` for relative magnitudes and ten values
  from 0 to an upper bound implied by the pre-treatment estimates for
  smoothness. Each value solves an optimization (FLCI) or a grid of
  linear programs and can take seconds; a short grid, or a smaller
  `gridPoints` for relative magnitudes, is faster.

- target:

  `"average"` (the mean effect over event times 0 and later) or a single
  post-treatment event time.

- weights:

  Instead of `target`, weights \\l\\ on the post-treatment event times
  (all event times after the reference, in order); e.g. ones for a
  cumulative effect.

- method:

  Robust interval: `"FLCI"`, `"Conditional"`, `"C-F"` or `"C-LF"`
  (smoothness), `"Conditional"` or `"C-LF"` (relative magnitudes).
  Default: HonestDiD's, `"FLCI"` and `"C-LF"`.

- level:

  Confidence level.

- base:

  For `es_att` paths only: the reference day.

- seed:

  Seed for HonestDiD's simulated critical values (`"C-LF"`); the global
  random state is restored.

- ...:

  Passed to HonestDiD's `createSensitivityResults()` or
  `createSensitivityResults_relativeMagnitudes()`, e.g.
  `monotonicityDirection`, `biasDirection`, `bound` or `gridPoints`.

## Value

An object of class `es_honest`: a list with

- robust:

  tibble by `m`: `conf_low`, `conf_high`, `method`, `delta` (HonestDiD's
  name of the restriction set).

- original:

  one-row tibble: `estimate`, `std_error`, `conf_low`, `conf_high` under
  parallel trends.

- breakdown:

  the largest `m` up to which every interval excludes zero.

- target:

  tibble of post-treatment `rel_time` and `weight`.

- betahat, sigma:

  the estimates and covariance passed to HonestDiD, named by event time.

- type, label, settings:

  what was run.

## Details

- `type = "relative_magnitude"`, \\\Delta^{RM}(\bar M)\\: no change in
  \\\delta\\ between consecutive post-treatment periods exceeds \\\bar
  M\\ times the largest such change before treatment. \\\bar M = 1\\
  allows violations as large as the worst pre-treatment one.

- `type = "smoothness"`, \\\Delta^{SD}(M)\\: the slope of \\\delta\\
  changes by at most \\M\\ between consecutive periods. \\M = 0\\ allows
  only a linear trend extrapolated from the pre-treatment estimates.

For each value in `m` the robust interval covers \\\theta\\ with
probability at least `level` for every \\\delta\\ in the set. The
breakdown value (Rambachan and Roth 2023) is the largest `m` up to which
every interval excludes zero: how large a violation of parallel trends
the conclusion survives. It is only as fine as the grid, a lower bound
when every interval on the grid excludes zero, and `NA` when the first
one already contains zero.

## Inputs

`x` is an
[`es_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_panel.md)
event study or an
[`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md)
path.

- `es_panel`: the estimates and their covariance `vcov`, with the fit's
  reference period `base`; estimates before it are the pre-treatment
  ones and those after it (anticipation periods included) the
  post-treatment ones. Supported: `"dynamic"` (without `bin`),
  `"sun_abraham"`, `"stacked"`, `"callaway_santanna"` with
  `base_period = "universal"` (with `"varying"` the pre-treatment
  estimates are period-on-period changes, not measured from one
  reference period) and `"dcdh"` with bootstrap draws (`n_boot > 0`).
  Not `"twfe"` (no event times) or `"bjs"` (its pre-trend estimates come
  from a separate regression with no joint covariance).

- `es_att`: the daily ATT path needs `inference = "placebo"`; the
  covariance is that of the placebo paths. Abnormal returns have no
  reference day, so the path is measured from day `base` (default
  \\-1\\), as an event-study regression would: \\\hat\theta_k -
  \hat\theta\_{base}\\. The target therefore differs from the
  [`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md)
  estimate by any effect on day `base`. Clustered inference gives no
  covariance across days (with \\G\\ event dates it has rank at most
  \\G - 1\\, usually less than the number of days).

## References

Rambachan, A., & Roth, J. (2023). A more credible approach to parallel
trends. *Review of Economic Studies*, 90(5), 2555-2591.
[doi:10.1093/restud/rdad018](https://doi.org/10.1093/restud/rdad018)

## See also

Other causal:
[`es_bacon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bacon.md),
[`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md),
[`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md),
[`es_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_panel.md),
[`es_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md),
[`es_synth_in_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_in_time.md),
[`es_synth_loo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_loo.md)

## Examples

``` r
set.seed(1)
panel <- expand.grid(unit = 1:90, year = 2001:2010)
first <- c(2005, 2007, NA)[panel$unit %% 3 + 1]
panel$first_treated <- first
e <- panel$year - first
panel$y <- panel$unit / 10 + 0.2 * panel$year +
  ifelse(!is.na(e) & e >= 0, 1, 0) + rnorm(nrow(panel))
sa <- es_panel(panel, "unit", "year", "y", "first_treated",
  method = "sun_abraham", leads = 3, lags = 2
)
# short grids of Mbar and of candidate effects keep the example fast
h <- es_honest(sa, m = c(0, 1), method = "Conditional", gridPoints = 20)
h
#> <es_honest> Rambachan-Roth sensitivity: relative magnitudes (DeltaRM), Conditional intervals
#>   Sun and Abraham (2021) interaction-weighted (es_panel); reference period -1, 2 pre- and 3 post-treatment estimates
#>   Target: average effect at event times 0 to 2 = 0.9064 (SE 0.2148); 95% CI 0.4854 to 1.327 under parallel trends
#>   Breakdown: the robust interval excludes 0 up to Mbar = 0
#>  Mbar conf_low conf_high
#>     0    0.678      1.13
#>     1   -0.226      1.58
#>   Next: tidy(x), glance(x), autoplot(x)
tidy(h)
#> # A tibble: 3 × 8
#>   term         m estimate std.error conf.low conf.high method      delta  
#>   <chr>    <dbl>    <dbl>     <dbl>    <dbl>     <dbl> <chr>       <chr>  
#> 1 original    NA    0.906     0.215    0.485      1.33 Original    NA     
#> 2 Mbar=0       0    0.906    NA        0.678      1.13 Conditional DeltaRM
#> 3 Mbar=1       1    0.906    NA       -0.226      1.58 Conditional DeltaRM
autoplot(h)
```
