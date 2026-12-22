#' Control-firm expected-return models
#'
#' Expected-return models whose counterfactual comes from the returns of
#' *control firms* rather than from a factor model. Goldsmith-Pinkham and
#' Lyu (2025) show that when the factor model is misspecified (always, in
#' practice), abnormal returns from factor models are inconsistent for the
#' average treatment effect on the treated: the bias grows with the
#' realisation of the omitted factors on event dates and compounds over long
#' windows, and it does not average out with more events when event timing
#' or the choice of treated firms is related to the omitted factors.
#' Estimators that build the counterfactual from control firms' realised
#' returns difference those factors out.
#'
# nolint start: line_length_linter.
#' | name | counterfactual \eqn{\hat R_{it}} | fitted on the estimation window |
#' |---|---|---|
#' | `"control"` | \eqn{\bar R_{Ct}} (mean of the controls) | nothing |
#' | `"did"` | \eqn{\hat\alpha_i + \bar R_{Ct}} | \eqn{\hat\alpha_i} |
#' | `"synth"` | \eqn{\sum_j w_j R_{jt}}, \eqn{w_j \ge 0} | \eqn{w} |
#' | `"classo"` | \eqn{\hat\alpha_i + \sum_j w_j R_{jt}}, \eqn{\sum_j |w_j| \le} `bound` | \eqn{\hat\alpha_i, w} |
#' | `"sdid"` | \eqn{\sum_j \omega_j R_{jt} + \sum_s \lambda_s (R_{is} - \sum_j \omega_j R_{js})} | \eqn{\omega, \lambda} |
#' | `"gsynth"` | \eqn{\hat\alpha_i + \hat\lambda_i' \hat F_t} | \eqn{\hat F} from controls, \eqn{\hat\alpha_i, \hat\lambda_i} |
# nolint end
#'
#' * **control**: difference in means against an equal-weighted portfolio
#'   of the controls (or of the `n_match` controls whose estimation-window
#'   returns are closest to the event firm's). Consistent when treatment is
#'   as good as randomly assigned across firms. Pass `controls` for
#'   characteristic-matched controls (size, book-to-market, industry), and
#'   `weights` to weight them unequally (see Control weights).
#' * **did**: difference in differences: as `"control"` plus the event
#'   firm's average estimation-window return gap.
#' * **synth**: synthetic control, Goldsmith-Pinkham and Lyu (2025,
#'   Definition 5): least squares on the estimation window with
#'   non-negative weights, no intercept and no adding-up constraint, so the
#'   synthetic portfolio can match the event firm's volatility (a weighted
#'   average of returns is less volatile than any one stock). Set
#'   `sum_to_one = TRUE` and/or `intercept = TRUE` for the Abadie,
#'   Diamond and Hainmueller (2010) and Doudchenko and Imbens (2016)
#'   variants. `negative = TRUE` drops the sign restriction and shrinks the
#'   weights with a ridge penalty instead (Doudchenko and Imbens 2016),
#'   which helps when the event firm lies outside the cone of the controls,
#'   such as a high-beta stock among low-beta controls; `penalty = "cv"`
#'   picks the penalty by exact leave-one-day-out cross-validation. Residual
#'   degrees of freedom then use the effective number of parameters,
#'   \eqn{\mathrm{tr}(H)}.
#' * **classo**: the constrained lasso of Chernozhukov, Wuthrich and Zhu
#'   (2021): least squares with an intercept and weights of any sign whose
#'   absolute values sum to at most `bound`. With `bound = 1` it nests
#'   difference in differences (equal weights) and the synthetic control
#'   with `sum_to_one = TRUE`, needs no tuning, and is their estimator of
#'   choice for [es_conformal()].
#' * **sdid**: synthetic difference in differences (Arkhangelsky et al.
#'   2021) for one treated firm: unit weights \eqn{\omega} on the simplex
#'   with an intercept and ridge penalty \eqn{\zeta^2 T_0 \|\omega\|^2},
#'   \eqn{\zeta = T_1^{1/4}\,\mathrm{sd}(\Delta R_C)}; time weights
#'   \eqn{\lambda} on the simplex that match the controls' event-window
#'   mean. Abnormal returns on each event day equal the SDID estimate for
#'   that day.
#' * **gsynth**: generalized synthetic control (Xu 2017): \eqn{r} latent
#'   factors estimated by principal components from the controls over the
#'   estimation and event windows (unit means removed,
#'   \eqn{\hat F'\hat F/T = I_r}), then the event firm's intercept and
#'   loadings by OLS on the estimation window. \eqn{r \in \{0, \dots,
#'   r_{max}\}} is chosen per event by leave-one-out cross-validation on the
#'   estimation window unless `r` is given. `force = "two-way"` adds time
#'   effects (the controls' mean return) with loading one.
#'   `variance = "pseudo"` replaces the OLS forecast variance with the one
#'   at the heart of Xu's (2017, Algorithm 2) parametric bootstrap: each
#'   control in turn is treated as the event firm, factors are re-estimated
#'   from the other controls, and its event-window prediction errors (scaled
#'   by its own estimation-window \eqn{\sigma}) give the variance and
#'   day-to-day covariance of the event firm's standardised abnormal
#'   returns. This also captures factor-estimation error and errors that
#'   are correlated across event days, which the analytic formula ignores.
#'
#' @section Control firms:
#' Controls come from the `returns` passed to [es_data()] (calendar layout
#' only), so include non-event firms there: the market universe, an
#' industry, or a matched sample. By default every firm in `returns` is a
#' candidate, except the event firm and any firm with an event (in the
#' `events` table, kept or dropped) whose trading date falls between the
#' start of this event's estimation window and the end of its event window,
#' so that controls are untreated over the whole span ("clean controls").
#' A control must have a return on every date of that span. `controls` can
#' restrict the pool: a character vector of firm ids, or a data frame with
#' `event_id` and `firm` columns giving each event its own control set (for
#' characteristic matching). Events with fewer than `min_controls` eligible
#' controls are dropped by [es_fit()] with a reason.
#'
#' @section Control weights:
#' `weights` sets how `"control"` and `"did"` average the controls of each
#' event. The weights are fixed on the estimation window and applied on the
#' event days.
#' * `"equal"` (default): \eqn{w_j = 1/J}.
#' * `"kernel"`: Epanechnikov kernel weights
#'   \eqn{w_j \propto \max\{0, 1 - (d_j/h)^2\}}, decreasing in the distance
#'   \eqn{d_j} between control \eqn{j} and the event firm, as in the kernel
#'   matching of Heckman, Ichimura and Todd (1997, 1998). The distance is the
#'   `distance` column of a per-event `controls` table, such as the
#'   characteristic distance returned by [es_match_controls()]. Without one
#'   it is the root mean squared estimation-window return gap, the criterion
#'   `n_match` ranks by. The default bandwidth \eqn{h} is 1.1 times the
#'   largest distance in the event's control set, so the farthest control
#'   keeps a positive weight (about a sixth of a perfect match's). A numeric
#'   `bandwidth` is one \eqn{h} for every event: controls at distance
#'   \eqn{h} or more get no weight, and an event with none closer is dropped.
#' * `"ebal"`: entropy balancing (Hainmueller 2012), the weights closest to
#'   uniform in Kullback-Leibler divergence for which the weighted average of
#'   the controls' estimation-window `balance` moments equals the event
#'   firm's: mean return (`"mean"`), market beta (`"beta"`, which needs the
#'   market role) and return standard deviation (`"sd"`). The default
#'   balances the mean and the beta: when returns follow the market model
#'   with firm-specific intercepts and betas, these make the weighted
#'   controls match the event firm's intercept and market exposure, the two
#'   sources of bias in the counterfactual. The volatility is a firm
#'   characteristic that does not enter that bias, and each extra moment
#'   makes balance harder to reach. [es_match_controls()] returns distances
#'   rather than the characteristics themselves, so characteristic matches
#'   are weighted with `"kernel"`. The weights come from the convex dual of
#'   the problem, solved by Newton steps. They exist only when the event
#'   firm's moments lie inside the convex hull of its controls' moments,
#'   which a large pool (the default) usually provides and ten matched
#'   controls often do not. Other events fall back to equal weights, the
#'   `balanced` column of `tidy(fit, "params")` records which, and `print()`
#'   and `glance()` count them. Each balanced moment other than the mean
#'   costs one residual degree of freedom.
#'
#' Unequal weights store the realised weights in the fit, one row per event
#' and control in `tidy(fit, "weights")`, and the effective number of
#' controls \eqn{1/\sum_j w_j^2} as `ess` in `tidy(fit, "params")`. The
#' prediction-error variance treats the weights as fixed, as it treats the
#' `n_match` selection.
#'
#' @section Inference:
#' Abnormal returns from these models plug into every [es_test()] statistic
#' and into [es_aar()], [es_car()]. The residual standard deviation
#' \eqn{\sigma_i} is from the estimation-window fit, with degrees of freedom
#' reduced by the number of estimated parameters (non-zero weights for the
#' synthetic estimators). Because the controls absorb common shocks, the
#' cross-sectional tests are better behaved than with factor models, but
#' events on the same date still share control-portfolio noise: prefer the
#' event-date clustered test (`test = "cluster"`) or the placebo inference
#' of [es_att()], which Goldsmith-Pinkham and Lyu (2025) use, following
#' Arkhangelsky et al. (2021).
#'
#' @param controls `NULL` (every clean firm in `returns`), a character
#'   vector of candidate control firm ids, or a data frame with columns
#'   `event_id` and `firm` (per-event control sets).
#' @param min_controls Minimum number of eligible controls per event.
#' @param n_match For `"control"`/`"did"`: `NULL` for all controls, or the
#'   number of controls with the smallest mean squared estimation-window
#'   return gap to the event firm.
#' @param weights For `"control"`/`"did"`: `"equal"` (default), `"kernel"`
#'   or `"ebal"` weights on the controls (see Control weights).
#' @param bandwidth For `weights = "kernel"`: `NULL` for 1.1 times the
#'   largest control distance of each event, or one positive bandwidth in
#'   the units of the distance.
#' @param balance For `weights = "ebal"`: the estimation-window moments to
#'   balance, one or more of `"mean"`, `"beta"` and `"sd"`.
#' @param intercept,sum_to_one For `"synth"`: estimate an intercept, and
#'   restrict the weights to sum to one?
#' @param penalty For `"synth"`: ridge penalty \eqn{\eta \ge 0} on the
#'   weights, as \eqn{\eta\, T_0 \|w\|^2}. Default 0. With `negative = TRUE`,
#'   `"cv"` chooses it by leave-one-day-out cross-validation.
#' @param negative For `"synth"`: allow negative weights (ridge-regularised
#'   least squares)? Default `FALSE`.
#' @param bound For `"classo"`: largest sum of the absolute weights.
#' @param zeta For `"sdid"`: unit-weight regularisation; `NULL` uses the
#'   Arkhangelsky et al. (2021) default above.
#' @param r For `"gsynth"`: number of factors, or `NULL` to cross-validate.
#' @param r_max For `"gsynth"`: largest number of factors tried.
#' @param force For `"gsynth"`: `"unit"` (unit intercepts, the default as in
#'   the gsynth package) or `"two-way"` (unit intercepts and time effects).
#' @param variance For `"gsynth"`: `"analytic"` (default, OLS prediction
#'   variance given the factors) or `"pseudo"` (pseudo-treated controls,
#'   see Details).
#' @param n_pseudo For `variance = "pseudo"`: the largest number of
#'   controls used as pseudo-treated units. Default 100.
#'
#' @references
#' Abadie, A., Diamond, A., & Hainmueller, J. (2010). Synthetic control
#' methods for comparative case studies. *Journal of the American
#' Statistical Association*, 105(490), 493-505.
#'
#' Arkhangelsky, D., Athey, S., Hirshberg, D. A., Imbens, G. W., & Wager, S.
#' (2021). Synthetic difference-in-differences. *American Economic Review*,
#' 111(12), 4088-4118.
#'
#' Chernozhukov, V., Wuthrich, K., & Zhu, Y. (2021). An exact and robust
#' conformal inference method for counterfactual and synthetic controls.
#' *Journal of the American Statistical Association*, 116(536), 1849-1864.
#'
#' Doudchenko, N., & Imbens, G. W. (2016). Balancing, regression,
#' difference-in-differences and synthetic control methods: A synthesis.
#' NBER Working Paper 22791.
#'
#' Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial
#' event studies. arXiv:2511.15123.
#'
#' Hainmueller, J. (2012). Entropy balancing for causal effects: A
#' multivariate reweighting method to produce balanced samples in
#' observational studies. *Political Analysis*, 20(1), 25-46.
#'
#' Heckman, J. J., Ichimura, H., & Todd, P. E. (1997). Matching as an
#' econometric evaluation estimator: Evidence from evaluating a job training
#' programme. *Review of Economic Studies*, 64(4), 605-654.
#'
#' Heckman, J. J., Ichimura, H., & Todd, P. (1998). Matching as an
#' econometric evaluation estimator. *Review of Economic Studies*, 65(2),
#' 261-294.
#'
#' Xu, Y. (2017). Generalized synthetic control method: Causal inference
#' with interactive fixed effects models. *Political Analysis*, 25(1),
#' 57-76.
#'
#' @name es_control_models
#' @family models
#' @return An `es_model` object.
#' @examples
#' # four event dates, so the event-date clustered test has clusters to use
#' sim <- es_simulate_panel(n_firms = 120, n_cohorts = 4, seed = 1)
#' d <- es_data(sim$returns, sim$events, market = "mkt", quiet = TRUE)
#' fit <- es_fit(d, model = es_model_synth())
#' es_test(fit, test = c("t", "cluster"), window = c(0, 0))
#' # weights of any sign, ridge penalty chosen by cross-validation
#' fit_r <- es_fit(d, model = es_model_synth(negative = TRUE, penalty = "cv"))
#' es_test(fit_r, test = "t", window = c(0, 0))
#' # DID with controls entropy-balanced on mean return and market beta
#' fit_e <- es_fit(d, model = es_model_did(weights = "ebal"))
#' head(tidy(fit_e, "weights"))
NULL

