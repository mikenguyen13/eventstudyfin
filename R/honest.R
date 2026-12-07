#' Sensitivity of an event study to violations of parallel trends
#'
#' `r lifecycle::badge("experimental")`
#'
#' Robust confidence sets of Rambachan and Roth (2023), computed with the
#' HonestDiD package. Write the event-study estimates relative to the
#' reference period as \eqn{\hat\beta = (\hat\beta_{pre}, \hat\beta_{post})}
#' and the bias from differential trends as \eqn{\delta}, so that
#' \eqn{\beta_{pre} = \delta_{pre}} and \eqn{\beta_{post} = \tau_{post} +
#' \delta_{post}}. The target is \eqn{\theta = l'\tau_{post}}. Rather than
#' assume \eqn{\delta_{post} = 0}, the post-treatment bias is bounded by
#' what the pre-treatment estimates reveal:
#'
#' * `type = "relative_magnitude"`, \eqn{\Delta^{RM}(\bar M)}: no change in
#'   \eqn{\delta} between consecutive post-treatment periods exceeds
#'   \eqn{\bar M} times the largest such change before treatment.
#'   \eqn{\bar M = 1} allows violations as large as the worst
#'   pre-treatment one.
#' * `type = "smoothness"`, \eqn{\Delta^{SD}(M)}: the slope of \eqn{\delta}
#'   changes by at most \eqn{M} between consecutive periods. \eqn{M = 0}
#'   allows only a linear trend extrapolated from the pre-treatment
#'   estimates.
#'
#' For each value in `m` the robust interval covers \eqn{\theta} with
#' probability at least `level` for every \eqn{\delta} in the set. The
#' breakdown value (Rambachan and Roth 2023) is the largest `m` up to which
#' every interval excludes zero: how large a violation of parallel trends
#' the conclusion survives. It is only as fine as the grid, a lower bound
#' when every interval on the grid excludes zero, and `NA` when the first
#' one already contains zero.
#'
#' @section Inputs:
#' `x` is an [es_panel()] event study or an [es_att()] path.
#'
#' * `es_panel`: the estimates and their covariance `vcov`, with the
#'   fit's reference period `base`; estimates before it are the
#'   pre-treatment ones and those after it (anticipation periods included)
#'   the post-treatment ones. Supported: `"dynamic"` (without `bin`), `"sun_abraham"`,
#'   `"stacked"`, `"callaway_santanna"` with `base_period = "universal"`
#'   (with `"varying"` the pre-treatment estimates are period-on-period
#'   changes, not measured from one reference period) and `"dcdh"` with
#'   bootstrap draws (`n_boot > 0`). Not `"twfe"` (no event times) or
#'   `"bjs"` (its pre-trend estimates come from a separate regression with
#'   no joint covariance).
#' * `es_att`: the daily ATT path needs `inference = "placebo"`; the
#'   covariance is that of the placebo paths. Abnormal returns have no
#'   reference day, so the path is measured from day `base` (default
#'   \eqn{-1}), as an event-study regression would: \eqn{\hat\theta_k -
#'   \hat\theta_{base}}. The target therefore differs from the
#'   [es_att()] estimate by any effect on day `base`. Clustered inference
#'   gives no covariance across days (with \eqn{G} event dates it has rank
#'   at most \eqn{G - 1}, usually less than the number of days).
#'
#' @param x An `es_panel` or `es_att` object (see Inputs).
#' @param type `"relative_magnitude"` (\eqn{\Delta^{RM}}) or `"smoothness"`
#'   (\eqn{\Delta^{SD}}).
#' @param m Grid of \eqn{\bar M} or \eqn{M} values. Default: HonestDiD's,
#'   `seq(0, 2, length.out = 10)` for relative magnitudes and ten values
#'   from 0 to an upper bound implied by the pre-treatment estimates for
#'   smoothness. Each value solves an optimization (FLCI) or a grid of
#'   linear programs and can take seconds; a short grid, or a smaller
#'   `gridPoints` for relative magnitudes, is faster.
#' @param target `"average"` (the mean effect over event times 0 and later)
#'   or a single post-treatment event time.
#' @param weights Instead of `target`, weights \eqn{l} on the
#'   post-treatment event times (all event times after the reference, in
#'   order); e.g. ones for a cumulative effect.
#' @param method Robust interval: `"FLCI"`, `"Conditional"`, `"C-F"` or
#'   `"C-LF"` (smoothness), `"Conditional"` or `"C-LF"` (relative
#'   magnitudes). Default: HonestDiD's, `"FLCI"` and `"C-LF"`.
#' @param level Confidence level.
#' @param base For `es_att` paths only: the reference day.
#' @param seed Seed for HonestDiD's simulated critical values (`"C-LF"`);
#'   the global random state is restored.
#' @param ... Passed to HonestDiD's `createSensitivityResults()` or
#'   `createSensitivityResults_relativeMagnitudes()`, e.g.
#'   `monotonicityDirection`, `biasDirection`, `bound` or `gridPoints`.
#' @return An object of class `es_honest`: a list with
#' \describe{
#'   \item{robust}{tibble by `m`: `conf_low`, `conf_high`, `method`,
#'     `delta` (HonestDiD's name of the restriction set).}
#'   \item{original}{one-row tibble: `estimate`, `std_error`, `conf_low`,
#'     `conf_high` under parallel trends.}
#'   \item{breakdown}{the largest `m` up to which every interval excludes
#'     zero.}
#'   \item{target}{tibble of post-treatment `rel_time` and `weight`.}
#'   \item{betahat, sigma}{the estimates and covariance passed to
#'     HonestDiD, named by event time.}
#'   \item{type, label, settings}{what was run.}
#' }
#' @references
#' Rambachan, A., & Roth, J. (2023). A more credible approach to parallel
#' trends. *Review of Economic Studies*, 90(5), 2555-2591.
#' \doi{10.1093/restud/rdad018}
#' @family causal
#' @export
#' @examplesIf requireNamespace("HonestDiD", quietly = TRUE)
#' set.seed(1)
#' panel <- expand.grid(unit = 1:90, year = 2001:2010)
#' first <- c(2005, 2007, NA)[panel$unit %% 3 + 1]
#' panel$first_treated <- first
#' e <- panel$year - first
#' panel$y <- panel$unit / 10 + 0.2 * panel$year +
#'   ifelse(!is.na(e) & e >= 0, 1, 0) + rnorm(nrow(panel))
#' sa <- es_panel(panel, "unit", "year", "y", "first_treated",
#'   method = "sun_abraham", leads = 3, lags = 2
#' )
#' # short grids of Mbar and of candidate effects keep the example fast
#' h <- es_honest(sa, m = c(0, 1), method = "Conditional", gridPoints = 20)
#' h
#' tidy(h)
#' autoplot(h)
es_honest <- function(x, type = c("relative_magnitude", "smoothness"), m = NULL,
                      target = "average", weights = NULL, method = NULL, level = 0.95,
                      base = NULL, seed = NULL, ...) {
  es_check(requireNamespace("HonestDiD", quietly = TRUE), "es_honest() needs the HonestDiD package.",
    type = "dependency", fix = "install.packages(\"HonestDiD\")"
  )
  type <- match_choice(type, c("relative_magnitude", "smoothness"), "type")
  check_level(level, "level")
  es_check(
    is.null(m) || (is.numeric(m) && length(m) > 0 && all(is.finite(m)) && all(m >= 0)),
    "`m` must be NULL or non-negative numbers.",
    fix = "Use e.g. `m = seq(0, 2, by = 0.5)`."
  )
  es_check(
    is.null(seed) || (is.numeric(seed) && length(seed) == 1 && is.finite(seed)),
    "`seed` must be NULL or a single number."
  )
  methods <- if (type == "smoothness") c("FLCI", "Conditional", "C-F", "C-LF") else c("Conditional", "C-LF")
  if (!is.null(method)) method <- match_choice(method, methods, "method")
  inp <- honest_inputs(x, base)
  rel <- inp$rel
  pre <- rel < inp$base
  post_rel <- rel[!pre]
  es_check(any(pre) && any(!pre),
    sprintf(
      "es_honest() needs estimates before and after the reference period (%d); event times run %d to %d.",
      inp$base, min(rel), max(rel)
    ),
    fix = "Estimate more leads (e.g. `leads = 3`) or event days before the reference."
  )
  l <- honest_weights(post_rel, target, weights)

  args <- list(
    betahat = inp$beta, sigma = inp$sigma, numPrePeriods = sum(pre),
    numPostPeriods = sum(!pre), l_vec = l, alpha = 1 - level, seed = seed %||% 0, ...
  )
  args[[if (type == "smoothness") "Mvec" else "Mbarvec"]] <- m
  if (!is.null(method)) args$method <- method
  fun <- if (type == "smoothness") {
    HonestDiD::createSensitivityResults
  } else {
    HonestDiD::createSensitivityResults_relativeMagnitudes
  }
  # HonestDiD calls set.seed() itself
  res <- with_seed(seed %||% 0, do.call(fun, args))
  m <- res[[if (type == "smoothness") "M" else "Mbar"]]
  robust <- tibble::tibble(
    m = m, conf_low = res$lb, conf_high = res$ub, method = res$method,
    delta = res$Delta
  )[order(m), ]
  est <- sum(l * inp$beta[!pre])
  se <- sqrt(drop(l %*% inp$sigma[!pre, !pre, drop = FALSE] %*% l))
  q <- stats::qnorm(1 - (1 - level) / 2)
  covers <- robust$conf_low <= 0 & robust$conf_high >= 0
  first <- match(TRUE, covers[order(robust$m)])
  structure(list(
    robust = robust,
    original = tibble::tibble(estimate = est, std_error = se, conf_low = est - q * se, conf_high = est + q * se),
    breakdown = if (is.na(first)) max(robust$m) else if (first > 1) sort(robust$m)[first - 1] else NA_real_,
    target = tibble::tibble(rel_time = as.integer(post_rel), weight = l),
    betahat = stats::setNames(inp$beta, rel),
    sigma = matrix(inp$sigma, length(rel), dimnames = list(rel, rel)),
    type = type, label = honest_label(post_rel, l, weights),
    settings = list(
      source = inp$source, base = inp$base, level = level, method = robust$method[1],
      n_pre = sum(pre), n_post = sum(!pre), seed = seed
    )
  ), class = "es_honest")
}

