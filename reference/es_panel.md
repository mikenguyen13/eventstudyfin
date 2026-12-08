# Staggered difference-in-differences on a panel

Estimates the effect of a binary, absorbing treatment that units adopt
at different times (staggered adoption) from a unit-by-period panel.
Besides the static and dynamic two-way fixed-effects (TWFE) regressions
it offers five estimators that remain valid when effects differ across
adoption cohorts and over time.
[`es_bacon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bacon.md)
shows how the static TWFE coefficient mixes clean and contaminated
comparisons, and
[`es_honest()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_honest.md)
how robust the event-study estimates are to violations of parallel
trends.

## Usage

``` r
es_panel(
  data,
  unit,
  time,
  outcome,
  treat_time,
  method = c("twfe", "dynamic", "sun_abraham", "callaway_santanna", "dcdh", "bjs",
    "stacked"),
  leads = 5L,
  lags = 5L,
  base = -1L,
  control = c("never", "notyet"),
  cluster = NULL,
  level = 0.95,
  n_boot = NULL,
  seed = NULL,
  base_period = c("varying", "universal"),
  bin = FALSE,
  weights = NULL,
  covariates = NULL,
  est_method = c("dr", "ipw", "reg"),
  conf = deprecated()
)
```

## Arguments

- data:

  A data frame with one row per unit and period.

- unit, time, outcome, treat_time:

  Column names (strings): unit identifier, period (whole numbers),
  outcome, and the unit's first treated period (`NA`, `0` or `Inf` if
  never treated).

- method:

  `"twfe"`, `"dynamic"`, `"sun_abraham"`, `"callaway_santanna"`,
  `"dcdh"`, `"bjs"` or `"stacked"`.

- leads, lags:

  Number of pre- and post-treatment event times reported: event times
  `-leads` to `lags`. For `"stacked"` also the window every included
  cohort must be observed over.

- base:

  Reference event time (a negative whole number). For
  `"callaway_santanna"` and `"stacked"`, `base < -1` allows `-base - 1`
  periods of anticipation, as the did package's `anticipation` argument.

- control:

  For `"callaway_santanna"` and `"stacked"`: `"never"` (never-treated
  units) or `"notyet"` (also units not yet treated; for `"stacked"`,
  through the end of the window). The default is `"never"`, except
  `"notyet"` for `"stacked"`.

- cluster:

  `NULL` (cluster by unit) or the name of a column that is constant
  within units (e.g. state).

- level:

  Confidence level.

- n_boot:

  Bootstrap replications: the multiplier bootstrap for
  `"callaway_santanna"` (default 0, analytic only) and the cluster
  bootstrap for `"dcdh"` (default 200). Ignored by the other methods.

- seed:

  Optional seed for the bootstrap; the global random state is restored.

- base_period:

  For `"callaway_santanna"`: `"varying"` or `"universal"` base period
  for pre-treatment ATT(g,t).

- bin:

  For `"dynamic"`: bin event times beyond the window into the end points
  instead of dropping those observations. An error for `"stacked"`,
  whose sub-experiments end at the window.

- weights:

  `NULL` or the name of a column of non-negative sampling weights,
  constant within units.

- covariates:

  `NULL`, column names, or a one-sided formula such as
  `~ size + factor(industry)`. Not for `"dcdh"`.

- est_method:

  For `"callaway_santanna"` with `covariates`: `"dr"` (doubly robust),
  `"ipw"` (inverse probability weighting) or `"reg"` (outcome
  regression).

- conf:

  **\[deprecated\]** Use `level`.

## Value

An object of class `es_panel`: a list with

- estimates:

  tibble: `term`, `rel_time`, `estimate`, `std_error`, `statistic`,
  `p_value`, `conf_low`, `conf_high`, `n_obs` (treated observations, or
  switchers, behind the estimate) and, with a bootstrap, `band_low`,
  `band_high`. The reference event time, where the method has one, is a
  row with estimate 0 and no standard error.