#' @rdname es_control_models
#' @export
es_model_control <- function(n_match = NULL, controls = NULL, min_controls = 10L,
                             weights = c("equal", "kernel", "ebal"), bandwidth = NULL,
                             balance = c("mean", "beta")) {
  control_mean_model("control", n_match, did = FALSE, controls, min_controls, weights, bandwidth, balance)
}

#' @rdname es_control_models
#' @export
es_model_did <- function(n_match = NULL, controls = NULL, min_controls = 10L,
                         weights = c("equal", "kernel", "ebal"), bandwidth = NULL,
                         balance = c("mean", "beta")) {
  control_mean_model("did", n_match, did = TRUE, controls, min_controls, weights, bandwidth, balance)
}

control_mean_model <- function(name, n_match, did, controls, min_controls, weights, bandwidth, balance) {
  if (!is.null(n_match)) n_match <- check_count(n_match, "n_match", min = 1)
  weights <- match_choice(weights, c("equal", "kernel", "ebal"), "weights")
  es_check(is.null(bandwidth) ||
      is.numeric(bandwidth) && length(bandwidth) == 1 && is.finite(bandwidth) && bandwidth > 0,
    "`bandwidth` must be NULL or a positive number.",
    type = "model", fix = "Leave it NULL, or give one bandwidth in the units of the control distances."
  )
  es_check(is.character(balance) && length(balance) > 0 && all(balance %in% c("mean", "beta", "sd")),
    "`balance` must name one or more of \"mean\", \"beta\" and \"sd\".",
    type = "model", fix = "Use e.g. `balance = c(\"mean\", \"beta\")`."
  )
  balance <- unique(balance)
  by_distance <- weights == "kernel" && is.data.frame(controls) && "distance" %in% names(controls)
  es_check(!by_distance || is.numeric(controls$distance) && all(is.finite(controls$distance) & controls$distance >= 0),
    "The `distance` column of `controls` must hold non-negative numbers.",
    type = "model", fix = "Fill or drop the rows with a missing or negative distance."
  )
  distance <- function(data, Yc) {
    if (!by_distance) {
      return(sqrt(colMeans((data$ret - Yc)^2)))
    }
    cs <- controls[controls$event_id %in% data$event_id[1], , drop = FALSE]
    d <- cs$distance[match(colnames(Yc), cs$firm)]
    es_check(!anyNA(d), "a control has no `distance` in `controls`", type = "model")
    d
  }
  fit <- function(data, Yc, ...) {
    if (!is.null(n_match) && ncol(Yc) > n_match) {
      gap <- colMeans((data$ret - Yc)^2)
      Yc <- Yc[, order(gap)[seq_len(n_match)], drop = FALSE]
    }
    cw <- switch(weights,
      equal = list(),
      kernel = kernel_weights(distance(data, Yc), bandwidth),
      ebal = balance_weights(data, Yc, balance)
    )
    w <- cw$w
    if (!is.null(w)) {
      Yc <- Yc[, w > 0, drop = FALSE]
      w <- w[w > 0]
    }
    keep <- colnames(Yc)
    gap <- data$ret - control_mean(Yc, w)
    a <- if (did) mean(gap) else 0
    e <- gap - a
    # Nothing (control) or one mean (did) estimated: sigma is the demeaned SD
    # with n - 1 df, as for the market-adjusted model (Brown and Warner 1985).
    # Each balanced moment beyond the mean is one more estimated parameter.
    df <- length(e) - 1 - (cw$k %||% 0)
    list(
      coef = c(if (did) c(alpha = a), n_controls = length(keep)),
      sigma = stats::sd(e) * sqrt((length(e) - 1) / df),
      df = df, residuals = e, keep = keep, w = w, a = a, n = length(e),
      params = cw$params, weights = if (!is.null(w)) data.frame(firm = keep, weight = w)
    )
  }
  predict <- function(fitted, Yc, ...) as.vector(fitted$a + control_mean(Yc[, fitted$keep, drop = FALSE], fitted$w))
  forecast_cov <- function(fitted, L, ...) diag(L) + if (did) matrix(1 / fitted$n, L, L) else 0
  es_control_model(name, fit, predict, forecast_cov, controls, min_controls,
    label = sprintf(
      "Difference in %s (control firms%s)", if (did) "differences" else "means",
      switch(weights, equal = "", kernel = ", kernel weights", ebal = ", entropy balancing")
    ),
    reference = paste0(
      "Goldsmith-Pinkham and Lyu (2025)",
      switch(weights, equal = "", kernel = "; Heckman, Ichimura and Todd (1997, 1998)", ebal = "; Hainmueller (2012)")
    ),
    requires = if (weights == "ebal" && "beta" %in% balance) "market" else character()
  )
}