# Estimates relative to the reference period (`rel`, `beta`), their
# covariance and the reference period itself.
honest_inputs <- function(x, base) {
  if (inherits(x, "es_att")) {
    return(honest_inputs_att(x, base))
  }
  es_check(inherits(x, "es_panel"), "`x` must be an es_panel or es_att object.",
    fix = "Pass the result of es_panel() or es_att()."
  )
  es_check(is.null(base), "`base` applies to es_att() paths; an es_panel fit has its own reference period.",
    fix = "Drop `base`, or refit es_panel() with the reference period you want."
  )
  how <- "Use `method = \"sun_abraham\"`, `\"stacked\"`, `\"dynamic\"` or `\"callaway_santanna\"`."
  es_check(x$method != "twfe", "Static TWFE has no event-time estimates.", fix = how)
  es_check(x$method != "bjs",
    "The imputation pre-trend estimates come from a separate regression, with no covariance with the effects.",
    fix = how
  )
  es_check(x$method != "callaway_santanna" || x$settings$base_period == "universal",
    "With `base_period = \"varying\"` the pre-treatment estimates are period-on-period changes.",
    fix = "Refit es_panel() with `base_period = \"universal\"`."
  )
  es_check(!(x$method == "dynamic" && isTRUE(x$settings$bin)),
    "With `bin = TRUE` the end points pool several event times, not one period each.",
    fix = "Refit es_panel() with `bin = FALSE`."
  )
  e <- x$estimates
  b <- x$settings$base
  k <- e$rel_time != b
  V <- x$vcov[k, k, drop = FALSE]
  es_check(!anyNA(V) && !anyNA(e$estimate[k]), "The event-study estimates have no full covariance matrix.",
    fix = if (x$method == "dcdh") "Refit with `n_boot > 0`." else "Check `x$vcov`."
  )
  es_check(all(diff(sort(unique(c(e$rel_time, b)))) == 1),
    "es_honest() needs consecutive event times, but some are missing from the estimates.",
    fix = "Check that every event time in the window is estimated."
  )
  list(
    rel = e$rel_time[k], beta = e$estimate[k], sigma = unname(V), base = b,
    source = sprintf("%s (es_panel)", x$label)
  )
}

