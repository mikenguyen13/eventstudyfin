# Synthetic control for one treated unit

The synthetic control method of Abadie and Gardeazabal (2003) and
Abadie, Diamond and Hainmueller (2010) on a long-format panel of any
outcome: one treated unit (a region, a country, a firm) is compared with
a weighted average of donor units, with non-negative weights summing to
one, that resembles it before `treat_time`. The gap between the treated
unit and this synthetic control from `treat_time` on estimates the
effect, and in-space placebos give a permutation p-value. For abnormal
returns of event firms use
[`es_model_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
instead.

## Usage

``` r
es_synth(
  data,
  unit,
  time,
  outcome,
  treated,
  treat_time,
  predictors = NULL,
  special = NULL,
  donors = NULL,
  v = c("optimize", "equal", "regression"),
  pre_period = NULL,
  inference = c("placebo", "none"),
  pre_filter = 5,
  seed = NULL
)

# S3 method for class 'es_synth'
tidy(x, what = c("path", "weights", "placebo", "placebo_path", "balance"), ...)

# S3 method for class 'es_synth'
glance(x, ...)

# S3 method for class 'es_synth'
autoplot(object, type = c("path", "gap", "placebo", "ratio"), ...)
```

## Arguments

- data:

  A long data frame, one row per unit and period.

- unit, time, outcome:

  Column names: unit id, period (numeric or Date) and outcome.

- treated:

  Id of the treated unit.

- treat_time:

  First treated period. Earlier periods are the pre-treatment periods.

- predictors:

  `NULL` or columns averaged over `pre_period`.

- special:

  `NULL`, or periods whose outcome values are predictors: a list whose
  elements are periods (averaged into one predictor) or
  `list(column, periods)`; an atomic vector gives one predictor per
  period. Names of the list name the predictors.

- donors:

  Donor unit ids. Default: every other unit. Donors with a missing
  outcome or predictor are dropped with a warning.

- v:

  How to choose the predictor weights: `"optimize"`, `"equal"` or
  `"regression"` (see Weights).

- pre_period:

  Pre-treatment periods over which predictors are averaged and the MSPE
  is minimised. Default: all of them.

- inference:

  `"placebo"` (default) or `"none"`.

- pre_filter:

  `NULL` or a positive number: placebos with a pre-treatment MSPE above
  `pre_filter` times the treated unit's are left out of the p-value and
  the placebo plot.

- seed:

  Optional seed for the random Dirichlet starting draws of the \\V\\
  search; the global random state is restored. Results with
  `v = "optimize"` and predictors depend on it only through which local
  optimum the search finds.

- x, object:

  An `es_synth` object.

- what:

  For [`tidy()`](https://generics.r-lib.org/reference/tidy.html):
  `"path"`, `"weights"`, `"placebo"` (one row per unit),
  `"placebo_path"` (gaps of every unit by period) or `"balance"`.

- ...:

  Unused.

- type:

  For
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html):
  `"path"` (treated and synthetic), `"gap"`, `"placebo"` (gaps of the
  treated unit and the kept placebos) or `"ratio"` (post/pre RMSPE
  ratios).

## Value

An object of class `es_synth`, a list with

- weights:

  tibble of donor `unit` (character) and `weight`, largest first.

- v:

  tibble of `predictor` and `v`, the diagonal of \\V\\ for the scaled
  predictors.

- balance:

  tibble of `predictor`, `v`, and its value for the `treated` unit, the
  `synthetic` control and the `donor_mean`, on the original scale.

- path:

  tibble of `time`, `treated`, `synthetic`, `gap` (treated minus
  synthetic) and `post`.

- pre_rmspe, post_rmspe, ratio:

  root mean squared gap before and from `treat_time`, and post / pre.

- att:

  mean gap from `treat_time` on.

- p_value:

  placebo p-value, `NA` without placebos.

- placebo:

  tibble with one row per unit, the treated unit first: `unit`,
  `treated`, `pre_rmspe`, `post_rmspe`, `ratio`, `kept` (passes
  `pre_filter`) and `rank` (among the kept units, largest ratio first);
  `NULL` without placebos.

- placebo_path:

  tibble of `unit`, `time`, `gap`, `treated`, `kept`; `NULL` without
  placebos.

- treated, treat_time, outcome:

  as given.

- settings:

  the arguments used, with the panel, for
  [`es_synth_in_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_in_time.md)
  and
  [`es_synth_loo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_loo.md).

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns one
of the tables,
[`glance()`](https://generics.r-lib.org/reference/glance.html) one row
with `att`, `pre_rmspe`, `post_rmspe`, `ratio`, `p_value`, `n_donors`
and `n_placebos` (kept), and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) a
ggplot.

## Predictors

Predictors are measured before treatment, one value per unit:

- each column in `predictors`, averaged over `pre_period` (missing
  values skipped);

- each element of `special`: a vector of periods gives the outcome
  averaged over them (one period gives its value), and
  `list(column, periods)` the average of another column, like the
  `special.predictors` of the Synth package (Abadie et al. 2011). An
  atomic vector such as `c(1975, 1980)` is one predictor per period;

- with neither, the outcome in every period of `pre_period`.

## Weights

With \\X_1\\ (\\k \times 1\\) and \\X_0\\ (\\k \times J\\) the
predictors of the treated unit and the \\J\\ donors, the weights are
\$\$W(V) = \arg\min\_{w \ge 0,\\ \sum_j w_j = 1} (X_1 - X_0 w)' V (X_1 -
X_0 w),\$\$ computed exactly by Wolfe's (1976) nearest-point algorithm,
an active-set method that returns a vertex solution with at most \\k +
1\\ positive weights. When the treated unit lies inside the convex hull
of the donors many weight vectors fit perfectly and this one is the
sparse choice; Abadie and L'Hour (2021) discuss penalties that make it
unique.

Each predictor is divided by its standard deviation across the treated
unit and the donors of the fit, and \\V\\ is diagonal with \\\sum_h v_h
= 1\\ on these scaled predictors, so `v` compares predictors measured in
different units. `v` chooses \\V\\:

- `"optimize"` (default): the \\V\\ whose weights minimise the outcome
  mean squared prediction error over `pre_period`, \\T_0^{-1} \sum_t
  (Y\_{1t} - \sum_j W_j(V) Y\_{jt})^2\\ (Abadie and Gardeazabal 2003;
  Abadie et al. 2010). This nested problem is not convex. It is searched
  on \\\log V\\: candidate starts (the regression \\V\\, equal \\V\\,
  \\V\\ inversely proportional to the squared predictor gaps of the best
  outcome fit, and \\20k\\ Dirichlet draws, half of them sparse) are
  screened; the best eight are refined by BFGS with the exact gradient
  on the current set of positive weights, each followed by a short
  Nelder and Mead (1965) pass that crosses the kinks where that set
  changes, and the two best results by two longer Nelder-Mead passes.
  The search stops early if the MSPE reaches its lower bound, the MSPE
  of the best simplex weights for the pre-period outcomes themselves.
  Without `predictors` and `special` the bound is attained by equal
  weights on the unscaled outcomes, so no search runs. Otherwise the
  result is a local optimum: compare `pre_rmspe` across a few `seed`
  values when the fit matters. The weights are always recomputed from
  the reported \\V\\, which may be extreme or not unique: only the fit
  it yields is identified.

- `"regression"`: the starting value alone. Each period's outcome in
  `pre_period` is regressed, across the treated unit and the donors, on
  an intercept and the scaled predictors (minimum-norm least squares
  when units are few), and \\v_h\\ is proportional to the sum over
  periods of the squared slope on predictor \\h\\.

- `"equal"`: \\v_h = 1/k\\.

## Placebo inference

`inference = "placebo"` runs in-space placebos (Abadie et al. 2010,
2015): each donor in turn plays the treated unit at `treat_time`, with
the other donors as its pool and \\V\\ chosen by the same rule. The
treated unit is never in a placebo's pool, because its post-treatment
outcomes carry the effect. For every unit \\r\\ is the ratio of the
post-treatment to the pre-treatment RMSPE of its gap, and the p-value is
\$\$p = \frac{\\\\j \in \\1\\ \cup P : r_j \ge r_1\\}{\|P\| + 1},\$\$
the rank of the treated unit's ratio from the top among itself and the
kept placebos \\P\\, divided by their number (Abadie et al. 2010 report
\\1/39\\ for California; Abadie 2021). Ties count against the treated
unit, and the smallest attainable p is \\1/(\|P\| + 1)\\. `pre_filter`
keeps only the placebos whose pre-treatment MSPE is at most `pre_filter`
times the treated unit's (Abadie et al. 2010 show 20, 5 and 2), for the
p-value and the placebo plot; `NULL` keeps every placebo. The ratio
already scales each post period gap by its pre-treatment fit, so
filtering matters less for the p-value than for the plot (Abadie et al.
2015).

## References

Abadie, A. (2021). Using synthetic controls: Feasibility, data
requirements, and methodological aspects. *Journal of Economic
Literature*, 59(2), 391-425.

Abadie, A., Diamond, A., & Hainmueller, J. (2010). Synthetic control
methods for comparative case studies: Estimating the effect of
California's tobacco control program. *Journal of the American
Statistical Association*, 105(490), 493-505.

Abadie, A., Diamond, A., & Hainmueller, J. (2011). Synth: An R package
for synthetic control methods in comparative case studies. *Journal of
Statistical Software*, 42(13), 1-17.

Abadie, A., Diamond, A., & Hainmueller, J. (2015). Comparative politics
and the synthetic control method. *American Journal of Political
Science*, 59(2), 495-510.

Abadie, A., & Gardeazabal, J. (2003). The economic costs of conflict: A
case study of the Basque Country. *American Economic Review*, 93(1),
113-132.

Abadie, A., & L'Hour, J. (2021). A penalized synthetic control estimator
for disaggregated data. *Journal of the American Statistical
Association*, 116(536), 1817-1834.

Nelder, J. A., & Mead, R. (1965). A simplex method for function
minimization. *The Computer Journal*, 7(4), 308-313.

Wolfe, P. (1976). Finding the nearest point in a polytope. *Mathematical
Programming*, 11(1), 128-149.

## See also

Other causal:
[`es_bacon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bacon.md),
[`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md),
[`es_honest()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_honest.md),
[`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md),
[`es_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_panel.md),
[`es_synth_in_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_in_time.md),
[`es_synth_loo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_loo.md)