control_mean <- function(Y, w) if (is.null(w)) rowMeans(Y) else drop(Y %*% w)

# Epanechnikov weights in the distance to the event firm (Heckman, Ichimura
# and Todd 1997, 1998). The default h inflates the largest distance so the
# farthest control keeps a positive weight; all distances zero give equal
# weights. The kernel's 3/4 cancels in the normalisation.
kernel_weights <- function(d, h = NULL) {
  h <- h %||% (1.1 * max(d))
  k <- if (h > 0) pmax(1 - (d / h)^2, 0) else rep(1, length(d))
  es_check(any(k > 0), sprintf("no control within `bandwidth` = %g of the event firm", h), type = "model")
  w <- k / sum(k)
  list(w = w, params = list(bandwidth = h, ess = 1 / sum(w^2)))
}

# Entropy-balancing weights on the event firm's estimation-window moments,
# or equal weights (balanced = FALSE) when balance is out of reach.
balance_weights <- function(data, Yc, balance) {
  es_check(!"beta" %in% balance || !is.null(data$market),
    "`balance = \"beta\"` needs the market return",
    type = "model"
  )
  M <- return_moments(cbind(data$ret, Yc), data$market, balance)
  eb <- ebal_weights(M[-1, , drop = FALSE], M[1, ])
  w <- if (eb$converged) eb$w else rep(1 / ncol(Yc), ncol(Yc))
  list(
    w = w, k = if (eb$converged) sum(balance != "mean") else 0,
    params = list(ess = 1 / sum(w^2), balanced = eb$converged)
  )
}

