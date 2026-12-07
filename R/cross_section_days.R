#' Cross-sectional event regressions tested against placebo days
#'
#' `r lifecycle::badge("experimental")`
#'
#' One event date hits many firms (an election, a law, a policy shock), and
#' the question is which firms it moved: regress returns on firm
#' characteristics across firms,
#' \deqn{r_{it} = a_t + b_t' x_{i,t-1} + e_{it},}
#' on the event day \eqn{\tau}. Routine news on every day moves firms with
#' similar characteristics together, so \eqn{b_t} varies from day to day
#' with no event at all, and the event regression's own standard errors
#' (robust or clustered by industry) ignore that variation: Cohn, Johnson,
#' Liu and Wardlaw (2026) find size or market-to-book "significant" at 1% on
#' up to half of all days. Following them, the same regression is run on
#' each of the \eqn{L} placebo days before the event, and the effect is the
#' event slope net of their mean,
#' \deqn{\hat e = \hat b_\tau - \frac{1}{L}\sum_{\ell=1}^{L} \hat b_{\tau-\ell},}
#' judged against the spread of the placebo slopes.
#'
#' **Inference.** The \eqn{p}-value is the rank of the event among the
#' placebo days,
#' \deqn{p = \frac{1 + \#\{\ell : |\hat b_{\tau-\ell} - \bar b| \ge |\hat e|\}}{L + 1},}
#' which assumes only that, absent the event, the event-day slope would be
#' drawn from the same distribution as the placebo slopes. It keeps its
#' size when daily slopes are fat-tailed, as they are; choose \eqn{L} so
#' that \eqn{(L+1)(1 - \mathrm{level})} is whole (the default 199 suits 1%
#' and 5%). With few placebo windows it rejects slightly too often, since
#' the event is measured from a mean that excludes it: in simulations about
#' 6% at the 5% level with \eqn{L = 19}, 5% with \eqn{L = 199}. Intervals
#' invert this test: \eqn{\hat e \pm} the \eqn{r}-th
#' largest \eqn{|\hat b_{\tau-\ell} - \bar b|}, \eqn{r = \lfloor (1 -
#' \mathrm{level})(L+1) \rfloor}. For comparison, `statistic` is the
#' time-series \eqn{t = \hat e / (s_b \sqrt{1 + 1/L})}, with \eqn{s_b} the
#' standard deviation of the placebo slopes, and `p_value_t` its
#' \eqn{t_{L-1}} \eqn{p}-value: in effect the portfolio test of Sefcik and
#' Thompson (1986; the `portfolio` option of [es_cross_section()]), which
#' over-rejects slightly because the slopes have fat tails.
#'
#' **Timing.** A characteristic that is a column of `returns` is read as of
#' the day before each regression window: the firm's latest non-missing
#' value on an earlier date, so there is no look-ahead. Supply each date's
#' value as known at its close (that day's log market value, or an annual
#' item on the dates it becomes public). Static characteristics come from
#' `data`, one row per firm.
#'
#' **Windows.** With `window = c(a, b)` the outcome is the sum of each
#' firm's returns over trading days \eqn{\tau+a} to \eqn{\tau+b}, regressed
#' on characteristics as of the day before \eqn{\tau+a} (the paper's
#' Appendix A). Placebo windows have the same length and end on each of the
#' \eqn{L} trading days before \eqn{\tau+a}: they overlap each other but
#' not the event window. A firm enters a window's regression only with a
#' return on every day of the window and all its characteristics; windows
#' whose design is rank deficient are skipped (with a warning for placebo
#' windows).
#'
#' **GLS.** `method = "gls"` weights every regression, event and placebo, by
#' \eqn{\hat\Omega_t^{-1}}, an APT covariance of the firms' daily returns
#' over the `cov_days` trading days before the window:
#' \eqn{\hat\Omega_t = BB' + \mathrm{diag}(d)}, where the columns of
#' \eqn{B} are the first \eqn{K} principal components scaled by their
#' standard deviations (each firm's returns demeaned over the period) and
#' \eqn{d} holds the residual variances. \eqn{\hat\Omega_t^{-1}} is applied
#' through the Woodbury identity, \eqn{D^{-1} - D^{-1}B(I + B'D^{-1}B)^{-1}
#' B'D^{-1}}, so each window needs one principal-component decomposition and
#' a \eqn{K \times K} solve, never an \eqn{N \times N} inverse. Multi-day
#' windows use the same daily covariance: with serially uncorrelated
#' returns the covariance of window sums is proportional to it, and GLS is
#' unchanged by the scale. Firms need returns on all `cov_days` days,
#' and firms whose absolute returns over them sum to less than 0.01 (stale
#' prices) are dropped, as in the authors' `csestudy` code. \eqn{K} is
#' `n_pc` capped at one less than the number of firms or of `cov_days`;
#' `n_pc = 0` is WLS on return variances. Because every window goes through
#' the same procedure, the placebo test stays valid however rough
#' \eqn{\hat\Omega} is; a better \eqn{\hat\Omega} buys power (about twice
#' the detection rate of OLS at 5% in the paper, with gains flattening after
#' about 20 components). The defaults \eqn{L = 199}, \eqn{K = 100} and 200
#' covariance days are the paper's.
#'
#' @param returns Data frame of daily returns, one row per firm and trading
#'   date, with any time-varying characteristics.
#' @param formula Model formula with the return column of `returns` on the
#'   left and characteristics on the right, e.g. `ret ~ size + bm`.
#'   Characteristics are columns of `returns` (lagged, see Timing) or of
#'   `data`; factors and transformations work as in [stats::lm()] and are
#'   evaluated within each window's cross-section, so `scale(size)`
#'   standardises size on each day.
#' @param event_date The event date (a Date or ISO string). A non-trading
#'   date moves to the next trading date in `returns`.
#' @param data Optional data frame of static firm characteristics, one row
#'   per firm, with the `firm` column.
#' @param firm,date Column names in `returns` (and `firm` in `data`).
#' @param window Event window `c(start, end)` in trading days relative to
#'   the event; returns are summed over it. Default `c(0, 0)`.
#' @param n_placebo Number of placebo windows \eqn{L}. Default 199.
#' @param method `"ols"` (default) or `"gls"`.
#' @param n_pc Principal components \eqn{K} in the GLS covariance.
#' @param cov_days Trading days of returns behind each GLS covariance.
#' @param level Confidence level for the intervals.
#'
#' @return An object of class `es_cross_section_days` with `coef` (tibble,
#'   one row per term: `estimate` \eqn{\hat e}, `event_coef`
#'   \eqn{\hat b_\tau}, `placebo_mean`, `std_error` \eqn{s_b\sqrt{1+1/L}},
#'   `statistic`, `df`, `p_value` (placebo rank), `p_value_t`, `conf_low`,
#'   `conf_high`, `n_placebo` (windows estimated), `stars`), `placebo`
#'   (tibble of placebo slopes: `offset` in trading days before the event
#'   window, `start`, `end`, `n_firms`, `n_pc`, `term`, `estimate`), `event`
#'   (the event window's `start`, `end`, `n_firms`, `n_pc`), `n` (firms in
#'   the event regression), `event_date` (the trading date used) and the
#'   settings. `tidy()` returns `coef`; `glance()`, `print()`, and
#'   `autoplot()` draws each slope's placebo distribution against the event.
#'
#' @references
#' Cohn, J. B., Johnson, T. L., Liu, Z., & Wardlaw, M. I. (2026). Past is
#' prologue: Inference from the cross section of returns around an event.
#' *Journal of Financial Economics*, 180, 104278.
#' \doi{10.1016/j.jfineco.2026.104278}
#'
#' Giglio, S., & Xiu, D. (2021). Asset pricing with omitted factors.
#' *Journal of Political Economy*, 129(7), 1947-1990.
#'
#' Sefcik, S. E., & Thompson, R. (1986). An approach to statistical
#' inference in cross-sectional models with security abnormal returns as
#' dependent variable. *Journal of Accounting Research*, 24(2), 316-334.
#' @family analyses
#' @export
#' @examples
#' # 40 firms; size is a static characteristic from sim_events
#' cs <- es_cross_section_days(sim_returns, ret ~ size,
#'   event_date = "2016-06-24",
#'   data = sim_events, n_placebo = 99
#' )
#' cs
#' autoplot(cs)
#' es_cross_section_days(sim_returns, ret ~ size + true_beta,
#'   event_date = "2016-06-24", data = sim_events, window = c(0, 2),
#'   n_placebo = 99, method = "gls", n_pc = 5, cov_days = 100
#' )
es_cross_section_days <- function(returns, formula, event_date, data = NULL, firm = "firm",
                                  date = "date", window = c(0L, 0L), n_placebo = 199L,
                                  method = c("ols", "gls"), n_pc = 100L, cov_days = 200L,
                                  level = 0.95) {
  quote_columns(c("firm", "date"), list(returns, data))
  check_data_frame(returns, "returns")
  check_string(firm, "firm")
  check_string(date, "date")
  es_check(
    inherits(formula, "formula") && length(formula) == 3 && is.name(formula[[2]]),
    "`formula` must be two-sided with the return column on the left, such as `ret ~ size`."
  )
  ret <- as.character(formula[[2]])
  check_columns(returns, c(firm = firm, date = date, formula = ret), "returns")
  check_numeric_col(returns[[ret]], ret, "formula")
  check_return_scale(returns[[ret]], ret, "formula")
  window <- check_window(window, "window")
  n_placebo <- check_count(n_placebo, "n_placebo", min = 2)
  method <- match_choice(method, c("ols", "gls"), "method")
  n_pc <- check_count(n_pc, "n_pc")
  cov_days <- check_count(cov_days, "cov_days", min = 2)
  es_check(method == "ols" || n_pc < cov_days, "`n_pc` must be below `cov_days`.",
    fix = "Use fewer components or more covariance days."
  )
  check_level(level)
  if (!is.null(data)) {
    check_data_frame(data, "data")
    check_columns(data, c(firm = firm), "data")
    es_check(!anyDuplicated(data[[firm]]), "`data` must have one row per firm.",
      type = "duplicate", fix = "Put time-varying characteristics in `returns`."
    )
  }
  vars <- all.vars(formula[[3]])
  in_ret <- intersect(vars, names(returns))
  in_data <- intersect(vars, setdiff(names(data), firm))
  es_check(!length(intersect(in_ret, in_data)),
    sprintf("%s found in both `returns` and `data`.", fmt_vec(intersect(in_ret, in_data))),
    fix = "Drop or rename one copy."
  )
  miss <- setdiff(vars, c(in_ret, in_data))
  es_check(!length(miss),
    sprintf("Variable%s %s of `formula` not found in `returns` or `data`.", plural(length(miss)), fmt_vec(miss)),
    type = "missing_column", fix = "Add the characteristic to `returns` (time-varying) or `data` (static)."
  )
  event_date <- as_date_strict(event_date, "event_date", "event_date")
  es_check(length(event_date) == 1 && !is.na(event_date), "`event_date` must be a single date.",
    fix = "Run one event at a time, e.g. `event_date = \"2016-11-09\"`."
  )

  d <- data.frame(
    firm = as.character(returns[[firm]]), date = as_date_strict(returns[[date]], date, "date"),
    ret = returns[[ret]], stringsAsFactors = FALSE
  )
  o <- order(d$firm, d$date, method = "radix")
  d <- d[o, , drop = FALSE]
  n <- nrow(d)
  es_check(!any(d$firm[-1] == d$firm[-n] & d$date[-1] == d$date[-n], na.rm = TRUE),
    "`returns` must have one row per firm and date.",
    type = "duplicate", fix = "Remove duplicated firm-date rows."
  )
  x <- as_factors(as.data.frame(returns)[o, in_ret, drop = FALSE])
  for (v in in_ret) x[[v]] <- x[[v]][lag_index(x[[v]], d$firm)]
  if (length(in_data)) {
    st <- as_factors(as.data.frame(data)[in_data])
    x[in_data] <- st[match(d$firm, as.character(data[[firm]])), , drop = FALSE]
  }

  dates <- sort(unique(d$date[!is.na(d$ret)]))
  tau <- findInterval(as.numeric(event_date) - 0.5, as.numeric(dates)) + 1L
  h <- window[2] - window[1] + 1L
  s0 <- tau + window[1]
  starts <- c(s0, s0 - seq_len(n_placebo) - h + 1L)
  lo <- min(starts) - (method == "gls") * cov_days
  es_check(lo >= 1 && s0 + h - 1 <= length(dates) && tau <= length(dates),
    sprintf(
      "`returns` covers %s to %s, too short for window %s with %d placebo windows%s.",
      format(dates[1]), format(dates[length(dates)]), window_label(window), n_placebo,
      if (method == "gls") sprintf(" and %d covariance days", cov_days) else ""
    ),
    type = "window",
    fix = sprintf("Supply %d more trading days of returns before the event, or lower `n_placebo`.", max(1 - lo, 0))
  )
  ti <- match(as.numeric(d$date), as.numeric(dates)) - lo + 1L
  keep <- !is.na(ti) & ti >= 1 & ti <= s0 + h - lo
  d <- d[keep, , drop = FALSE]
  x <- x[keep, , drop = FALSE]
  ti <- ti[keep]
  firms <- unique(d$firm)
  fi <- match(d$firm, firms)
  R <- matrix(NA_real_, length(firms), s0 + h - lo)
  R[cbind(fi, ti)] <- d$ret
  rows <- split(seq_len(nrow(d)), factor(ti, levels = seq_len(ncol(R))))
  ctx <- list(
    R = R, rows = rows, fi = fi, x = x, rhs = stats::delete.response(stats::terms(formula)), h = h,
    gls = method == "gls", n_pc = n_pc, cov_days = cov_days
  )
  fits <- lapply(starts - lo + 1L, window_fit, ctx = ctx)
  terms <- names(fits[[1]]$coef)
  es_check(!anyNA(fits[[1]]$coef),
    sprintf(
      "The event regression could not be estimated: %d firms for %d coefficients, or collinear regressors.",
      fits[[1]]$n, length(terms)
    ),
    type = "no_events",
    fix = "Check the characteristics before the event window, or drop regressors that do not vary across firms."
  )
  B <- matrix(vapply(fits[-1], function(f) {
    if (identical(names(f$coef), terms)) f$coef else rep(NA_real_, length(terms))
  }, numeric(length(terms))), ncol = length(terms), byrow = TRUE)
  bad <- is.na(B[, 1])
  es_check(sum(!bad) >= 2, "Fewer than two placebo windows could be estimated.",
    type = "no_events", fix = "Check the characteristics before the event, or use fewer regressors."
  )
  if (any(bad)) {
    es_warn(sprintf("%d of %d placebo windows could not be estimated and are left out.", sum(bad), n_placebo))
  }

  n_firms <- vapply(fits, `[[`, 1L, "n")
  k <- vapply(fits, `[[`, 1L, "k")
  j <- rep(which(!bad), each = length(terms)) + 1L # window index; 1 is the event
  structure(
    list(
      coef = placebo_stats(fits[[1]]$coef, B[!bad, , drop = FALSE], level),
      placebo = tibble::tibble(
        offset = j - 1L, start = dates[starts[j]], end = dates[starts[j] + h - 1L], n_firms = n_firms[j],
        n_pc = k[j], term = rep(terms, sum(!bad)), estimate = as.vector(t(B[!bad, , drop = FALSE]))
      ),
      event = tibble::tibble(start = dates[s0], end = dates[s0 + h - 1L], n_firms = n_firms[1], n_pc = k[1]),
      n = n_firms[1], event_date = dates[tau], window = window, formula = formula, method = method,
      n_placebo = n_placebo, n_pc = if (method == "gls") n_pc, cov_days = if (method == "gls") cov_days,
      level = level
    ),
    class = "es_cross_section_days"
  )
}

