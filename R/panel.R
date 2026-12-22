#' Staggered difference-in-differences on a panel
#'
#' Estimates the effect of a binary, absorbing treatment that units adopt at
#' different times (staggered adoption) from a unit-by-period panel. Besides
#' the static and dynamic two-way fixed-effects (TWFE) regressions it offers
#' five estimators that remain valid when effects differ across adoption
#' cohorts and over time. [es_bacon()] shows how the static TWFE coefficient
#' mixes clean and contaminated comparisons, and [es_honest()] how robust
#' the event-study estimates are to violations of parallel trends.
#'
#' Write \eqn{G_i} for unit \eqn{i}'s first treated period (its cohort) and
#' \eqn{e = t - G_i} for event time.
#'
#' @section Methods:
#' * `"twfe"`: \eqn{y_{it} = \alpha_i + \lambda_t + \beta D_{it} +
#'   \varepsilon_{it}}, \eqn{D_{it} = 1\{t \ge G_i\}}. With heterogeneous
#'   effects \eqn{\beta} is a weighted average of 2x2 comparisons, some of
#'   which use already-treated units as controls.
#' * `"dynamic"`: event-time indicators \eqn{1\{e = k\}} for every \eqn{k}
#'   from `-leads` to `lags` except `base`, with unit and period fixed
#'   effects. Never-treated units are the reference. Treated observations
#'   outside the window are dropped rather than silently binned into the
#'   end points (which would assume a constant effect beyond them);
#'   `bin = TRUE` bins them instead. Each coefficient can still be
#'   contaminated by effects at other event times when effects differ by
#'   cohort (Sun and Abraham 2021).
#' * `"sun_abraham"`: the interaction-weighted estimator. A regression on
#'   unit and period fixed effects and an indicator for every treated cohort
#'   and event time except `base` gives the cohort effects
#'   \eqn{CATT_{g,e}}; then \eqn{\hat\theta_e = \sum_g \hat w_{g,e}
#'   \widehat{CATT}_{g,e}}, with \eqn{\hat w_{g,e}} the share of cohort
#'   \eqn{g} among the observations at event time \eqn{e}. Standard errors
#'   are by the delta method with the full cluster-robust covariance of the
#'   \eqn{\widehat{CATT}_{g,e}} plus the sampling variation of the shares:
#'   the influence function of each share is added to that of the
#'   coefficients, so their covariance is included. (`fixest::sunab()`
#'   treats the shares as fixed; `details$vcov_cohort` and
#'   `details$cohort_estimates` reproduce that variance.)
#' * `"callaway_santanna"`: group-time effects ATT(g,t), each the
#'   difference in mean outcome change from a base period \eqn{b} to
#'   \eqn{t} between cohort \eqn{g} and the controls: never-treated units
#'   (`control = "never"`) or also units not yet treated by
#'   \eqn{\max(t, b)} (`"notyet"`). For \eqn{e > } `base`, \eqn{b = g +}
#'   `base`; for earlier periods \eqn{b = t - 1} (`base_period =
#'   "varying"`, as in the did package) or \eqn{g +} `base` (`"universal"`).
#'   ATT(g,t) are aggregated by event time (`estimates`), cohort, calendar
#'   period and overall ("simple") with weights proportional to cohort
#'   size (`details$aggregations`). Standard errors come from the influence
#'   functions, including the estimation of the weights. `n_boot > 0` runs
#'   the multiplier bootstrap (Rademacher weights drawn by cluster) of
#'   their Algorithm 1: its standard errors replace the analytic ones, and
#'   `band_low`, `band_high` give uniform (sup-t) bands for the event-time
#'   path and for ATT(g,t). With `covariates`, each ATT(g,t) is a
#'   conditional comparison (see "Weights and covariates").
#' * `"dcdh"`: \eqn{DID_\ell} of de Chaisemartin and D'Haultfoeuille
#'   (2024): for each switcher, the outcome change from \eqn{G_i - 1} to
#'   \eqn{G_i - 1 + \ell} minus the mean change of units not yet treated at
#'   \eqn{G_i - 1 + \ell}, averaged over switchers and reported at
#'   \eqn{e = \ell - 1}. The placebo \eqn{DID^{pl}_\ell}, reported at
#'   \eqn{e = -1 - \ell}, compares the change from \eqn{G_i - 1} back to
#'   \eqn{G_i - 1 - \ell} against the same controls. The overall effect
#'   weights the \eqn{DID_\ell} by their numbers of switchers. Also returns
#'   \eqn{DID_M} (de Chaisemartin and D'Haultfoeuille 2020), the average
#'   effect at the switching date (`details$did_m`). Standard errors and
#'   uniform bands come from `n_boot` bootstrap resamples of clusters.
#' * `"bjs"`: imputation (Borusyak, Jaravel and Spiess 2024). Unit and
#'   period fixed effects are fitted to the untreated observations (never
#'   treated and not yet treated), \eqn{Y_{it}(0)} is imputed for each
#'   treated observation, and \eqn{\hat\tau_{it} = y_{it} - \hat\alpha_i -
#'   \hat\lambda_t} is averaged with equal weights by event time and over
#'   all treated observations. Standard errors use the conservative
#'   clustered variance of their Theorem 3, \eqn{\sum_c (\sum_{it \in c}
#'   v_{it} \tilde\varepsilon_{it})^2}, where \eqn{v_{it}} are the implied
#'   observation weights and, for treated observations,
#'   \eqn{\tilde\varepsilon_{it} = \hat\tau_{it} - \bar\tau_{it}} with
#'   \eqn{\bar\tau_{it}} the mean of \eqn{\hat\tau} in the observation's
#'   cohort x event-time cell. The negative event times hold their
#'   recommended pre-trend test: a regression of the outcome on fixed
#'   effects and indicators for the `leads` periods before treatment, on
#'   untreated observations only.
#' * `"stacked"`: stacked difference in differences (Cengiz, Dube, Lindner
#'   and Zipperer 2019) with the corrective weights of Wing, Freedman and
#'   Hollingsworth (2024). Each cohort \eqn{a} forms a sub-experiment with
#'   its clean controls over periods \eqn{a -} `leads` to \eqn{a +} `lags`:
#'   never-treated units (`control = "never"`) or also units first treated
#'   after \eqn{a +} `lags` (`"notyet"`, this method's default; after
#'   \eqn{a +} `lags` \eqn{-} `base` \eqn{- 1} with anticipation). Cohorts
#'   whose window is not inside the sample, or without clean controls, are
#'   trimmed, so every event time averages the same cohorts. The outcome is
#'   regressed on treated x event-time indicators (except `base`) with
#'   sub-experiment x unit and sub-experiment x period fixed effects by
#'   weighted least squares: treated units get weight 1 and the controls of
#'   sub-experiment \eqn{a} get \eqn{(N^D_a / N^D) / (N^C_a / N^C)}, where
#'   \eqn{N^D_a}, \eqn{N^C_a} count its treated and control units and
#'   \eqn{N^D}, \eqn{N^C} sum them over the included sub-experiments. Each
#'   coefficient then estimates the trimmed aggregate ATT \eqn{\sum_a
#'   (N^D_a / N^D) ATT(a, a + e)}; unweighted, the stack weights treated and
#'   control trends differently and estimates no average of effects. On a
#'   balanced panel the coefficients equal those of Wing et al.'s saturated
#'   regression (treated, event-time and treated x event-time indicators);
#'   the fixed effects change only the standard errors. On an unbalanced
#'   panel the counts are of units observed in the window and the target
#'   holds only approximately. Units can appear in several sub-experiments;
#'   standard errors cluster by `cluster` across them.
#'
#' @section Overall effect, pre-trends and inference:
#' `att` is the average effect over treated observations: the coefficient
#' (`"twfe"`); the observation-weighted mean of the event-time estimates
#' from 0 to `lags` (`"dynamic"`, `"dcdh"`); and the average over all
#' post-treatment cohort-period cells or observations (`"sun_abraham"`,
#' `"callaway_santanna"`'s simple aggregation, `"bjs"`). For `"stacked"` it
#' is the simple mean of the estimates from 0 to `lags`, the average
#' post-period effect of Wing et al. (2024).
#'
#' `pretrend` is a joint Wald \eqn{\chi^2} test that the lead estimates
#' (negative event times except `base`, from `-leads`) are zero, using
#' their full covariance. It tests the parallel-trends implication of each
#' design; failing to reject is not evidence of parallel trends (Roth
#' 2022).
#'
#' The regression methods (`"twfe"`, `"dynamic"`, `"sun_abraham"`,
#' `"stacked"`) cluster by `cluster` (default: unit) with the small-sample
#' factor \eqn{\frac{G}{G-1}\frac{n-1}{n-K}}, \eqn{K} counting the slopes
#' and the period (for `"stacked"`, sub-experiment x period) effects (unit
#' effects are nested in clusters), as `fixest`, and use \eqn{t_{G-1}}
#' critical values. The other methods use normal ones.
#'
#' @section Weights and covariates:
#' `weights` names a column of sampling (population) weights, constant
#' within units. Units with zero weight are dropped. Every method then
#' targets the weighted population. The regression methods use weighted
#' least squares, and their cluster-robust standard errors sum the weighted
#' scores, as `fixest`. For `"stacked"` the corrective weights use weighted
#' unit counts and multiply the sampling weights. `"callaway_santanna"` and
#' `"dcdh"` use weighted means of the outcome changes and weight cohorts and
#' switchers by their summed weights (as `did::aggte()`), and the influence
#' functions and both bootstraps carry the weights. `"bjs"` fits the
#' imputation model by weighted least squares and averages
#' \eqn{\hat\tau_{it}} with weights proportional to the sampling weights, as
#' `didimputation`, and its variance uses the implied observation weights
#' \eqn{v_{it}} of that weighted fit. The averages over event times or
#' cohorts (the `att` of `"dynamic"`, the cohort shares of `"sun_abraham"`)
#' also weight by summed weights rather than counts. `n_obs` still counts
#' observations.
#'
#' `covariates` enter `"twfe"`, `"dynamic"`, `"sun_abraham"` and
#' `"stacked"` as regressors with a common slope. Covariates constant within
#' units are absorbed by the unit effects and dropped. In `"bjs"` they enter
#' the first-stage model of \eqn{Y_{it}(0)}, fitted to the untreated
#' observations (Borusyak, Jaravel and Spiess 2024), and the implied weights
#' of the variance include their estimation. In `"callaway_santanna"` each
#' ATT(g,t) conditions on the covariates in the earlier of its two periods
#' (Callaway and Sant'Anna 2021), as the did package does. That is the base
#' period except for pre-treatment ATT(g,t) under `base_period =
#' "universal"`. The comparison uses a 2x2 estimator of Sant'Anna and Zhao
#' (2020) chosen by `est_method`. `"reg"` regresses the control units' outcome
#' change on the covariates. `"ipw"` reweights the controls by the odds of a
#' logit propensity score, with weights normalized to sum to one. `"dr"`, the
#' default, combines the two and is consistent if either model is right.
#' Without covariates the three coincide. The influence functions include
#' the estimation of the propensity score and the outcome regression, so
#' the analytic standard errors and the multiplier bootstrap account for
#' it. As in the DRDID package, propensity scores are capped at \eqn{1 -
#' 10^{-6}} and control units with a score above 0.995 get no weight. A
#' warning flags such controls and scores above 0.999 (weak overlap, where
#' did drops the ATT(g,t) instead). An ATT(g,t) whose covariates are
#' collinear among its units is dropped with a warning. `"dcdh"` does not
#' take covariates. Rows with a missing covariate are dropped.
#'
#' @section Data requirements:
#' `time` must be whole numbers one unit apart (years, or a period index);
#' `treat_time` is on the same scale. `treat_time` must be constant within
#' a unit; `NA`, `0` or `Inf` mark never-treated units, and units first
#' treated after the last period are never treated within the sample.
#' Units treated in or before the first period have no untreated
#' observation and are dropped with a warning. Rows with a missing outcome
#' are dropped.
#'
#' Unbalanced panels are accepted. The regression methods and `"bjs"` use
#' all observations (`"bjs"` drops treated observations whose unit or
#' period has no untreated observation, with a warning). `"callaway_santanna"`
#' and `"dcdh"` compute each comparison from the units observed in both of
#' its periods; on a balanced panel this is the panel estimator of the did
#' and DIDmultiplegtDYN packages. Without never-treated units, `"dynamic"`
#' and `"sun_abraham"` use the last-treated cohort as the control and drop
#' the periods from its adoption on, `"callaway_santanna"` needs
#' `control = "notyet"`, and `"bjs"` and `"dcdh"` cannot estimate effects
#' in periods when every unit is treated. `"dcdh"` and `"bjs"` need
#' `base = -1`.
#'
#' @param data A data frame with one row per unit and period.
#' @param unit,time,outcome,treat_time Column names (strings): unit
#'   identifier, period (whole numbers), outcome, and the unit's first
#'   treated period (`NA`, `0` or `Inf` if never treated).
#' @param method `"twfe"`, `"dynamic"`, `"sun_abraham"`,
#'   `"callaway_santanna"`, `"dcdh"`, `"bjs"` or `"stacked"`.
#' @param leads,lags Number of pre- and post-treatment event times reported:
#'   event times `-leads` to `lags`. For `"stacked"` also the window every
#'   included cohort must be observed over.
#' @param base Reference event time (a negative whole number). For
#'   `"callaway_santanna"` and `"stacked"`, `base < -1` allows `-base - 1`
#'   periods of anticipation, as the did package's `anticipation` argument.
#' @param control For `"callaway_santanna"` and `"stacked"`: `"never"`
#'   (never-treated units) or `"notyet"` (also units not yet treated; for
#'   `"stacked"`, through the end of the window). The default is `"never"`,
#'   except `"notyet"` for `"stacked"`.
#' @param cluster `NULL` (cluster by unit) or the name of a column that is
#'   constant within units (e.g. state).
#' @param level Confidence level.
#' @param n_boot Bootstrap replications: the multiplier bootstrap for
#'   `"callaway_santanna"` (default 0, analytic only) and the cluster
#'   bootstrap for `"dcdh"` (default 200). Ignored by the other methods.
#' @param seed Optional seed for the bootstrap; the global random state is
#'   restored.
#' @param base_period For `"callaway_santanna"`: `"varying"` or
#'   `"universal"` base period for pre-treatment ATT(g,t).
#' @param bin For `"dynamic"`: bin event times beyond the window into the end
#'   points instead of dropping those observations. An error for
#'   `"stacked"`, whose sub-experiments end at the window.
#' @param weights `NULL` or the name of a column of non-negative sampling
#'   weights, constant within units.
#' @param covariates `NULL`, column names, or a one-sided formula such as
#'   `~ size + factor(industry)`. Not for `"dcdh"`.
#' @param est_method For `"callaway_santanna"` with `covariates`: `"dr"`
#'   (doubly robust), `"ipw"` (inverse probability weighting) or `"reg"`
#'   (outcome regression).
#' @param conf `r lifecycle::badge("deprecated")` Use `level`.
#' @return An object of class `es_panel`: a list with
#' \describe{
#'   \item{estimates}{tibble: `term`, `rel_time`, `estimate`, `std_error`,
#'     `statistic`, `p_value`, `conf_low`, `conf_high`, `n_obs` (treated
#'     observations, or switchers, behind the estimate) and, with a
#'     bootstrap, `band_low`, `band_high`. The reference event time, where
#'     the method has one, is a row with estimate 0 and no standard error.}
#'   \item{att}{one-row tibble with the overall effect.}
#'   \item{vcov}{covariance matrix of the estimates.}
#'   \item{pretrend}{one-row tibble: `statistic`, `df`, `p_value`.}
#'   \item{method, label, control_group, call, settings}{what was run.}
#'   \item{n_units, n_never, n_cohorts, n_obs, balanced, cohorts}{the
#'     sample: `cohorts` is a tibble of cohorts and their sizes.}
#'   \item{details}{method-specific results: `cohort_estimates`,
#'     `vcov_cohort` (`"sun_abraham"`); `att_gt` and `aggregations`
#'     (`"callaway_santanna"`); `did_m` (`"dcdh"`); `tau` (`"bjs"`);
#'     `sub_experiments` (cohort, window, unit counts, control weight and
#'     whether it was included) and `stack` (the weighted stacked data:
#'     `sub_experiment`, `unit`, `time`, `outcome`, `treated`, `rel_time`,
#'     `weight`) (`"stacked"`); and `boot` (bootstrap draws).}
#' }
#' @references
#' Borusyak, K., Jaravel, X., & Spiess, J. (2024). Revisiting event-study
#' designs: Robust and efficient estimation. *Review of Economic Studies*,
#' 91(6), 3253-3285.
#'
#' Callaway, B., & Sant'Anna, P. H. C. (2021). Difference-in-differences
#' with multiple time periods. *Journal of Econometrics*, 225(2), 200-230.
#'
#' Cengiz, D., Dube, A., Lindner, A., & Zipperer, B. (2019). The effect of
#' minimum wages on low-wage jobs. *Quarterly Journal of Economics*,
#' 134(3), 1405-1454. \doi{10.1093/qje/qjz014}
#'
#' de Chaisemartin, C., & D'Haultfoeuille, X. (2020). Two-way fixed
#' effects estimators with heterogeneous treatment effects. *American
#' Economic Review*, 110(9), 2964-2996.
#'
#' de Chaisemartin, C., & D'Haultfoeuille, X. (2024).
#' Difference-in-differences estimators of intertemporal treatment effects.
#' *Review of Economics and Statistics*, forthcoming.
#'
#' Goodman-Bacon, A. (2021). Difference-in-differences with variation in
#' treatment timing. *Journal of Econometrics*, 225(2), 254-277.
#'
#' Roth, J. (2022). Pretest with caution: Event-study estimates after
#' testing for parallel trends. *American Economic Review: Insights*, 4(3),
#' 305-322.
#'
#' Sant'Anna, P. H. C., & Zhao, J. (2020). Doubly robust
#' difference-in-differences estimators. *Journal of Econometrics*, 219(1),
#' 101-122.
#'
#' Sun, L., & Abraham, S. (2021). Estimating dynamic treatment effects in
#' event studies with heterogeneous treatment effects. *Journal of
#' Econometrics*, 225(2), 175-199.
#'
#' Wing, C., Freedman, S. M., & Hollingsworth, A. (2024). Stacked
#' difference-in-differences. NBER Working Paper 32054.
#' \doi{10.3386/w32054}
#' @family causal
#' @export
#' @examples
#' set.seed(1)
#' panel <- expand.grid(unit = 1:60, year = 2001:2010)
#' first <- c(2004, 2006, 2008, NA)[panel$unit %% 4 + 1]
#' panel$first_treated <- first
#' e <- panel$year - first
#' panel$y <- panel$unit / 10 + 0.2 * panel$year +
#'   ifelse(!is.na(e) & e >= 0, 1 + 0.5 * e, 0) + rnorm(nrow(panel))
#' cs <- es_panel(panel, "unit", "year", "y", "first_treated",
#'   method = "callaway_santanna", leads = 3, lags = 3
#' )
#' cs
#' tidy(cs)
#' autoplot(cs)
#' # stacked: the 2008 cohort lacks three post periods and is trimmed
#' st <- es_panel(panel, "unit", "year", "y", "first_treated",
#'   method = "stacked", leads = 2, lags = 3
#' )
#' st$details$sub_experiments
#' # the static TWFE coefficient understates the growing effect
#' es_panel(panel, "unit", "year", "y", "first_treated")$att
#' # sampling weights and a covariate, doubly robust
#' panel$size <- rnorm(60)[panel$unit]
#' panel$pop <- runif(60, 1, 3)[panel$unit]
#' es_panel(panel, "unit", "year", "y", "first_treated",
#'   method = "callaway_santanna", leads = 3, lags = 3,
#'   weights = "pop", covariates = ~size
#' )
es_panel <- function(data, unit, time, outcome, treat_time,
                     method = c(
                       "twfe", "dynamic", "sun_abraham", "callaway_santanna",
                       "dcdh", "bjs", "stacked"
                     ),
                     leads = 5L, lags = 5L, base = -1L, control = c("never", "notyet"),
                     cluster = NULL, level = 0.95, n_boot = NULL, seed = NULL,
                     base_period = c("varying", "universal"), bin = FALSE,
                     weights = NULL, covariates = NULL, est_method = c("dr", "ipw", "reg"),
                     conf = deprecated()) {
  call <- match.call()
  if (lifecycle::is_present(conf)) {
    lifecycle::deprecate_warn("1.0.0", "es_panel(conf)", "es_panel(level)")
    level <- conf
  }
  method <- match_choice(method, names(panel_labels), "method")
  # the stacked design's clean controls include later-treated units by default
  if (method == "stacked" && missing(control)) control <- "notyet"
  control <- match_choice(control, c("never", "notyet"), "control")
  base_period <- match_choice(base_period, c("varying", "universal"), "base_period")
  est_method <- match_choice(est_method, c("dr", "ipw", "reg"), "est_method")
  es_check(is.null(covariates) || method != "dcdh",
    "`method = \"dcdh\"` does not take `covariates`: its covariate adjustment is not implemented.",
    fix = "Drop `covariates`, or use `method = \"callaway_santanna\"` or `\"bjs\"`."
  )
  leads <- check_count(leads, "leads", min = 0)
  lags <- check_count(lags, "lags", min = 0)
  es_check(
    is.numeric(base) && length(base) == 1 && is.finite(base) && base <= -1 &&
      abs(base - round(base)) < 1e-8,
    "`base` must be a negative whole number (the reference event time).",
    fix = "Use e.g. `base = -1`, the period before treatment."
  )
  base <- as.integer(round(base))
  es_check(base == -1L || method %in% c("dynamic", "sun_abraham", "callaway_santanna", "stacked"),
    sprintf(
      "`method = \"%s\"` measures effects relative to the period before treatment, so `base` must be -1.",
      method
    ),
    fix = "Drop the `base` argument."
  )
  es_check(!method %in% c("dynamic", "stacked") || base >= -leads,
    sprintf("`base = %d` is outside the event window (`leads = %d`).", base, leads),
    fix = sprintf("Use `leads >= %d`.", -base)
  )
  check_level(level, "level")
  conf <- level
  n_boot <- if (is.null(n_boot)) if (method == "dcdh") 200L else 0L else check_count(n_boot, "n_boot")
  es_check(n_boot != 1L, "`n_boot` must be 0 or at least 2.", fix = "Use e.g. `n_boot = 200`.")
  es_check(isTRUE(bin) || isFALSE(bin), "`bin` must be TRUE or FALSE.")
  es_check(!(bin && method == "stacked"),
    "`bin = TRUE` does not apply to `method = \"stacked\"`: each sub-experiment keeps only its window.",
    fix = "Drop `bin`, or widen the window with `leads` and `lags`."
  )
  es_check(
    is.null(seed) || (is.numeric(seed) && length(seed) == 1 && is.finite(seed)),
    "`seed` must be NULL or a single number."
  )

  p <- panel_prep(data, unit, time, outcome, treat_time, cluster, weights, covariates)
  fit <- with_seed(seed, switch(method,
    twfe = panel_twfe(p),
    dynamic = panel_dynamic(p, leads, lags, base, bin),
    sun_abraham = panel_sa(p, leads, lags, base),
    callaway_santanna = panel_cs(p, leads, lags, base, control, base_period, n_boot, conf, est_method),
    dcdh = panel_dcdh(p, leads, lags, n_boot, conf),
    bjs = panel_bjs(p, leads, lags),
    stacked = panel_stacked(p, leads, lags, base, control)
  ))

  est <- fit$est
  est <- tibble::tibble(
    term = if (anyNA(est$rel_time)) "ATT" else sprintf("e=%d", est$rel_time),
    rel_time = as.integer(est$rel_time),
    panel_infer(unname(est$estimate), unname(est$std_error), fit$df, conf),
    n_obs = est$n_obs, est[intersect(c("band_low", "band_high"), names(est))]
  )
  if (!is.null(fit$vcov)) dimnames(fit$vcov) <- list(est$term, est$term)
  att <- panel_infer(unname(fit$att[1]), unname(fit$att[2]), fit$df, conf)
  structure(list(
    estimates = est, att = att, vcov = fit$vcov, pretrend = fit$pretrend %||% panel_wald(numeric(), NULL),
    method = method, label = panel_labels[[method]], control_group = fit$control_group,
    call = call,
    settings = list(
      unit = unit, time = time, outcome = outcome, treat_time = treat_time,
      leads = leads, lags = lags, base = base, control = control,
      base_period = base_period, bin = bin, cluster = cluster %||% unit,
      level = level, n_boot = n_boot, seed = seed, df = fit$df,
      weights = weights, covariates = covariates, est_method = est_method
    ),
    n_units = p$N, n_never = sum(is.infinite(p$G)), n_cohorts = length(p$cohorts),
    n_obs = length(p$y), balanced = p$balanced,
    cohorts = tibble::tibble(
      cohort = p$cohorts,
      n_units = as.integer(table(factor(p$G, p$cohorts)))
    ),
    details = fit$details
  ), class = "es_panel")
}