# Mean, market beta (OLS slope, days with a market return) and standard
# deviation of each column of Y, one row per column.
return_moments <- function(Y, m, balance) {
  beta <- if ("beta" %in% balance) {
    ok <- !is.na(m)
    mc <- m[ok] - mean(m[ok])
    drop(crossprod(Y[ok, , drop = FALSE], mc)) / sum(mc^2)
  }
  M <- cbind(
    mean = colMeans(Y), beta = beta,
    sd = if ("sd" %in% balance) apply(Y, 2, stats::sd)
  )
  M[, balance, drop = FALSE]
}

# Entropy balancing (Hainmueller 2012): the weights closest to uniform in
# Kullback-Leibler divergence whose weighted column means of X equal
# `target`. They are w ~ exp(Z lambda), Z = X - target, with lambda the
# minimiser of the convex dual log sum exp(Z lambda), found by Newton steps
# with backtracking. Scaling the columns of Z leaves w unchanged and keeps
# the tolerance unit-free. A target outside the convex hull of the rows of X
# has no solution: the dual is unbounded and converged is FALSE.
ebal_weights <- function(X, target, tol = 1e-10, max_iter = 200L) {
  s <- apply(X, 2, stats::sd)
  s[is.na(s) | s == 0] <- 1
  Z <- sweep(sweep(X, 2, target), 2, s, "/")
  dual <- function(l) {
    v <- drop(Z %*% l)
    p <- exp(v - max(v))
    list(f = max(v) + log(sum(p)), w = p / sum(p), l = l)
  }
  cur <- dual(numeric(ncol(Z)))
  for (i in seq_len(max_iter)) {
    g <- drop(crossprod(Z, cur$w))
    if (max(abs(g)) < tol) break
    step <- qr.coef(qr(crossprod(Z * cur$w, Z) - tcrossprod(g)), g)
    step[is.na(step)] <- 0
    t <- 1
    repeat {
      new <- dual(cur$l - t * step)
      if (new$f <= cur$f - 1e-4 * t * sum(g * step) || t < 1e-8) break
      t <- t / 2
    }
    if (t < 1e-8) break
    cur <- new
  }
  list(w = cur$w, converged = max(abs(crossprod(Z, cur$w))) < tol)
}