# One regression: returns summed over the window starting at column `s` of
# ctx$R on the characteristics known before that day.
window_fit <- function(s, ctx) {
  r <- ctx$rows[[s]]
  i <- ctx$fi[r]
  y <- rowSums(ctx$R[i, s:(s + ctx$h - 1), drop = FALSE])
  X <- stats::model.matrix(ctx$rhs, stats::model.frame(ctx$rhs, ctx$x[r, , drop = FALSE], na.action = stats::na.pass))
  ok <- !is.na(y) & stats::complete.cases(X)
  if (ctx$gls) {
    C <- ctx$R[i, s - seq_len(ctx$cov_days), drop = FALSE]
    # near-zero total movement means stale prices and a degenerate variance
    ok <- ok & !rowSums(is.na(C)) & rowSums(abs(C), na.rm = TRUE) >= 0.01
  }
  X <- X[ok, , drop = FALSE]
  k <- if (ctx$gls) max(0L, min(ctx$n_pc, ctx$cov_days - 1L, nrow(X) - 1L)) else NA_integer_
  W <- if (nrow(X) > ncol(X) && qr(X)$rank == ncol(X)) {
    tryCatch(
      if (ctx$gls) {
        cv <- pca_cov(t(C[ok, , drop = FALSE]), k)
        gls_weights(X, cv$B, cv$d)
      } else {
        solve(crossprod(X), t(X))
      },
      error = function(e) NULL
    )
  }
  b <- if (is.null(W)) rep(NA_real_, ncol(X)) else drop(W %*% y[ok])
  list(coef = stats::setNames(b, colnames(X)), n = nrow(X), k = k)
}

