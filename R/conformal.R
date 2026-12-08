#' Conformal inference for event and synthetic-control effects
#'
#' The exact and robust conformal inference of Chernozhukov, Wuthrich and
#' Zhu (2021) for one treated unit: an event firm, the equal-weighted
#' portfolio of the event firms that share an event date, or the treated
#' unit of an [es_synth()] fit. It tests the sharp null that the effect on
#' each day of `window` equals `theta0` by permuting, over time, the
#' residuals of a control-firm counterfactual refitted with the null imposed,
#' and inverts the test into confidence intervals. It assumes nothing about
#' how events were assigned to firms, only that the treated unit's residuals
#' are exchangeable or stationary over time, and it works with a single
#' event day.
#'
#' @section Procedure:
#' The treated unit has \eqn{T_0} pre-event days (the estimation window of
#' `x`, or the periods before `treat_time` of an `es_synth` fit; days are
#' periods there) and \eqn{T_1} days in `window`, \eqn{T = T_0 + T_1}; days
#' between the two are not used. To test \eqn{H_0: \theta_t = \theta^0_t}
#' for the days in `window`:
#' 1. subtract \eqn{\theta^0_t} from the treated unit's outcomes in `window`;
#' 2. fit `model` on all \eqn{T} days, so that the counterfactual is
#'    estimated under the null, which is what makes the test exact;
#' 3. compute the residuals \eqn{\hat u_t} and
#'    \deqn{S_q(\hat u) = \Big(T_1^{-1/2} \sum_{t > T_0} |\hat u_t|^q\Big)^{1/q},}
#'    the largest \eqn{|\hat u_t|} in `window` for `q = Inf`;
#' 4. the p-value is the share of permutations \eqn{\pi} of the residuals,
#'    the identity included, with \eqn{S_q(\hat u_\pi) \ge S_q(\hat u)}.
#'
#' `permutation = "moving_block"` (default) uses the \eqn{T} cyclic shifts
#' \eqn{\pi_j(i) = i + j} modulo \eqn{T}, \eqn{j = 0, \dots, T - 1}, which
#' keep neighbouring days together; the smallest attainable p-value is
#' \eqn{1/T}. `"iid"` draws `n_perm` permutations at random, once per unit
#' (shared by every null tested), and \eqn{p = (1 + \#\{S_q(\hat u_\pi) \ge
#' S_q(\hat u)\}) / (n_{perm} + 1)}. With one day in `window` the \eqn{T}
#' distinct iid permutations are enumerated, which gives the moving-block
#' p-value.
#'
#' If the residuals are exchangeable the test is exact in finite samples with
#' either set of permutations, because every supported model treats the
#' \eqn{T} days symmetrically. Otherwise it is approximately valid, with an
#' error that vanishes as \eqn{T_0} grows, when the model is consistent or,
#' under misspecification, stable (Chernozhukov et al. 2021, Section 3):
#' moving blocks need stationary, weakly dependent residuals, iid
#' permutations iid ones. `q = 1` (default, robust to heavy tails) and
#' `q = 2` have power against effects that last several days, `q = Inf`
#' against a large effect on one day.
#'
#' The null is that the event shifts returns by \eqn{\theta^0_t} and changes
#' nothing else about the residuals. An event that raises volatility without
#' moving the mean also produces large residuals in `window`, so a rejection
#' can reflect event-induced variance; Chernozhukov et al. (2021) then read
#' the test as one of a structural break.
#'
#' @section Confidence intervals:
#' Given a grid `theta`, the test is inverted (Chernozhukov et al. 2021,
#' Algorithm 1) into
#' * an interval for a constant daily effect, \eqn{\theta_t = c} on every day
#'   of `window`: the values \eqn{c} with \eqn{p(c) > 1 - } `level`;
#' * pointwise intervals for each day's effect, each from the pre-event days
#'   and that day alone (\eqn{T_1 = 1}).
#'
#' Each is reported by the smallest and largest accepted grid value, so it is
#' as precise as the grid, and a warning flags intervals that reach the end
#' of the grid or accept none of it. Every grid value costs one refit per
#' interval, \eqn{(T_1 + 1)} times `length(theta)` refits per unit, so keep
#' the grid short with slow models. The point estimates are the gaps
#' between the treated unit and `model` fitted on the pre-event days alone:
#' the abnormal returns [es_fit()] gives with that model.
#'
#' @section Models and treated units:
#' `model` is a control-firm model of [es_control_models]: `"control"`,
#' `"did"` (the difference in differences of Chernozhukov et al. 2021,
#' Section 2.3.1), `"synth"` (default),
#' `es_model_synth(sum_to_one = TRUE)` (their canonical synthetic control,
#' equation 4), `"classo"` (their constrained lasso, equation 6),
#' `es_model_synth(negative = TRUE)` (penalised regression, Section 2.3.3) or
#' `"gsynth"` (a factor model, Section 2.3.4). Its
#' `controls` and `min_controls` choose each
#' event's clean controls as in [es_fit()]; an `es_synth` fit uses its donors
#' and outcome alone, not its predictors. `"sdid"` is not supported: its time
#' weights single out the event days, so it cannot be refitted symmetrically
#' over all of them.
#'
#' With `by = "cohort"` (default, as in [es_att()]) the event firms of each
#' event date form one equal-weighted portfolio, the extension to several
#' treated units of Chernozhukov et al. (2021, Appendix A.2); with
#' `by = "event"` each event is a unit. Each unit is tested on its own.
#'
#' @param x For `es_conformal()`: an `es_data` object (calendar layout) whose
#'   `returns` include control firms, or an [es_synth()] fit. For the
#'   methods: an `es_conformal` object.
#' @param model A control-firm model (name or `es_model`). Default
#'   `"synth"`.
#' @param window Days `c(start, end)` under test. For `es_data`, relative to
#'   the event and inside the event window; default its post-event part. For
#'   `es_synth`, post-treatment periods counted from 0 at `treat_time`;
#'   default all of them.
#' @param theta0 The effect under the null: one value for every day, or one
#'   per day of `window`. Default 0.
#' @param q Exponent of the statistic \eqn{S_q}: a number \eqn{\ge 1}, or
#'   `Inf`.
#' @param permutation `"moving_block"` or `"iid"`.
#' @param n_perm For `permutation = "iid"`: number of random permutations.
#' @param theta `NULL` (no intervals) or a grid of effect values to invert
#'   the test over, in the units of the outcome per day (decimal returns).
#' @param level Confidence level.
#' @param by For `es_data`: `"cohort"` or `"event"`.
#' @param seed Optional seed for the iid permutations; the global random
#'   state is restored.
#' @param object An `es_conformal` object.
#' @param what For `tidy()`: `"tests"` (one row per unit), `"path"` (one row
#'   per unit and day of `window`), `"curve"` (p-value of each constant
#'   effect in `theta`) or `"residuals"`.
#' @param type For `autoplot()`: `"path"` (daily effects with pointwise
#'   intervals), `"pvalue"` (the p-value curve) or `"residuals"` (residuals
#'   under the null).
#' @param units For `autoplot()`: units to show; default the first six.
#' @param ... Unused.
#' @return An object of class `es_conformal`, a list with
#' \describe{
#'   \item{tests}{one row per unit: `unit`, `n_treated` (firms in the
#'     portfolio), `n_controls`, `n_pre` (\eqn{T_0}), `n_post`
#'     (\eqn{T_1}), `n_perm` (permutations behind the p-value, the identity
#'     included), `estimate` (mean daily effect over `window`), `statistic`
#'     (\eqn{S_q} under the null), `p_value`, and `conf_low`, `conf_high`
#'     for a constant daily effect (`NA` without `theta`).}
#'   \item{path}{one row per unit and day of `window`: `unit`, `event_time`,
#'     `time` (date or period), `treated`, `counterfactual`, `estimate`
#'     (their difference), `theta0`, and pointwise `conf_low`, `conf_high`.}
#'   \item{curve}{`unit`, `theta` and `p_value` of a constant daily effect
#'     `theta`; `NULL` without `theta`.}
#'   \item{residuals}{`unit`, `event_time`, `time`, `post` (in `window`) and
#'     `residual`: the residuals under the null, to check that they look
#'     exchangeable.}
#'   \item{settings}{the arguments used.}
#' }
#' `tidy()` returns one of the tables with broom names (`term` for the
#' unit), `glance()` one row with `nobs` (units), the settings,
#' `mean_estimate` and `share_rejected` (share of units with
#' \eqn{p \le 1 - } `level`), and `autoplot()` a ggplot.
#' @references
#' Chernozhukov, V., Wuthrich, K., & Zhu, Y. (2021). An exact and robust
#' conformal inference method for counterfactual and synthetic controls.
#' *Journal of the American Statistical Association*, 116(536), 1849-1864.
#' \doi{10.1080/01621459.2021.1920957}
#' @family causal
#' @export
#' @examples
#' sim <- es_simulate_panel(n_firms = 60, seed = 1)
#' d <- es_data(sim$returns, sim$events,
#'   market = "mkt", event_window = c(-5, 5),
#'   quiet = TRUE
#' )
#' cf <- es_conformal(d, model = "did", window = c(0, 2), theta = seq(-0.06, 0.08, by = 0.005))
#' cf
#' tidy(cf, "path")
#' autoplot(cf, type = "pvalue")
#'
#' # one treated unit of a synthetic-control panel
#' set.seed(1)
#' panel <- expand.grid(unit = LETTERS[1:8], year = 1971:2015, stringsAsFactors = FALSE)
#' panel$y <- rnorm(nrow(panel)) + (panel$unit == "A" & panel$year >= 2011) * 3
#' sc <- es_synth(panel, "unit", "year", "y", treated = "A", treat_time = 2011, inference = "none")
#' es_conformal(sc, model = es_model_synth(sum_to_one = TRUE))
es_conformal <- function(x, model = "synth", window = NULL, theta0 = 0, q = 1,
                         permutation = c("moving_block", "iid"), n_perm = 9999L,
                         theta = NULL, level = 0.95, by = c("cohort", "event"), seed = NULL) {
  es_check(inherits(x, c("es_data", "es_synth")), "`x` must be an es_data or es_synth object.",
    fix = "Build it with es_data(returns, events, ...) or es_synth(...)."
  )
  model <- resolve_model(model)
  es_check(!is.null(model$control),
    sprintf("`model = \"%s\"` does not build its counterfactual from control firms.", model$name),
    type = "model", fix = "Use \"control\", \"did\", \"synth\", \"classo\" or \"gsynth\" (see ?es_control_models)."
  )
  es_check(model$name != "sdid",
    "SDID's time weights single out the event days, so it cannot be refitted symmetrically over all days.",
    type = "model", fix = "Use \"did\", \"classo\", or es_model_synth(intercept = TRUE, sum_to_one = TRUE)."
  )
  es_check(is.numeric(q) && length(q) == 1 && isTRUE(q >= 1), "`q` must be a number >= 1, or Inf.",
    fix = "Use `q = 1` (default), `q = 2` or `q = Inf`."
  )
  permutation <- match_choice(permutation, c("moving_block", "iid"), "permutation")
  n_perm <- check_count(n_perm, "n_perm", min = 99)
  check_level(level, "level")
  es_check(is.null(theta) || (is.numeric(theta) && length(theta) >= 2 && all(is.finite(theta))),
    "`theta` must be NULL or a grid of at least two effect values.",
    fix = "Use e.g. `theta = seq(-0.05, 0.05, by = 0.0025)`."
  )
  by <- match_choice(by, c("cohort", "event"), "by")
  tu <- if (inherits(x, "es_synth")) synth_unit(x, window) else event_units(x, model, window, by)
  n_post <- diff(tu$window) + 1L
  es_check(is.numeric(theta0) && length(theta0) %in% c(1, n_post) && all(is.finite(theta0)),
    sprintf("`theta0` must be one number, or %d: one per day of `window`.", n_post),
    fix = "Use e.g. `theta0 = 0`."
  )
  theta0 <- rep_len(theta0, n_post)
  if (!is.null(theta)) theta <- sort(unique(theta))
  alpha <- 1 - level
  res <- with_seed(seed, lapply(tu$units, function(u) {
    if (is.character(u)) {
      return(u)
    }
    tryCatch(conformal_unit(u, model$control, theta0, q, permutation, n_perm, theta, alpha),
      error = function(e) paste("model fit failed:", conditionMessage(e))
    )
  }))
  bad <- vapply(res, is.character, TRUE)
  if (all(bad)) {
    es_abort(sprintf("No treated unit can be tested: %s.", res[[1]]),
      type = "no_events", fix = "Add control firms, lower `min_controls`, or change `window` or `model`."
    )
  }
  if (any(bad)) {
    es_warn(sprintf(
      "Dropped %d of %d units: %s.", sum(bad), length(bad),
      fmt_vec(paste0(tu$labels[bad], " (", unlist(res[bad]), ")"), 3)
    ))
  }
  res <- res[!bad]
  tu$units <- tu$units[!bad]
  tu$labels <- tu$labels[!bad]
  tu$n_treated <- tu$n_treated[!bad]

  # Confidence set {theta: p > alpha}, reported by its extremes.
  hull <- function(p) if (any(p > alpha)) range(theta[p > alpha]) else c(NA_real_, NA_real_)
  if (!is.null(theta)) {
    curves <- c(lapply(res, `[[`, "curve"), if (n_post > 1) unlist(lapply(res, `[[`, "daily"), recursive = FALSE))
    edge <- vapply(curves, function(p) p[1] > alpha || p[length(p)] > alpha, TRUE)
    none <- vapply(curves, function(p) !any(p > alpha), TRUE)
    if (any(edge | none)) {
      es_warn(sprintf(
        "Of %d confidence intervals, %d reach the end of the `theta` grid and %d contain none of it; widen `theta`.",
        length(curves), sum(edge), sum(none)
      ), type = "grid")
    }
  }
  lab <- tu$labels
  const <- vapply(res, function(r) if (is.null(theta)) c(NA_real_, NA_real_) else hull(r$curve), numeric(2))
  tests <- tibble::tibble(
    unit = lab, n_treated = tu$n_treated,
    n_controls = vapply(tu$units, function(u) ncol(u$Y0), 1L),
    n_pre = vapply(tu$units, function(u) as.integer(u$n_pre), 1L), n_post = n_post,
    n_perm = vapply(res, `[[`, 1L, "n_perm"), estimate = vapply(res, function(r) mean(r$gap), 0),
    statistic = vapply(res, `[[`, 0, "statistic"), p_value = vapply(res, `[[`, 0, "p_value"),
    conf_low = const[1, ], conf_high = const[2, ]
  )
  path <- do.call(rbind, lapply(seq_along(res), function(i) {
    u <- tu$units[[i]]
    r <- res[[i]]
    post <- u$n_pre + seq_len(n_post)
    ci <- if (is.null(theta)) matrix(NA_real_, 2, n_post) else vapply(r$daily, hull, numeric(2))
    tibble::tibble(
      unit = lab[i], event_time = u$event_time[post], time = u$time[post], treated = u$y[post],
      counterfactual = u$y[post] - r$gap, estimate = r$gap, theta0 = theta0,
      conf_low = ci[1, ], conf_high = ci[2, ]
    )
  }))
  resids <- do.call(rbind, lapply(seq_along(res), function(i) {
    u <- tu$units[[i]]
    tibble::tibble(
      unit = lab[i], event_time = u$event_time, time = u$time,
      post = seq_along(u$y) > u$n_pre, residual = res[[i]]$residuals
    )
  }))
  curve <- if (!is.null(theta)) {
    tibble::tibble(
      unit = rep(lab, each = length(theta)), theta = rep(theta, length(lab)),
      p_value = unlist(lapply(res, `[[`, "curve"))
    )
  }
  structure(
    list(
      tests = tests, path = path, curve = curve, residuals = resids,
      settings = list(
        model = model$name, label = model$label, window = tu$window, by = tu$by, q = q,
        permutation = permutation, n_perm = n_perm, level = level, theta0 = theta0,
        theta = theta, seed = seed, source = if (inherits(x, "es_synth")) "es_synth" else "es_data"
      )
    ),
    class = "es_conformal"
  )
}