panel_labels <- c(
  twfe = "Static two-way fixed effects",
  dynamic = "Dynamic two-way fixed effects",
  sun_abraham = "Sun and Abraham (2021) interaction-weighted",
  callaway_santanna = "Callaway and Sant'Anna (2021)",
  dcdh = "de Chaisemartin and D'Haultfoeuille (2020, 2024)",
  bjs = "Borusyak, Jaravel and Spiess (2024) imputation",
  stacked = "Stacked (Cengiz et al. 2019) with Wing, Freedman and Hollingsworth (2024) weights"
)

# Data ------------------------------------------------------------------------

# Validated long panel sorted by unit and period, with integer unit codes
# `id` (1..N), unit cohorts `G` (Inf = never treated) and cluster codes, and
# when given, observation and unit weights `w`, `wu` and covariates `x`.
panel_prep <- function(data, unit, time, outcome, treat_time, cluster = NULL,
                       weights = NULL, covariates = NULL) {
  check_data_frame(data, "data")
  check_string(unit, "unit")
  check_string(time, "time")
  check_string(outcome, "outcome")
  check_string(treat_time, "treat_time")
  check_string(cluster, "cluster", null_ok = TRUE)
  check_string(weights, "weights", null_ok = TRUE)
  check_columns(data, c(
    unit = unit, time = time, outcome = outcome, treat_time = treat_time,
    cluster = cluster, weights = weights
  ), "data")
  X <- panel_covariates(data, covariates)
  id <- data[[unit]]
  tt <- data[[time]]
  y <- data[[outcome]]
  g <- data[[treat_time]]
  es_check(!anyNA(id), sprintf("Column `%s` (`unit`) has missing values.", unit),
    type = "column_type", fix = "Drop rows without a unit identifier."
  )
  es_check(is.numeric(tt) && !anyNA(tt) && all(is.finite(tt)) && all(abs(tt - round(tt)) < 1e-8),
    sprintf("Column `%s` (`time`) must be whole numbers without missing values.", time),
    type = "column_type",
    fix = "Use a period index one unit apart, e.g. the year or match(date, sort(unique(date)))."
  )
  check_numeric_col(y, outcome, "outcome")
  es_check(is.numeric(g) || all(is.na(g)),
    sprintf("Column `%s` (`treat_time`) must be numeric: the first treated period.", treat_time),
    type = "column_type", fix = "Use NA, 0 or Inf for never-treated units."
  )
  g <- as.numeric(g)
  never <- is.na(g) | g == 0 | g == Inf
  es_check(all(never | (is.finite(g) & abs(g - round(g)) < 1e-8)),
    sprintf(
      "Column `%s` (`treat_time`) must hold whole periods on the scale of `%s`.",
      treat_time, time
    ),
    type = "column_type", fix = "Use NA, 0 or Inf for never-treated units."
  )
  g[never] <- Inf
  uid <- match(id, unique(id))
  first <- match(seq_len(max(uid)), uid)
  es_check(all(g == g[first][uid]),
    sprintf(
      "Column `%s` (`treat_time`) varies within units, e.g. %s.", treat_time,
      fmt_vec(unique(id[g != g[first][uid]]), 3)
    ),
    type = "column_type",
    fix = "Give every row of a unit its first treated period (treatment is absorbing)."
  )
  es_check(!anyDuplicated(data.frame(uid, tt)),
    sprintf("Some units have more than one row per period (`%s`, `%s`).", unit, time),
    type = "column_type", fix = "Keep one row per unit and period."
  )
  cl <- uid
  if (!is.null(cluster)) {
    cv <- data[[cluster]]
    es_check(!anyNA(cv), sprintf("Column `%s` (`cluster`) has missing values.", cluster),
      type = "column_type"
    )
    cl <- match(cv, unique(cv))
    es_check(all(cl == cl[first][uid]),
      sprintf("Column `%s` (`cluster`) varies within units.", cluster),
      type = "column_type", fix = "Cluster by a variable that nests units, such as state."
    )
  }
  wv <- NULL
  if (!is.null(weights)) {
    wv <- data[[weights]]
    check_numeric_col(wv, weights, "weights")
    es_check(!anyNA(wv) && all(wv >= 0),
      sprintf("Column `%s` (`weights`) must be non-negative without missing values.", weights),
      type = "column_type"
    )
    es_check(all(wv == wv[first][uid]),
      sprintf("Column `%s` (`weights`) varies within units.", weights),
      type = "column_type", fix = "Give every row of a unit its sampling weight."
    )
  }
  keep <- !is.na(y)
  es_check(sum(keep) > 0, sprintf("Column `%s` (`outcome`) is entirely missing.", outcome),
    type = "column_type"
  )
  if (!is.null(X)) keep <- keep & !rowSums(is.na(X))
  if (!is.null(wv)) keep <- keep & wv > 0
  per <- sort(unique(tt[keep]))
  G <- g[first]
  # A cohort first treated after the sample ends is untreated throughout it.
  G[G > max(per)] <- Inf
  always <- is.finite(G) & G <= min(per)
  if (any(always)) {
    es_warn(sprintf(
      "Dropped %d unit%s treated in or before the first period (%s): they have no untreated observation.",
      sum(always), plural(sum(always)), format(min(per))
    ))
  }
  keep <- keep & !always[uid]
  es_check(any(keep), "No units remain after dropping always-treated units.", type = "no_events")
  units <- unique(id)
  o <- order(uid[keep], tt[keep])
  uid <- uid[keep][o]
  used <- sort(unique(uid))
  G <- G[used]
  es_check(any(is.finite(G)), "No unit is treated during the sample.",
    type = "no_events",
    fix = sprintf("Check `%s`: the first treated period, NA for never treated.", treat_time)
  )
  es_check(length(used) >= 2, "The panel needs at least two units.", type = "no_events")
  id <- match(uid, used)
  tt <- tt[keep][o]
  per <- sort(unique(tt))
  list(
    id = id, t = tt, y = y[keep][o], g = G[id], cl = match(cl[keep][o], unique(cl[keep][o])),
    G = G, clu = cl[first][used], units = units[used], periods = per, N = length(used),
    cohorts = sort(unique(G[is.finite(G)])), n_never = sum(is.infinite(G)),
    balanced = length(tt) == length(used) * length(per),
    w = if (!is.null(wv)) wv[keep][o], wu = if (!is.null(wv)) wv[first][used],
    x = panel_rows(X, which(keep)[o])
  )
}