#' @rdname es_control_models
#' @export
es_model_synth <- function(intercept = FALSE, sum_to_one = FALSE, penalty = 0,
                           negative = FALSE, controls = NULL, min_controls = 10L) {
  es_check(isTRUE(negative) || isFALSE(negative), "`negative` must be TRUE or FALSE.", type = "model")
  es_check(
    identical(penalty, "cv") && negative ||
      is.numeric(penalty) && length(penalty) == 1 && penalty >= 0,
    "`penalty` must be a non-negative number, or \"cv\" with `negative = TRUE`.",
    type = "model"
  )
  es_check(!(negative && sum_to_one), "`negative = TRUE` cannot be combined with `sum_to_one = TRUE`.",
    type = "model", fix = "Drop one of the two constraints."
  )
  fit <- function(data, Yc, ...) {
    y <- data$ret
    n <- length(y)
    # An intercept is profiled out by demeaning over time.
    A <- if (intercept) sweep(Yc, 2, colMeans(Yc)) else Yc
    b <- if (intercept) y - mean(y) else y
    rd <- if (negative) ridge_weights(A, b, penalty, n)
    w <- if (negative) {
      rd$w
    } else if (sum_to_one) {
      simplex_ridge(A, b, penalty * n)
    } else {
      nnls_fista(A, b, penalty * n)
    }
    a <- if (intercept) mean(y) - sum(colMeans(Yc) * w) else 0
    keep <- which(abs(w) > 1e-8)
    e <- as.vector(y - a - Yc[, keep, drop = FALSE] %*% w[keep])
    # Unpenalised NNLS keeps at most n non-zero weights (active set), each a
    # parameter; ridge-shrunk weights are not free, so only the intercept
    # counts, except unrestricted ridge, whose effective df is tr(H).
    k <- if (negative) {
      intercept + rd$edf
    } else if (penalty > 0) {
      intercept + 0L
    } else {
      length(keep) + intercept
    }
    es_check(n > k, "Synthetic control uses as many parameters as estimation days.",
      type = "model", fix = "Use a longer estimation window or `penalty > 0`."
    )
    list(
      coef = c(if (intercept) c(alpha = a),
        n_donors = length(keep),
        if (negative) c(penalty = rd$lambda / n)
      ),
      sigma = sqrt(sum(e^2) / (n - k)), df = n - k, residuals = e,
      keep = colnames(Yc)[keep], w = w[keep], a = a
    )
  }
  predict <- function(fitted, Yc, ...) as.vector(fitted$a + Yc[, fitted$keep, drop = FALSE] %*% fitted$w)
  es_control_model("synth", fit, predict, NULL, controls, min_controls,
    label = sprintf(
      "Synthetic control (%s%s%s)",
      if (negative) "ridge, unrestricted w" else "w >= 0",
      if (sum_to_one) ", sum to one" else "",
      if (intercept) ", intercept" else ""
    ),
    reference = if (negative) {
      "Doudchenko and Imbens (2016); Goldsmith-Pinkham and Lyu (2025)"
    } else {
      "Goldsmith-Pinkham and Lyu (2025); Abadie, Diamond and Hainmueller (2010)"
    }
  )
}

# Ridge weights (A'A + lambda I)^-1 A'b via the SVD, lambda = penalty * T0
# or chosen by exact leave-one-day-out CV, as Doudchenko and Imbens (2016)
# choose their penalty. edf = tr(H).
ridge_weights <- function(A, b, penalty, n) {
  s <- svd(A)
  d2 <- s$d^2
  ub <- drop(crossprod(s$u, b))
  shrink <- function(lam) d2 / (d2 + lam)
  if (identical(penalty, "cv")) {
    grid <- mean(d2) * 10^seq(-4, 1, length.out = 26)
    cv <- vapply(grid, function(lam) {
      h <- drop(s$u^2 %*% shrink(lam))
      e <- b - drop(s$u %*% (shrink(lam) * ub))
      mean((e / (1 - h))^2)
    }, numeric(1))
    lam <- grid[which.min(cv)]
  } else {
    lam <- penalty * n
    es_check(lam > 0 || ncol(A) < n,
      "Unrestricted weights need `penalty > 0` when controls outnumber estimation days.",
      type = "model", fix = "Use `penalty = \"cv\"` or a positive penalty."
    )
  }
  sh <- shrink(lam)
  list(w = drop(s$v %*% (sh * ub / ifelse(s$d > 0, s$d, Inf))), lambda = lam, edf = sum(sh))
}