honest_inputs_att <- function(x, base) {
  es_check(!is.null(x$placebo),
    "es_honest() needs the placebo draws of an es_att() path for the covariance across days.",
    fix = "Refit with es_att(..., inference = \"placebo\")."
  )
  base <- base %||% -1L
  es_check(
    is.numeric(base) && length(base) == 1 && is.finite(base) && base <= -1 && abs(base - round(base)) < 1e-8,
    "`base` must be a negative whole number (the reference day before the event).",
    fix = "Use e.g. `base = -1`, the day before the event."
  )
  days <- x$path$event_time
  es_check(base %in% days, sprintf("Day %d (`base`) is not in the event window.", base),
    fix = sprintf("Use a day from %d to -1.", min(days))
  )
  D <- x$placebo[stats::complete.cases(x$placebo), , drop = FALSE]
  es_check(nrow(D) > length(days),
    sprintf("%d complete placebo draws cannot estimate the covariance of a %d-day path.", nrow(D), length(days)),
    fix = sprintf("Refit es_att() with `n_placebo` well above %d.", length(days))
  )
  # contrasts with the reference day
  L <- diag(length(days))[days != base, , drop = FALSE]
  L[, days == base] <- -1
  list(
    rel = days[days != base], beta = drop(L %*% x$path$att),
    sigma = L %*% stats::cov(D) %*% t(L), base = base,
    source = sprintf("%s ATT path (es_att) measured from the reference day", x$fit$model$label)
  )
}

