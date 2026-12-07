#' Response of market prices to announcement news
#'
#' `r lifecycle::badge("experimental")`
#'
#' Market-wide announcement studies regress the move of an asset over the
#' announcement window on a measure of the news by OLS, as the `surprise`
#' regression of [es_market_event()] does. That slope is biased when other
#' news lands in the same window or the news measure is noisy. This function
#' compares announcement windows with comparable windows without an
#' announcement (control windows) and estimates the response by one of two
#' methods, each reported next to the OLS event-study slope.
#'
#' @section Rigobon and Sack (2004):
#' `method = "rigobon_sack"` identifies the response from the rise in the
#' variance of policy news on announcement dates. With \eqn{x} the change of
#' the policy indicator (`surprise`, a column of `data` observed on every
#' date) and \eqn{y} the outcome, both summed over `window`, and \eqn{E} and
#' \eqn{C} the event and control windows,
#' \deqn{\hat\beta = \frac{\mathrm{Cov}_E(x, y) - \mathrm{Cov}_C(x, y)}
#'   {\mathrm{Var}_E(x) - \mathrm{Var}_C(x)},}
#' consistent if the variance of the policy shock rises on event dates while
#' the variances of the other shocks (common news, asset-specific noise) and
#' the coefficients stay the same. It equals the IV regression of \eqn{y} on
#' \eqn{x} with separate intercepts for event and control windows and
#' instrument \eqn{+x} on event and \eqn{-x} on control windows, each
#' centred and divided by its number of windows minus one.
#'
#' Inference follows the paper: the standard error and percentile interval
#' come from a bootstrap that resamples event and control windows separately
#' (`n_boot` draws); `p_value` is twice the smaller share of draws on either
#' side of zero, so it agrees with the interval. `diagnostics` adds:
#' * `iv_std_error`: the heteroskedasticity-robust IV standard error.
#' * `variance_ratio`, `variance_p_value`, `variance_p_boot`: the variance of
#'   \eqn{x} on event over control windows, with the one-sided F test and
#'   the bootstrap p-value (share of draws without a rise) of the identifying
#'   condition \eqn{\mathrm{Var}_E(x) > \mathrm{Var}_C(x)}.
#' * `effective_f`: robust first-stage F of the IV regression (Montiel Olea
#'   and Pflueger 2013); below about 10 the instrument is weak, the estimate
#'   has fat tails and the bootstrap interval is wide.
#' * `ar_p_value`: Anderson-Rubin test of a zero response, valid however weak
#'   the identification.
#' * `difference`, `difference_std_error`, `difference_p_value`: the
#'   heteroskedasticity-based minus the OLS estimate, bootstrapped from the
#'   same draws; the counterpart of the paper's test of the event-study
#'   assumptions.
#'
#' The paper's baseline control windows are the days just before each
#' announcement (the default), which share the day-of-week pattern and keep
#' the two samples equally large; its robustness checks use the five days
#' before (`control = -(1:5)`).
#'
#' @section Gurkaynak, Kisacikoglu and Wright (2020):
#' `method = "gkw"` treats the measured surprise (`surprise`, a column of
#' `events`, zero in control windows) as one part of the news and the rest
#' as an unobserved factor present only in announcement windows. For the
#' outcomes \eqn{y_t} (a vector) in every event and control window,
#' \deqn{y_t = \mu + \delta d_t + \beta s_t + \gamma d_t f_t + e_t,}
#' with \eqn{d_t = 1} in event windows, \eqn{f_t \sim N(0, 1)} the unmeasured
#' news and \eqn{e_t \sim N(0, \Sigma)}, \eqn{\Sigma} diagonal. \eqn{\beta}
#' is identified as in an OLS event study and the loadings \eqn{\gamma}
#' through heteroskedasticity, both by maximum likelihood (EM algorithm,
#' Dempster, Laird and Rubin 1977). Standard errors are quasi-maximum
#' likelihood (sandwich) errors, robust to fat tails; with a surprise from
#' `events` those of \eqn{\beta} are the HC0 OLS errors. `diagnostics` splits
#' the event-window variance of each outcome into the shares of the measured
#' surprise, the unmeasured news and noise; `news` holds the posterior mean
#' of \eqn{f_t} for each event (the sign of \eqn{\gamma} and \eqn{f_t} is set
#' so the loadings sum to a positive number). By default every window of
#' `data` that does not overlap an event window is a control window, as in
#' the paper. A surprise taken from `data` instead enters every window.
#'
#' @param data Date-level data frame with `date`, the outcome column(s) and,
#'   for `"rigobon_sack"`, the policy indicator.
#' @param events Event dates: a Date vector, or a data frame with
#'   `event_date` (and `surprise` for `"gkw"`). Events on non-trading dates
#'   move to the next date in `data`.
#' @param outcome Outcome column(s) of `data`, e.g. index returns or yield
#'   changes.
#' @param surprise The news measure: for `"rigobon_sack"` a column of `data`
#'   with the change of a policy indicator (e.g. a futures rate) on every
#'   date; for `"gkw"` a column of `events` with the measured surprise (or of
#'   `data`, summed over each window).
#' @param date,event_date Column names.
#' @param method `"rigobon_sack"` (default) or `"gkw"`.
#' @param window Days `c(start, end)` around each event (and control) date
#'   over which outcomes and the policy indicator are summed.
#' @param control Control windows: a vector of whole-number offsets in
#'   trading days from each event date (default for `"rigobon_sack"`: the
#'   window just before the event window, `-1` for one-day windows), a vector
#'   of control dates, or `"all"` (default for `"gkw"`): every date whose
#'   window does not overlap an event window, thinned so control windows do
#'   not overlap each other. Control windows overlapping an event window are
#'   dropped.
#' @param n_boot Bootstrap draws (`"rigobon_sack"`).
#' @param level Confidence level of the intervals.
#' @param seed Seed for the bootstrap (restored afterwards); `NULL` uses the
#'   current random-number stream.
#'
#' @return An object of class `es_market_response` with
#'   * `estimates`: per outcome, the response by `method` and by OLS on the
#'     event windows (HC1 errors): `outcome`, `estimator`, `term`
#'     (`"surprise"`, and `"news"` for the GKW loading \eqn{\gamma}),
#'     `estimate`, `std_error`, `statistic`, `p_value`, `conf_low`,
#'     `conf_high`;
#'   * `diagnostics`: per outcome, the sample sizes and the identification
#'     checks described above (for `"gkw"` also `log_lik`, `iterations`,
#'     `converged`);
#'   * `windows`: the date, type (`"event"` or `"control"`) and surprise of
#'     each window;
#'   * `draws` (`"rigobon_sack"`): per outcome, the bootstrap draws of both
#'     estimators; `news` (`"gkw"`): per event, `surprise`, `news` and
#'     `news_sd`.
#'
#'   `tidy()` returns `estimates`, `glance()` `diagnostics`.
#'
#' @references
#' Anderson, T. W., & Rubin, H. (1949). Estimation of the parameters of a
#' single equation in a complete system of stochastic equations. *Annals of
#' Mathematical Statistics*, 20(1), 46-63.
#'
#' Dempster, A. P., Laird, N. M., & Rubin, D. B. (1977). Maximum likelihood
#' from incomplete data via the EM algorithm. *Journal of the Royal
#' Statistical Society: Series B*, 39(1), 1-38.
#'
#' Gurkaynak, R. S., Kisacikoglu, B., & Wright, J. H. (2020). Missing events
#' in event studies: Identifying the effects of partially measured news
#' surprises. *American Economic Review*, 110(12), 3871-3912.
#' \doi{10.1257/aer.20181470}
#'
#' Montiel Olea, J. L., & Pflueger, C. (2013). A robust test for weak
#' instruments. *Journal of Business & Economic Statistics*, 31(3), 358-369.
#'
#' Rigobon, R. (2003). Identification through heteroskedasticity. *Review of
#' Economics and Statistics*, 85(4), 777-792.
#'
#' Rigobon, R., & Sack, B. (2004). The impact of monetary policy on asset
#' prices. *Journal of Monetary Economics*, 51(8), 1553-1575.
#' \doi{10.1016/j.jmoneco.2004.02.004}
#' @seealso [es_market_event()] for announcement-day dummies and the OLS
#'   surprise regression.
#' @family analyses
#' @export
#' @examples
#' # Policy news is four times as volatile on announcement days; other news
#' # (z) moves the policy rate and the index every day, biasing OLS.
#' set.seed(1)
#' days <- seq(as.Date("2015-01-01"), by = "day", length.out = 1500)
#' fomc <- days[seq(20, 1500, by = 10)]
#' on <- days %in% fomc
#' z <- rnorm(1500, 0, 2)
#' rate <- z + rnorm(1500, 0, ifelse(on, 3, 1))
#' mkt <- data.frame(date = days, rate = rate, index = -2 * rate + z + rnorm(1500))
#' rs <- es_market_response(mkt, fomc, "index", "rate", n_boot = 199, seed = 1)
#' rs
#' tidy(rs)
#'
#' # Measured surprise plus unmeasured news in the same release
#' ev <- data.frame(event_date = fomc, surprise = rnorm(length(fomc)))
#' f <- rnorm(length(fomc))
#' y <- matrix(rnorm(1500 * 3), ncol = 3)
#' y[on, ] <- y[on, ] + ev$surprise %o% c(1, 0.5, 0.2) + f %o% c(2, 1.5, 1)
#' bonds <- data.frame(date = days, y2 = y[, 1], y5 = y[, 2], y10 = y[, 3])
#' gkw <- es_market_response(bonds, ev, c("y2", "y5", "y10"), "surprise", method = "gkw")
#' gkw
#' glance(gkw)
es_market_response <- function(data, events, outcome, surprise, date = "date", event_date = "event_date",
                               method = c("rigobon_sack", "gkw"), window = c(0L, 0L), control = NULL,
                               n_boot = 999L, level = 0.95, seed = NULL) {
  method <- match_choice(method, c("rigobon_sack", "gkw"), "method")
  check_data_frame(data, "data")
  for (a in c("date", "event_date", "surprise")) check_string(get(a), a)
  es_check(is.character(outcome) && length(outcome) >= 1, "`outcome` must name column(s) of `data`.")
  check_columns(data, c(date = date, arg_cols(outcome, "outcome")), "data")
  for (o in outcome) check_numeric_col(data[[o]], o, "outcome")
  window <- check_window(window, "window")
  n_boot <- check_count(n_boot, "n_boot", min = 99)
  check_level(level)
  if (!is.data.frame(events)) {
    events <- stats::setNames(data.frame(as_date_strict(events, "events", "events")), event_date)
  }
  check_columns(events, c(event_date = event_date), "events")
  from_events <- method == "gkw" && surprise %in% names(events)
  if (method == "rigobon_sack") {
    es_check(surprise %in% names(data),
      sprintf("`surprise = \"%s\"` must be a column of `data`: Rigobon-Sack needs it on control dates too.", surprise),
      type = "missing_column",
      fix = paste(
        "Put the daily change of the policy indicator (e.g. a futures rate) in `data`;",
        "for a surprise measured only on event dates use `method = \"gkw\"`."
      )
    )
  } else if (!from_events) {
    check_columns(data, c(surprise = surprise), "data")
  }
  src <- if (from_events) events[[surprise]] else data[[surprise]]
  check_numeric_col(src, surprise, "surprise")

  dts <- as_date_strict(data[[date]], date, "date")
  es_check(!anyDuplicated(dts), "`data` must have one row per date.",
    type = "duplicate",
    fix = "Aggregate to one market-level observation per date."
  )
  o <- order(dts)
  data <- data[o, , drop = FALSE]
  dts <- dts[o]
  n <- length(dts)
  rows <- date_rows(dts, as_date_strict(events[[event_date]], event_date, "event_date"))
  ok <- !is.na(rows) & rows + window[1] >= 1 & rows + window[2] <= n
  es_check(any(ok), "No event window falls inside the dates of `data`.", type = "no_events")
  rows <- rows[ok]
  es_check(!anyDuplicated(rows), "Two events fall on the same trading date.",
    type = "duplicate",
    fix = "Combine them into one event, or drop one."
  )
  ctrl <- control_rows(control %||% if (method == "gkw") "all" else -diff(window) - 1L, rows, dts, window)
  es_check(length(ctrl) >= 3, sprintf("Only %d control window%s.", length(ctrl), plural(length(ctrl))),
    type = "no_events",
    fix = "Control windows must lie inside `data` and not overlap event windows; widen `data` or change `control`."
  )

  ks <- seq(window[1], window[2])
  wsum <- function(v, r) rowSums(matrix(v[outer(r, ks, "+")], nrow = length(r)))
  ye <- do.call(cbind, lapply(stats::setNames(outcome, outcome), function(y) wsum(data[[y]], rows)))
  yc <- do.call(cbind, lapply(stats::setNames(outcome, outcome), function(y) wsum(data[[y]], ctrl)))
  xe <- if (from_events) src[ok] else wsum(src, rows)
  xc <- if (from_events) rep(0, length(ctrl)) else wsum(src, ctrl)

  fit <- if (method == "rigobon_sack") {
    with_seed(seed, rs_fit(xe, ye, xc, yc, n_boot, level))
  } else {
    gkw_fit(xe, ye, xc, yc, level, dts[rows])
  }
  structure(
    c(fit, list(
      windows = tibble::tibble(
        date = dts[c(rows, ctrl)], type = rep(c("event", "control"), c(length(rows), length(ctrl))),
        surprise = c(xe, xc)
      ),
      method = method, window = window, level = level, n_boot = if (method == "rigobon_sack") n_boot
    )),
    class = "es_market_response"
  )
}