panel_rows <- function(x, rows) if (!is.null(x)) x[rows, , drop = FALSE]

# Covariate design matrix without the intercept, from column names or a
# one-sided formula, so that factors expand to indicators as in lm().
panel_covariates <- function(data, covariates) {
  if (is.null(covariates)) {
    return(NULL)
  }
  msg <- "`covariates` must be column names or a one-sided formula."
  fix <- "Use e.g. `covariates = c(\"size\", \"age\")` or `covariates = ~ size + log(age)`."
  if (is.character(covariates)) {
    es_check(length(covariates) > 0 && !anyNA(covariates) && all(nzchar(covariates)), msg, fix = fix)
    covariates <- stats::reformulate(sprintf("`%s`", covariates))
  }
  es_check(inherits(covariates, "formula") && length(covariates) == 2, msg, fix = fix)
  vars <- all.vars(covariates)
  check_columns(data, arg_cols(vars, "covariates"), "data")
  tt <- stats::terms(covariates)
  es_check(length(attr(tt, "term.labels")) > 0, msg, fix = fix)
  attr(tt, "intercept") <- 1L
  mf <- stats::model.frame(tt, as.data.frame(data), na.action = stats::na.pass)
  X <- stats::model.matrix(tt, mf)[, -1, drop = FALSE]
  es_check(!any(is.infinite(X)), "`covariates` contain infinite values.",
    type = "column_type", fix = "Replace Inf/-Inf with NA (missing) or correct the data."
  )
  X
}

# Units x periods outcome matrix (NA where unobserved).
panel_wide <- function(p) {
  Y <- matrix(NA_real_, p$N, length(p$periods))
  Y[cbind(p$id, match(p$t, p$periods))] <- p$y
  Y
}

# Control group of the regression estimators: the never treated or, if there
# are none, the last-treated cohort with the periods from its adoption on
# dropped (Sun and Abraham 2021).
panel_control <- function(p) {
  if (p$n_never > 0) {
    return(list(keep = rep(TRUE, length(p$y)), treated = is.finite(p$g), label = "never treated"))
  }
  es_check(length(p$cohorts) >= 2,
    "No never-treated units and a single cohort: there is no control group.",
    type = "no_events", fix = "Add never-treated or later-treated units."
  )
  gl <- max(p$cohorts)
  list(
    keep = p$t < gl, treated = p$g < gl,
    label = sprintf("last-treated cohort (%s), periods from %s dropped", format(gl), format(gl))
  )
}

# Linear algebra ---------------------------------------------------------------

panel_pinv <- function(S, tol = 1e-10) {
  e <- eigen(S, symmetric = TRUE)
  ok <- e$values > max(e$values, 0) * tol
  v <- e$vectors[, ok, drop = FALSE]
  v %*% (t(v) / e$values[ok])
}