# Characters and logicals as factors with every level, so each day's design
# matrix has the same columns.
as_factors <- function(df) {
  for (v in names(df)) if (is.character(df[[v]]) || is.logical(df[[v]])) df[[v]] <- factor(df[[v]])
  df
}

# Row of each firm's latest non-missing value strictly before each row (rows
# sorted by firm, then date): the characteristic known before that day.
lag_index <- function(v, firm) {
  n <- length(v)
  start <- cummax(ifelse(!duplicated(firm), seq_len(n), 0L))
  last <- cummax(ifelse(is.na(v), 0L, seq_len(n)))
  prev <- c(0L, last[-n])
  prev[prev < start] <- NA
  prev
}

# APT covariance of the columns of R (days x firms), Omega = B B' + diag(d):
# B holds the first k principal components scaled by their standard
# deviations, d the residual variances. The floor keeps a firm with almost no
# residual variance from taking all the weight.
pca_cov <- function(R, k) {
  A <- sweep(R, 2, colMeans(R))
  n <- nrow(A) - 1
  s2 <- colSums(A^2) / n
  k <- seq_len(k)
  # eigenvectors of the smaller Gram matrix: A'U = V S when A = U S V'
  B <- if (!length(k)) {
    matrix(0, ncol(A), 0)
  } else if (nrow(A) < ncol(A)) {
    crossprod(A, eigen(tcrossprod(A), symmetric = TRUE)$vectors[, k, drop = FALSE]) / sqrt(n)
  } else {
    e <- eigen(crossprod(A), symmetric = TRUE)
    e$vectors[, k, drop = FALSE] %*% diag(sqrt(pmax(e$values[k], 0) / n), length(k))
  }
  list(B = B, d = pmax(s2 - rowSums(B^2), 1e-8 * mean(s2)))
}