# Row of the sorted dates `dts` holding each date in `x`, or the next date
# after it; NA past the end.
date_rows <- function(dts, x) {
  i <- findInterval(as.numeric(x) - 0.5, as.numeric(dts)) + 1L
  i[i > length(dts)] <- NA
  i
}

# Anchor rows of the control windows: inside the data and clear of every
# event window.
control_rows <- function(control, rows, dts, window) {
  n <- length(dts)
  L <- diff(window) + 1L
  busy <- logical(n)
  at <- outer(rows, seq(window[1], window[2]), "+")
  busy[at] <- TRUE
  cb <- c(0L, cumsum(busy))
  clear <- function(r) {
    a <- r + window[1]
    b <- r + window[2]
    ok <- !is.na(r) & a >= 1 & b <= n
    ok[ok] <- cb[b[ok] + 1L] == cb[a[ok]]
    ok
  }
  if (identical(control, "all")) {
    cand <- which(clear(seq_len(n)))
    keep <- logical(length(cand))
    last <- -Inf
    for (i in seq_along(cand)) {
      if (cand[i] >= last + L) {
        keep[i] <- TRUE
        last <- cand[i]
      }
    }
    return(cand[keep])
  }
  r <- if (is.numeric(control)) {
    whole <- all(is.finite(control)) && all(abs(control - round(control)) < 1e-8)
    es_check(length(control) > 0 && whole && all(control != 0),
      "`control` offsets must be non-zero whole numbers of trading days.",
      fix = "Use e.g. `control = -1` (the day before) or `control = -(1:5)` (the week before)."
    )
    as.vector(outer(rows, as.integer(round(control)), "+"))
  } else {
    es_check(inherits(control, "Date") || is.character(control),
      "`control` must be offsets, control dates or \"all\".",
      fix = "Use e.g. `control = -1`, a Date vector, or `control = \"all\"`."
    )
    date_rows(dts, as_date_strict(control, "control", "control"))
  }
  r <- sort(unique(r[!is.na(r)]))
  r[clear(r)]
}