# Treated units of an es_data object: returns over the estimation window and
# `window`, and the clean controls' returns on those days.
event_units <- function(x, model, window, by) {
  es_check(!isTRUE(x$spec$per_event), "es_conformal() needs one window pair for all events.",
    type = "window",
    fix = "Build es_data() with `estimation_window` and `event_window` as c(start, end)."
  )
  window <- check_sub_window(window %||% default_window(x$spec, "bhar"), x$spec)
  tu <- list(data = x)
  if (by == "cohort") {
    ev <- x$events[x$events$status == "ok", , drop = FALSE]
    tu <- treated_units(
      x, by, ev$firm, ev$trading_date,
      x$events[!is.na(x$events$trading_date), c("firm", "trading_date")]
    )
  }
  d <- tu$data
  pool <- control_pool(d, model$control$controls)
  ok <- d$events[d$events$status == "ok", , drop = FALSE]
  min_c <- model$control$min_controls
  # A unit that cannot be tested is the reason why, as an event in es_fit().
  units <- lapply(ok$event_id, function(eid) {
    p <- d$panel[d$panel$event_id == eid, , drop = FALSE]
    p <- p[order(p$event_time), , drop = FALSE]
    pre <- p$window == "estimation" & !is.na(p$ret)
    post <- p$window == "event" & p$event_time >= window[1] & p$event_time <= window[2]
    if (sum(post) <= diff(window) || anyNA(p$ret[post])) {
      return("returns missing in `window`")
    }
    ctrl <- pool$eligible(eid)
    if (length(ctrl) < min_c) {
      return(sprintf("only %d clean control firms (min_controls = %d)", length(ctrl), min_c))
    }
    keep <- pre | post
    list(
      y = p$ret[keep], Y0 = pool$Y[match(as.numeric(p$date[keep]), pool$dates), ctrl, drop = FALSE],
      n_pre = sum(pre), time = p$date[keep], event_time = p$event_time[keep],
      market = p$market[keep], id = eid
    )
  })
  lab <- if (by == "cohort") ok$firm else ok$event_id
  list(
    units = units, labels = lab, window = window, by = by,
    n_treated = if (by == "cohort") unname(tu$n_s[lab]) else rep(1L, length(lab))
  )
}