# GLS weights (X' Omega^-1 X)^-1 X' Omega^-1 (one row per coefficient) for
# Omega = B B' + diag(d). Woodbury applies Omega^-1 with a K x K solve:
# Omega^-1 = D^-1 - D^-1 B (I + B' D^-1 B)^-1 B' D^-1.
gls_weights <- function(X, B, d) {
  OX <- X / d
  if (ncol(B)) {
    BD <- B / d
    OX <- OX - BD %*% solve(diag(ncol(B)) + crossprod(B, BD), crossprod(B, OX))
  }
  solve(crossprod(X, OX), t(OX))
}

# Effect, rank p-value, test-inversion interval and time-series t per term
# (columns of B, the placebo slopes).
placebo_stats <- function(b, B, level) {
  m <- nrow(B)
  mu <- colMeans(B)
  e <- unname(b - mu)
  dev <- abs(sweep(B, 2, mu))
  se <- apply(B, 2, stats::sd) * sqrt(1 + 1 / m)
  r <- floor((1 - level) * (m + 1) + 1e-9)
  q <- if (r >= 1) apply(dev, 2, function(z) sort(z, decreasing = TRUE)[min(r, m)]) else Inf
  p <- (1 + colSums(dev >= rep(abs(e), each = m))) / (m + 1)
  tibble::tibble(
    term = names(b), estimate = e, event_coef = unname(b), placebo_mean = mu, std_error = se,
    statistic = e / se, df = m - 1L, p_value = p, p_value_t = 2 * stats::pt(-abs(e / se), m - 1),
    conf_low = e - q, conf_high = e + q, n_placebo = m, stars = sig_stars(p)
  )
}