#' @rdname es_control_models
#' @export
es_model_classo <- function(bound = 1, controls = NULL, min_controls = 10L) {
  es_check(is.numeric(bound) && length(bound) == 1 && is.finite(bound) && bound > 0,
    "`bound` must be a positive number.",
    type = "model", fix = "Use e.g. `bound = 1`."
  )
  fit <- function(data, Yc, ...) {
    y <- data$ret
    n <- length(y)
    # The free intercept is profiled out by demeaning over time.
    m <- colMeans(Yc)
    w <- nnls_fista(sweep(Yc, 2, m), y - mean(y), project = function(v) l1_ball(v, bound))
    a <- mean(y) - sum(m * w)
    keep <- which(abs(w) > 1e-8)
    e <- as.vector(y - a - Yc[, keep, drop = FALSE] %*% w[keep])
    # As for synth, the intercept and each non-zero weight are parameters.
    k <- length(keep) + 1L
    es_check(n > k, "The constrained lasso uses as many parameters as estimation days.",
      type = "model", fix = "Use a longer estimation window or a smaller `bound`."
    )
    list(
      coef = c(alpha = a, n_donors = length(keep)), sigma = sqrt(sum(e^2) / (n - k)),
      df = n - k, residuals = e, keep = colnames(Yc)[keep], w = w[keep], a = a
    )
  }
  predict <- function(fitted, Yc, ...) as.vector(fitted$a + Yc[, fitted$keep, drop = FALSE] %*% fitted$w)
  es_control_model("classo", fit, predict, NULL, controls, min_controls,
    label = sprintf("Constrained lasso (sum |w| <= %g, intercept)", bound),
    reference = "Chernozhukov, Wuthrich and Zhu (2021)"
  )
}

# Euclidean projection onto the L1 ball {w: sum |w| <= r} (Duchi et al. 2008):
# soft-threshold at the tau that brings the sum of |w| down to r.
l1_ball <- function(v, r) {
  a <- abs(v)
  if (sum(a) <= r) {
    return(v)
  }
  u <- sort(a, decreasing = TRUE)
  cs <- cumsum(u)
  k <- max(which(u > (cs - r) / seq_along(u)))
  sign(v) * pmax(a - (cs[k] - r) / k, 0)
}

#' @rdname es_control_models
#' @export
es_model_sdid <- function(zeta = NULL, controls = NULL, min_controls = 10L) {
  fit <- function(data, Yc, Yc_post, ...) {
    y <- data$ret
    n <- length(y)
    # Unit weights: demeaned SC on the simplex with ridge zeta^2 * T0,
    # zeta = T1^(1/4) * sd(first differences of control returns), N_tr = 1.
    noise <- stats::sd(as.vector(diff(Yc)))
    z <- zeta %||% (nrow(Yc_post)^(1 / 4) * noise)
    omega <- simplex_ls(sweep(Yc, 2, colMeans(Yc)), y - mean(y), z^2 * n)
    # Time weights: estimation days whose control returns best reproduce each
    # control's event-window mean, with the near-zero ridge of synthdid.
    At <- t(Yc)
    bt <- colMeans(Yc_post)
    lambda <- simplex_ls(sweep(At, 2, colMeans(At)), bt - mean(bt), (1e-6 * noise)^2 * ncol(Yc))
    synth <- as.vector(Yc %*% omega)
    a <- sum(lambda * (y - synth))
    e <- y - synth - a
    keep <- which(omega > 1e-8)
    # Ridge-shrunk simplex weights are not free parameters, so only the
    # intercept costs a degree of freedom.
    k <- 1
    list(
      coef = c(alpha = a, n_donors = length(keep), n_time = sum(lambda > 1e-8)),
      sigma = sqrt(sum(e^2) / (n - k)), df = n - k, residuals = e,
      keep = colnames(Yc)[keep], w = omega[keep], a = a
    )
  }
  predict <- function(fitted, Yc, ...) as.vector(fitted$a + Yc[, fitted$keep, drop = FALSE] %*% fitted$w)
  es_control_model("sdid", fit, predict, NULL, controls, min_controls,
    post = TRUE,
    label = "Synthetic difference in differences",
    reference = "Arkhangelsky et al. (2021); Goldsmith-Pinkham and Lyu (2025)"
  )
}

#' @rdname es_control_models
#' @export
es_model_gsynth <- function(r = NULL, r_max = 5L, force = c("unit", "two-way"),
                            variance = c("analytic", "pseudo"), n_pseudo = 100L,
                            controls = NULL, min_controls = 10L) {
  if (!is.null(r)) r <- check_count(r, "r", min = 0)
  r_max <- check_count(r_max, "r_max", min = 0)
  force <- match_choice(force, c("unit", "two-way"), "force")
  variance <- match_choice(variance, c("analytic", "pseudo"), "variance")
  n_pseudo <- check_count(n_pseudo, "n_pseudo", min = 2)
  fit <- function(data, Yc, Yc_post, ...) {
    y <- data$ret
    n <- length(y)
    Y <- rbind(Yc, Yc_post)
    pre <- seq_len(n)
    rr <- min(r %||% r_max, ncol(Y) - 1L, n - 3L)
    fs <- ife_factors(Y, rr, force)
    Fhat <- fs$F
    xi <- fs$xi
    yt <- y - xi[pre]
    design <- function(k, rows) cbind(1, Fhat[rows, seq_len(k), drop = FALSE])
    if (is.null(r)) {
      # Leave-one-day-out CV on the estimation window via the hat matrix.
      cv <- vapply(0:rr, function(k) {
        X <- design(k, pre)
        q <- qr(X)
        h <- rowSums(qr.Q(q)^2)
        mean((qr.resid(q, yt) / (1 - h))^2)
      }, numeric(1))
      rr <- which.min(cv) - 1L
    }
    X <- design(rr, pre)
    q <- qr(X)
    b <- qr.coef(q, yt)
    e <- as.vector(qr.resid(q, yt))
    XtX_inv <- chol2inv(qr.R(q))[order(q$pivot), order(q$pivot), drop = FALSE]
    list(
      coef = c(alpha = b[[1]], r = rr), sigma = sqrt(sum(e^2) / (n - ncol(X))),
      df = n - ncol(X), residuals = e, b = b, XtX_inv = XtX_inv,
      F_post = cbind(rep(1, nrow(Y) - n), Fhat[-pre, seq_len(rr), drop = FALSE]), xi_post = xi[-pre],
      pseudo = if (variance == "pseudo" && nrow(Y) > n) pseudo_errors(Y, n, rr, force, n_pseudo)
    )
  }
  # Factors exist only on the dates they were estimated on, so prediction
  # indexes the event-window rows (idx) rather than using control returns.
  predict <- function(fitted, Yc, idx) {
    as.vector(fitted$xi_post[idx] + fitted$F_post[idx, , drop = FALSE] %*% fitted$b)
  }
  forecast_cov <- function(fitted, L, idx) {
    if (!is.null(fitted$pseudo)) {
      return(fitted$pseudo[idx, idx, drop = FALSE])
    }
    X0 <- fitted$F_post[idx, , drop = FALSE]
    diag(L) + X0 %*% fitted$XtX_inv %*% t(X0)
  }
  es_control_model("gsynth", fit, predict, forecast_cov, controls, min_controls,
    post = TRUE,
    label = sprintf(
      "Generalized synthetic control (%s)",
      if (is.null(r)) sprintf("r by CV, r_max = %d", r_max) else sprintf("r = %d", r)
    ),
    reference = "Xu (2017); Goldsmith-Pinkham and Lyu (2025)"
  )
}

