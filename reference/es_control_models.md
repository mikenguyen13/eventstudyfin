# Control-firm expected-return models

Expected-return models whose counterfactual comes from the returns of
*control firms* rather than from a factor model. Goldsmith-Pinkham and
Lyu (2025) show that when the factor model is misspecified (always, in
practice), abnormal returns from factor models are inconsistent for the
average treatment effect on the treated: the bias grows with the
realisation of the omitted factors on event dates and compounds over
long windows, and it does not average out with more events when event
timing or the choice of treated firms is related to the omitted factors.
Estimators that build the counterfactual from control firms' realised
returns difference those factors out.

## Usage

``` r
es_model_control(
  n_match = NULL,
  controls = NULL,
  min_controls = 10L,
  weights = c("equal", "kernel", "ebal"),
  bandwidth = NULL,
  balance = c("mean", "beta")
)

es_model_did(
  n_match = NULL,
  controls = NULL,
  min_controls = 10L,
  weights = c("equal", "kernel", "ebal"),
  bandwidth = NULL,
  balance = c("mean", "beta")
)

es_model_synth(
  intercept = FALSE,
  sum_to_one = FALSE,
  penalty = 0,
  negative = FALSE,
  controls = NULL,
  min_controls = 10L
)

es_model_classo(bound = 1, controls = NULL, min_controls = 10L)

es_model_sdid(zeta = NULL, controls = NULL, min_controls = 10L)

es_model_gsynth(
  r = NULL,
  r_max = 5L,
  force = c("unit", "two-way"),
  variance = c("analytic", "pseudo"),
  n_pseudo = 100L,
  controls = NULL,
  min_controls = 10L
)
```

## Arguments

- n_match:

  For `"control"`/`"did"`: `NULL` for all controls, or the number of
  controls with the smallest mean squared estimation-window return gap
  to the event firm.

- controls:

  `NULL` (every clean firm in `returns`), a character vector of
  candidate control firm ids, or a data frame with columns `event_id`
  and `firm` (per-event control sets).

- min_controls:

  Minimum number of eligible controls per event.

- weights:

  For `"control"`/`"did"`: `"equal"` (default), `"kernel"` or `"ebal"`
  weights on the controls (see Control weights).

- bandwidth:

  For `weights = "kernel"`: `NULL` for 1.1 times the largest control
  distance of each event, or one positive bandwidth in the units of the
  distance.

- balance:

  For `weights = "ebal"`: the estimation-window moments to balance, one
  or more of `"mean"`, `"beta"` and `"sd"`.

- intercept, sum_to_one:

  For `"synth"`: estimate an intercept, and restrict the weights to sum
  to one?

- penalty:

  For `"synth"`: ridge penalty \\\eta \ge 0\\ on the weights, as
  \\\eta\\ T_0 \\w\\^2\\. Default 0. With `negative = TRUE`, `"cv"`
  chooses it by leave-one-day-out cross-validation.

- negative:

  For `"synth"`: allow negative weights (ridge-regularised least
  squares)? Default `FALSE`.

- bound:

  For `"classo"`: largest sum of the absolute weights.

- zeta:

  For `"sdid"`: unit-weight regularisation; `NULL` uses the Arkhangelsky
  et al. (2021) default above.

- r:

  For `"gsynth"`: number of factors, or `NULL` to cross-validate.

- r_max:

  For `"gsynth"`: largest number of factors tried.

- force:

  For `"gsynth"`: `"unit"` (unit intercepts, the default as in the
  gsynth package) or `"two-way"` (unit intercepts and time effects).

- variance:

  For `"gsynth"`: `"analytic"` (default, OLS prediction variance given
  the factors) or `"pseudo"` (pseudo-treated controls, see Details).

- n_pseudo:

  For `variance = "pseudo"`: the largest number of controls used as
  pseudo-treated units. Default 100.

## Value

An `es_model` object.

## Details