days_label <- function(x) {
  sprintf(
    "%s%s against %d placebo window%s", if (x$method == "gls") "GLS" else "OLS",
    if (x$method == "gls") sprintf(" (%d PCs, %d covariance days)", x$event$n_pc, x$cov_days) else "",
    x$coef$n_placebo[1], plural(x$coef$n_placebo[1])
  )
}

#' @export
print.es_cross_section_days <- function(x, ...) {
  cat(sprintf(
    "<es_cross_section_days> %s on %s, window %s, %d firms; %s\n", deparse(x$formula[[2]]),
    format(x$event_date), window_label(x$window), x$n, days_label(x)
  ))
  cf <- as.data.frame(x$coef)
  print(data.frame(
    term = cf$term, effect = sprintf("%.5f", cf$estimate), event = sprintf("%.5f", cf$event_coef),
    placebo_mean = sprintf("%.5f", cf$placebo_mean), t = sprintf("%.2f", cf$statistic),
    p_t = format_p(cf$p_value_t), p_placebo = format_p(cf$p_value), sig = cf$stars
  ), row.names = FALSE, right = FALSE)
  cat(sprintf(
    "  %g%% intervals and p_placebo from the placebo slopes; t uses their standard deviation\n", 100 * x$level
  ))
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_cross_section_days <- function(x, ...) as_broom(x$coef)

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_cross_section_days <- function(x, ...) {
  tibble::tibble(
    nobs = x$n, n_placebo = x$coef$n_placebo[1], event_date = x$event_date,
    window = window_label(x$window), method = x$method, n_pc = x$event$n_pc,
    cov_days = x$cov_days %||% NA_integer_
  )
}

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_cross_section_days <- function(object, intercept = FALSE, ...) {
  cf <- object$coef
  if (!intercept) cf <- cf[cf$term != "(Intercept)", , drop = FALSE]
  es_check(nrow(cf) > 0, "The model has no slopes to plot.", fix = "Use `intercept = TRUE`.")
  lab <- stats::setNames(sprintf("%s (p = %s)", cf$term, format_p(cf$p_value)), cf$term)
  pl <- object$placebo[object$placebo$term %in% cf$term, , drop = FALSE]
  pl$term <- factor(lab[pl$term], levels = lab)
  ev <- data.frame(term = factor(lab, levels = lab), event = cf$event_coef, mean = cf$placebo_mean)
  ggplot2::ggplot(pl, ggplot2::aes(x = .data$estimate)) +
    ggplot2::geom_histogram(bins = 30, fill = "grey70", colour = "white") +
    ggplot2::geom_vline(data = ev, ggplot2::aes(xintercept = .data$mean), linetype = "dashed", colour = "grey40") +
    ggplot2::geom_vline(data = ev, ggplot2::aes(xintercept = .data$event), colour = "#C44E52", linewidth = 0.9) +
    ggplot2::facet_wrap(~term, scales = "free") +
    ggplot2::labs(
      x = "Cross-sectional slope", y = "Placebo windows",
      title = sprintf(
        "Event on %s, window %s, against placebo windows", format(object$event_date), window_label(object$window)
      ),
      subtitle = sprintf("%s. Red line: event; dashed: placebo mean", days_label(object))
    )
}