- att:

  one-row tibble with the overall effect.

- vcov:

  covariance matrix of the estimates.

- pretrend:

  one-row tibble: `statistic`, `df`, `p_value`.

- method, label, control_group, call, settings:

  what was run.

- n_units, n_never, n_cohorts, n_obs, balanced, cohorts:

  the sample: `cohorts` is a tibble of cohorts and their sizes.

- details:

  method-specific results: `cohort_estimates`, `vcov_cohort`
  (`"sun_abraham"`); `att_gt` and `aggregations`
  (`"callaway_santanna"`); `did_m` (`"dcdh"`); `tau` (`"bjs"`);
  `sub_experiments` (cohort, window, unit counts, control weight and
  whether it was included) and `stack` (the weighted stacked data:
  `sub_experiment`, `unit`, `time`, `outcome`, `treated`, `rel_time`,
  `weight`) (`"stacked"`); and `boot` (bootstrap draws).

## Details

Write \\G_i\\ for unit \\i\\'s first treated period (its cohort) and \\e
= t - G_i\\ for event time.

## Methods

- `"twfe"`: \\y\_{it} = \alpha_i + \lambda_t + \beta D\_{it} +
  \varepsilon\_{it}\\, \\D\_{it} = 1\\t \ge G_i\\\\. With heterogeneous
  effects \\\beta\\ is a weighted average of 2x2 comparisons, some of
  which use already-treated units as controls.

- `"dynamic"`: event-time indicators \\1\\e = k\\\\ for every \\k\\ from
  `-leads` to `lags` except `base`, with unit and period fixed effects.
  Never-treated units are the reference. Treated observations outside
  the window are dropped rather than silently binned into the end points
  (which would assume a constant effect beyond them); `bin = TRUE` bins
  them instead. Each coefficient can still be contaminated by effects at
  other event times when effects differ by cohort (Sun and Abraham
  2021).