## Examples

``` r
set.seed(1)
panel <- expand.grid(unit = LETTERS[1:8], year = 2001:2015, stringsAsFactors = FALSE)
load <- c(A = 1, setNames(seq(0.4, 1.6, length.out = 7), LETTERS[2:8]))
trend <- cumsum(rnorm(15))
panel$y <- 10 + load[panel$unit] * trend[panel$year - 2000] + rnorm(nrow(panel), 0, 0.2)
i <- panel$unit == "A" & panel$year >= 2011
panel$y[i] <- panel$y[i] + 2
sc <- es_synth(panel, "unit", "year", "y", treated = "A", treat_time = 2011)
sc
#> <es_synth> Synthetic control for `A` on `y`, treated from 2011
#>   7 donors (4 with positive weight), 10 predictors, V: optimize
#>   Pre-RMSPE 0.1526, post-RMSPE 2.08, ratio 13.63; ATT (mean post gap) 2.075
#>   Placebo p = 0.125: rank 1 of 8 on the RMSPE ratio (7 in-space placebos, pre-MSPE <= 5 x treated)
#>   Weights: E 0.378, D 0.363, F 0.257, B 0.003
tidy(sc, "weights")
#> # A tibble: 7 × 2
#>   unit   weight
#>   <chr>   <dbl>
#> 1 E     0.378  
#> 2 D     0.363  
#> 3 F     0.257  
#> 4 B     0.00308
#> 5 C     0      
#> 6 G     0      
#> 7 H     0      
glance(sc)
#> # A tibble: 1 × 7
#>     att pre_rmspe post_rmspe ratio p_value n_donors n_placebos
#>   <dbl>     <dbl>      <dbl> <dbl>   <dbl>    <int>      <int>
#> 1  2.08     0.153       2.08  13.6   0.125        7          7
autoplot(sc, type = "placebo")
```