|  |  |  |
|----|----|----|
| name | counterfactual \\\hat R\_{it}\\ | fitted on the estimation window |
| `"control"` | \\\bar R\_{Ct}\\ (mean of the controls) | nothing |
| `"did"` | \\\hat\alpha_i + \bar R\_{Ct}\\ | \\\hat\alpha_i\\ |
| `"synth"` | \\\sum_j w_j R\_{jt}\\, \\w_j \ge 0\\ | \\w\\ |
| `"classo"` | \\\hat\alpha_i + \sum_j w_j R\_{jt}\\, \\\sum_j \|w_j\| \le\\ `bound` | \\\hat\alpha_i, w\\ |
| `"sdid"` | \\\sum_j \omega_j R\_{jt} + \sum_s \lambda_s (R\_{is} - \sum_j \omega_j R\_{js})\\ | \\\omega, \lambda\\ |
| `"gsynth"` | \\\hat\alpha_i + \hat\lambda_i' \hat F_t\\ | \\\hat F\\ from controls, \\\hat\alpha_i, \hat\lambda_i\\ |

- **control**: difference in means against an equal-weighted portfolio
  of the controls (or of the `n_match` controls whose estimation-window
  returns are closest to the event firm's). Consistent when treatment is
  as good as randomly assigned across firms. Pass `controls` for
  characteristic-matched controls (size, book-to-market, industry), and
  `weights` to weight them unequally (see Control weights).

- **did**: difference in differences: as `"control"` plus the event
  firm's average estimation-window return gap.

- **synth**: synthetic control, Goldsmith-Pinkham and Lyu (2025,
  Definition 5): least squares on the estimation window with
  non-negative weights, no intercept and no adding-up constraint, so the
  synthetic portfolio can match the event firm's volatility (a weighted
  average of returns is less volatile than any one stock). Set
  `sum_to_one = TRUE` and/or `intercept = TRUE` for the Abadie, Diamond
  and Hainmueller (2010) and Doudchenko and Imbens (2016) variants.
  `negative = TRUE` drops the sign restriction and shrinks the weights
  with a ridge penalty instead (Doudchenko and Imbens 2016), which helps
  when the event firm lies outside the cone of the controls, such as a
  high-beta stock among low-beta controls; `penalty = "cv"` picks the
  penalty by exact leave-one-day-out cross-validation. Residual degrees
  of freedom then use the effective number of parameters,
  \\\mathrm{tr}(H)\\.

