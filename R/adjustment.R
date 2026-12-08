#' Speed of price adjustment and duration of the event effect
#'
#' `r lifecycle::badge("experimental")`
#'
#' How fast prices absorb an event and how long the effect lasts, read from
#' the path of the cumulative response over `window`. Without `surprise` the
#' response at period \eqn{\tau} is the CAAR from the start of the window
#' \eqn{\tau_0}, \eqn{R_\tau = N^{-1}\sum_i CAR_i(\tau_0, \tau)}. With
#' `surprise` it is the slope of \eqn{CAR_i(\tau_0, \tau)} on each event's
#' news across events, so good and bad news do not cancel in the mean
#' (DellaVigna and Pollet 2009). A period is a trading day, or a bar when
#' the fit was built in event time from intraday returns.
#'
#' @section Measures:
#' `tidy()` returns one row per measure. \eqn{H} is the end of `window` and
#' \eqn{k = \tau - \tau_0 + 1} counts periods from its start.
#' * `total`, `immediate`: \eqn{R_H}, and the response over the first
#'   `immediate` periods.
#' * `delayed_ratio`: \eqn{1 - R_{\tau_0 + m - 1} / R_H} with \eqn{m} =
#'   `immediate`, the share of the total response that arrives late. With
#'   `window = c(0, 75)` and `immediate = 2` this is the delayed response
#'   ratio of DellaVigna and Pollet (2009) and Hirshleifer, Lim and Teoh
#'   (2009).
#' * `theta`, `half_life`: least-squares fit of
#'   \eqn{R_\tau = A(1 - \theta^k)}. In the partial adjustment model of
#'   Amihud and Mendelson (1987) prices close a share \eqn{1 - \theta} of
#'   the remaining gap to their new value each period, so after a jump in
#'   value the response follows this curve. The half-life
#'   \eqn{\log(1/2) / \log\theta} is the number of periods until half the
#'   move is done, below 1 when most of it comes in the first period. The
#'   curve cannot describe a reversal: compare it with the path.
#' * `time_to_50`, `time_to_90` (one per value of `share`): the first
#'   period at which \eqn{R_\tau / R_H} reaches that share.
#' * `last_significant`: the last period whose increment
#'   \eqn{R_\tau - R_{\tau - 1}} (the AAR without `surprise`) lies outside a
#'   sup-t band over the window (Montiel Olea and Plagborg-Moller 2019).
#'   The band controls the familywise error rate, so with probability at
#'   least `level` the effect lasts at least this long: a lower confidence
#'   bound on its duration. It does not show that later periods are zero.
#'
#' `path` holds, per period, the response with its standard error and
#' \eqn{t} statistic, its share of \eqn{R_H} with a bootstrap interval, the
#' increment with its uniform band, the fitted adjustment curve, and:
#' * `wpc`: the weighted price contribution of Barclay and Warner (1993),
#'   \eqn{WPC_\tau = \sum_i \mathrm{sign}(\Delta_i) AR_{i\tau} / \sum_i |\Delta_i|}
#'   with \eqn{\Delta_i = CAR_i(\tau_0, H)}: the share of each event's own
#'   total move made in period \eqn{\tau}, weighted by the size of the move.
#'   It sums to 1 over the window and equals \eqn{1/(H - \tau_0 + 1)} in
#'   each period when moves are spread evenly. `cum_wpc` is its running sum.
#' * `unbiased_slope`: slope of \eqn{CAR_i(\tau_0, H)} on
#'   \eqn{CAR_i(\tau_0, \tau)} across events (Biais, Hillion and Spatt
#'   1999). It is 1 when the response so far forecasts the final one without
#'   bias, above 1 when early moves continue (underreaction) and below 1
#'   when they reverse (overreaction).
#'
#' @section Choosing the event window:
#' The variance of a CAR grows with the window, while the signal stops
#' growing once prices have adjusted, so the window with the most power ends
#' where \eqn{|R_\tau| / se(R_\tau)} peaks (Krivin, Patton, Rose and Tabak
#' 2003). Choosing that end and testing it on the same events overstates
#' significance. `window_choice` therefore splits the events (or event
#' dates) at random in half, picks the end on one half and tests the
#' response over the chosen window on the other (Cox 1975), so its
#' \eqn{p}-value is valid. The peak of `statistic` in `path`, found on all
#' events, is descriptive only.
#'
#' @section Inference:
#' Standard errors in `path` and `window_choice` are cross-sectional,
#' clustered by event date with `cluster = "date"`. Intervals for the
#' measures and shares are bootstrap percentile intervals from `n_boot`
#' resamples of events or event dates. Shares, ratios and times to
#' completion divide by \eqn{R_H}, so they are unstable when the total
#' response is near zero: a warning says so when \eqn{|R_H| < 2\,se(R_H)}.
#'
#' @param fit An `es_fit` or `event_study` object.
#' @param window `c(start, end)` inside the event window. Default: its
#'   post-event part.
#' @param surprise Optional column of the events table with each event's
#'   news (an earnings surprise, or a sign). Events with a missing value are
#'   dropped with a warning.
#' @param immediate Number of periods from the start of `window` that count
#'   as the immediate response. Default 2 (days 0 and 1).
#' @param share Shares of the total response for the times to completion.
#' @param cluster `"event"` (default) or `"date"`: the resampling and
#'   clustering unit. `"date"` keeps events announced on the same day
#'   together and needs the calendar layout.
#' @param n_boot Number of bootstrap draws. Default 999.
#' @param level Confidence level of the intervals and the sup-t band.
#' @param seed Optional seed for the bootstrap and the sample split. The
#'   global RNG state is restored afterwards.
#'
#' @return An object of class `es_adjustment` with `summary` (tibble:
#'   `term`, `estimate`, `std_error`, `conf_low`, `conf_high`), `path`
#'   (tibble per period: `event_time`, `response`, `std_error`,
#'   `statistic`, `share`, `share_low`, `share_high`, `increment`,
#'   `inc_low`, `inc_high`, `significant`, `fitted`, `wpc`, `cum_wpc`,
#'   `unbiased_slope`, `slope_low`, `slope_high`) and `window_choice`
#'   (tibble: `window`, `n_select`, `n_test`, `estimate`, `std_error`,
#'   `statistic`, `p_value`). `tidy()` returns `summary`, or `path` with
#'   `what = "path"`. `autoplot()` draws the path (`type = "path"`), the
#'   WPC (`"wpc"`) or the unbiasedness slopes (`"unbiased"`).
#'
#' @references
#' Amihud, Y., & Mendelson, H. (1987). Trading mechanisms and stock
#' returns: An empirical investigation. *Journal of Finance*, 42(3),
#' 533-553.
#'
#' Barclay, M. J., & Warner, J. B. (1993). Stealth trading and volatility:
#' Which trades move prices? *Journal of Financial Economics*, 34(3),
#' 281-305.
#'
#' Biais, B., Hillion, P., & Spatt, C. (1999). Price discovery and learning
#' during the preopening period in the Paris Bourse. *Journal of Political
#' Economy*, 107(6), 1218-1248.
#'
#' Cox, D. R. (1975). A note on data-splitting for the evaluation of
#' significance levels. *Biometrika*, 62(2), 441-444.
#'
#' DellaVigna, S., & Pollet, J. M. (2009). Investor inattention and Friday
#' earnings announcements. *Journal of Finance*, 64(2), 709-749.
#'
#' Hirshleifer, D., Lim, S. S., & Teoh, S. H. (2009). Driven to
#' distraction: Extraneous events and underreaction to earnings news.
#' *Journal of Finance*, 64(5), 2289-2325.
#'
#' Krivin, D., Patton, R., Rose, E., & Tabak, D. (2003). Determination of
#' the appropriate event window length in individual stock event studies.
#' SSRN Working Paper 466161.
#'
#' Montiel Olea, J. L., & Plagborg-Moller, M. (2019). Simultaneous
#' confidence bands: Theory, implementation, and an application to SVARs.
#' *Journal of Applied Econometrics*, 34(1), 1-17.
#' @family analyses
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' adj <- es_adjustment(fit, window = c(0, 10), n_boot = 199, seed = 1)
#' adj
#' tidy(adj, what = "path")
#' autoplot(adj)
es_adjustment <- function(fit, window = NULL, surprise = NULL, immediate = 2L,
                          share = c(0.5, 0.9), cluster = c("event", "date"),
                          n_boot = 999L, level = 0.95, seed = NULL) {
  if (inherits(fit, "event_study")) fit <- fit$fit
  check_fit(fit)
  quote_columns("surprise", list(fit$events))
  window <- check_sub_window(window %||% default_window(fit$spec, "bhar"), fit$spec)
  days <- seq(window[1], window[2])
  L <- length(days)
  immediate <- check_count(immediate, "immediate", min = 1)
  es_check(immediate < L,
    sprintf("`immediate = %d` leaves no delayed periods in `window = %s`.", immediate, window_label(window)),
    type = "window", fix = sprintf("Use `immediate` below %d, or a longer window.", L)
  )
  es_check(is.numeric(share) && length(share) > 0 && all(share > 0 & share < 1),
    "`share` must be numbers between 0 and 1.",
    fix = "Use e.g. `share = c(0.5, 0.9)`."
  )
  cluster <- match_choice(cluster, c("event", "date"), "cluster")
  n_boot <- check_count(n_boot, "n_boot", min = 99)
  check_level(level)

  # Events x periods; a missing day adds 0 to the cumulative path, as in es_aar()
  ar <- event_rows(fit, window)
  M <- tapply(ar$ar, list(factor(ar$event_id, levels = fit$params$event_id), factor(ar$event_time, levels = days)), sum)
  M <- M[rowSums(!is.na(M)) > 0, , drop = FALSE]
  M[is.na(M)] <- 0
  ids <- rownames(M)
  s <- NULL
  if (!is.null(surprise)) {
    check_string(surprise, "surprise")
    check_columns(fit$events, c(surprise = surprise), "fit$events")
    s <- fit$events[[surprise]][match(ids, fit$events$event_id)]
    check_numeric_col(s, surprise, "surprise")
    if (anyNA(s)) {
      es_warn(sprintf("Dropped %d event%s with a missing `%s`.", sum(is.na(s)), plural(sum(is.na(s))), surprise))
    }
    M <- M[!is.na(s), , drop = FALSE]
    ids <- rownames(M)
    s <- s[!is.na(s)]
    es_check(length(s) > 2 && stats::var(s) > 0, sprintf("`%s` does not vary across events.", surprise),
      fix = "Use a news measure that differs between events, or leave `surprise = NULL`."
    )
  }
  cl <- if (cluster == "date") {
    d <- fit$events$trading_date[match(ids, fit$events$event_id)]
    es_check(!anyNA(d), "`cluster = \"date\"` needs event dates, which the event-time layout does not have.",
      fix = "Use `cluster = \"event\"`, or build the data in the calendar layout."
    )
    format(d)
  } else {
    ids
  }
  groups <- split(seq_along(cl), cl)
  G <- length(groups)
  es_check(G >= 6, sprintf("Only %d %s%s; the bootstrap and the sample split need at least 6.", G, cluster, plural(G)),
    type = "no_events", fix = "Use more events."
  )
  C <- t(apply(M, 1, cumsum))
  est <- adj_measures(M, C, s, immediate, share)
  se <- adj_se(C, s, cl)
  if (abs(est$R[L]) < 2 * se[L]) {
    es_warn(sprintf(
      paste(
        "The total response over %s is within two standard errors of zero, so shares,",
        "the delayed ratio and times to completion are unstable."
      ),
      window_label(window)
    ))
  }

  inc_se <- adj_se(M, s, cl)
  with_seed(seed, {
    # Sup-t band on the increments as in es_aar(band = "uniform"): a
    # studentized multiplier bootstrap of the cluster influences. The
    # pairs-bootstrap max-t rejects too often with few events.
    infl <- sweep(G * adj_influence(M, s, cl), 2, est$inc, "+")
    crit <- sup_t_crit(list(infl), list(est$inc), list(inc_se), level, n_boot)
    draws <- replicate(n_boot, {
      ix <- unlist(groups[sample.int(G, G, replace = TRUE)], use.names = FALSE)
      sb <- s[ix]
      if (!is.null(sb) && stats::var(sb) == 0) return(rep(NA_real_, 2 * L + length(est$terms)))
      b <- adj_measures(M[ix, , drop = FALSE], C[ix, , drop = FALSE], sb, immediate, share)
      c(b$share, b$slope, b$terms)
    })
    # Honest window choice: pick the end on one half of the clusters, test on the other
    half <- sample.int(G) <= G %/% 2
    ia <- unlist(groups[half], use.names = FALSE)
    ib <- unlist(groups[!half], use.names = FALSE)
  })
  blk <- function(j) t(draws[(j - 1) * L + seq_len(L), , drop = FALSE])
  a <- (1 - level) / 2
  pct <- function(D) apply(D, 2, stats::quantile, c(a, 1 - a), na.rm = TRUE, names = FALSE)
  sig <- is.finite(inc_se) & inc_se > 0 & abs(est$inc) > crit * inc_se

  TD <- t(draws[2 * L + seq_along(est$terms), , drop = FALSE])
  tci <- pct(TD)
  last <- if (any(sig)) max(days[sig]) else NA_real_
  summ <- tibble::tibble(
    term = c(names(est$terms), "last_significant"),
    estimate = c(unname(est$terms), last),
    std_error = c(apply(TD, 2, stats::sd, na.rm = TRUE), NA),
    conf_low = c(tci[1, ], NA), conf_high = c(tci[2, ], NA)
  )
  # Draws of the half-life pile up at the grid's upper end when a resample
  # shows no curvature, so its standard deviation means nothing: interval only
  summ$std_error[summ$term == "half_life"] <- NA
  # time_to_* are positions in the window: report them as event time
  tt <- grepl("^time_to_", summ$term)
  summ[tt, c("estimate", "conf_low", "conf_high")] <- summ[tt, c("estimate", "conf_low", "conf_high")] + window[1] - 1

  sci <- pct(blk(1))
  bci <- pct(blk(2))
  path <- tibble::tibble(
    event_time = days, response = est$R, std_error = se, statistic = est$R / se,
    share = est$share, share_low = sci[1, ], share_high = sci[2, ],
    increment = est$inc, inc_low = est$inc - crit * inc_se, inc_high = est$inc + crit * inc_se,
    significant = sig, fitted = est$fitted, wpc = est$wpc, cum_wpc = cumsum(est$wpc),
    unbiased_slope = est$slope, slope_low = bci[1, ], slope_high = bci[2, ]
  )

  tsel <- adj_path(C[ia, , drop = FALSE], s[ia]) / adj_se(C[ia, , drop = FALSE], s[ia], cl[ia])
  j <- which.max(abs(tsel))
  rb <- adj_path(C[ib, , drop = FALSE], s[ib])[j]
  seb <- adj_se(C[ib, , drop = FALSE], s[ib], cl[ib])[j]
  gb <- length(unique(cl[ib]))
  choice <- tibble::tibble(
    window = window_label(c(window[1], days[j])), n_select = length(ia), n_test = length(ib),
    estimate = rb, std_error = seb, statistic = rb / seb,
    p_value = 2 * stats::pt(-abs(rb / seb), max(gb - 1, 1))
  )
  structure(
    list(
      summary = summ, path = path, window_choice = choice, window = window,
      n_events = length(ids), n_clusters = G, cluster = cluster, surprise = surprise,
      immediate = immediate, level = level, n_boot = n_boot, model = fit$model$label
    ),
    class = "es_adjustment"
  )
}