panel_rowsum <- function(x, g, n) {
  x <- as.matrix(x)
  out <- matrix(0, n, ncol(x))
  r <- rowsum(x, g)
  out[as.integer(rownames(r)), ] <- r
  out
}

# Normal equations of a two-way fixed-effects design (unit codes i in 1..N,
# period codes t in 1..T, all present, one row per pair, weights `w`),
# solved by eliminating the unit block, so the projection is exact on
# unbalanced panels. The returned function maps right-hand sides Z'Wx, split
# into unit sums `ai` and period sums `at`, to unit and period effects.
panel_fe <- function(i, t, w = NULL) {
  N <- max(i)
  Tn <- max(t)
  B <- matrix(0, N, Tn)
  B[cbind(i, t)] <- w %||% 1
  ni <- rowSums(B)
  Si <- panel_pinv(diag(colSums(B), Tn) - crossprod(B / sqrt(ni)))
  function(ai, at) {
    ht <- Si %*% (at - crossprod(B, ai / ni))
    list(i = (ai - B %*% ht) / ni, t = ht)
  }
}

# Residuals of the columns of X on unit and period fixed effects, by weighted
# least squares with weights `w`. Rows in different `block`s share no fixed
# effect (the sub-experiments of a stack), so each block is projected alone.
panel_within <- function(X, i, t, w = NULL, block = NULL) {
  X <- as.matrix(X)
  if (!is.null(block)) {
    for (b in split(seq_len(nrow(X)), block)) X[b, ] <- panel_within(X[b, , drop = FALSE], i[b], t[b], w[b])
    return(X)
  }
  i <- as.integer(factor(i))
  t <- as.integer(factor(t))
  wx <- if (is.null(w)) X else X * w
  h <- panel_fe(i, t, w)(panel_rowsum(wx, i, max(i)), panel_rowsum(wx, t, max(t)))
  X - h$i[i, , drop = FALSE] - h$t[t, , drop = FALSE]
}

# (Weighted) OLS of y on X with unit and period fixed effects
# (Frisch-Waugh-Lovell), clustered by `cl`. `scores` are each cluster's
# contributions to beta-hat - beta, so crossprod(scores) * fac is the
# covariance.
panel_ols <- function(X, y, i, t, cl, w = NULL, block = NULL) {
  Z <- panel_within(cbind(.y = y, X), i, t, w, block)
  Xd <- Z[, -1, drop = FALSE]
  # Regressors the fixed effects absorb carry no information; drop them as lm() would.
  gone <- panel_absorbed(Xd, X)
  q <- qr(Xd[, !gone, drop = FALSE])
  alias <- c(colnames(Xd)[gone], if (q$rank < sum(!gone)) colnames(Xd)[!gone][q$pivot[-seq_len(q$rank)]])
  Xd <- Xd[, !colnames(Xd) %in% alias, drop = FALSE]
  es_check(ncol(Xd) > 0, "Every regressor is absorbed by the unit and period fixed effects.",
    type = "model", fix = "Check that treatment timing varies across units."
  )
  G <- length(unique(cl))
  es_check(G >= 2, "Clustered standard errors need at least two clusters.",
    type = "model",
    fix = "Cluster by unit or by a finer variable."
  )
  f <- ls_fit(Xd, Z[, 1], w = w, se = "cluster", cluster = cl)
  n <- length(y)
  sc <- rowsum(Xd * (w %||% 1) * f$residuals, cl) %*% f$bread
  # fixest's default: K counts slopes and period effects; unit effects are nested in clusters
  fac <- G / (G - 1) * (n - 1) / (n - ncol(Xd) - length(unique(t)))
  list(
    coef = f$coef, vcov = crossprod(sc) * fac, scores = sc, fac = fac, df = G - 1L,
    alias = alias
  )
}

# Columns of X that the fixed effects absorb on their own (time-invariant
# covariates): their within residuals Xd are rounding noise, which qr() keeps.
panel_absorbed <- function(Xd, X) colSums(Xd^2) <= 1e-16 * colSums(X^2)

# panel_ols() for K mutually exclusive indicators (`cell` in 1..K, NA for
# none) and dense regressors Z from the normal equations, so the n x K design
# is never formed: the Sun-Abraham regression has one indicator per cohort
# and event time. Only the indicators' coefficients are returned.
panel_ols_cells <- function(cell, K, y, i, t, cl, w = NULL, Z = NULL) {
  i <- as.integer(factor(i))
  t <- as.integer(factor(t))
  cl <- match(cl, sort(unique(cl)))
  N <- max(i)
  Tn <- max(t)
  G <- max(cl)
  n <- length(y)
  es_check(G >= 2, "Clustered standard errors need at least two clusters.",
    type = "model",
    fix = "Cluster by unit or by a finer variable."
  )
  fe <- panel_fe(i, t, w)
  ww <- w %||% rep(1, n)
  j <- which(!is.na(cell))
  # (weighted) counts of each indicator by unit or period
  count <- function(g, m) {
    A <- matrix(0, m, K)
    s <- rowsum(ww[j], g[j] + m * (cell[j] - 1L))
    A[as.integer(rownames(s))] <- s
    A
  }
  Ai <- count(i, N)
  At <- count(t, Tn)
  hx <- fe(Ai, At)
  hy <- fe(panel_rowsum(ww * y, i, N), panel_rowsum(ww * y, t, Tn))
  yt <- y - hy$i[i] - hy$t[t]
  # X'WMX and X'WMy, M the residual maker of the fixed effects
  XtX <- diag(colSums(Ai), K) - crossprod(Ai, hx$i) - crossprod(At, hx$t)
  Xty <- drop(panel_rowsum((ww * yt)[j], cell[j], K))
  Zt <- NULL
  if (!is.null(Z)) {
    Zt <- panel_within(Z, i, t, w)
    Zt <- Zt[, !panel_absorbed(Zt, Z), drop = FALSE]
    # the indicators' coefficients do not depend on the scale of Z; unit
    # scale keeps the rank tolerance below meaningful
    Zt <- sweep(Zt, 2, sqrt(colMeans(Zt^2)), "/")
    XtZ <- panel_rowsum((ww * Zt)[j, , drop = FALSE], cell[j], K)
    XtX <- rbind(cbind(XtX, XtZ), cbind(t(XtZ), crossprod(ww * Zt, Zt)))
    Xty <- c(Xty, crossprod(ww * Zt, yt))
  }
  # Indicators the fixed effects absorb carry no information; drop them as lm() would.
  ch <- suppressWarnings(chol(XtX, pivot = TRUE, tol = 1e-9 * max(diag(XtX))))
  keep <- sort(attr(ch, "pivot")[seq_len(attr(ch, "rank"))])
  kc <- keep[keep <= K]
  es_check(length(kc) > 0, "Every regressor is absorbed by the unit and period fixed effects.",
    type = "model", fix = "Check that treatment timing varies across units."
  )
  bread <- chol2inv(chol(XtX[keep, keep, drop = FALSE]))
  b <- numeric(nrow(XtX))
  b[keep] <- bread %*% Xty[keep]
  v <- numeric(n)
  v[j] <- b[cell[j]]
  hv <- fe(panel_rowsum(ww * v, i, N), panel_rowsum(ww * v, t, Tn))
  e <- yt - (v - hv$i[i] - hv$t[t])
  if (!is.null(Zt)) e <- e - drop(Zt %*% b[-seq_len(K)])
  # Cluster scores of M X: weighted residuals sum to zero within units
  # (nested in clusters), so only the period part of the projection remains.
  we <- ww * e
  S1 <- matrix(0, G, K)
  s <- rowsum(we[j], cl[j] + G * (cell[j] - 1L))
  S1[as.integer(rownames(s))] <- s
  E <- matrix(0, G, Tn)
  s <- rowsum(we, cl + G * (t - 1L))
  E[as.integer(rownames(s))] <- s
  S <- cbind(S1 - E %*% hx$t, if (!is.null(Zt)) panel_rowsum(we * Zt, cl, G))
  sc <- (S[, keep, drop = FALSE] %*% bread)[, keep <= K, drop = FALSE]
  fac <- G / (G - 1) * (n - 1) / (n - length(keep) - Tn)
  list(
    coef = stats::setNames(b[kc], kc), vcov = crossprod(sc) * fac, scores = sc, fac = fac,
    df = G - 1L, alias = setdiff(seq_len(K), kc)
  )
}

# Inference --------------------------------------------------------------------

panel_infer <- function(est, se, df, conf) {
  stat <- est / se
  q <- if (is.finite(df)) stats::qt(1 - (1 - conf) / 2, df) else stats::qnorm(1 - (1 - conf) / 2)
  tibble::tibble(
    estimate = est, std_error = se, statistic = stat,
    p_value = p_value(stat, if (is.finite(df)) "t" else "normal", df),
    conf_low = est - q * se, conf_high = est + q * se
  )
}

# Joint Wald chi-square test that b = 0; a generalized inverse keeps it
# defined when V is singular (df = rank).
panel_wald <- function(b, V) {
  out <- tibble::tibble(statistic = NA_real_, df = 0L, p_value = NA_real_)
  if (!length(b) || anyNA(b) || anyNA(V)) {
    return(out)
  }
  e <- eigen(V, symmetric = TRUE)
  ok <- e$values > max(e$values, 0) * 1e-10
  if (!any(ok)) {
    return(out)
  }
  stat <- sum(drop(crossprod(e$vectors[, ok, drop = FALSE], b))^2 / e$values[ok])
  tibble::tibble(
    statistic = stat, df = sum(ok),
    p_value = stats::pchisq(stat, sum(ok), lower.tail = FALSE)
  )
}

panel_pretrend <- function(est, V, base = NA) {
  pre <- !is.na(est$rel_time) & est$rel_time < 0 & !est$rel_time %in% base & !is.na(est$std_error)
  k <- which(pre)
  panel_wald(est$estimate[k], V[k, k, drop = FALSE])
}

# Uniform (sup-t) band from centred bootstrap draws: the conf-quantile of the
# largest |draw| / se over the estimates.
panel_band <- function(dev, se, conf) {
  ok <- is.finite(se) & se > 0
  if (!any(ok)) {
    return(NA_real_)
  }
  tmax <- apply(abs(sweep(dev[, ok, drop = FALSE], 2, se[ok], "/")), 1, max, na.rm = TRUE)
  unname(stats::quantile(tmax[is.finite(tmax)], conf))
}

# Regression estimators -------------------------------------------------------

panel_twfe <- function(p) {
  D <- as.numeric(is.finite(p$g) & p$t >= p$g)
  f <- panel_ols(cbind(D = D, p$x), p$y, p$id, p$t, p$cl, p$w)
  es_check("D" %in% names(f$coef), "The treatment indicator is collinear with the covariates.",
    type = "model", fix = "Drop covariates that are functions of treatment timing."
  )
  j <- match("D", names(f$coef))
  V <- f$vcov[j, j, drop = FALSE]
  list(
    est = tibble::tibble(
      rel_time = NA_integer_, estimate = f$coef[["D"]],
      std_error = sqrt(V[1, 1]), n_obs = sum(D)
    ),
    vcov = V, att = c(f$coef[["D"]], sqrt(V[1, 1])), df = f$df,
    control_group = "not-yet and never treated (implicit)",
    details = list(fit = f)
  )
}