honest_weights <- function(post, target, weights) {
  if (!is.null(weights)) {
    es_check(identical(target, "average"), "Give `target` or `weights`, not both.",
      fix = "Drop `target` when passing `weights`."
    )
    es_check(is.numeric(weights) && length(weights) == length(post) && all(is.finite(weights)) && any(weights != 0),
      sprintf(
        "`weights` must be %d finite numbers, one per event time after the reference (%s), not all zero.",
        length(post), paste(post, collapse = ", ")
      ),
      fix = sprintf("Use e.g. `weights = rep(1, %d)` for the cumulative effect.", length(post))
    )
    return(as.numeric(weights))
  }
  if (identical(target, "average")) {
    es_check(any(post >= 0), "No estimate at event time 0 or later.", fix = "Estimate `lags >= 0`.")
    return((post >= 0) / sum(post >= 0))
  }
  es_check(is.numeric(target) && length(target) == 1 && target %in% post,
    "`target` must be \"average\" or one post-treatment event time.",
    fix = sprintf("Use one of %s.", fmt_vec(post, 10))
  )
  as.numeric(post == target)
}

honest_label <- function(post, l, weights) {
  if (!is.null(weights)) {
    return("weighted effect")
  }
  e <- post[l > 0]
  if (length(e) == 1) {
    return(sprintf("effect at event time %d", e))
  }
  sprintf("average effect at event times %d to %d", min(e), max(e))
}