# Response path: the mean cumulative AR, or its OLS slope on the surprise.
adj_path <- function(C, s) {
  if (is.null(s)) {
    return(unname(colMeans(C)))
  }
  x <- s - mean(s)
  unname(drop(crossprod(x, C))) / sum(x^2)
}

# Influence of each cluster on the response per period: each event's
# influence on the mean (or the OLS slope on the surprise), summed within
# clusters. Rows come in sorted cluster order, as es_aar() orders events.
adj_influence <- function(X, s, cl) {
  dev <- sweep(X, 2, colMeans(X))
  psi <- if (is.null(s)) {
    dev / nrow(X)
  } else {
    x <- s - mean(s)
    x * (dev - outer(x, adj_path(X, s))) / sum(x^2)
  }
  rowsum(psi, cl)
}

# Cluster-robust standard error of each period's response. With one event
# per cluster and no surprise this is the cross-sectional sd / sqrt(N).
adj_se <- function(X, s, cl) {
  G <- length(unique(cl))
  unname(sqrt(G / (G - 1) * colSums(adj_influence(X, s, cl)^2)))
}

# Every measure of one (re)sample: the path, its increments and shares, the
# WPC, the unbiasedness slopes, the adjustment curve and the summary terms.
adj_measures <- function(M, C, s, immediate, share) {
  L <- ncol(C)
  R <- adj_path(C, s)
  sh <- R / R[L]
  pa <- partial_adjust(R)
  delta <- C[, L]
  dev <- sweep(C, 2, colMeans(C))
  ttq <- vapply(share, function(q) which(sh >= q)[1], 1L)
  list(
    R = R, share = sh, inc = diff(c(0, R)), fitted = pa$fitted,
    wpc = unname(colSums(sign(delta) * M)) / sum(abs(delta)),
    slope = unname(drop(crossprod(dev, dev[, L])) / colSums(dev^2)),
    terms = c(
      total = R[L], immediate = R[immediate], delayed_ratio = 1 - R[immediate] / R[L],
      theta = pa$theta, half_life = pa$half_life,
      stats::setNames(as.numeric(ttq), sprintf("time_to_%g", 100 * share))
    )
  )
}