# Rigobon-Sack for each outcome on its complete windows. Runs inside
# with_seed().
rs_fit <- function(xe, ye, xc, yc, n_boot, level) {
  res <- lapply(colnames(ye), function(y) {
    ue <- !is.na(xe) & !is.na(ye[, y])
    uc <- !is.na(xc) & !is.na(yc[, y])
    r <- rs_one(xe[ue], ye[ue, y], xc[uc], yc[uc, y], n_boot, level)
    r$estimates <- cbind(outcome = y, r$estimates)
    r$diagnostics <- cbind(outcome = y, r$diagnostics)
    r
  })
  list(
    estimates = tibble::as_tibble(do.call(rbind, lapply(res, `[[`, "estimates"))),
    diagnostics = tibble::as_tibble(do.call(rbind, lapply(res, `[[`, "diagnostics"))),
    draws = stats::setNames(lapply(res, `[[`, "draws"), colnames(ye))
  )
}

rs_one <- function(xe, ye, xc, yc, n_boot, level) {
  ne <- length(xe)
  nc <- length(xc)
  es_check(ne >= 3 && nc >= 3, "Rigobon-Sack needs at least 3 event and 3 control windows with data.",
    type = "no_events", fix = "Check for missing outcome or policy data."
  )
  # Centring within each sample gives the two windows their own intercepts;
  # dividing the instrument by n - 1 turns cross-products into sample
  # (co)variances, so the IV slope is the closed form.
  xt <- c(xe - mean(xe), xc - mean(xc))
  yt <- c(ye - mean(ye), yc - mean(yc))
  w <- xt * rep(c(1 / (ne - 1), -1 / (nc - 1)), c(ne, nc))
  est <- sum(w * yt) / sum(w * xt)
  # robust variance of a slope sum(w * v) / den, HC1-scaled for the two
  # intercepts and the slope
  hc <- (ne + nc) / (ne + nc - 3)
  rvar <- function(u, den) hc * sum(w^2 * u^2) / den^2
  pi1 <- sum(w * xt) / sum(w^2)
  rho <- sum(w * yt) / sum(w^2)

  draws <- rs_boot(xe, ye, xc, yc, n_boot)
  d <- draws[is.finite(draws[, "rigobon_sack"]), , drop = FALSE]
  a <- (1 - level) / 2
  b_se <- stats::sd(d[, "rigobon_sack"])
  diff_draws <- d[, "rigobon_sack"] - d[, "ols"]
  ols <- ols_row(xe, ye, level)
  ratio <- stats::var(xe) / stats::var(xc)
  list(
    estimates = rbind(
      data.frame(
        estimator = "rigobon_sack", term = "surprise", estimate = est, std_error = b_se,
        statistic = est / b_se, p_value = boot_p2(d[, "rigobon_sack"]),
        conf_low = stats::quantile(d[, "rigobon_sack"], a, names = FALSE),
        conf_high = stats::quantile(d[, "rigobon_sack"], 1 - a, names = FALSE)
      ),
      ols
    ),
    diagnostics = data.frame(
      n_events = ne, n_control = nc, var_event = stats::var(xe), var_control = stats::var(xc),
      variance_ratio = ratio, variance_p_value = stats::pf(ratio, ne - 1, nc - 1, lower.tail = FALSE),
      variance_p_boot = boot_p(draws[, "dvar"] <= 0),
      effective_f = pi1^2 / rvar(xt - pi1 * w, sum(w^2)),
      iv_std_error = sqrt(rvar(yt - est * xt, sum(w * xt))),
      ar_p_value = stats::pchisq(rho^2 / rvar(yt - rho * w, sum(w^2)), 1, lower.tail = FALSE),
      difference = est - ols$estimate, difference_std_error = stats::sd(diff_draws),
      difference_p_value = boot_p2(diff_draws)
    ),
    draws = draws[, c("rigobon_sack", "ols"), drop = FALSE]
  )
}