panel_dynamic <- function(p, leads, lags, base, bin) {
  ctl <- panel_control(p)
  e <- p$t - p$g
  tr <- ctl$treated
  keep <- ctl$keep
  if (bin) e[tr] <- pmin(pmax(e[tr], -leads), lags) else keep <- keep & (!tr | (e >= -leads & e <= lags))
  rel <- seq(-leads, lags)
  n_e <- vapply(rel, function(k) sum(keep & tr & e == k), 0)
  sel <- rel != base & n_e > 0
  X <- vapply(rel[sel], function(k) as.numeric(tr & e == k), numeric(length(e)))[keep, , drop = FALSE]
  colnames(X) <- rel[sel]
  f <- panel_ols(cbind(X, panel_rows(p$x, keep)), p$y[keep], p$id[keep], p$t[keep], p$cl[keep], p$w[keep])
  ev <- panel_event_table(f, rel, base, n_e)
  post <- which(ev$est$rel_time >= 0 & !is.na(ev$est$std_error))
  # weighted by the (sampling-weighted) number of treated observations
  ww <- p$w %||% rep(1, length(p$y))
  nw <- vapply(ev$est$rel_time, function(k) sum(ww[keep & tr & e == k]), 0)
  w <- nw[post] / sum(nw[post])
  list(
    est = ev$est, vcov = ev$vcov, df = f$df, control_group = ctl$label,
    att = c(sum(w * ev$est$estimate[post]), sqrt(drop(w %*% ev$vcov[post, post] %*% w))),
    pretrend = panel_pretrend(ev$est, ev$vcov, base),
    details = list(fit = f, dropped = sum(!keep))
  )
}

# Event-time table and covariance of a regression on indicators named by
# event time; the reference `base` is a row with estimate 0.
panel_event_table <- function(f, rel, base, n_e) {
  b <- f$coef[as.character(rel)]
  b[rel == base] <- 0
  out <- rel == base | !is.na(b)
  V <- matrix(NA_real_, length(rel), length(rel), dimnames = list(rel, rel))
  k <- intersect(as.character(rel), names(f$coef))
  i <- match(k, names(f$coef))
  V[k, k] <- f$vcov[i, i]
  list(
    est = tibble::tibble(rel_time = rel, estimate = unname(b), std_error = sqrt(diag(V)), n_obs = n_e)[out, ],
    vcov = V[out, out, drop = FALSE]
  )
}

panel_sa <- function(p, leads, lags, base) {
  ctl <- panel_control(p)
  keep <- ctl$keep
  e <- p$t - p$g
  is_cell <- keep & ctl$treated & e != base
  key <- paste(p$g, e)
  cells <- unique(data.frame(cohort = p$g[is_cell], rel_time = e[is_cell]))
  cells <- cells[order(cells$cohort, cells$rel_time), ]
  ci <- match(key, paste(cells$cohort, cells$rel_time))
  ci[!is_cell] <- NA
  f <- panel_ols_cells(
    ci[keep], nrow(cells), p$y[keep], p$id[keep], p$t[keep], p$cl[keep],
    p$w[keep], panel_rows(p$x, keep)
  )
  if (length(f$alias)) {
    es_warn(sprintf(
      "%d cohort x event-time effect%s absorbed by the fixed effects and dropped.",
      length(f$alias), plural(length(f$alias))
    ))
  }
  ok <- as.integer(names(f$coef))
  ww <- p$w %||% rep(1, length(p$y))
  j <- which(keep & !is.na(ci))
  cells$n_obs <- tabulate(ci[keep], nrow(cells))
  # cohort shares weight observations by their sampling weights, as fixest's aggregate()
  cells$n_w <- drop(panel_rowsum(ww[j], ci[j], nrow(cells)))
  cells$estimate <- cells$std_error <- NA_real_
  cells$estimate[ok] <- f$coef
  cells$std_error[ok] <- sqrt(diag(f$vcov))
  cells <- cells[ok, ]
  ci <- match(ci, ok)
  # Aggregates: each event time, then all post-treatment cells (the overall ATT)
  rel <- sort(unique(cells$rel_time))
  groups <- c(lapply(rel, function(k) which(cells$rel_time == k)), list(which(cells$rel_time >= 0)))
  W <- t(vapply(groups, function(j) {
    w <- numeric(nrow(cells))
    w[j] <- cells$n_w[j] / sum(cells$n_w[j])
    w
  }, numeric(nrow(cells))))
  cells$weight <- colSums(W[seq_along(rel), , drop = FALSE])
  theta <- drop(W %*% cells$estimate)
  # Influence of the estimated shares: an observation in cell (g, e) with
  # weight w moves theta_e by w (CATT_ge - theta_e) / n_e, n_e the weighted count.
  obs <- which(keep & !is.na(ci))
  share <- vapply(seq_along(groups), function(m) {
    j <- groups[[m]]
    hit <- ci[obs] %in% j
    v <- numeric(length(obs))
    v[hit] <- ww[obs][hit] * (cells$estimate[ci[obs][hit]] - theta[m]) / sum(cells$n_w[j])
    panel_rowsum(v, p$cl[obs], max(p$cl))
  }, numeric(max(p$cl)))
  infl <- f$scores %*% t(W) + share[sort(unique(p$cl[keep])), , drop = FALSE]
  Vall <- crossprod(infl) * f$fac
  m <- length(rel)
  est <- tibble::tibble(
    rel_time = c(rel, base), estimate = c(theta[seq_len(m)], 0),
    std_error = c(sqrt(diag(Vall)[seq_len(m)]), NA),
    n_obs = c(
      vapply(groups[seq_len(m)], function(j) sum(cells$n_obs[j]), 0),
      sum(keep & ctl$treated & e == base)
    )
  )
  o <- order(est$rel_time)
  V <- matrix(NA_real_, m + 1, m + 1)
  V[seq_len(m), seq_len(m)] <- Vall[seq_len(m), seq_len(m)]
  V <- V[o, o]
  est <- est[o, ]
  inw <- est$rel_time >= -leads & est$rel_time <= lags
  est <- est[inw, ]
  V <- V[inw, inw, drop = FALSE]
  Vc <- f$vcov
  dimnames(Vc) <- list(paste(cells$cohort, cells$rel_time), paste(cells$cohort, cells$rel_time))
  list(
    est = est, vcov = V, df = f$df, control_group = ctl$label,
    att = c(theta[m + 1], sqrt(Vall[m + 1, m + 1])),
    pretrend = panel_pretrend(est, V, base),
    details = list(
      cohort_estimates = tibble::as_tibble(cells[c(
        "cohort", "rel_time", "estimate",
        "std_error", "n_obs", "weight"
      )]),
      vcov_cohort = Vc
    )
  )
}

# Stacked difference in differences ---------------------------------------------

# One sub-experiment per cohort a: the cohort and its clean controls over the
# periods a - leads to a + lags. Cohorts without that full window or without
# clean controls are trimmed (inclusion criteria IC1 and IC2 of Wing,
# Freedman and Hollingsworth 2024). Controls get weight (N_a^D / N^D) /
# (N_a^C / N^C), so each sub-experiment's share of the weighted controls
# equals its share of the treated units.
panel_stacked <- function(p, leads, lags, base, control) {
  # clean controls are untreated through a + lags, anticipation included
  ant <- -base - 1L
  uw <- p$wu %||% rep(1, p$N)
  subs <- lapply(p$cohorts, function(a) {
    win <- p$t >= a - leads & p$t <= a + lags
    tr <- win & p$g == a
    co <- win & if (control == "never") is.infinite(p$g) else p$g > a + lags + ant
    ud <- unique(p$id[tr])
    uc <- unique(p$id[co])
    list(rows = which(tr | co), n_d = length(ud), n_c = length(uc), w_d = sum(uw[ud]), w_c = sum(uw[uc]))
  })
  sub <- tibble::tibble(
    cohort = p$cohorts, start = p$cohorts - leads, end = p$cohorts + lags,
    n_treated = vapply(subs, `[[`, 0L, "n_d"), n_control = vapply(subs, `[[`, 0L, "n_c")
  )
  sub$included <- sub$start >= min(p$periods) & sub$end <= max(p$periods) &
    sub$n_treated > 0 & sub$n_control > 0
  es_check(any(sub$included),
    sprintf(
      "No cohort has clean controls and is observed from %d periods before to %d after adoption.",
      leads, lags
    ),
    type = "no_events",
    fix = "Shorten the window (smaller `leads` or `lags`) or use `control = \"notyet\"`."
  )
  k <- which(sub$included)
  # with sampling weights the shares are of the weighted unit counts
  w_d <- vapply(subs[k], `[[`, 0, "w_d")
  w_c <- vapply(subs[k], `[[`, 0, "w_c")
  sub$weight <- NA_real_
  sub$weight[k] <- (w_d / sum(w_d)) / (w_c / sum(w_c))
  rows <- unlist(lapply(subs[k], `[[`, "rows"))
  s <- rep(seq_along(k), vapply(subs[k], function(z) length(z$rows), 0L))
  a <- sub$cohort[k][s]
  tr <- p$g[rows] == a
  e <- p$t[rows] - a
  w <- ifelse(tr, 1, sub$weight[k][s])
  if (!is.null(p$w)) w <- w * p$w[rows]
  rel <- seq(-leads, lags)
  X <- vapply(rel[rel != base], function(j) as.numeric(tr & e == j), numeric(length(rows)))
  colnames(X) <- rel[rel != base]
  # sub-experiment x unit and sub-experiment x period fixed effects
  f <- panel_ols(cbind(X, panel_rows(p$x, rows)), p$y[rows], paste(s, p$id[rows]), paste(s, p$t[rows]),
    p$cl[rows], w,
    block = s
  )
  ev <- panel_event_table(f, rel, base, vapply(rel, function(j) sum(tr & e == j), 0L))
  post <- which(ev$est$rel_time >= 0 & !is.na(ev$est$std_error))
  wp <- rep(1 / length(post), length(post))
  list(
    est = ev$est, vcov = ev$vcov, df = f$df,
    control_group = if (control == "never") "never treated" else "not yet treated through the window",
    att = c(sum(wp * ev$est$estimate[post]), sqrt(drop(wp %*% ev$vcov[post, post] %*% wp))),
    pretrend = panel_pretrend(ev$est, ev$vcov, base),
    details = list(
      fit = f, sub_experiments = sub,
      stack = tibble::tibble(
        sub_experiment = a, unit = p$units[p$id[rows]], time = p$t[rows], outcome = p$y[rows],
        treated = tr, rel_time = as.integer(e), weight = w
      )
    )
  )
}

# Callaway and Sant'Anna (2021) ------------------------------------------------