#' @export
print.es_honest <- function(x, ...) {
  s <- x$settings
  rm <- x$type == "relative_magnitude"
  sym <- if (rm) "Mbar" else "M"
  o <- x$original
  cat(sprintf(
    "<es_honest> Rambachan-Roth sensitivity: %s (%s), %s intervals\n",
    if (rm) "relative magnitudes" else "smoothness", x$robust$delta[1], s$method
  ))
  cat(sprintf(
    "  %s; reference period %d, %d pre- and %d post-treatment estimates\n",
    s$source, s$base, s$n_pre, s$n_post
  ))
  cat(sprintf(
    "  Target: %s = %.4g (SE %.4g); %.0f%% CI %.4g to %.4g under parallel trends\n",
    x$label, o$estimate, o$std_error, 100 * s$level, o$conf_low, o$conf_high
  ))
  cat(if (is.na(x$breakdown)) {
    sprintf("  Breakdown: the robust interval includes 0 already at %s = %.3g\n", sym, min(x$robust$m))
  } else {
    sprintf(
      "  Breakdown: the robust interval excludes 0 up to %s = %.3g%s\n", sym, x$breakdown,
      if (x$breakdown == max(x$robust$m)) " (the end of the grid)" else ""
    )
  })
  r <- as.data.frame(x$robust[c("m", "conf_low", "conf_high")])
  names(r)[1] <- sym
  print(r, digits = 3, row.names = FALSE)
  cat("  Next: tidy(x), glance(x), autoplot(x)\n")
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_honest <- function(x, ...) {
  r <- x$robust
  o <- x$original
  sym <- if (x$type == "relative_magnitude") "Mbar" else "M"
  tibble::tibble(
    term = c("original", sprintf("%s=%s", sym, format(r$m, digits = 3))), m = c(NA, r$m),
    estimate = o$estimate, std.error = c(o$std_error, rep(NA, nrow(r))),
    conf.low = c(o$conf_low, r$conf_low), conf.high = c(o$conf_high, r$conf_high),
    method = c("Original", r$method), delta = c(NA, r$delta)
  )
}

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_honest <- function(x, ...) {
  o <- x$original
  tibble::tibble(
    type = x$type, delta = x$robust$delta[1], method = x$settings$method, estimate = o$estimate,
    std.error = o$std_error, conf.low = o$conf_low, conf.high = o$conf_high,
    breakdown = x$breakdown, n_pre = x$settings$n_pre, n_post = x$settings$n_post,
    conf.level = x$settings$level
  )
}

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_honest <- function(object, ...) {
  r <- object$robust
  o <- object$original
  # the original interval sits one grid step left of the smallest m, as in HonestDiD
  gap <- if (nrow(r) > 1) min(diff(r$m)) else max(r$m, 1)
  d <- data.frame(
    m = c(min(r$m) - gap, r$m), conf_low = c(o$conf_low, r$conf_low),
    conf_high = c(o$conf_high, r$conf_high), method = c("Original", r$method)
  )
  d$method <- factor(d$method, unique(d$method))
  ggplot2::ggplot(d, ggplot2::aes(.data$m, ymin = .data$conf_low, ymax = .data$conf_high, colour = .data$method)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
    ggplot2::geom_errorbar(width = gap / 2, linewidth = 0.8) +
    ggplot2::scale_x_continuous(breaks = d$m, labels = c("Original", format(r$m, digits = 3))) +
    ggplot2::scale_colour_manual(values = c("#4C72B0", "#C44E52")) +
    ggplot2::labs(
      x = if (object$type == "relative_magnitude") quote(bar(M)) else "M",
      y = sprintf("%.0f%% confidence interval", 100 * object$settings$level), colour = NULL,
      title = sprintf(
        "Sensitivity to parallel-trends violations (%s)",
        if (object$type == "relative_magnitude") "relative magnitudes" else "smoothness"
      ),
      subtitle = sprintf(
        "%s%s", object$label,
        if (is.na(object$breakdown)) "" else sprintf("; breakdown value %.3g", object$breakdown)
      )
    )
}