# Least-squares fit of R_k = A (1 - theta^k). A is linear given theta, so it
# is profiled out; a grid over half-lives finds the global minimum and
# optimize() refines it between the neighbouring grid points.
partial_adjust <- function(R) {
  k <- seq_along(R)
  ssr <- function(th) {
    x <- 1 - th^k
    sum(R^2) - sum(x * R)^2 / sum(x^2)
  }
  grid <- c(0, 0.5^(1 / exp(seq(log(0.05), log(100 * length(R)), length.out = 200))))
  j <- which.min(vapply(grid, ssr, 0))
  th <- if (j %in% c(1, length(grid))) {
    grid[j]
  } else {
    stats::optimize(ssr, grid[c(j - 1, j + 1)], tol = 1e-10)$minimum
  }
  if (ssr(th) > ssr(grid[j])) th <- grid[j]
  x <- 1 - th^k
  list(theta = th, half_life = if (th == 0) 0 else log(0.5) / log(th), fitted = x * sum(x * R) / sum(x^2))
}

#' @export
print.es_adjustment <- function(x, ...) {
  s <- stats::setNames(x$summary$estimate, x$summary$term)
  ci <- function(t) {
    r <- x$summary[x$summary$term == t, ]
    sprintf("[%.3g, %.3g]", r$conf_low, r$conf_high)
  }
  cat(sprintf(
    "<es_adjustment> %s, window %s, %d events (%d %ss), response = %s\n", x$model,
    window_label(x$window), x$n_events, x$n_clusters, x$cluster,
    if (is.null(x$surprise)) "CAAR" else sprintf("slope on `%s`", x$surprise)
  ))
  p <- x$path
  cat(sprintf(
    "  Total %.4g (t = %.2f); first %d period%s %.4g, delayed ratio %.3f %s\n", s[["total"]],
    p$statistic[nrow(p)], x$immediate, plural(x$immediate), s[["immediate"]], s[["delayed_ratio"]], ci("delayed_ratio")
  ))
  cat(sprintf(
    "  Partial adjustment: theta %.3f %s, half-life %.2f periods %s\n", s[["theta"]], ci("theta"),
    s[["half_life"]], ci("half_life")
  ))
  for (t in grep("^time_to_", names(s), value = TRUE)) {
    cat(sprintf("  %s%% of the response by period %d %s\n", sub("time_to_", "", t), as.integer(s[[t]]), ci(t)))
  }
  cat(if (is.na(s[["last_significant"]])) {
    sprintf("  No period significant under the %g%% sup-t band\n", 100 * x$level)
  } else {
    sprintf(
      "  Effect lasts at least through period %d (%g%% sup-t band)\n",
      as.integer(s[["last_significant"]]), 100 * x$level
    )
  })
  w <- x$window_choice
  cat(sprintf(
    "  Window chosen on half the events: %s; on the other half %.4g (t = %.2f, p = %s)\n",
    w$window, w$estimate, w$statistic, format_p(w$p_value)
  ))
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_adjustment <- function(x, what = c("summary", "path"), ...) {
  what <- match_choice(what, c("summary", "path"), "what")
  as_broom(x[[what]])
}

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_adjustment <- function(x, ...) {
  s <- stats::setNames(x$summary$estimate, x$summary$term)
  tibble::tibble(
    n_events = x$n_events, n_clusters = x$n_clusters, window = window_label(x$window),
    cluster = x$cluster, n_boot = x$n_boot, total = s[["total"]],
    half_life = s[["half_life"]], delayed_ratio = s[["delayed_ratio"]],
    last_significant = s[["last_significant"]]
  )
}

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_adjustment <- function(object, type = c("path", "wpc", "unbiased"), ...) {
  type <- match_choice(type, c("path", "wpc", "unbiased"), "type")
  p <- object$path
  x_lab <- "Period relative to event"
  g <- ggplot2::ggplot(p, ggplot2::aes(x = .data$event_time))
  switch(type,
    path = {
      q <- stats::qt(1 - (1 - object$level) / 2, max(object$n_clusters - 1, 1))
      g + ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
        ggplot2::geom_ribbon(ggplot2::aes(
          ymin = .data$response - q * .data$std_error,
          ymax = .data$response + q * .data$std_error
        ), fill = "#4C72B0", alpha = 0.2) +
        ggplot2::geom_line(ggplot2::aes(y = .data$response), colour = "#4C72B0") +
        ggplot2::geom_point(ggplot2::aes(y = .data$response, shape = .data$significant), colour = "#4C72B0") +
        ggplot2::geom_line(ggplot2::aes(y = .data$fitted), colour = "#C44E52", linetype = "dashed") +
        ggplot2::scale_shape_manual(values = c(`FALSE` = 1, `TRUE` = 16), name = "Increment significant\n(sup-t)") +
        ggplot2::labs(
          x = x_lab, y = if (is.null(object$surprise)) "CAAR" else "Response per unit of surprise",
          title = "Cumulative response and partial adjustment fit",
          subtitle = "Dashed: fitted A(1 - theta^k). Band: pointwise interval"
        )
    },
    wpc = g + ggplot2::geom_col(ggplot2::aes(y = .data$wpc), fill = "#4C72B0") +
      ggplot2::geom_hline(yintercept = 1 / nrow(p), linetype = "dashed", colour = "grey40") +
      ggplot2::labs(
        x = x_lab, y = "Weighted price contribution",
        title = "Where the move happens (Barclay and Warner 1993)",
        subtitle = "Dashed line: share per period if moves were spread evenly"
      ),
    unbiased = g + ggplot2::geom_hline(yintercept = 1, linetype = "dashed", colour = "grey40") +
      ggplot2::geom_ribbon(
        ggplot2::aes(ymin = .data$slope_low, ymax = .data$slope_high),
        fill = "#4C72B0", alpha = 0.2
      ) +
      ggplot2::geom_line(ggplot2::aes(y = .data$unbiased_slope), colour = "#4C72B0") +
      ggplot2::labs(
        x = x_lab, y = "Slope of final on cumulative response",
        title = "Unbiasedness regressions (Biais, Hillion and Spatt 1999)",
        subtitle = "Above 1: early moves continue. Below 1: they reverse"
      )
  )
}