panel_cs <- function(p, leads, lags, base, control, base_period, n_boot, conf, est_method = "dr") {
  es_check(control == "notyet" || p$n_never > 0,
    "`control = \"never\"` needs never-treated units, and there are none.",
    type = "no_events", fix = "Use `control = \"notyet\"`."
  )
  Y <- panel_wide(p)
  G <- p$G
  N <- p$N
  per <- p$periods
  wt <- p$wu %||% rep(1, N)
  # row of each unit and period, to take the covariates in the earlier period
  # of each comparison (did's convention)
  if (!is.null(p$x)) {
    row <- matrix(NA_integer_, N, length(per))
    row[cbind(p$id, match(p$t, per))] <- seq_along(p$y)
  }
  singular <- poor <- 0L
  ant <- -base - 1L
  cells <- expand.grid(time = per, cohort = p$cohorts)[c("cohort", "time")]
  cells$rel_time <- as.integer(cells$time - cells$cohort)
  cells$base <- ifelse(base_period == "universal" | cells$rel_time > base,
    cells$cohort + base, cells$time - 1
  )
  K <- nrow(cells)
  att <- rep(NA_real_, K)
  n_t <- n_c <- integer(K)
  Psi <- matrix(0, N, K)
  for (k in seq_len(K)) {
    g <- cells$cohort[k]
    t <- cells$time[k]
    b <- cells$base[k]
    jb <- match(b, per)
    if (t == b || is.na(jb)) next
    dy <- Y[, match(t, per)] - Y[, jb]
    ok <- !is.na(dy)
    tr <- ok & G == g
    co <- ok & if (control == "never") is.infinite(G) else G > max(t, b) + ant & G != g
    if (!any(tr) || !any(co)) next
    # influence functions scaled so that att_hat - att = mean over all N units
    if (!is.null(p$x)) {
      s <- which(tr | co)
      Xb <- cbind(1, p$x[row[s, match(min(t, b), per)], , drop = FALSE])
      r <- panel_drdid(dy[s], as.numeric(tr[s]), Xb, wt[s], est_method)
      if (is.null(r)) {
        singular <- singular + 1L
        next
      }
      poor <- poor + r$poor
      att[k] <- r$att
      Psi[s, k] <- r$inf * N / length(s)
    } else {
      m_t <- panel_wmean(dy[tr], p$wu[tr])
      m_c <- panel_wmean(dy[co], p$wu[co])
      att[k] <- m_t - m_c
      Psi[tr, k] <- (dy[tr] - m_t) * wt[tr] * N / sum(wt[tr])
      Psi[co, k] <- -(dy[co] - m_c) * wt[co] * N / sum(wt[co])
    }
    n_t[k] <- sum(tr)
    n_c[k] <- sum(co)
  }
  if (singular) {
    es_warn(sprintf(
      "Dropped %d ATT(g,t) whose covariates are collinear among its treated and control units.", singular
    ))
  }
  if (poor) {
    es_warn(sprintf(
      "Weak overlap in %d ATT(g,t): propensity scores above 0.999 (controls above 0.995 get no weight).", poor
    ))
  }
  ref <- cells$time == cells$base
  att[ref] <- 0
  keep <- !is.na(att)
  cells <- cells[keep, ]
  att <- att[keep]
  ref <- ref[keep]
  Psi <- Psi[, keep, drop = FALSE]
  n_t <- n_t[keep]
  n_c <- n_c[keep]
  coh <- match(cells$cohort, p$cohorts)
  H <- outer(match(G, p$cohorts), seq_along(p$cohorts), "==")
  H[is.na(H)] <- FALSE
  # cohort sizes, weighted by sampling weights as in did::aggte()
  H <- H * wt
  pg <- colMeans(H)
  # Weighted average of components `est` (influence functions `IF`): weights
  # proportional to cohort size (estimated, so their influence is added) or fixed `w`.
  combine <- function(est, IF, k = NULL, w = NULL) {
    IF <- matrix(IF, N)
    if (is.null(w)) {
      pk <- pg[k]
      S <- sum(pk)
      th <- sum(pk * est) / S
      adj <- (H[, k, drop = FALSE] - rep(pk, each = N)) %*% (est - th) / S
      return(list(est = th, IF = drop(IF %*% (pk / S) + adj)))
    }
    list(est = sum(w * est), IF = drop(IF %*% w))
  }
  post <- !ref & cells$rel_time >= 0
  es_check(any(post), "No post-treatment ATT(g,t) has both treated and control units.",
    type = "no_events", fix = "Add never-treated units or use `control = \"notyet\"`."
  )
  # event time
  ev <- sort(unique(cells$rel_time))
  dyn <- lapply(ev, function(e) {
    k <- which(cells$rel_time == e & !ref)
    if (!length(k)) {
      return(list(est = 0, IF = numeric(N)))
    }
    combine(att[k], Psi[, k, drop = FALSE], coh[k])
  })
  dpost <- ev >= 0
  dyn_all <- combine(vapply(dyn[dpost], `[[`, 0, "est"),
    sapply(dyn[dpost], `[[`, "IF"),
    w = rep(1 / sum(dpost), sum(dpost))
  )
  # cohort
  grp_c <- p$cohorts[p$cohorts %in% cells$cohort[post]]
  grp <- lapply(grp_c, function(g) {
    k <- which(post & cells$cohort == g)
    combine(att[k], Psi[, k, drop = FALSE], w = rep(1 / length(k), length(k)))
  })
  grp_all <- combine(vapply(grp, `[[`, 0, "est"), sapply(grp, `[[`, "IF"), match(grp_c, p$cohorts))
  # calendar period
  cal_t <- sort(unique(cells$time[post]))
  cal <- lapply(cal_t, function(t) {
    k <- which(post & cells$time == t)
    combine(att[k], Psi[, k, drop = FALSE], coh[k])
  })
  cal_all <- combine(vapply(cal, `[[`, 0, "est"), sapply(cal, `[[`, "IF"),
    w = rep(1 / length(cal), length(cal))
  )
  simple <- combine(att[post], Psi[, post, drop = FALSE], coh[post])

  pieces <- c(
    list(gt = list(est = att, IF = Psi)),
    lapply(list(dynamic = dyn, group = grp, calendar = cal), function(l) {
      list(est = vapply(l, `[[`, 0, "est"), IF = matrix(sapply(l, `[[`, "IF"), N))
    }),
    list(overall = list(
      est = c(simple$est, dyn_all$est, grp_all$est, cal_all$est),
      IF = cbind(simple$IF, dyn_all$IF, grp_all$IF, cal_all$IF)
    ))
  )
  # cluster sums of the influence functions
  Sc <- lapply(pieces, function(x) rowsum(x$IF, p$clu))
  se <- lapply(Sc, function(s) sqrt(colSums(s^2)) / N)
  se$gt[ref] <- NA
  se$dynamic[vapply(ev, function(e) all(ref[cells$rel_time == e]), TRUE)] <- NA
  inw <- ev >= -leads & ev <= lags
  band <- list(gt = NULL, dynamic = NULL)
  boot <- NULL
  if (n_boot > 0) {
    xi <- matrix(sample(c(-1, 1), n_boot * nrow(Sc$gt), TRUE), n_boot)
    boot <- lapply(Sc, function(s) xi %*% s / N)
    iqr_se <- function(R) {
      apply(R, 2, function(r) diff(stats::quantile(r, c(0.25, 0.75), names = FALSE))) /
        diff(stats::qnorm(c(0.25, 0.75)))
    }
    se_b <- lapply(boot, iqr_se)
    for (nm in names(se)) se_b[[nm]][is.na(se[[nm]])] <- NA
    se <- se_b
    band$gt <- panel_band(boot$gt, se$gt, conf)
    band$dynamic <- panel_band(boot$dynamic[, inw, drop = FALSE], se$dynamic[inw], conf)
  }
  tab <- function(est, se, cr = NULL) {
    out <- panel_infer(est, se, Inf, conf)
    if (!is.null(cr)) {
      out$band_low <- est - cr * se
      out$band_high <- est + cr * se
    }
    out
  }
  n_dyn <- vapply(ev, function(e) sum(n_t[cells$rel_time == e]), 0)
  att_gt <- tibble::tibble(cells, tab(att, se$gt, band$gt), n_treated = n_t, n_control = n_c)
  aggs <- list(
    dynamic = tibble::tibble(rel_time = ev, tab(pieces$dynamic$est, se$dynamic), n_obs = n_dyn),
    group = tibble::tibble(cohort = grp_c, tab(pieces$group$est, se$group)),
    calendar = tibble::tibble(time = cal_t, tab(pieces$calendar$est, se$calendar)),
    overall = tibble::tibble(
      type = c("simple", "dynamic", "group", "calendar"),
      tab(pieces$overall$est, se$overall)
    )
  )
  est <- tibble::tibble(
    rel_time = ev, estimate = pieces$dynamic$est, std_error = se$dynamic,
    n_obs = n_dyn
  )
  if (!is.null(band$dynamic)) {
    est$band_low <- est$estimate - band$dynamic * est$std_error
    est$band_high <- est$estimate + band$dynamic * est$std_error
  }
  est <- est[inw, ]
  V <- crossprod(Sc$dynamic[, inw, drop = FALSE]) / N^2
  V[is.na(est$std_error), ] <- V[, is.na(est$std_error)] <- NA
  list(
    est = est, vcov = V, df = Inf,
    control_group = if (control == "never") "never treated" else "not yet treated",
    att = c(simple$est, se$overall[1]),
    pretrend = panel_pretrend(est, V, if (base_period == "universal") base else NA),
    details = list(att_gt = att_gt, aggregations = aggs, boot = boot)
  )
}

panel_wmean <- function(x, w = NULL) if (is.null(w)) mean(x) else sum(w * x) / sum(w)

# The 2x2 panel estimators of Sant'Anna and Zhao (2020) with covariates X
# (intercept first) and weights w: "reg" (outcome regression), "ipw"
# (normalized inverse probability weighting) and "dr" (doubly robust), as
# DRDID's reg_did_panel(), std_ipw_did_panel() and drdid_panel(). Returns the
# ATT and its influence function (att_hat - att = mean of `inf`), which
# includes the estimation of the outcome regression and the logit propensity
# score; NULL when the design is singular.
panel_drdid <- function(dy, D, X, w, est_method) {
  n <- length(D)
  w <- w / mean(w)
  w1 <- w * D
  r <- dy
  lin_or <- NULL
  if (est_method != "ipw") {
    w0 <- w * (1 - D)
    A <- crossprod(X * w0, X) / n
    if (rcond(A) < .Machine$double.eps) {
      return(NULL)
    }
    Ai <- solve(A)
    r <- dy - drop(X %*% (Ai %*% crossprod(X * w0, dy) / n))
    lin_or <- (w0 * r * X) %*% Ai
  }
  or_effect <- function(v) if (is.null(lin_or)) 0 else lin_or %*% colMeans(v * X)
  eta1 <- sum(w1 * r) / sum(w1)
  inf <- (w1 * (r - eta1) - or_effect(w1)) / mean(w1)
  if (est_method == "reg") {
    return(list(att = eta1, inf = drop(inf), poor = FALSE))
  }
  if (rcond(crossprod(X)) < .Machine$double.eps) {
    return(NULL)
  }
  fit <- suppressWarnings(stats::glm.fit(X, D,
    weights = w, family = stats::binomial(),
    control = list(epsilon = 1e-10, maxit = 100)
  ))
  # DRDID's guards: scores capped below 1, controls above 0.995 get no weight
  ps <- pmin(fit$fitted.values, 1 - 1e-6)
  w0 <- w * ps * (1 - D) / (1 - ps) * (ps < 0.995)
  if (!any(w0 > 0)) {
    return(NULL)
  }
  eta0 <- sum(w0 * r) / sum(w0)
  lin_ps <- (w * (D - ps) * X) %*% chol2inv(chol(crossprod(X * (w * ps * (1 - ps)), X))) * n
  inf0 <- (w0 * (r - eta0) + lin_ps %*% colMeans(w0 * (r - eta0) * X) - or_effect(w0)) / mean(w0)
  # did's overlap check flags scores of 0.999 or more
  list(att = eta1 - eta0, inf = drop(inf - inf0), poor = any(ps >= 0.999 | (1 - D) * ps >= 0.995))
}

# de Chaisemartin and D'Haultfoeuille (2020, 2024) -------------------------