# Bootstrap of the Rigobon-Sack and OLS slopes, resampling event and control
# windows separately; in chunks so memory stays bounded for long samples.
rs_boot <- function(xe, ye, xc, yc, n_boot) {
  mom <- function(x, y, b) {
    n <- length(x)
    i <- matrix(sample.int(n, b * n, TRUE), b)
    X <- matrix(x[i], b)
    Y <- matrix(y[i], b)
    X <- X - rowMeans(X)
    Y <- Y - rowMeans(Y)
    cbind(v = rowSums(X^2), c = rowSums(X * Y)) / (n - 1)
  }
  size <- max(1L, floor(1e6 / max(length(xe), length(xc))))
  do.call(rbind, lapply(split(seq_len(n_boot), ceiling(seq_len(n_boot) / size)), function(k) {
    e <- mom(xe, ye, length(k))
    c0 <- mom(xc, yc, length(k))
    cbind(
      rigobon_sack = (e[, "c"] - c0[, "c"]) / (e[, "v"] - c0[, "v"]),
      ols = e[, "c"] / e[, "v"], dvar = e[, "v"] - c0[, "v"]
    )
  }))
}

# Two-sided percentile p-value of zero: twice the smaller tail share.
boot_p2 <- function(d) min(1, 2 * min(boot_p(d <= 0), boot_p(d >= 0)))