# The treated unit of an es_synth fit and its donors, over the periods
# before `treat_time` and the post-treatment periods in `window`.
synth_unit <- function(x, window) {
  s <- x$settings
  p <- x$path
  n_pre <- sum(!p$post)
  et <- seq_len(nrow(p)) - n_pre - 1L
  last <- max(et)
  window <- check_window(window %||% c(0L, last), "window")
  es_check(window[1] >= 0 && window[2] <= last,
    sprintf("`window` must lie within c(0, %d), post-treatment periods counted from `treat_time`.", last),
    type = "window", fix = sprintf("Use e.g. `window = c(0, %d)`.", last)
  )
  keep <- !p$post | (et >= window[1] & et <= window[2])
  d <- s$data
  ids <- as.character(d[[s$unit]])
  i <- ids %in% s$donors
  Y0 <- matrix(NA_real_, nrow(p), length(s$donors), dimnames = list(NULL, s$donors))
  Y0[cbind(match(d[[s$time]][i], p$time), match(ids[i], s$donors))] <- d[[s$outcome]][i]
  list(
    units = list(list(
      y = p$treated[keep], Y0 = Y0[keep, , drop = FALSE], n_pre = n_pre,
      time = p$time[keep], event_time = et[keep]
    )),
    labels = x$treated, n_treated = 1L, window = window, by = NA_character_
  )
}