# DID_l (l = 1..lags + 1, at e = l - 1), placebos DID^pl_l (l = 1..leads - 1,
# at e = -1 - l), DID_M and the switcher-weighted average of the DID_l, from
# a units x periods matrix and unit weights `w`. Each comparison uses the
# units observed in both of its periods.
panel_dcdh_point <- function(Y, G, per, leads, lags, w = NULL) {
  L <- lags + 1L
  Lp <- max(leads - 1L, 0L)
  num <- den <- cnt <- numeric(L)
  pnum <- pden <- pcnt <- numeric(Lp)
  # (weighted) number of switchers times their gap to the controls, and their count
  gap <- function(sw, co, dy) {
    s <- sw & !is.na(dy)
    c <- co & !is.na(dy)
    if (!any(s) || !any(c)) {
      return(c(0, 0, 0))
    }
    ns <- if (is.null(w)) sum(s) else sum(w[s])
    c(ns * (panel_wmean(dy[s], w[s]) - panel_wmean(dy[c], w[c])), ns, sum(s))
  }
  for (g in unique(G[is.finite(G)])) {
    jb <- match(g - 1, per)
    if (is.na(jb)) next
    sw <- G == g
    for (l in seq_len(max(L, Lp))) {
      jt <- match(g - 1 + l, per)
      if (is.na(jt)) break
      # controls: not yet treated at g - 1 + l, for the effect and its placebo alike
      co <- G > g - 1 + l
      if (!any(co)) break
      if (l <= L) {
        r <- gap(sw, co, Y[, jt] - Y[, jb])
        num[l] <- num[l] + r[1]
        den[l] <- den[l] + r[2]
        cnt[l] <- cnt[l] + r[3]
      }
      jp <- match(g - 1 - l, per)
      if (l <= Lp && !is.na(jp)) {
        r <- gap(sw, co, Y[, jp] - Y[, jb])
        pnum[l] <- pnum[l] + r[1]
        pden[l] <- pden[l] + r[2]
        pcnt[l] <- pcnt[l] + r[3]
      }
    }
  }
  # DID_M: joiners against units untreated in both of two consecutive periods
  dm <- c(0, 0, 0)
  for (j in seq_along(per)[-1]) {
    dm <- dm + gap(G > per[j - 1] & G <= per[j], G > per[j], Y[, j] - Y[, j - 1])
  }
  c(
    effect = num / den, placebo = pnum / pden, did_m = dm[1] / dm[2], overall = sum(num) / sum(den),
    n = cnt, n_pl = pcnt, n_m = dm[3]
  )
}

panel_dcdh <- function(p, leads, lags, n_boot, conf) {
  Y <- panel_wide(p)
  per <- p$periods
  L <- lags + 1L
  Lp <- max(leads - 1L, 0L)
  pt <- panel_dcdh_point(Y, p$G, per, leads, lags, p$wu)
  k <- seq_len(L + Lp + 2L)
  rel <- c(seq_len(L) - 1L, -1L - seq_len(Lp))
  boot <- NULL
  se <- rep(NA_real_, length(k))
  if (n_boot > 0) {
    members <- split(seq_len(p$N), p$clu)
    boot <- t(vapply(seq_len(n_boot), function(b) {
      idx <- unlist(members[sample.int(length(members), replace = TRUE)], use.names = FALSE)
      panel_dcdh_point(Y[idx, , drop = FALSE], p$G[idx], per, leads, lags, p$wu[idx])[k]
    }, numeric(length(k))))
    se <- apply(boot, 2, stats::sd, na.rm = TRUE)
  }
  est <- tibble::tibble(
    rel_time = c(rel, -1L), estimate = unname(c(pt[seq_len(L + Lp)], 0)),
    std_error = c(se[seq_len(L + Lp)], NA),
    n_obs = c(
      pt[paste0("n", seq_len(L))], pt[paste0("n_pl", seq_len(Lp))],
      NA
    )
  )
  est$n_obs <- unname(est$n_obs)
  V <- matrix(NA_real_, nrow(est), nrow(est))
  if (!is.null(boot)) {
    j <- seq_len(L + Lp)
    V[j, j] <- stats::cov(boot[, j, drop = FALSE], use = "pairwise.complete.obs")
    cr <- panel_band(sweep(boot[, j, drop = FALSE], 2, pt[j]), se[j], conf)
    est$band_low <- est$estimate - cr * est$std_error
    est$band_high <- est$estimate + cr * est$std_error
  }
  o <- order(est$rel_time)
  est <- est[o, ]
  V <- V[o, o, drop = FALSE]
  keep <- !is.na(est$estimate) & est$rel_time >= -leads
  est <- est[keep, ]
  V <- V[keep, keep, drop = FALSE]
  list(
    est = est, vcov = V, df = Inf, control_group = "not yet treated",
    att = c(pt[["overall"]], se[L + Lp + 2L]),
    pretrend = panel_pretrend(est, V, -1L),
    details = list(
      did_m = panel_infer(pt[["did_m"]], se[L + Lp + 1L], Inf, conf),
      n_did_m = pt[["n_m"]], boot = boot
    )
  )
}

# Borusyak, Jaravel and Spiess (2024) -----------------------------------------

panel_bjs <- function(p, leads, lags) {
  e <- p$t - p$g
  treated <- is.finite(p$g) & e >= 0
  z0 <- !treated
  ti <- match(p$t, p$periods)
  u0 <- sort(unique(p$id[z0]))
  t0 <- sort(unique(ti[z0]))
  ic <- match(p$id, u0)
  tc <- match(ti, t0)
  z1 <- treated & !is.na(ic) & !is.na(tc)
  if (any(treated & !z1)) {
    es_warn(sprintf(
      "Dropped %d treated observation%s whose unit or period has no untreated observation, so Y(0) cannot be imputed.",
      sum(treated & !z1), plural(sum(treated & !z1))
    ))
  }
  es_check(any(z1), "No treated observation can be imputed.",
    type = "no_events",
    fix = "Add never-treated units or untreated periods."
  )
  N0 <- length(u0)
  T0 <- length(t0)
  ww <- p$w %||% rep(1, length(p$y))
  fe <- panel_fe(ic[z0], tc[z0], p$w[z0])
  # (weighted) unit and period effects fitted to the untreated rows of M
  fit_fe <- function(M) fe(panel_rowsum(ww[z0] * M, ic[z0], N0), panel_rowsum(ww[z0] * M, tc[z0], T0))
  xb <- 0
  if (!is.null(p$x)) {
    # covariates in the first stage (Frisch-Waugh-Lovell): Xr are their
    # residuals on the untreated fixed effects, at every observation
    X <- p$x
    hx <- fit_fe(X[z0, , drop = FALSE])
    Xr <- X - hx$i[ic, , drop = FALSE] - hx$t[tc, , drop = FALSE]
    ok <- !panel_absorbed(Xr[z0, , drop = FALSE], X[z0, , drop = FALSE])
    q <- qr(Xr[z0, ok, drop = FALSE] * sqrt(ww[z0]))
    ok <- which(ok)[q$pivot[seq_len(q$rank)]]
    if (length(ok)) {
      Xr <- Xr[, ok, drop = FALSE]
      A <- crossprod(Xr[z0, , drop = FALSE] * ww[z0], Xr[z0, , drop = FALSE])
      xb <- drop(X[, ok, drop = FALSE] %*% solve(A, crossprod(Xr[z0, , drop = FALSE] * ww[z0], p$y[z0])))
    }
  }
  h <- fit_fe((p$y - xb)[z0])
  y0 <- drop(h$i)[ic] + drop(h$t)[tc] + xb
  res0 <- p$y[z0] - y0[z0]
  tau <- p$y[z1] - y0[z1]
  e1 <- e[z1]
  w1 <- ww[z1]
  ev <- sort(unique(e1[e1 <= lags]))
  W1 <- cbind(
    vapply(ev, function(k) w1 * (e1 == k) / sum(w1[e1 == k]), numeric(length(tau))),
    w1 / sum(w1)
  )
  # Implied weights on untreated outcomes: tau_w = w1'y1 + v0'y0 (their Proposition 1)
  hv <- fe(panel_rowsum(W1, ic[z1], N0), panel_rowsum(W1, tc[z1], T0))
  V0 <- -(hv$i[ic[z0], , drop = FALSE] + hv$t[tc[z0], , drop = FALSE]) * ww[z0]
  if (!is.null(p$x) && length(ok)) {
    V0 <- V0 - (Xr[z0, , drop = FALSE] * ww[z0]) %*% solve(A, crossprod(Xr[z1, , drop = FALSE], W1))
  }
  est <- colSums(W1 * tau)
  # Treated residuals around cohort x event-time means of tau (Theorem 3),
  # means weighted by v^2 as in didimputation
  cell <- paste(p$g[z1], e1)
  s <- rowsum(cbind(w1^2 * tau, w1^2), cell)
  tbar <- if (is.null(p$w)) stats::ave(tau, cell) else (s[, 1] / s[, 2])[cell]
  U <- rowsum(rbind(V0 * res0, W1 * (tau - tbar)), c(p$cl[z0], p$cl[z1]))
  Vp <- crossprod(U)
  K <- ncol(W1)
  post <- tibble::tibble(
    rel_time = as.integer(ev), estimate = est[-K],
    std_error = sqrt(diag(Vp))[-K], n_obs = colSums(W1[, -K, drop = FALSE] > 0)
  )
  # Pre-trend test: lead indicators on untreated observations only
  pre <- NULL
  pt <- NULL
  if (leads > 0) {
    # ordered -leads..-1 so that if the leads span every pre-period (collinear
    # with the unit effects), e = -1 is the one dropped, i.e. the reference
    L <- vapply(seq(-leads, -1), function(k) as.numeric(e[z0] == k), numeric(sum(z0)))
    L <- matrix(L, ncol = leads, dimnames = list(NULL, seq(-leads, -1)))
    L <- L[, colSums(L) > 0, drop = FALSE]
    if (ncol(L)) {
      f <- panel_ols(cbind(L, panel_rows(p$x, z0)), p$y[z0], p$id[z0], p$t[z0], p$cl[z0], p$w[z0])
      k <- intersect(colnames(L), names(f$coef))
      i <- match(k, names(f$coef))
      Vl <- f$vcov[i, i, drop = FALSE]
      pre <- tibble::tibble(
        rel_time = as.integer(k), estimate = unname(f$coef[k]),
        std_error = sqrt(diag(Vl)), n_obs = unname(colSums(L[, k, drop = FALSE]))
      )
      pt <- panel_wald(f$coef[k], Vl)
    }
  }
  est_tab <- rbind(pre, post)
  V <- matrix(NA_real_, nrow(est_tab), nrow(est_tab))
  np <- if (is.null(pre)) 0L else nrow(pre)
  if (np) V[seq_len(np), seq_len(np)] <- Vl
  V[np + seq_along(ev), np + seq_along(ev)] <- Vp[-K, -K]
  o <- order(est_tab$rel_time)
  keep <- est_tab$rel_time[o] >= -leads
  list(
    est = est_tab[o, ][keep, ], vcov = V[o, o, drop = FALSE][keep, keep, drop = FALSE], df = Inf,
    control_group = "not yet and never treated (imputation)",
    att = c(est[K], sqrt(Vp[K, K])), pretrend = pt,
    details = list(
      tau = tibble::tibble(
        unit = p$units[p$id[z1]], time = p$t[z1],
        cohort = p$g[z1], rel_time = as.integer(e1), tau = tau
      ),
      n_untreated = sum(z0)
    )
  )
}

# Methods ------------------------------------------------------------------------