- **classo**: the constrained lasso of Chernozhukov, Wuthrich and Zhu
  (2021): least squares with an intercept and weights of any sign whose
  absolute values sum to at most `bound`. With `bound = 1` it nests
  difference in differences (equal weights) and the synthetic control
  with `sum_to_one = TRUE`, needs no tuning, and is their estimator of
  choice for
  [`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md).

- **sdid**: synthetic difference in differences (Arkhangelsky et
  al. 2021) for one treated firm: unit weights \\\omega\\ on the simplex
  with an intercept and ridge penalty \\\zeta^2 T_0 \\\omega\\^2\\,
  \\\zeta = T_1^{1/4}\\\mathrm{sd}(\Delta R_C)\\; time weights
  \\\lambda\\ on the simplex that match the controls' event-window mean.
  Abnormal returns on each event day equal the SDID estimate for that
  day.

- **gsynth**: generalized synthetic control (Xu 2017): \\r\\ latent
  factors estimated by principal components from the controls over the
  estimation and event windows (unit means removed, \\\hat F'\hat F/T =
  I_r\\), then the event firm's intercept and loadings by OLS on the
  estimation window. \\r \in \\0, \dots, r\_{max}\\\\ is chosen per
  event by leave-one-out cross-validation on the estimation window
  unless `r` is given. `force = "two-way"` adds time effects (the
  controls' mean return) with loading one. `variance = "pseudo"`
  replaces the OLS forecast variance with the one at the heart of Xu's
  (2017, Algorithm 2) parametric bootstrap: each control in turn is
  treated as the event firm, factors are re-estimated from the other
  controls, and its event-window prediction errors (scaled by its own
  estimation-window \\\sigma\\) give the variance and day-to-day
  covariance of the event firm's standardised abnormal returns. This
  also captures factor-estimation error and errors that are correlated
  across event days, which the analytic formula ignores.

## Control firms

Controls come from the `returns` passed to
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
(calendar layout only), so include non-event firms there: the market
universe, an industry, or a matched sample. By default every firm in
`returns` is a candidate, except the event firm and any firm with an
event (in the `events` table, kept or dropped) whose trading date falls
between the start of this event's estimation window and the end of its
event window, so that controls are untreated over the whole span ("clean
controls"). A control must have a return on every date of that span.
`controls` can restrict the pool: a character vector of firm ids, or a
data frame with `event_id` and `firm` columns giving each event its own
control set (for characteristic matching). Events with fewer than
`min_controls` eligible controls are dropped by
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
with a reason.

## Control weights

`weights` sets how `"control"` and `"did"` average the controls of each
event. The weights are fixed on the estimation window and applied on the
event days.

- `"equal"` (default): \\w_j = 1/J\\.

- `"kernel"`: Epanechnikov kernel weights \\w_j \propto \max\\0, 1 -
  (d_j/h)^2\\\\, decreasing in the distance \\d_j\\ between control
  \\j\\ and the event firm, as in the kernel matching of Heckman,
  Ichimura and Todd (1997, 1998). The distance is the `distance` column
  of a per-event `controls` table, such as the characteristic distance
  returned by
  [`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md).
  Without one it is the root mean squared estimation-window return gap,
  the criterion `n_match` ranks by. The default bandwidth \\h\\ is 1.1
  times the largest distance in the event's control set, so the farthest
  control keeps a positive weight (about a sixth of a perfect match's).
  A numeric `bandwidth` is one \\h\\ for every event: controls at
  distance \\h\\ or more get no weight, and an event with none closer is
  dropped.

- `"ebal"`: entropy balancing (Hainmueller 2012), the weights closest to
  uniform in Kullback-Leibler divergence for which the weighted average
  of the controls' estimation-window `balance` moments equals the event
  firm's: mean return (`"mean"`), market beta (`"beta"`, which needs the
  market role) and return standard deviation (`"sd"`). The default
  balances the mean and the beta: when returns follow the market model
  with firm-specific intercepts and betas, these make the weighted
  controls match the event firm's intercept and market exposure, the two
  sources of bias in the counterfactual. The volatility is a firm
  characteristic that does not enter that bias, and each extra moment
  makes balance harder to reach.
  [`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md)
  returns distances rather than the characteristics themselves, so
  characteristic matches are weighted with `"kernel"`. The weights come
  from the convex dual of the problem, solved by Newton steps. They
  exist only when the event firm's moments lie inside the convex hull of
  its controls' moments, which a large pool (the default) usually
  provides and ten matched controls often do not. Other events fall back
  to equal weights, the `balanced` column of `tidy(fit, "params")`
  records which, and [`print()`](https://rdrr.io/r/base/print.html) and
  [`glance()`](https://generics.r-lib.org/reference/glance.html) count
  them. Each balanced moment other than the mean costs one residual
  degree of freedom.

Unequal weights store the realised weights in the fit, one row per event
and control in `tidy(fit, "weights")`, and the effective number of
controls \\1/\sum_j w_j^2\\ as `ess` in `tidy(fit, "params")`. The
prediction-error variance treats the weights as fixed, as it treats the
`n_match` selection.

## Inference

Abnormal returns from these models plug into every
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
statistic and into
[`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md).
The residual standard deviation \\\sigma_i\\ is from the
estimation-window fit, with degrees of freedom reduced by the number of
estimated parameters (non-zero weights for the synthetic estimators).
Because the controls absorb common shocks, the cross-sectional tests are
better behaved than with factor models, but events on the same date
still share control-portfolio noise: prefer the event-date clustered
test (`test = "cluster"`) or the placebo inference of
[`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md),
which Goldsmith-Pinkham and Lyu (2025) use, following Arkhangelsky et
al. (2021).

## References

Abadie, A., Diamond, A., & Hainmueller, J. (2010). Synthetic control
methods for comparative case studies. *Journal of the American
Statistical Association*, 105(490), 493-505.

Arkhangelsky, D., Athey, S., Hirshberg, D. A., Imbens, G. W., & Wager,
S. (2021). Synthetic difference-in-differences. *American Economic
Review*, 111(12), 4088-4118.

Chernozhukov, V., Wuthrich, K., & Zhu, Y. (2021). An exact and robust
conformal inference method for counterfactual and synthetic controls.
*Journal of the American Statistical Association*, 116(536), 1849-1864.

Doudchenko, N., & Imbens, G. W. (2016). Balancing, regression,
difference-in-differences and synthetic control methods: A synthesis.
NBER Working Paper 22791.

Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial
event studies. arXiv:2511.15123.

Hainmueller, J. (2012). Entropy balancing for causal effects: A
multivariate reweighting method to produce balanced samples in
observational studies. *Political Analysis*, 20(1), 25-46.

Heckman, J. J., Ichimura, H., & Todd, P. E. (1997). Matching as an
econometric evaluation estimator: Evidence from evaluating a job
training programme. *Review of Economic Studies*, 64(4), 605-654.

Heckman, J. J., Ichimura, H., & Todd, P. (1998). Matching as an
econometric evaluation estimator. *Review of Economic Studies*, 65(2),
261-294.

Xu, Y. (2017). Generalized synthetic control method: Causal inference
with interactive fixed effects models. *Political Analysis*, 25(1),
57-76.

## See also

Other models:
[`es_beta_path()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_beta_path.md),
[`es_char_benchmark()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_char_benchmark.md),
[`es_factor_roles()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factor_roles.md),
[`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md),
[`es_list_models()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_models.md),
[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md),
[`es_model_world()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_world.md),
[`es_model_zoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_zoo.md),
[`es_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md),
[`es_models_extra`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md),
[`es_models_tv`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)

## Examples

``` r
# four event dates, so the event-date clustered test has clusters to use
sim <- es_simulate_panel(n_firms = 120, n_cohorts = 4, seed = 1)
d <- es_data(sim$returns, sim$events, market = "mkt", quiet = TRUE)
fit <- es_fit(d, model = es_model_synth())
es_test(fit, test = c("t", "cluster"), window = c(0, 0))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,0)     12   0.0327      4.73 6.18e-4 ***   Cros… car                0
#> 2 clus… (0,0)     12   0.0327      3.54 3.83e-2 **    Even… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
# weights of any sign, ridge penalty chosen by cross-validation
fit_r <- es_fit(d, model = es_model_synth(negative = TRUE, penalty = "cv"))
es_test(fit_r, test = "t", window = c(0, 0))
#> # A tibble: 1 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,0)     12   0.0359      5.20 2.93e-4 ***   Cros… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
# DID with controls entropy-balanced on mean return and market beta
fit_e <- es_fit(d, model = es_model_did(weights = "ebal"))
head(tidy(fit_e, "weights"))
#> # A tibble: 6 × 3
#>   event_id         firm    weight
#>   <chr>            <chr>    <dbl>
#> 1 F0045_2015-12-31 F0001 1.50e- 4
#> 2 F0045_2015-12-31 F0002 2.25e- 8
#> 3 F0045_2015-12-31 F0003 4.09e-10
#> 4 F0045_2015-12-31 F0004 3.02e- 7
#> 5 F0045_2015-12-31 F0005 4.34e- 7
#> 6 F0045_2015-12-31 F0006 2.24e- 4
```