# Event-study OLS slope of the outcome on the news measure over the event
# windows, HC1 errors, as in es_market_event().
ols_row <- function(x, y, level) {
  f <- ls_fit(cbind(`(Intercept)` = 1, surprise = x), y, se = "HC1")
  tab <- coef_table(f)[2, ]
  q <- stats::qt(1 - (1 - level) / 2, f$df)
  data.frame(
    estimator = "ols", term = "surprise", estimate = tab$estimate, std_error = tab$std_error,
    statistic = tab$statistic, p_value = tab$p_value,
    conf_low = tab$estimate - q * tab$std_error, conf_high = tab$estimate + q * tab$std_error
  )
}

# Gurkaynak-Kisacikoglu-Wright: all outcomes jointly on the windows where
# every outcome is observed.
gkw_fit <- function(xe, ye, xc, yc, level, dates) {
  ue <- !is.na(xe) & stats::complete.cases(ye)
  uc <- !is.na(xc) & stats::complete.cases(yc)
  Y <- rbind(ye[ue, , drop = FALSE], yc[uc, , drop = FALSE])
  d <- rep(c(TRUE, FALSE), c(sum(ue), sum(uc)))
  s <- c(xe[ue], xc[uc])
  X <- cbind(`(Intercept)` = 1, event = as.numeric(d), surprise = s)
  es_check(sum(d) > ncol(X) && sum(!d) >= 3,
    "The GKW model needs at least 4 event and 3 control windows where every outcome is observed.",
    type = "no_events", fix = "Check for missing data, or use fewer outcomes."
  )
  es_check(qr(X)$rank == ncol(X), "The surprise does not vary across the event windows.",
    type = "model", fix = "Check the `surprise` column."
  )
  m <- gkw_em(Y, X, d)
  if (!m$converged) {
    es_warn(sprintf("The EM algorithm stopped after %d iterations without converging.", m$iterations),
      type = "convergence"
    )
  }
  V <- gkw_vcov(Y, X, d, m)
  k <- ncol(Y)
  p <- ncol(X)
  q <- stats::qnorm(1 - (1 - level) / 2)
  est <- unname(c(m$B[p, ], m$g))
  std <- sqrt(c(diag(V$B)[(seq_len(k) - 1) * p + p], diag(V$psi)[seq_len(k)]))
  z <- est / std
  out <- data.frame(
    outcome = rep(colnames(Y), 2), estimator = "gkw", term = rep(c("surprise", "news"), each = k),
    estimate = est, std_error = std, statistic = z, p_value = 2 * stats::pnorm(-abs(z)),
    conf_low = est - q * std, conf_high = est + q * std
  )
  ols <- lapply(colnames(Y), function(y) cbind(outcome = y, ols_row(xe[ue], ye[ue, y], level)))
  out <- do.call(rbind, c(list(out), ols))
  out <- out[order(match(out$outcome, colnames(Y))), , drop = FALSE]
  v <- cbind(surprise = m$B[p, ]^2 * stats::var(s[d]), news = m$g^2, noise = m$s2)
  list(
    estimates = tibble::as_tibble(out),
    diagnostics = tibble::tibble(
      outcome = colnames(Y), n_events = sum(d), n_control = sum(!d), noise_variance = unname(m$s2),
      surprise_share = unname(v[, "surprise"] / rowSums(v)), news_share = unname(v[, "news"] / rowSums(v)),
      noise_share = unname(v[, "noise"] / rowSums(v)), log_lik = m$log_lik, iterations = m$iterations,
      converged = m$converged
    ),
    news = tibble::tibble(date = dates[ue], surprise = xe[ue], news = m$news, news_sd = m$news_sd)
  )
}