#' @export
print.es_panel <- function(x, ...) {
  s <- x$settings
  cat(sprintf("<es_panel> %s; controls: %s\n", x$label, x$control_group))
  cat(sprintf(
    "  %d units (%d never treated), %d cohort%s, %d observations, %s panel\n",
    x$n_units, x$n_never, x$n_cohorts, plural(x$n_cohorts), x$n_obs,
    if (x$balanced) "balanced" else "unbalanced"
  ))
  sx <- x$details$sub_experiments
  if (!is.null(sx)) {
    cat(sprintf(
      "  Stacked %d of %d cohorts (%d rows)%s\n", sum(sx$included), nrow(sx), nrow(x$details$stack),
      if (all(sx$included)) "" else paste0("; trimmed: ", paste(format(sx$cohort[!sx$included]), collapse = ", "))
    ))
  }
  adj <- panel_adjustments(x)
  if (length(adj)) cat(sprintf("  %s\n", paste(names(adj), adj, sep = ": ", collapse = "; ")))
  a <- x$att
  cat(sprintf(
    "  ATT = %.4g (SE %.4g, p = %s; %.0f%% CI %.4g to %.4g)\n", a$estimate, a$std_error,
    format.pval(a$p_value, digits = 3, eps = 1e-4), 100 * s$level, a$conf_low, a$conf_high
  ))
  pt <- x$pretrend
  if (pt$df > 0) {
    cat(sprintf(
      "  Pre-trends: Wald chi2(%d) = %.2f, p = %s\n", pt$df, pt$statistic,
      format.pval(pt$p_value, digits = 3, eps = 1e-4)
    ))
  }
  e <- x$estimates[!is.na(x$estimates$rel_time), c(
    "rel_time", "estimate", "std_error",
    "p_value", "n_obs"
  )]
  if (nrow(e)) print(as.data.frame(e), digits = 3, row.names = FALSE)
  cat("  Next: tidy(x), glance(x), autoplot(x)\n")
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_panel <- function(x, conf.int = TRUE, conf.level = x$settings$level, ...) {
  e <- x$estimates
  if (!isTRUE(conf.int)) {
    e <- e[setdiff(names(e), c("conf_low", "conf_high"))]
  } else if (!isTRUE(all.equal(conf.level, x$settings$level))) {
    check_level(conf.level, "conf.level")
    e[c("conf_low", "conf_high")] <- panel_infer(
      e$estimate, e$std_error, x$settings$df,
      conf.level
    )[c("conf_low", "conf_high")]
  }
  out <- as_broom(e)
  key <- intersect(c("term", "estimate", "std.error", "statistic", "p.value", "conf.low", "conf.high"), names(out))
  out[c(key, setdiff(names(out), key))]
}

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_panel <- function(x, ...) {
  tibble::tibble(
    method = x$method, att = x$att$estimate, att_se = x$att$std_error,
    att_p = x$att$p_value, n_units = x$n_units, n_cohorts = x$n_cohorts,
    nobs = x$n_obs, pretrend_stat = x$pretrend$statistic,
    pretrend_df = x$pretrend$df, pretrend_p = x$pretrend$p_value,
    !!!as.list(panel_adjustments(x))
  )
}

# Weights, covariates and (for Callaway-Sant'Anna with covariates) the 2x2
# estimator, when used: a named character vector for print() and glance().
panel_adjustments <- function(x) {
  s <- x$settings
  cv <- s$covariates
  c(
    weights = s$weights,
    covariates = if (inherits(cv, "formula")) deparse1(cv) else if (length(cv)) paste(cv, collapse = ", "),
    est_method = if (length(cv) && x$method == "callaway_santanna") s$est_method
  )
}

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_panel <- function(object, ...) {
  e <- object$estimates[!is.na(object$estimates$rel_time), ]
  es_check(nrow(e) > 0, "Static TWFE has no event-time estimates to plot.",
    fix = "Use `method = \"dynamic\"` or an event-study method."
  )
  e$period <- ifelse(e$rel_time < 0, "pre", "post")
  p <- ggplot2::ggplot(e, ggplot2::aes(.data$rel_time, .data$estimate)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
    ggplot2::geom_vline(xintercept = -0.5, linetype = "dashed", colour = "grey60")
  if ("band_low" %in% names(e)) {
    p <- p + ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$band_low, ymax = .data$band_high),
      width = 0, linewidth = 2, colour = "grey80", na.rm = TRUE
    )
  }
  p + ggplot2::geom_errorbar(ggplot2::aes(
    ymin = .data$conf_low, ymax = .data$conf_high,
    colour = .data$period
  ), width = 0.2, na.rm = TRUE) +
    ggplot2::geom_point(ggplot2::aes(colour = .data$period), size = 2) +
    ggplot2::scale_colour_manual(values = c(pre = "#4C72B0", post = "#C44E52"), guide = "none") +
    ggplot2::labs(
      x = "Periods relative to treatment", y = "Estimate", title = object$label,
      subtitle = sprintf(
        "ATT %.3g (SE %.3g); %.0f%% CIs%s", object$att$estimate,
        object$att$std_error, 100 * object$settings$level,
        if ("band_low" %in% names(e)) ", grey: uniform band" else ""
      )
    )
}

#' Goodman-Bacon decomposition of the two-way fixed-effects estimator
#'
#' With staggered adoption, the static TWFE coefficient (`es_panel(method =
#' "twfe")`) is a weighted average of every 2x2 difference in differences
#' that the panel contains (Goodman-Bacon 2021, Theorem 1):
#' * **treated vs never treated**: cohort \eqn{k} against never-treated
#'   units over the whole panel;
#' * **earlier vs later treated**: cohort \eqn{k} against a later cohort
#'   \eqn{l} that is not yet treated, before \eqn{l} adopts;
#' * **later vs earlier treated**: cohort \eqn{l} against the earlier,
#'   already treated cohort \eqn{k}, after \eqn{k} adopts. When effects
#'   change over time this comparison subtracts \eqn{k}'s changing effect,
#'   which can push the TWFE coefficient away from every unit's effect, even
#'   to the opposite sign.
#'
#' Weights are proportional to each pair's share of units squared times the
#' variance of treatment within the pair, so cohorts treated in the middle
#' of the panel weigh most. They sum to one and
#' \eqn{\sum_j s_j \hat\beta_j} equals the TWFE coefficient exactly.
#'
#' @inheritParams es_panel
#' @return A tibble of class `es_bacon`, one row per 2x2 comparison, with
#'   `type`, `treated` and `control` (cohorts, `Inf` for never treated),
#'   `estimate` and `weight`; attribute `"twfe"` holds the TWFE coefficient.
#'   `autoplot()` plots estimates against weights.
#' @details Needs a balanced panel (the decomposition is an identity of the
#'   balanced design). Units treated in or before the first period are
#'   dropped, as in [es_panel()].
#' @references
#' Goodman-Bacon, A. (2021). Difference-in-differences with variation in
#' treatment timing. *Journal of Econometrics*, 225(2), 254-277.
#' @family causal
#' @export
#' @examples
#' set.seed(1)
#' panel <- expand.grid(unit = 1:30, year = 1:10)
#' panel$first <- c(3, 6, NA)[panel$unit %% 3 + 1]
#' e <- panel$year - panel$first
#' panel$y <- rnorm(nrow(panel)) + ifelse(!is.na(e) & e >= 0, e, 0)
#' b <- es_bacon(panel, "unit", "year", "y", "first")
#' b
#' sum(b$weight * b$estimate)
#' autoplot(b)
es_bacon <- function(data, unit, time, outcome, treat_time) {
  p <- panel_prep(data, unit, time, outcome, treat_time)
  es_check(p$balanced, "es_bacon() needs a balanced panel.",
    type = "unbalanced",
    fix = "Keep only units observed (with an outcome) in every period."
  )
  Y <- panel_wide(p)
  per <- p$periods
  share <- function(g) mean(p$G == g)
  dbar <- function(g) mean(per >= g)
  ybar <- function(g, j) mean(Y[p$G == g, j])
  dd <- function(a, b, pre, post) (ybar(a, post) - ybar(a, pre)) - (ybar(b, post) - ybar(b, pre))
  Z <- panel_within(cbind(p$y, as.numeric(p$t >= p$g)), p$id, p$t)
  vd <- mean(Z[, 2]^2)
  twfe <- sum(Z[, 1] * Z[, 2]) / sum(Z[, 2]^2)
  found <- new.env()
  found$rows <- list()
  add <- function(type, treated, control, estimate, weight) {
    found$rows[[length(found$rows) + 1]] <- data.frame(
      type = type, treated = treated, control = control,
      estimate = estimate, weight = weight
    )
  }
  coh <- p$cohorts
  for (k in coh) {
    nk <- share(k)
    dk <- dbar(k)
    if (p$n_never) {
      nu <- share(Inf)
      s <- nk / (nk + nu)
      add(
        "Treated vs never treated", k, Inf, dd(k, Inf, per < k, per >= k),
        (nk + nu)^2 * s * (1 - s) * dk * (1 - dk) / vd
      )
    }
    for (l in coh[coh > k]) {
      nl <- share(l)
      dl <- dbar(l)
      s <- nk / (nk + nl)
      pre <- per < k
      mid <- per >= k & per < l
      post <- per >= l
      add(
        "Earlier vs later treated", k, l, dd(k, l, pre, mid),
        ((nk + nl) * (1 - dl))^2 * s * (1 - s) * (dk - dl) / (1 - dl) * (1 - dk) / (1 - dl) / vd
      )
      add(
        "Later vs earlier treated", l, k, dd(l, k, mid, post),
        ((nk + nl) * dk)^2 * s * (1 - s) * dl / dk * (dk - dl) / dk / vd
      )
    }
  }
  out <- tibble::as_tibble(do.call(rbind, found$rows))
  structure(out, twfe = twfe, class = c("es_bacon", class(out)))
}

#' @export
print.es_bacon <- function(x, ...) {
  tw <- attr(x, "twfe")
  if (!is.null(tw)) {
    cat(sprintf(
      "<es_bacon> Goodman-Bacon decomposition: TWFE = %.4g = sum of weight x estimate over %d 2x2 comparisons\n",
      tw, nrow(x)
    ))
  }
  if (nrow(x)) {
    by <- split(seq_len(nrow(x)), factor(x$type, unique(x$type)))
    s <- data.frame(
      type = names(by), n = lengths(by),
      weight = vapply(by, function(j) sum(x$weight[j]), 0),
      avg_estimate = vapply(by, function(j) {
        sum(x$weight[j] * x$estimate[j]) /
          sum(x$weight[j])
      }, 0)
    )
    print(s, digits = 3, row.names = FALSE)
  }
  cat("\n")
  print(tibble::as_tibble(unclass(x)), ...)
  invisible(x)
}

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_bacon <- function(object, ...) {
  d <- data.frame(type = object$type, weight = object$weight, estimate = object$estimate)
  tw <- attr(object, "twfe")
  ggplot2::ggplot(d, ggplot2::aes(.data$weight, .data$estimate,
    colour = .data$type,
    shape = .data$type
  )) +
    ggplot2::geom_hline(
      yintercept = tw %||% NA_real_, linetype = "dashed", colour = "grey40",
      na.rm = TRUE
    ) +
    ggplot2::geom_point(size = 2.5) +
    ggplot2::labs(
      x = "Weight", y = "2x2 DiD estimate", colour = NULL, shape = NULL,
      title = "Goodman-Bacon decomposition",
      subtitle = if (!is.null(tw)) sprintf("Dashed: TWFE estimate %.3g, the weighted mean", tw)
    )
}