- `"sun_abraham"`: the interaction-weighted estimator. A regression on
  unit and period fixed effects and an indicator for every treated
  cohort and event time except `base` gives the cohort effects
  \\CATT\_{g,e}\\; then \\\hat\theta_e = \sum_g \hat w\_{g,e}
  \widehat{CATT}\_{g,e}\\, with \\\hat w\_{g,e}\\ the share of cohort
  \\g\\ among the observations at event time \\e\\. Standard errors are
  by the delta method with the full cluster-robust covariance of the
  \\\widehat{CATT}\_{g,e}\\ plus the sampling variation of the shares:
  the influence function of each share is added to that of the
  coefficients, so their covariance is included.
  ([`fixest::sunab()`](https://lrberge.github.io/fixest/reference/sunab.html)
  treats the shares as fixed; `details$vcov_cohort` and
  `details$cohort_estimates` reproduce that variance.)

- `"callaway_santanna"`: group-time effects ATT(g,t), each the
  difference in mean outcome change from a base period \\b\\ to \\t\\
  between cohort \\g\\ and the controls: never-treated units
  (`control = "never"`) or also units not yet treated by \\\max(t, b)\\
  (`"notyet"`). For \\e \> \\ `base`, \\b = g +\\ `base`; for earlier
  periods \\b = t - 1\\ (`base_period = "varying"`, as in the did
  package) or \\g +\\ `base` (`"universal"`). ATT(g,t) are aggregated by
  event time (`estimates`), cohort, calendar period and overall
  ("simple") with weights proportional to cohort size
  (`details$aggregations`). Standard errors come from the influence
  functions, including the estimation of the weights. `n_boot > 0` runs
  the multiplier bootstrap (Rademacher weights drawn by cluster) of
  their Algorithm 1: its standard errors replace the analytic ones, and
  `band_low`, `band_high` give uniform (sup-t) bands for the event-time
  path and for ATT(g,t). With `covariates`, each ATT(g,t) is a
  conditional comparison (see "Weights and covariates").

- `"dcdh"`: \\DID\_\ell\\ of de Chaisemartin and D'Haultfoeuille (2024):
  for each switcher, the outcome change from \\G_i - 1\\ to \\G_i - 1 +
  \ell\\ minus the mean change of units not yet treated at \\G_i - 1 +
  \ell\\, averaged over switchers and reported at \\e = \ell - 1\\. The
  placebo \\DID^{pl}\_\ell\\, reported at \\e = -1 - \ell\\, compares
  the change from \\G_i - 1\\ back to \\G_i - 1 - \ell\\ against the
  same controls. The overall effect weights the \\DID\_\ell\\ by their
  numbers of switchers. Also returns \\DID_M\\ (de Chaisemartin and
  D'Haultfoeuille 2020), the average effect at the switching date
  (`details$did_m`). Standard errors and uniform bands come from
  `n_boot` bootstrap resamples of clusters.

- `"bjs"`: imputation (Borusyak, Jaravel and Spiess 2024). Unit and
  period fixed effects are fitted to the untreated observations (never
  treated and not yet treated), \\Y\_{it}(0)\\ is imputed for each
  treated observation, and \\\hat\tau\_{it} = y\_{it} - \hat\alpha_i -
  \hat\lambda_t\\ is averaged with equal weights by event time and over
  all treated observations. Standard errors use the conservative
  clustered variance of their Theorem 3, \\\sum_c (\sum\_{it \in c}
  v\_{it} \tilde\varepsilon\_{it})^2\\, where \\v\_{it}\\ are the
  implied observation weights and, for treated observations,
  \\\tilde\varepsilon\_{it} = \hat\tau\_{it} - \bar\tau\_{it}\\ with
  \\\bar\tau\_{it}\\ the mean of \\\hat\tau\\ in the observation's
  cohort x event-time cell. The negative event times hold their
  recommended pre-trend test: a regression of the outcome on fixed
  effects and indicators for the `leads` periods before treatment, on
  untreated observations only.

- `"stacked"`: stacked difference in differences (Cengiz, Dube, Lindner
  and Zipperer 2019) with the corrective weights of Wing, Freedman and
  Hollingsworth (2024). Each cohort \\a\\ forms a sub-experiment with
  its clean controls over periods \\a -\\ `leads` to \\a +\\ `lags`:
  never-treated units (`control = "never"`) or also units first treated
  after \\a +\\ `lags` (`"notyet"`, this method's default; after \\a +\\
  `lags` \\-\\ `base` \\- 1\\ with anticipation). Cohorts whose window
  is not inside the sample, or without clean controls, are trimmed, so
  every event time averages the same cohorts. The outcome is regressed
  on treated x event-time indicators (except `base`) with sub-experiment
  x unit and sub-experiment x period fixed effects by weighted least
  squares: treated units get weight 1 and the controls of sub-experiment
  \\a\\ get \\(N^D_a / N^D) / (N^C_a / N^C)\\, where \\N^D_a\\,
  \\N^C_a\\ count its treated and control units and \\N^D\\, \\N^C\\ sum
  them over the included sub-experiments. Each coefficient then
  estimates the trimmed aggregate ATT \\\sum_a (N^D_a / N^D) ATT(a, a +
  e)\\; unweighted, the stack weights treated and control trends
  differently and estimates no average of effects. On a balanced panel
  the coefficients equal those of Wing et al.'s saturated regression
  (treated, event-time and treated x event-time indicators); the fixed
  effects change only the standard errors. On an unbalanced panel the
  counts are of units observed in the window and the target holds only
  approximately. Units can appear in several sub-experiments; standard
  errors cluster by `cluster` across them.

## Overall effect, pre-trends and inference

`att` is the average effect over treated observations: the coefficient
(`"twfe"`); the observation-weighted mean of the event-time estimates
from 0 to `lags` (`"dynamic"`, `"dcdh"`); and the average over all
post-treatment cohort-period cells or observations (`"sun_abraham"`,
`"callaway_santanna"`'s simple aggregation, `"bjs"`). For `"stacked"` it
is the simple mean of the estimates from 0 to `lags`, the average
post-period effect of Wing et al. (2024).

`pretrend` is a joint Wald \\\chi^2\\ test that the lead estimates
(negative event times except `base`, from `-leads`) are zero, using
their full covariance. It tests the parallel-trends implication of each
design; failing to reject is not evidence of parallel trends (Roth
2022).

The regression methods (`"twfe"`, `"dynamic"`, `"sun_abraham"`,
`"stacked"`) cluster by `cluster` (default: unit) with the small-sample
factor \\\frac{G}{G-1}\frac{n-1}{n-K}\\, \\K\\ counting the slopes and
the period (for `"stacked"`, sub-experiment x period) effects (unit
effects are nested in clusters), as `fixest`, and use \\t\_{G-1}\\
critical values. The other methods use normal ones.

## Weights and covariates

`weights` names a column of sampling (population) weights, constant
within units. Units with zero weight are dropped. Every method then
targets the weighted population. The regression methods use weighted
least squares, and their cluster-robust standard errors sum the weighted
scores, as `fixest`. For `"stacked"` the corrective weights use weighted
unit counts and multiply the sampling weights. `"callaway_santanna"` and
`"dcdh"` use weighted means of the outcome changes and weight cohorts
and switchers by their summed weights (as
[`did::aggte()`](https://bcallaway11.github.io/did/reference/aggte.html)),
and the influence functions and both bootstraps carry the weights.
`"bjs"` fits the imputation model by weighted least squares and averages
\\\hat\tau\_{it}\\ with weights proportional to the sampling weights, as
`didimputation`, and its variance uses the implied observation weights
\\v\_{it}\\ of that weighted fit. The averages over event times or
cohorts (the `att` of `"dynamic"`, the cohort shares of `"sun_abraham"`)
also weight by summed weights rather than counts. `n_obs` still counts
observations.

`covariates` enter `"twfe"`, `"dynamic"`, `"sun_abraham"` and
`"stacked"` as regressors with a common slope. Covariates constant
within units are absorbed by the unit effects and dropped. In `"bjs"`
they enter the first-stage model of \\Y\_{it}(0)\\, fitted to the
untreated observations (Borusyak, Jaravel and Spiess 2024), and the
implied weights of the variance include their estimation. In
`"callaway_santanna"` each ATT(g,t) conditions on the covariates in the
earlier of its two periods (Callaway and Sant'Anna 2021), as the did
package does. That is the base period except for pre-treatment ATT(g,t)
under `base_period = "universal"`. The comparison uses a 2x2 estimator
of Sant'Anna and Zhao (2020) chosen by `est_method`. `"reg"` regresses
the control units' outcome change on the covariates. `"ipw"` reweights
the controls by the odds of a logit propensity score, with weights
normalized to sum to one. `"dr"`, the default, combines the two and is
consistent if either model is right. Without covariates the three
coincide. The influence functions include the estimation of the
propensity score and the outcome regression, so the analytic standard
errors and the multiplier bootstrap account for it. As in the DRDID
package, propensity scores are capped at \\1 - 10^{-6}\\ and control
units with a score above 0.995 get no weight. A warning flags such
controls and scores above 0.999 (weak overlap, where did drops the
ATT(g,t) instead). An ATT(g,t) whose covariates are collinear among its
units is dropped with a warning. `"dcdh"` does not take covariates. Rows
with a missing covariate are dropped.

## Data requirements

`time` must be whole numbers one unit apart (years, or a period index);
`treat_time` is on the same scale. `treat_time` must be constant within
a unit; `NA`, `0` or `Inf` mark never-treated units, and units first
treated after the last period are never treated within the sample. Units
treated in or before the first period have no untreated observation and
are dropped with a warning. Rows with a missing outcome are dropped.

Unbalanced panels are accepted. The regression methods and `"bjs"` use
all observations (`"bjs"` drops treated observations whose unit or
period has no untreated observation, with a warning).
`"callaway_santanna"` and `"dcdh"` compute each comparison from the
units observed in both of its periods; on a balanced panel this is the
panel estimator of the did and DIDmultiplegtDYN packages. Without
never-treated units, `"dynamic"` and `"sun_abraham"` use the
last-treated cohort as the control and drop the periods from its
adoption on, `"callaway_santanna"` needs `control = "notyet"`, and
`"bjs"` and `"dcdh"` cannot estimate effects in periods when every unit
is treated. `"dcdh"` and `"bjs"` need `base = -1`.

## References

Borusyak, K., Jaravel, X., & Spiess, J. (2024). Revisiting event-study
designs: Robust and efficient estimation. *Review of Economic Studies*,
91(6), 3253-3285.

Callaway, B., & Sant'Anna, P. H. C. (2021). Difference-in-differences
with multiple time periods. *Journal of Econometrics*, 225(2), 200-230.

Cengiz, D., Dube, A., Lindner, A., & Zipperer, B. (2019). The effect of
minimum wages on low-wage jobs. *Quarterly Journal of Economics*,
134(3), 1405-1454.
[doi:10.1093/qje/qjz014](https://doi.org/10.1093/qje/qjz014)

de Chaisemartin, C., & D'Haultfoeuille, X. (2020). Two-way fixed effects
estimators with heterogeneous treatment effects. *American Economic
Review*, 110(9), 2964-2996.

de Chaisemartin, C., & D'Haultfoeuille, X. (2024).
Difference-in-differences estimators of intertemporal treatment effects.
*Review of Economics and Statistics*, forthcoming.

Goodman-Bacon, A. (2021). Difference-in-differences with variation in
treatment timing. *Journal of Econometrics*, 225(2), 254-277.

Roth, J. (2022). Pretest with caution: Event-study estimates after
testing for parallel trends. *American Economic Review: Insights*, 4(3),
305-322.

Sant'Anna, P. H. C., & Zhao, J. (2020). Doubly robust
difference-in-differences estimators. *Journal of Econometrics*, 219(1),
101-122.

Sun, L., & Abraham, S. (2021). Estimating dynamic treatment effects in
event studies with heterogeneous treatment effects. *Journal of
Econometrics*, 225(2), 175-199.

Wing, C., Freedman, S. M., & Hollingsworth, A. (2024). Stacked
difference-in-differences. NBER Working Paper 32054.
[doi:10.3386/w32054](https://doi.org/10.3386/w32054)

## See also

Other causal:
[`es_bacon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bacon.md),
[`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md),
[`es_honest()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_honest.md),
[`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md),
[`es_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md),
[`es_synth_in_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_in_time.md),
[`es_synth_loo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_loo.md)

## Examples

``` r
set.seed(1)
panel <- expand.grid(unit = 1:60, year = 2001:2010)
first <- c(2004, 2006, 2008, NA)[panel$unit %% 4 + 1]
panel$first_treated <- first
e <- panel$year - first
panel$y <- panel$unit / 10 + 0.2 * panel$year +
  ifelse(!is.na(e) & e >= 0, 1 + 0.5 * e, 0) + rnorm(nrow(panel))
cs <- es_panel(panel, "unit", "year", "y", "first_treated",
  method = "callaway_santanna", leads = 3, lags = 3
)
cs
#> <es_panel> Callaway and Sant'Anna (2021); controls: never treated
#>   60 units (15 never treated), 3 cohorts, 600 observations, balanced panel
#>   ATT = 2.26 (SE 0.2473, p = <1e-04; 95% CI 1.775 to 2.745)
#>   Pre-trends: Wald chi2(3) = 2.06, p = 0.559
#>  rel_time estimate std_error  p_value n_obs
#>        -3  -0.2145     0.443 6.28e-01    30
#>        -2  -0.0128     0.318 9.68e-01    45
#>        -1   0.3136     0.318 3.24e-01    45
#>         0   0.6521     0.256 1.07e-02    45
#>         1   1.7677     0.282 3.85e-10    45
#>         2   2.0266     0.257 2.87e-15    45
#>         3   3.1865     0.326 1.44e-22    30
#>   Next: tidy(x), glance(x), autoplot(x)
tidy(cs)
#> # A tibble: 7 × 9
#>   term  estimate std.error statistic  p.value conf.low conf.high rel_time n_obs
#>   <chr>    <dbl>     <dbl>     <dbl>    <dbl>    <dbl>     <dbl>    <int> <dbl>
#> 1 e=-3   -0.214      0.443   -0.484  6.28e- 1   -1.08      0.654       -3    30
#> 2 e=-2   -0.0128     0.318   -0.0401 9.68e- 1   -0.636     0.610       -2    45
#> 3 e=-1    0.314      0.318    0.986  3.24e- 1   -0.310     0.937       -1    45
#> 4 e=0     0.652      0.256    2.55   1.07e- 2    0.151     1.15         0    45
#> 5 e=1     1.77       0.282    6.26   3.85e-10    1.21      2.32         1    45
#> 6 e=2     2.03       0.257    7.90   2.87e-15    1.52      2.53         2    45
#> 7 e=3     3.19       0.326    9.78   1.44e-22    2.55      3.83         3    30
autoplot(cs)

# stacked: the 2008 cohort lacks three post periods and is trimmed
st <- es_panel(panel, "unit", "year", "y", "first_treated",
  method = "stacked", leads = 2, lags = 3
)
st$details$sub_experiments
#> # A tibble: 3 × 7
#>   cohort start   end n_treated n_control included weight
#>    <dbl> <dbl> <dbl>     <int>     <int> <lgl>     <dbl>
#> 1   2004  2002  2007        15        30 TRUE       0.75
#> 2   2006  2004  2009        15        15 TRUE       1.5 
#> 3   2008  2006  2011        15        15 FALSE     NA   
# the static TWFE coefficient understates the growing effect
es_panel(panel, "unit", "year", "y", "first_treated")$att
#> # A tibble: 1 × 6
#>   estimate std_error statistic  p_value conf_low conf_high
#>      <dbl>     <dbl>     <dbl>    <dbl>    <dbl>     <dbl>
#> 1     1.60     0.187      8.57 5.99e-12     1.23      1.98
# sampling weights and a covariate, doubly robust
panel$size <- rnorm(60)[panel$unit]
panel$pop <- runif(60, 1, 3)[panel$unit]
es_panel(panel, "unit", "year", "y", "first_treated",
  method = "callaway_santanna", leads = 3, lags = 3,
  weights = "pop", covariates = ~size
)
#> <es_panel> Callaway and Sant'Anna (2021); controls: never treated
#>   60 units (15 never treated), 3 cohorts, 600 observations, balanced panel
#>   weights: pop; covariates: ~size; est_method: dr
#>   ATT = 2.286 (SE 0.2406, p = <1e-04; 95% CI 1.815 to 2.758)
#>   Pre-trends: Wald chi2(3) = 0.96, p = 0.812
#>  rel_time estimate std_error  p_value n_obs
#>        -3    0.181     0.405 6.55e-01    30
#>        -2   -0.157     0.328 6.32e-01    45
#>        -1    0.274     0.335 4.14e-01    45
#>         0    0.765     0.274 5.18e-03    45
#>         1    1.821     0.294 5.93e-10    45
#>         2    2.222     0.283 3.79e-15    45
#>         3    3.022     0.283 1.36e-26    30
#>   Next: tidy(x), glance(x), autoplot(x)
```