# Log-likelihood per window: N(XB, Sigma) in control and N(XB, Sigma + gg')
# in event windows, via the Woodbury identity.
gkw_loglik <- function(Y, X, d, B, g, s2) {
  R <- Y - X %*% B
  qc <- rowSums(R^2 / rep(s2, each = nrow(R)))
  c0 <- sum(g^2 / s2)
  qe <- qc - drop(R %*% (g / s2))^2 / (1 + c0)
  -0.5 * (ncol(Y) * log(2 * pi) + sum(log(s2)) + ifelse(d, log1p(c0) + qe, qc))
}

# EM for the factor model with covariates: the news f_t is the missing data,
# each outcome's equation is a regression on X and d_t f_t. Stops when no
# parameter moves by more than `tol` relative to its size, or when the
# likelihood no longer changes at machine precision (a loading drifting to
# the zero boundary converges only geometrically).
gkw_em <- function(Y, X, d, max_iter = 20000L, tol = 1e-9) {
  n <- nrow(Y)
  p <- ncol(X)
  floor_s2 <- 1e-10 * mean(Y^2)
  small <- 1e-8 * sqrt(mean(Y^2))
  B <- qr.solve(X, Y)
  R <- Y - X %*% B
  s2 <- pmax(colMeans(R[!d, , drop = FALSE]^2), floor_s2)
  e <- eigen(crossprod(R[d, , drop = FALSE]) / sum(d) - diag(s2, length(s2)), symmetric = TRUE)
  g <- if (e$values[1] > 0) sqrt(e$values[1]) * e$vectors[, 1] else 0.1 * sqrt(s2)
  ll <- sum(gkw_loglik(Y, X, d, B, g, s2))
  converged <- FALSE
  for (it in seq_len(max_iter)) {
    sg <- g / s2
    v <- 1 / (1 + sum(g * sg))
    m <- ifelse(d, v * drop((Y - X %*% B) %*% sg), 0)
    Z <- cbind(X, m)
    A <- crossprod(Z)
    A[p + 1, p + 1] <- A[p + 1, p + 1] + sum(d) * v
    theta <- solve(A, crossprod(Z, Y))
    old <- c(B, g, s2)
    B <- theta[seq_len(p), , drop = FALSE]
    g <- theta[p + 1, ]
    s2 <- pmax((colSums((Y - Z %*% theta)^2) + sum(d) * v * g^2) / n, floor_s2)
    new <- c(B, g, s2)
    ll_old <- ll
    ll <- sum(gkw_loglik(Y, X, d, B, g, s2))
    if (max(abs(new - old) / (abs(new) + small)) < tol || abs(ll - ll_old) <= 1e-14 * (1 + abs(ll))) {
      converged <- TRUE
      break
    }
  }
  if (sum(g) < 0) g <- -g
  sg <- g / s2
  v <- 1 / (1 + sum(g * sg))
  dimnames(B) <- list(colnames(X), colnames(Y))
  names(g) <- names(s2) <- colnames(Y)
  list(
    B = B, g = g, s2 = s2, log_lik = ll, iterations = it, converged = converged,
    news = v * drop((Y[d, , drop = FALSE] - X[d, , drop = FALSE] %*% B) %*% sg), news_sd = sqrt(v)
  )
}