# One treated unit: the test of theta0, the point estimates and, given a
# grid, the p-values of a constant effect and of each day's effect.
conformal_unit <- function(u, fns, theta0, q, permutation, n_perm, grid, alpha) {
  n <- length(u$y)
  n_pre <- u$n_pre
  post <- seq(n_pre + 1L, n)
  # The market and event id let weighted control models (kernel, ebal) see
  # what es_fit() gives them.
  dat <- function(y, rows) list(ret = y, market = u$market[rows], event_id = u$id)
  # Residuals of the model refitted on every day, with the null imposed.
  resid <- function(y, rows = seq_len(n)) {
    fns$fit(dat(y, rows), u$Y0[rows, , drop = FALSE], u$Y0[0, , drop = FALSE])$residuals
  }
  null_y <- function(th) u$y - c(numeric(n_pre), th)
  f <- fns$fit(dat(u$y[-post], -post), u$Y0[-post, , drop = FALSE], u$Y0[post, , drop = FALSE])
  gap <- u$y[post] - fns$predict(f, u$Y0[post, , drop = FALSE], idx = seq_along(post))
  idx <- perm_index(n, n_pre, length(post), permutation, n_perm)
  e <- resid(null_y(theta0))
  out <- c(list(gap = gap, residuals = e, n_perm = nrow(idx)), conformal_p(e, idx, q))
  if (is.null(grid)) {
    return(out)
  }
  out$curve <- vapply(grid, function(th) conformal_p(resid(null_y(rep(th, length(post)))), idx, q)$p_value, 0)
  # Pointwise (Algorithm 1): the pre-event days and one event day, T1 = 1.
  one <- perm_index(n_pre + 1L, n_pre, 1L)
  out$daily <- if (length(post) == 1) {
    list(out$curve)
  } else {
    lapply(post, function(k) {
      rows <- c(seq_len(n_pre), k)
      vapply(grid, function(th) conformal_p(resid(u$y[rows] - c(numeric(n_pre), th), rows), one, q)$p_value, 0)
    })
  }
  out
}