# Interactive fixed effects on controls only (Xu 2017): remove unit means
# (and time means for two-way), then principal components with F'F/T = I.
ife_factors <- function(Y, rr, force) {
  Z <- sweep(Y, 2, colMeans(Y))
  xi <- if (force == "two-way") rowMeans(Z) else rep(0, nrow(Z))
  Z <- Z - xi
  sv <- svd(Z, nu = max(rr, 1L), nv = 0)
  list(F = sqrt(nrow(Z)) * sv$u[, seq_len(rr), drop = FALSE], xi = xi)
}

# Xu (2017, Algorithm 2, step 1): each control in turn plays the treated
# unit, with factors re-estimated from the others; its event-window
# prediction errors, scaled by its own estimation-window sigma, give the
# second-moment matrix of the standardised forecast error. Up to n_pseudo
# controls, evenly spaced, keep the cost bounded.
pseudo_errors <- function(Y, n, rr, force, n_pseudo) {
  J <- ncol(Y)
  pre <- seq_len(n)
  use <- unique(round(seq(1, J, length.out = min(J, n_pseudo))))
  E <- vapply(use, function(j) {
    fs <- ife_factors(Y[, -j, drop = FALSE], min(rr, J - 2L), force)
    X <- cbind(1, fs$F)
    q <- qr(X[pre, , drop = FALSE])
    yj <- Y[, j] - fs$xi
    b <- qr.coef(q, yj[pre])
    s <- sqrt(sum(qr.resid(q, yj[pre])^2) / (n - ncol(X)))
    (yj[-pre] - drop(X[-pre, , drop = FALSE] %*% b)) / s
  }, numeric(nrow(Y) - n))
  E <- matrix(E, nrow = nrow(Y) - n)
  tcrossprod(E) / ncol(E)
}

# ---------------------------------------------------------------------------
# Shared machinery. A control model is an es_model with a `prepare` hook:
# es_fit() calls prepare(x) once, which builds the date x firm matrix of
# control returns and returns a model whose fit/predict see it.

es_control_model <- function(name, fit, predict, forecast_cov, controls, min_controls,
                             post = FALSE, label = name, reference = "", requires = character()) {
  min_controls <- check_count(min_controls, "min_controls", min = 1)
  es_check(
    is.null(controls) || is.character(controls) ||
      (is.data.frame(controls) && all(c("event_id", "firm") %in% names(controls))),
    "`controls` must be NULL, a character vector of firm ids, or a data frame with `event_id` and `firm`.",
    type = "model", fix = "See ?es_control_models."
  )
  unprepared <- function(...) {
    es_abort(sprintf("Model `%s` needs control firms; use it through es_fit().", name),
      type = "model", fix = "Call es_fit(es_data(...), model = ...)."
    )
  }
  m <- es_model(name,
    fit = unprepared, predict = unprepared, requires = requires, label = label,
    reference = reference
  )
  # The raw fit and predict, on a treated series and a matrix of control
  # returns, also serve es_conformal(), which refits on its own periods.
  m$control <- list(controls = controls, min_controls = min_controls, fit = fit, predict = predict)
  m$prepare <- function(x) {
    pool <- control_pool(x, controls)
    m$fit <- function(data) {
      eid <- data$event_id[1]
      ctrl <- pool$eligible(eid)
      es_check(length(ctrl) >= min_controls,
        sprintf("only %d clean control firms (min_controls = %d)", length(ctrl), min_controls),
        type = "model"
      )
      post_dates <- pool$event_dates[[eid]]
      Y <- pool$Y[, ctrl, drop = FALSE]
      f <- fit(
        data, Y[match(as.numeric(data$date), pool$dates), , drop = FALSE],
        Y[match(as.numeric(post_dates), pool$dates), , drop = FALSE]
      )
      f$post_dates <- post_dates
      f
    }
    m$predict <- function(fitted, newdata) {
      predict(fitted, pool$Y[match(as.numeric(newdata$date), pool$dates), , drop = FALSE],
        idx = match_date(newdata$date, fitted$post_dates)
      )
    }
    m$forecast_cov <- function(fitted, newdata) {
      if (is.null(forecast_cov)) {
        return(diag(nrow(newdata)))
      }
      forecast_cov(fitted, nrow(newdata), idx = match_date(newdata$date, fitted$post_dates))
    }
    m$prepare <- NULL
    m
  }
  m
}