# Quasi-ML (sandwich) covariance: bread is the Gaussian information, which
# depends only on the first two moments; meat is the outer product of the
# per-window scores. Mean (B) and covariance (gamma, sigma^2) blocks are
# orthogonal in the information.
gkw_vcov <- function(Y, X, d, m) {
  k <- ncol(Y)
  p <- ncol(X)
  Pc <- diag(1 / m$s2, k)
  Pe <- solve(diag(m$s2, k) + tcrossprod(m$g))
  unit <- function(i) replace(numeric(k), i, 1)
  De <- c(lapply(seq_len(k), function(i) tcrossprod(unit(i), m$g) + tcrossprod(m$g, unit(i))),
          lapply(seq_len(k), function(i) diag(unit(i), k)))
  Dc <- c(rep(list(matrix(0, k, k)), k), De[k + seq_len(k)])
  fisher <- function(P, D) {
    PD <- lapply(D, function(x) P %*% x)
    outer(seq_along(D), seq_along(D), Vectorize(function(i, j) sum(PD[[i]] * t(PD[[j]])) / 2))
  }
  info_psi <- sum(d) * fisher(Pe, De) + sum(!d) * fisher(Pc, Dc)
  info_b <- kronecker(Pe, crossprod(X[d, , drop = FALSE])) + kronecker(Pc, crossprod(X[!d, , drop = FALSE]))
  U <- Y - X %*% m$B
  U[d, ] <- U[d, , drop = FALSE] %*% Pe
  U[!d, ] <- U[!d, , drop = FALSE] %*% Pc
  sb <- U[, rep(seq_len(k), each = p), drop = FALSE] * X[, rep(seq_len(p), k), drop = FALSE]
  # d loglik / d psi = (u' D u - tr(P D)) / 2 for u = Omega^-1 r
  ug <- drop(U %*% m$g)
  pg <- drop(Pe %*% m$g)
  s_g <- d * (U * ug - rep(pg, each = nrow(U)))
  s_s <- (U^2 - ifelse(d, 1, 0) %o% diag(Pe) - ifelse(d, 0, 1) %o% diag(Pc)) / 2
  sp <- cbind(s_g, s_s)
  ib <- solve(info_b)
  ip <- tryCatch(solve(info_psi), error = function(e) matrix(NA_real_, 2 * k, 2 * k))
  list(B = ib %*% crossprod(sb) %*% ib, psi = ip %*% crossprod(sp) %*% ip)
}