# Permutations as rows of the residual indices they move into the n_post
# event-day slots, the identity first: the n cyclic shifts for moving blocks
# (with one event day also every distinct iid permutation), else n_perm draws.
# Only the event-day slots enter S, so a draw needs only those.
perm_index <- function(n, n_pre, n_post, permutation = "moving_block", n_perm = 0L) {
  if (permutation == "moving_block" || n_post == 1) {
    return(outer(seq_len(n) - 1L, n_pre + seq_len(n_post) - 1L, function(j, i) (i + j) %% n + 1L))
  }
  rbind(n_pre + seq_len(n_post), t(replicate(n_perm, sample.int(n, n_post))))
}

# S_q of every permutation, and the share at least as large as the identity's.
conformal_p <- function(u, idx, q) {
  A <- matrix(abs(u)[idx], nrow(idx))
  s <- if (is.infinite(q)) {
    A[cbind(seq_len(nrow(A)), max.col(A, "first"))]
  } else {
    (rowSums(A^q) / sqrt(ncol(A)))^(1 / q)
  }
  # Equal sums taken in another order differ by rounding: count them as ties.
  list(statistic = s[1], p_value = mean(s >= s[1] * (1 - 1e-10)))
}

#' @export
print.es_conformal <- function(x, ...) {
  s <- x$settings
  tb <- x$tests
  day <- if (s$source == "es_synth") "period" else "day"
  h0 <- if (all(s$theta0 == 0)) {
    "no effect"
  } else if (length(unique(s$theta0)) == 1) {
    sprintf("effect = %g", s$theta0[1])
  } else {
    "effect = theta0"
  }
  cat(sprintf(
    "<es_conformal> %s: %d treated unit%s%s\n", s$label, nrow(tb), plural(nrow(tb)),
    if (is.na(s$by)) "" else sprintf(" (%s level)", s$by)
  ))
  cat(sprintf(
    "  H0: %s on each %s of %s; S_%s statistic, %s\n", h0, day, window_label(s$window), format(s$q),
    if (s$permutation == "iid") sprintf("%d iid permutations", s$n_perm) else "moving-block permutations"
  ))
  cols <- c("unit", "estimate", "statistic", "p_value", if (!is.null(s$theta)) c("conf_low", "conf_high"))
  print(as.data.frame(utils::head(tb[cols], 10)), digits = 4, row.names = FALSE)
  if (nrow(tb) > 10) cat(sprintf("  (+%d more units)\n", nrow(tb) - 10))
  if (!is.null(s$theta)) {
    cat(sprintf(
      "  %.0f%% intervals for a constant effect per %s, by inverting the test over %d theta values\n",
      100 * s$level, day, length(s$theta)
    ))
  }
  cat("  Next: tidy(x), tidy(x, \"path\"), autoplot(x)\n")
  invisible(x)
}