# Date x firm matrix of candidate control returns over the panel dates, and a
# per-event rule for which columns are clean and complete.
control_pool <- function(x, controls) {
  es_check(identical(x$spec$layout, "calendar") && !is.null(x$returns),
    "Control-firm models need calendar dates and the full return history.",
    type = "model",
    fix = "Use the calendar layout of es_data() and include non-event firms in `returns`."
  )
  r <- x$returns
  if (is.character(controls)) r <- r[r$firm %in% controls, , drop = FALSE]
  p <- x$panel[!is.na(x$panel$date), , drop = FALSE]
  dates <- sort(unique(as.numeric(p$date)))
  rd <- as.numeric(r$date)
  keep <- rd %in% dates & !is.na(r$ret)
  r <- r[keep, , drop = FALSE]
  rd <- rd[keep]
  firms <- sort(unique(r$firm))
  Y <- matrix(NA_real_, length(dates), length(firms), dimnames = list(NULL, firms))
  Y[cbind(match(rd, dates), match(r$firm, firms))] <- r$ret
  ev <- x$events[!is.na(x$events$trading_date), c("firm", "trading_date")]
  # es_att() passes the original events when it rebuilds the data around cohorts.
  if (!is.null(x$exclude_events)) ev <- rbind(ev, x$exclude_events[c("firm", "trading_date")])
  span <- split(p$date, p$event_id)
  evt <- p$window == "event"
  eligible <- function(eid) {
    d <- span[[eid]]
    # Clean controls: no event of their own anywhere in this event's
    # estimation-to-event span, which also excludes the event firm.
    busy <- ev$firm[ev$trading_date >= min(d) & ev$trading_date <= max(d)]
    ok <- !firms %in% busy & colSums(is.na(Y[match(as.numeric(d), dates), , drop = FALSE])) == 0
    if (is.data.frame(controls)) ok <- ok & firms %in% controls$firm[controls$event_id == eid]
    which(ok)
  }
  list(
    Y = Y, dates = dates, eligible = eligible,
    event_dates = split(p$date[evt], p$event_id[evt])
  )
}

# min ||b - A w||^2 + pen ||w||^2 subject to w >= 0, by accelerated
# projected gradient (FISTA) on the Gram matrix; the problem is convex, so
# any stationary point is a global optimum. `project` swaps in another convex
# set, such as the L1 ball of the constrained lasso.
nnls_fista <- function(A, b, pen = 0, max_iter = 20000L, tol = 1e-8, project = function(w) pmax(0, w)) {
  G <- crossprod(A)
  diag(G) <- diag(G) + pen
  h <- as.vector(crossprod(A, b))
  # Lipschitz constant = largest eigenvalue of G, by power iteration.
  v <- rep(1, ncol(G))
  for (i in 1:100) v <- as.vector(G %*% v) / sqrt(sum(v^2))
  L <- sqrt(sum(v^2)) * 1.01
  w <- y <- numeric(ncol(G))
  t <- 1
  for (i in seq_len(max_iter)) {
    w_new <- project(y - (as.vector(G %*% y) - h) / L)
    t_new <- (1 + sqrt(1 + 4 * t^2)) / 2
    # Gradient-mapping restart (O'Donoghue and Candes 2015): drop momentum
    # when it points against the projected-gradient step.
    if (sum((y - w_new) * (w_new - w)) > 0) t_new <- 1
    y <- w_new + (t - 1) / t_new * (w_new - w)
    done <- max(abs(w_new - w)) <= tol * max(1, max(w_new))
    w <- w_new
    t <- t_new
    if (done) break
  }
  w
}

# min ||b - A w||^2 + pen ||w||^2 over the simplex by Frank-Wolfe, following
# synthdid::sc.weight.fw: 100 iterations, drop weights below max/4, then
# iterate until the objective (scaled by 1/nrow(A)) falls by less than the
# square of min_decrease.
simplex_ls <- function(A, b, pen = 0, min_decrease = 1e-5 * stats::sd(b),
                       max_iter = 10000L) {
  G <- crossprod(A)
  diag(G) <- diag(G) + pen
  h <- as.vector(crossprod(A, b))
  n <- nrow(A)
  bb <- sum(b^2)
  run <- function(w, iters, stop) {
    Gw <- as.vector(G %*% w)
    val <- (sum(w * Gw) - 2 * sum(h * w) + bb) / n
    for (i in seq_len(iters)) {
      g <- Gw - h
      j <- which.min(g)
      gd <- g[j] - sum(g * w)
      dgd <- G[j, j] - 2 * Gw[j] + sum(w * Gw)
      if (gd >= 0 || dgd <= 0) break
      s <- min(1, -gd / dgd)
      w <- (1 - s) * w
      w[j] <- w[j] + s
      Gw <- (1 - s) * Gw + s * G[, j]
      new <- (sum(w * Gw) - 2 * sum(h * w) + bb) / n
      if (stop && val - new <= min_decrease^2) break
      val <- new
    }
    w
  }
  w <- run(rep(1 / ncol(A), ncol(A)), 100L, stop = TRUE)
  w[w <= max(w) / 4] <- 0
  run(w / sum(w), max_iter, stop = TRUE)
}

# Exact least squares over the simplex with a ridge penalty, entered as
# augmented rows; synthdid's Frank-Wolfe (simplex_ls) stops early.
simplex_ridge <- function(A, b, pen = 0) {
  k <- ncol(A)
  if (pen > 0) {
    A <- rbind(A, sqrt(pen) * diag(k))
    b <- c(b, numeric(k))
  }
  simplex_wolfe(A, b)
}