#' @export
print.es_market_response <- function(x, ...) {
  dg <- x$diagnostics
  cat(sprintf(
    "<es_market_response> %s, window %s\n",
    if (x$method == "gkw") "GKW measured and unmeasured news (ML)" else "Rigobon-Sack heteroskedasticity-based",
    window_label(x$window)
  ))
  cat(sprintf("  %d event and %d control windows\n", max(dg$n_events), max(dg$n_control)))
  if (x$method == "gkw") {
    cat(sprintf(
      "  log-likelihood %.2f, %s after %d EM iterations\n", dg$log_lik[1],
      if (dg$converged[1]) "converged" else "NOT converged", dg$iterations[1]
    ))
  }
  for (i in seq_len(nrow(dg))) {
    e <- x$estimates[x$estimates$outcome == dg$outcome[i], ]
    one <- function(est, term = "surprise") {
      r <- e[e$estimator == est & e$term == term, ]
      sprintf("%.4g (se %.3g, p = %s)", r$estimate, r$std_error, format_p(r$p_value))
    }
    if (x$method == "gkw") {
      cat(sprintf("  %s: surprise %s; unmeasured news %s\n", dg$outcome[i], one("gkw"), one("gkw", "news")))
      cat(sprintf(
        "    event-window variance: surprise %.0f%%, news %.0f%%, noise %.0f%%\n",
        100 * dg$surprise_share[i], 100 * dg$news_share[i], 100 * dg$noise_share[i]
      ))
    } else {
      cat(sprintf("  %s: response %s; event-study OLS %s\n", dg$outcome[i], one("rigobon_sack"), one("ols")))
      cat(sprintf(
        "    policy variance x%.2f on events (F p = %s), effective F %.1f, IV se %.3g, AR p = %s\n",
        dg$variance_ratio[i], format_p(dg$variance_p_value[i]), dg$effective_f[i], dg$iv_std_error[i],
        format_p(dg$ar_p_value[i])
      ))
    }
  }
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_market_response <- function(x, ...) as_broom(x$estimates)

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_market_response <- function(x, ...) {
  g <- as_broom(x$diagnostics)
  g$method <- x$method
  g
}