#' @rdname es_conformal
#' @exportS3Method generics::tidy
tidy.es_conformal <- function(x, what = c("tests", "path", "curve", "residuals"), ...) {
  what <- match_choice(what, c("tests", "path", "curve", "residuals"), "what")
  es_check(what != "curve" || !is.null(x$curve), "`x` has no p-value curve.",
    fix = "Refit with a `theta` grid."
  )
  tb <- x[[what]]
  if (what == "tests") names(tb)[1] <- "term"
  as_broom(tb)
}

#' @rdname es_conformal
#' @exportS3Method generics::glance
glance.es_conformal <- function(x, ...) {
  s <- x$settings
  tibble::tibble(
    nobs = nrow(x$tests), model = s$model, by = s$by, window = window_label(s$window), q = s$q,
    permutation = s$permutation, level = s$level, mean_estimate = mean(x$tests$estimate),
    share_rejected = mean(x$tests$p_value <= 1 - s$level)
  )
}

#' @rdname es_conformal
#' @exportS3Method ggplot2::autoplot
autoplot.es_conformal <- function(object, type = c("path", "pvalue", "residuals"), units = NULL, ...) {
  type <- match_choice(type, c("path", "pvalue", "residuals"), "type")
  s <- object$settings
  es_check(type != "pvalue" || !is.null(object$curve), "`type = \"pvalue\"` needs a `theta` grid.",
    fix = "Refit with e.g. `theta = seq(-0.05, 0.05, by = 0.0025)`."
  )
  known <- object$tests$unit
  units <- units %||% utils::head(known, 6)
  es_check(all(units %in% known), sprintf("Unknown units: %s.", fmt_vec(setdiff(units, known))),
    fix = sprintf("Use units from `x$tests$unit`: %s.", fmt_vec(known))
  )
  pick <- function(tab) tab[tab$unit %in% units, , drop = FALSE]
  facet <- if (length(units) > 1) ggplot2::facet_wrap(ggplot2::vars(.data$unit), scales = "free_y")
  day <- if (s$source == "es_synth") "period" else "day"
  xlab <- if (s$source == "es_synth") "Periods since treatment" else "Trading days relative to event"
  title <- sprintf("Conformal inference: %s", s$label)
  one <- object$tests[object$tests$unit == units[1], ]
  test_sub <- sprintf(
    "S_%s, %s permutations; p = %s", format(s$q), sub("_", "-", s$permutation),
    if (length(units) == 1) format_p(one$p_value) else "see tidy(x)"
  )
  switch(type,
    path = {
      p <- pick(object$path)
      many <- diff(s$window) > 0
      ci <- ggplot2::aes(ymin = .data$conf_low, ymax = .data$conf_high)
      band <- if (is.null(s$theta)) {
        NULL
      } else if (many) {
        ggplot2::geom_ribbon(ci, alpha = 0.2, na.rm = TRUE)
      } else {
        ggplot2::geom_errorbar(ci, width = 0.2, na.rm = TRUE)
      }
      ggplot2::ggplot(p, ggplot2::aes(.data$event_time, .data$estimate)) +
        ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
        band +
        (if (many) ggplot2::geom_line()) +
        ggplot2::geom_point(size = 1) +
        facet +
        ggplot2::labs(
          x = xlab, y = "Effect (treated - counterfactual)", title = title,
          subtitle = paste0(test_sub, if (!is.null(s$theta)) sprintf("; %.0f%% pointwise intervals", 100 * s$level))
        )
    },
    pvalue = ggplot2::ggplot(pick(object$curve), ggplot2::aes(.data$theta, .data$p_value)) +
      ggplot2::geom_hline(yintercept = 1 - s$level, linetype = "dashed", colour = "grey50") +
      ggplot2::geom_vline(
        data = pick(object$tests), ggplot2::aes(xintercept = .data$estimate),
        colour = "#C44E52"
      ) +
      ggplot2::geom_line(colour = "#4C72B0") +
      ggplot2::geom_point(colour = "#4C72B0", size = 0.8) +
      facet +
      ggplot2::labs(
        x = sprintf("Constant effect per %s", day), y = "p-value", title = title,
        subtitle = sprintf(
          "The %.0f%% interval: where the p-value is above %g (dashed); red: estimate",
          100 * s$level, 1 - s$level
        )
      ),
    residuals = ggplot2::ggplot(pick(object$residuals), ggplot2::aes(.data$event_time, .data$residual,
      colour = .data$post
    )) +
      ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
      ggplot2::geom_point(size = 0.8) +
      ggplot2::scale_colour_manual(
        values = c(`FALSE` = "grey55", `TRUE` = "#C44E52"),
        labels = c(`FALSE` = "pre-event", `TRUE` = "window"), name = NULL
      ) +
      facet +
      ggplot2::labs(
        x = xlab, y = "Residual under the null", title = title,
        subtitle = "The test is exact if the residuals are exchangeable over time"
      )
  )
}
