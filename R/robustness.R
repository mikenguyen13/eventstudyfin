#' Bootstrap inference for CAARs and mean BHARs
#'
#' Resamples events (or event dates) with replacement to test whether the
#' mean CAR or BHAR is zero without assuming normality.
#'
#' * `method = "t"` (default): bootstrap-t. The statistic
#'   \eqn{t = \bar x / se(\bar x)} is compared with the distribution of
#'   \eqn{t^*_b = (\bar x^*_b - \bar x)/se^*_b}, which imposes the null by
#'   centring; the p-value is the share of \eqn{|t^*_b| \ge |t|} and the
#'   interval is \eqn{[\bar x - q_{1-a/2} se, \bar x - q_{a/2} se]} (Efron
#'   and Tibshirani 1993, ch. 12). Bootstrap-t is more accurate than the
#'   percentile method for skewed measures.
#' * `method = "percentile"`: percentile interval of \eqn{\bar x^*_b}; the
#'   p-value is twice the share of centred draws beyond \eqn{\bar x}.
#' * `method = "skew_adj"`: the bootstrapped skewness-adjusted t of Lyon,
#'   Barber and Tsai (1999) for long-horizon BHARs. Resamples of size
#'   \eqn{n_b = } `subsample` \eqn{\times N} give the null distribution of
#'   Johnson's (1978) statistic; the p-value uses its (asymmetric) tails.
#'   No interval is reported for this method.
#' * `method = "wild"`: wild bootstrap-t with the null imposed. Each draw
#'   multiplies the measures by random weights \eqn{v_g}, one per cluster
#'   (see `weights`), and recomputes \eqn{t^* = \bar x^*/se^*}.
#'   Nothing is resampled, so every event keeps its own variance: robust to
#'   event-induced and heterogeneous variance, and with `cluster = "date"`
#'   the wild cluster bootstrap that stays accurate with few event dates
#'   (Cameron, Gelbach and Miller 2008; Webb 2023). The p-value is the
#'   share of \eqn{|t^*| \ge |t|}; the interval is
#'   \eqn{\bar x \pm q_{1-a}(|t^*|)\, se}.
#'
#' **Clustering.** With `cluster = "date"`, whole event dates are resampled
#' (a block bootstrap), so events announced on the same day, which share
#' market-wide shocks, stay together and the standard error \eqn{se} is
#' clustered by date (Cameron, Gelbach and Miller 2008).
#'
#' @param fit An `es_fit`.
#' @param window A window `c(start, end)`, a list of windows, `"daily"` or
#'   `"cumulative"`, as in [es_test()].
#' @param measure `"car"` (default) or `"bhar"`.
#' @param method `"t"` (default), `"percentile"`, `"skew_adj"` or `"wild"`.
#' @param cluster `"event"` (default) or `"date"`: the resampling unit.
#' @param n_boot Number of bootstrap draws. Default 999.
#' @param level Confidence level of the interval. Default 0.95.
#' @param subsample For `method = "skew_adj"`, resample size as a share of
#'   N. Default 0.25, as in Lyon, Barber and Tsai (1999).
#' @param benchmark For BHARs: `"model"` or `"market"`, see [es_bhar()].
#' @param weights For `method = "wild"`: `"auto"` (default: Rademacher
#'   \eqn{\pm 1}, or Webb's six-point weights \eqn{\pm\sqrt{1/2}, \pm 1,
#'   \pm\sqrt{3/2}} when there are fewer than 12 clusters, since two-point
#'   weights allow only \eqn{2^G} distinct draws), `"rademacher"`, `"webb"`
#'   or `"mammen"` (Mammen 1993: \eqn{-(\sqrt5-1)/2} with probability
#'   \eqn{(\sqrt5+1)/(2\sqrt5)}, else \eqn{(\sqrt5+1)/2}; mean 0, variance 1
#'   and third moment 1, so draws keep the skewness of the measures).
#' @param seed Optional seed; the global RNG state is restored afterwards.
#'
#' @return An object of class `es_bootstrap` with `result` (tibble per
#'   window: `window`, `n`, `n_clusters`, `estimate`, `std_error`,
#'   `statistic`, `p_value`, `conf_low`, `conf_high`, `method`, `cluster`,
#'   `n_boot`) and `draws` (list of bootstrap statistics per window).
#'   `tidy()` returns `result`; `autoplot()` draws the bootstrap
#'   distribution.
#'
#' @references
#' Cameron, A. C., Gelbach, J. B., & Miller, D. L. (2008). Bootstrap-based
#' improvements for inference with clustered errors. *Review of Economics
#' and Statistics*, 90(3), 414-427.
#'
#' Davison, A. C., & Hinkley, D. V. (1997). *Bootstrap Methods and Their
#' Application*. Cambridge University Press.
#'
#' Efron, B., & Tibshirani, R. J. (1993). *An Introduction to the
#' Bootstrap*. Chapman & Hall.
#'
#' Johnson, N. J. (1978). Modified t tests and confidence intervals for
#' asymmetrical populations. *Journal of the American Statistical
#' Association*, 73(363), 536-544.
#'
#' Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
#' tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
#' 165-201.
#'
#' Mammen, E. (1993). Bootstrap and wild bootstrap for high dimensional
#' linear models. *Annals of Statistics*, 21(1), 255-285.
#'
#' Webb, M. D. (2023). Reworking wild bootstrap-based inference for
#' clustered errors. *Canadian Journal of Economics*, 56(3), 839-858.
#' @family robustness
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' es_bootstrap(fit, window = list(c(0, 0), c(-1, 1)), n_boot = 499, seed = 1)
#' es_bootstrap(fit,
#'   window = c(0, 10), measure = "bhar", method = "skew_adj",
#'   n_boot = 499, seed = 1
#' )
es_bootstrap <- function(fit, window = NULL, measure = c("car", "bhar"),
                         method = c("t", "percentile", "skew_adj", "wild"),
                         cluster = c("event", "date"), n_boot = 999L, level = 0.95,
                         subsample = 0.25, benchmark = c("model", "market"),
                         weights = c("auto", "rademacher", "webb", "mammen"), seed = NULL) {
  check_fit(fit)
  weights <- match_choice(weights, c("auto", "rademacher", "webb", "mammen"), "weights")
  measure <- match_choice(measure, c("car", "bhar"), "measure")
  method <- match_choice(method, c("t", "percentile", "skew_adj", "wild"), "method")
  cluster <- match_choice(cluster, c("event", "date"), "cluster")
  benchmark <- match_choice(benchmark, c("model", "market"), "benchmark")
  n_boot <- check_count(n_boot, "n_boot", min = 99)
  es_check(is.numeric(subsample) && subsample > 0 && subsample <= 1, "`subsample` must be in (0, 1].")
  windows <- resolve_windows(window %||% default_window(fit$spec, measure), fit$spec)
  a <- (1 - level) / 2
  with_seed(seed, {
    res <- lapply(windows, function(w) {
      tb <- if (measure == "car") car_table(fit, w) else es_bhar(fit, w, benchmark = benchmark)
      y <- if (measure == "car") tb$car else tb$bhar
      cl <- if (cluster == "date") {
        format(fit$events$trading_date[match(tb$event_id, fit$events$event_id)])
      } else {
        tb$event_id
      }
      ok <- !is.na(y)
      y <- y[ok]
      cl <- cl[ok]
      boot_mean(y, cl, method, n_boot, a, subsample, weights)
    })
    result <- do.call(rbind, Map(function(r, w) cbind(window = window_label(w), r$summary), res, windows))
    result$method <- method
    result$cluster <- cluster
    result$n_boot <- n_boot
    structure(
      list(
        result = tibble::as_tibble(result), draws = lapply(res, `[[`, "draws"),
        measure = measure, level = level
      ),
      class = "es_bootstrap"
    )
  })
}

# Bootstrap of a (cluster-)mean. Draws whole clusters; se is the clustered
# standard error of the mean (the cross-sectional one when clusters are events).
boot_mean <- function(y, cl, method, B, a, subsample, weights = "auto") {
  n <- length(y)
  groups <- split(seq_len(n), cl)
  G <- length(groups)
  se_fn <- function(v, g) {
    s <- vapply(g, function(ix) sum(v[ix] - mean(v)), 0) # cluster sums of deviations
    sqrt(length(g) / (length(g) - 1) * sum(s^2)) / length(v)
  }
  m <- mean(y)
  se <- se_fn(y, groups)
  if (method == "wild") {
    # Null imposed: under H0 the restricted residuals are y itself, so each
    # draw reweights whole clusters.
    gid <- match(cl, names(groups))
    if (weights == "auto") weights <- if (G < 12) "webb" else "rademacher"
    pts <- switch(weights,
      rademacher = c(-1, 1),
      webb = c(-sqrt(1.5), -1, -sqrt(0.5), sqrt(0.5), 1, sqrt(1.5)),
      mammen = c(-(sqrt(5) - 1) / 2, (sqrt(5) + 1) / 2)
    )
    prob <- if (weights == "mammen") c(sqrt(5) + 1, sqrt(5) - 1) / (2 * sqrt(5))
    draws <- replicate(B, {
      v <- y * sample(pts, G, replace = TRUE, prob = prob)[gid]
      mean(v) / se_fn(v, groups)
    })
    stat <- m / se
    p <- boot_p(abs(draws) >= abs(stat))
    q <- stats::quantile(abs(draws), 1 - 2 * a, names = FALSE, na.rm = TRUE)
    ci <- m + c(-1, 1) * q * se
  } else if (method == "skew_adj") {
    t0 <- skew_adj_t(y)
    nb <- max(3L, ceiling(subsample * G))
    draws <- replicate(B, {
      g <- groups[sample.int(G, nb, replace = TRUE)]
      skew_adj_t(y[unlist(g)], center = m)
    })
    p <- min(1, 2 * min(boot_p(draws >= t0), boot_p(draws <= t0)))
    ci <- c(NA_real_, NA_real_) # Lyon, Barber and Tsai test only; no interval
    stat <- t0
  } else {
    draws <- replicate(B, {
      g <- groups[sample.int(G, G, replace = TRUE)]
      v <- y[unlist(g)]
      reidx <- rep(seq_along(g), lengths(g))
      mb <- mean(v)
      if (method == "t") (mb - m) / se_fn(v, split(seq_along(v), reidx)) else mb
    })
    if (method == "t") {
      stat <- m / se
      p <- boot_p(abs(draws) >= abs(stat))
      ci <- m - stats::quantile(draws, c(1 - a, a), names = FALSE, na.rm = TRUE) * se
    } else {
      stat <- m / se
      p <- min(1, 2 * min(boot_p(draws - m >= m), boot_p(draws - m <= m)))
      ci <- stats::quantile(draws, c(a, 1 - a), names = FALSE)
    }
  }
  list(
    summary = data.frame(
      n = n, n_clusters = G, estimate = m, std_error = se, statistic = stat,
      p_value = p, conf_low = ci[1], conf_high = ci[2]
    ),
    draws = draws
  )
}

# Johnson (1978) skewness-adjusted t, as in Lyon, Barber and Tsai (1999).
skew_adj_t <- function(x, center = 0) {
  n <- length(x)
  s <- stats::sd(x)
  S <- (mean(x) - center) / s
  g <- sum((x - mean(x))^3) / (n * s^3)
  sqrt(n) * (S + g * S^2 / 3 + g / (6 * n))
}

#' @export
print.es_bootstrap <- function(x, ...) {
  r <- x$result
  cat(sprintf(
    "<es_bootstrap> %s of the mean %s, %d draws, resampling %ss\n",
    c(
      t = "Bootstrap-t", percentile = "Percentile bootstrap",
      skew_adj = "Skewness-adjusted bootstrap", wild = "Wild bootstrap-t"
    )[[r$method[1]]],
    toupper(x$measure), r$n_boot[1], r$cluster[1]
  ))
  print(
    data.frame(
      window = r$window, n = r$n, clusters = r$n_clusters,
      estimate = sprintf("%.5f", r$estimate), statistic = sprintf("%.2f", r$statistic),
      p_boot = format_p(r$p_value),
      ci = sprintf("[%.5f, %.5f]", r$conf_low, r$conf_high)
    ),
    row.names = FALSE, right = FALSE
  )
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_bootstrap <- function(x, ...) as_broom(x$result)

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_bootstrap <- function(object, ...) {
  r <- object$result
  d <- do.call(rbind, Map(function(v, w) data.frame(window = w, draw = v), object$draws, r$window))
  d$window <- factor(d$window, levels = r$window)
  obs <- data.frame(
    window = factor(r$window, levels = r$window),
    value = if (r$method[1] == "percentile") r$estimate else r$statistic
  )
  ggplot2::ggplot(d, ggplot2::aes(x = .data$draw)) +
    ggplot2::geom_histogram(bins = 40, fill = "#4C72B0", colour = "white", alpha = 0.85) +
    ggplot2::geom_vline(
      data = obs, ggplot2::aes(xintercept = .data$value), colour = "#C44E52",
      linewidth = 0.9
    ) +
    ggplot2::facet_wrap(~window, scales = "free") +
    ggplot2::labs(
      x = if (r$method[1] == "percentile") "Bootstrap mean" else "Bootstrap statistic under the null",
      y = "Draws", title = "Bootstrap distribution",
      subtitle = "Red line: observed value"
    )
}

#' Placebo (pseudo-event) tests: size and power on your own data
#'
#' Draws random event dates for the same firms, reruns the event study on
#' these pseudo-events, and records how often each test rejects. With no
#' injected abnormal return the rejection rate estimates each test's
#' **size** on your data (it should be close to `alpha`); with
#' `abnormal > 0` added on the pseudo-event days it estimates **power**.
#' This is the design of Brown and Warner (1980, 1985), who drew random
#' securities and dates from CRSP; here the securities are your sample, so
#' the check reflects your market, period and data quality.
#'
#' The placebo distribution also gives an empirical p-value for the actual
#' result: the share of placebo samples (with `abnormal = 0`) whose
#' statistic is at least as extreme as the actual one. Pseudo-event dates
#' are drawn so that the event window and at least `min_estimation` days of
#' a pre-event estimation window fit in the firm's return history, and are
#' at least `exclude` trading days from any actual event of the firm.
#' Events of other samples, such as other announcements in the same study,
#' are not known here: drop their dates by giving `x` all events, or check
#' the pseudo-dates the history allows.
#'
#' **Clustered events.** When events share a date (a market-wide shock, an
#' index change, a regulation), their abnormal returns are correlated, and
#' pseudo-events drawn independently per firm lose that correlation, so the
#' placebo distribution is too narrow and the empirical p-values too small.
#' With `cluster = "date"`, all events of one actual date move together to
#' one pseudo-date, drawn from the days that suit every firm of the group,
#' so each placebo sample keeps the clustering of the real one.
#'
#' @param x An `es_data` object (calendar layout).
#' @param n_sims Number of placebo samples per abnormal-return level.
#' @param abnormal Abnormal returns to inject (0 = size).
#' @param abnormal_window Relative days receiving the abnormal return
#'   (spread evenly).
#' @param model,test,window,alternative,measure Passed to [es_fit()] and
#'   [es_test()].
#' @param alpha Significance level for rejection rates.
#' @param exclude Minimum distance in trading days between a pseudo-event
#'   and any actual event of the same firm. Default: the event-window
#'   length.
#' @param cluster `"event"` (default): one pseudo-date per event.
#'   `"date"`: one pseudo-date per actual event date, shared by its events.
#' @param seed Optional seed; the global RNG state is restored afterwards.
#'
#' @return An object of class `es_placebo` (also `es_brown_warner`, so
#'   `autoplot()` draws power curves): `summary` (rejection rates by
#'   `abnormal` and `test`, with Monte Carlo standard errors), `raw` (one
#'   row per sample and test), `actual` (the [es_test()] result on the real
#'   events, with `empirical_p` from the placebo distribution) and
#'   `settings`.
#'
#' @references
#' Brown, S. J., & Warner, J. B. (1980). Measuring security price
#' performance. *Journal of Financial Economics*, 8(3), 205-258.
#'
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#' @family robustness
#' @export
#' @examples
#' \donttest{
#' d <- es_data(sim_returns, sim_events,
#'   market = "mkt",
#'   estimation_window = c(-120, -11)
#' )
#' pl <- es_placebo(d,
#'   n_sims = 10, abnormal = c(0, 0.01),
#'   test = c("t", "bmp"), seed = 1
#' )
#' pl
#' }
es_placebo <- function(x, n_sims = 100L, abnormal = 0, abnormal_window = c(0L, 0L),
                       model = "market", test = c("t", "bmp", "corrado"), window = NULL,
                       alternative = "two.sided", measure = "car", alpha = 0.05,
                       exclude = NULL, cluster = c("event", "date"), seed = NULL) {
  check_calendar_data(x)
  cluster <- match_choice(cluster, c("event", "date"), "cluster")
  n_sims <- check_count(n_sims, "n_sims", min = 1)
  es_check(is.numeric(abnormal) && length(abnormal) > 0, "`abnormal` must be a numeric vector.")
  abnormal_window <- check_sub_window(abnormal_window, x$spec, "abnormal_window")
  windows <- resolve_windows(window %||% default_window(x$spec, measure), x$spec)
  sp <- x$spec
  exclude <- exclude %||% (diff(sp$event_window) + 1L)
  actual <- es_test(es_fit(x, model, quiet = TRUE),
    test = test, window = windows,
    alternative = alternative, measure = measure
  )
  cal <- x$calendar
  ev <- x$events[x$events$status == "ok", , drop = FALSE]
  r <- x$returns[!is.na(x$returns$ret), , drop = FALSE]
  span <- tapply(match_date(r$date, cal), r$firm, range, simplify = FALSE)
  taken <- split(match_date(x$events$trading_date, cal), x$events$firm)
  lo <- min(sp$estimation_window[1], sp$event_window[1])
  hi <- max(sp$estimation_window[2], sp$event_window[2])
  # A pre-event estimation window may start before the firm's history, as
  # es_data() allows, if it still holds `min_estimation` days: else one
  # recently listed firm empties the pool of a whole date cluster.
  if (!isTRUE(sp$per_event) && sp$estimation_window[2] < sp$event_window[1]) {
    lo <- min(sp$event_window[1], sp$estimation_window[2] - sp$min_estimation + 1L)
  }
  # Candidate days per firm: the windows inside the firm's history, away
  # from every actual event of the firm.
  cand <- lapply(unique(ev$firm), function(f) {
    s <- span[[f]]
    d <- seq(s[1] - lo, s[2] - hi)
    d[vapply(d, function(z) all(abs(z - taken[[f]]) >= exclude, na.rm = TRUE), NA)]
  })
  names(cand) <- unique(ev$firm)
  # Events that move together: one draw per group, from the days that suit
  # every firm in it.
  grp <- if (cluster == "date") format(ev$trading_date) else ev$event_id
  pool <- lapply(split(ev$firm, factor(grp, unique(grp))), function(f) Reduce(intersect, cand[unique(f)]))
  es_check(any(lengths(pool) > 0), "No firm has room for a pseudo-event.",
    type = "no_events",
    fix = "Use a longer return history, a shorter estimation window or a smaller `exclude`."
  )
  with_seed(seed, {
    raw <- list()
    for (s in seq_len(n_sims)) {
      ok <- lengths(pool[grp]) > 0
      pick <- vapply(pool[lengths(pool) > 0], function(v) v[sample.int(length(v), 1)], 1L)
      day <- unname(pick[grp[ok]])
      pe <- data.frame(
        firm = ev$firm[ok], event_date = cal[day],
        event_id = paste0(ev$event_id[ok], "_p", s), stringsAsFactors = FALSE
      )
      # a pseudo-event keeps the windows of the event it stands in for
      if (isTRUE(sp$per_event)) pe <- cbind(pe, ev[ok, per_event_cols, drop = FALSE])
      if (!is.null(sp$market_by)) pe[[sp$market_by]] <- ev[[sp$market_by]][ok]
      d <- tryCatch(rebuild_es_data(x, pe), error = function(e) NULL)
      if (is.null(d)) next
      for (a in abnormal) {
        dd <- inject_abnormal(d, a, abnormal_window)
        f <- tryCatch(es_fit(dd, model, quiet = TRUE), error = function(e) NULL)
        if (is.null(f)) next
        tt <- es_test(f, test = test, window = windows, alternative = alternative, measure = measure)
        raw[[length(raw) + 1]] <- data.frame(
          abnormal = a, sim = s, test = tt$test, window = tt$window,
          statistic = tt$statistic, p_value = tt$p_value,
          estimate = tt$estimate, stringsAsFactors = FALSE
        )
      }
    }
  })
  es_check(length(raw) > 0, "No placebo sample could be fitted.", type = "no_events")
  raw <- do.call(rbind, raw)
  summ <- rejection_summary(raw, alpha)
  null <- raw[raw$abnormal == 0, , drop = FALSE]
  actual$empirical_p <- vapply(seq_len(nrow(actual)), function(i) {
    z <- null$statistic[null$test == actual$test[i] & null$window == actual$window[i]]
    z <- z[!is.na(z)]
    if (!length(z) || is.na(actual$statistic[i])) NA_real_ else boot_p(abs(z) >= abs(actual$statistic[i]))
  }, 0)
  structure(
    list(
      summary = tibble::as_tibble(summ), raw = tibble::as_tibble(raw), actual = actual,
      settings = list(
        n_sims = n_sims, n_events = nrow(ev),
        model = if (is.character(model)) model else model$name,
        window = windows[[1]],
        alpha = alpha, alternative = alternative, exclude = exclude, cluster = cluster
      )
    ),
    class = c("es_placebo", "es_brown_warner")
  )
}

rejection_summary <- function(raw, alpha) {
  key <- paste(raw$abnormal, raw$test, sep = "\r")
  grp <- split(raw, factor(key, levels = unique(key)))
  out <- do.call(rbind, lapply(grp, function(g) {
    p <- mean(g$p_value < alpha, na.rm = TRUE)
    n <- sum(!is.na(g$p_value))
    data.frame(
      abnormal = g$abnormal[1], test = g$test[1], n_sims = n, rejection_rate = p,
      mc_se = sqrt(p * (1 - p) / n), mean_statistic = mean(g$statistic, na.rm = TRUE),
      sd_statistic = stats::sd(g$statistic, na.rm = TRUE), stringsAsFactors = FALSE
    )
  }))
  rownames(out) <- NULL
  out
}

#' @export
print.es_placebo <- function(x, ...) {
  NextMethod()
  a <- x$actual
  cat("Actual events, with empirical p-values from the placebo distribution:\n")
  print(
    data.frame(
      test = a$test, window = a$window, statistic = sprintf("%.2f", a$statistic),
      p_value = format_p(a$p_value), empirical_p = format_p(a$empirical_p)
    ),
    row.names = FALSE, right = FALSE
  )
  invisible(x)
}

check_calendar_data <- function(x) {
  es_check(inherits(x, "es_data") && identical(x$spec$layout, "calendar") && !is.null(x$returns),
    "`x` must be an es_data object in the calendar layout.",
    fix = "Build it with es_data(returns, events, ...) using calendar dates."
  )
}

# Rebuild es_data from the stored, already transformed history with new
# events or windows, keeping every other setting.
rebuild_es_data <- function(x, events, ...) {
  sp <- x$spec
  roles <- setdiff(names(x$market), "date")
  fac <- setdiff(roles, c("market", "rf"))
  args <- utils::modifyList(list(
    returns = as.data.frame(x$returns), events = events, market_data = as.data.frame(x$market),
    market = if ("market" %in% roles) "market", rf = if ("rf" %in% roles) "rf",
    factors = if (length(fac)) stats::setNames(fac, fac), calendar = sp$calendars %||% x$calendar,
    market_by = sp$market_by,
    event_id = if ("event_id" %in% names(events)) "event_id",
    volume = if ("volume" %in% names(x$returns)) "volume",
    estimation_window = if (isTRUE(sp$per_event)) {
      per_event_cols[1:2]
    } else {
      sp$estimation_window
    },
    event_window = if (isTRUE(sp$per_event)) per_event_cols[3:4] else sp$event_window,
    min_estimation = sp$min_estimation, max_missing_event = sp$max_missing_event,
    nontrading_event = sp$nontrading_event, overlap = sp$overlap,
    max_zero_returns = sp$max_zero_returns %||% 1, quiet = TRUE
  ), list(...))
  # the original build already warned about its calendars
  d <- suppressMessages(withCallingHandlers(do.call(es_data, args),
    eventstudyfin_warning_calendar = function(w) invokeRestart("muffleWarning")
  ))
  # the stored history is already on the analysis scale; keep its flags
  keep <- c("return_type", "excess", "winsorize", "trim")
  d$spec[keep] <- sp[keep]
  d$spec$columns[c("price", "dividend", "adjust")] <- sp$columns[c("price", "dividend", "adjust")]
  d
}

inject_abnormal <- function(d, a, window) {
  if (a == 0) {
    return(d)
  }
  inw <- d$panel$window == "event" & d$panel$event_time >= window[1] & d$panel$event_time <= window[2]
  d$panel$ret[inw] <- d$panel$ret[inw] + a / (diff(window) + 1)
  d
}

#' Sensitivity to the estimation window
#'
#' Re-runs the study with estimation windows of different lengths and
#' different gaps before the event window, and stacks the results with
#' [es_compare()]. Short windows give noisy normal-return estimates; long
#' ones risk parameter drift; a gap keeps pre-event leakage out of the
#' benchmark (MacKinlay 1997; Brown and Warner 1985). A result that moves
#' with these choices is fragile.
#'
#' The estimation window for length \eqn{L} and gap \eqn{g} ends \eqn{g}
#' trading days before the event window starts:
#' `c(event_window[1] - g - L, event_window[1] - g - 1)`. `min_estimation`
#' becomes the smaller of its current value and 80% of \eqn{L}.
#'
#' @param x An `es_data` object (calendar layout).
#' @param lengths Estimation-window lengths in trading days.
#' @param gaps Gaps in trading days between the estimation and event
#'   windows.
#' @param model,test,windows,measure Passed to [es_compare()].
#' @param common_events Evaluate every specification on the same events?
#'   Default `TRUE`.
#' @param ... Further arguments for [es_test()].
#'
#' @return An [es_compare()] object whose `model` column names the
#'   specification, e.g. `"L=120, gap=10"`.
#' @references
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#' @family robustness
#' @export
#' @examples
#' d <- es_data(sim_returns, sim_events, market = "mkt")
#' s <- es_sensitivity(d,
#'   lengths = c(100, 200), gaps = c(0, 20),
#'   test = c("t", "bmp"), windows = list(c(-1, 1))
#' )
#' es_table(s)
es_sensitivity <- function(x, lengths = c(60L, 120L, 240L), gaps = c(0L, 10L, 30L),
                           model = "market", test = c("t", "bmp"), windows = NULL,
                           measure = "car", common_events = TRUE, ...) {
  check_calendar_data(x)
  ew <- x$spec$event_window
  specs <- expand.grid(L = as.integer(lengths), gap = as.integer(gaps))
  es_check(all(specs$L > 2) && all(specs$gap >= 0), "`lengths` must exceed 2 and `gaps` be >= 0.")
  ev <- x$events[c("event_id", "firm", "event_date", setdiff(names(x$events), reserved_event_cols))]
  fits <- lapply(seq_len(nrow(specs)), function(i) {
    L <- specs$L[i]
    g <- specs$gap[i]
    d <- rebuild_es_data(x, ev,
      estimation_window = c(ew[1] - g - L, ew[1] - g - 1L),
      min_estimation = min(x$spec$min_estimation, ceiling(0.8 * L))
    )
    es_fit(d, model, quiet = TRUE)
  })
  names(fits) <- sprintf("L=%d, gap=%d", specs$L, specs$gap)
  es_compare(fits,
    test = test, windows = windows, measure = measure,
    common_events = common_events, ...
  )
}

#' Power and size curves by sample size
#'
#' Runs [es_brown_warner()] for several sample sizes, so you can see how
#' many events a study needs to detect an effect of a given size, and
#' whether each test keeps its nominal size. For power on your own data,
#' use [es_placebo()] with `abnormal > 0`.
#'
#' @param n_events Sample sizes (events per sample).
#' @param abnormal Abnormal returns to inject (0 = size).
#' @param n_sims Replications per cell.
#' @param ... Passed to [es_brown_warner()] (`test`, `model`, `window`,
#'   `dist`, `event_variance`, `clustered`, ...).
#' @param seed Optional seed.
#'
#' @return An object of class `es_power`: `summary` (the
#'   [es_brown_warner()] summaries with an `n_events` column) and
#'   `settings`. `autoplot()` draws power curves by test, one line per
#'   sample size.
#' @references
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#' @family robustness
#' @export
#' @examples
#' \donttest{
#' pw <- es_power(
#'   n_events = c(10, 30), abnormal = c(0, 0.01),
#'   n_sims = 5, test = c("t", "bmp"), seed = 1
#' )
#' pw
#' autoplot(pw)
#' }
es_power <- function(n_events = c(25L, 50L, 100L), abnormal = c(0, 0.0025, 0.005, 0.01),
                     n_sims = 100L, ..., seed = NULL) {
  es_check(
    is.numeric(n_events) && length(n_events) > 0 && all(n_events >= 3),
    "`n_events` must be sample sizes of at least 3."
  )
  with_seed(seed, {
    summ <- do.call(rbind, lapply(n_events, function(n) {
      b <- es_brown_warner(n_sims = n_sims, n_events = n, abnormal = abnormal, ...)
      cbind(n_events = as.integer(n), b$summary)
    }))
  })
  structure(
    list(
      summary = tibble::as_tibble(summ),
      settings = list(n_sims = n_sims, alpha = list(...)$alpha %||% 0.05)
    ),
    class = "es_power"
  )
}

#' @export
print.es_power <- function(x, ...) {
  s <- x$summary
  cat(sprintf("<es_power> %d replications per cell; rejection rates (size at AR=0)\n", x$settings$n_sims))
  w <- stats::reshape(as.data.frame(s[c("n_events", "test", "abnormal", "rejection_rate")]),
    idvar = c("n_events", "test"), timevar = "abnormal", direction = "wide"
  )
  names(w) <- sub("rejection_rate.", "AR=", names(w), fixed = TRUE)
  w[-(1:2)] <- lapply(w[-(1:2)], function(v) sprintf("%.3f", v))
  print(w, row.names = FALSE)
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_power <- function(x, ...) as_broom(x$summary)

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_power <- function(object, ...) {
  s <- object$summary
  s$n_events <- factor(s$n_events)
  ggplot2::ggplot(s, ggplot2::aes(
    x = .data$abnormal, y = .data$rejection_rate,
    colour = .data$n_events
  )) +
    ggplot2::geom_hline(yintercept = object$settings$alpha, linetype = "dashed", colour = "grey40") +
    ggplot2::geom_line() +
    ggplot2::geom_point() +
    ggplot2::facet_wrap(~test) +
    ggplot2::labs(
      x = "Injected abnormal return", y = "Rejection rate", colour = "Events",
      title = "Power and size by sample size",
      subtitle = "Dashed line: nominal size"
    )
}

# Bootstrap p-value (1 + #exceedances) / (B + 1): never exactly zero
# (Davison and Hinkley 1997, eq. 4.11).
boot_p <- function(hit) (1 + sum(hit, na.rm = TRUE)) / (1 + sum(!is.na(hit)))

#' Minimum detectable effect
#'
#' The smallest mean CAR that a cross-sectional t test at level `alpha`
#' detects with probability `power`, for the sample at hand and for other
#' sample sizes, so a null result can be read as "no effect larger than
#' ..." (Bloom 1995). It answers the design question behind
#' [es_power()] analytically, from the dispersion of your own CARs.
#'
#' With \eqn{s} the standard deviation of a CAR over `window`, the
#' minimum detectable effect for \eqn{N} events solves
#' \eqn{P(t_{N-1}(\delta\sqrt N/s_e) > q) = } `power` exactly (noncentral
#' t, as [stats::power.t.test()]); approximately
#' \eqn{(q_{1-\alpha/2} + q_{power})\, s_e/\sqrt N}. Here
#' \eqn{s_e = s\sqrt{v}}, where \eqn{v = (1 + (N-1)\bar\rho)/(1-\bar\rho)}
#' inflates the variance for the correlation \eqn{\bar\rho} of events whose
#' windows share calendar days (as in [es_diagnose()]) when
#' `correlation = TRUE`, and \eqn{v = 1} otherwise.
#'
#' `variance = "cross_section"` takes \eqn{s} from the observed CARs, which
#' includes any event-induced variance and any true effect heterogeneity;
#' `"model"` takes \eqn{s^2} as the mean prediction-error variance of the
#' CARs (what the estimation window implies under the null).
#'
#' @param fit An `es_fit` or `event_study` object.
#' @param window CAR window. Default `c(-1, 1)`.
#' @param n Sample sizes to evaluate. Default: the number of events.
#' @param alpha Significance level.
#' @param power Target power.
#' @param alternative `"two.sided"` (default) or `"one.sided"`.
#' @param variance `"cross_section"` (default) or `"model"`.
#' @param correlation Inflate the variance for cross-correlation of
#'   overlapping event windows? Default `FALSE`.
#' @return A tibble with one row per sample size: `n`, `mde` (in the units
#'   of the CAR), `sd` (\eqn{s_e}), `alpha`, `power`, `window`.
#' @references
#' Bloom, H. S. (1995). Minimum detectable effects: A simple way to report
#' the statistical power of experimental designs. *Evaluation Review*,
#' 19(5), 547-556.
#' @family robustness
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' es_mde(fit, n = c(20, 40, 100, 400))
es_mde <- function(fit, window = c(-1L, 1L), n = NULL, alpha = 0.05, power = 0.8,
                   alternative = c("two.sided", "one.sided"),
                   variance = c("cross_section", "model"), correlation = FALSE) {
  if (inherits(fit, "event_study")) fit <- fit$fit
  check_fit(fit)
  alternative <- match_choice(alternative, c("two.sided", "one.sided"), "alternative")
  variance <- match_choice(variance, c("cross_section", "model"), "variance")
  es_check(
    is.numeric(alpha) && length(alpha) == 1 && alpha > 0 && alpha < 0.5,
    "`alpha` must be a single number between 0 and 0.5."
  )
  es_check(
    is.numeric(power) && length(power) == 1 && power > alpha && power < 1,
    "`power` must be a single number between `alpha` and 1."
  )
  es_check(isTRUE(correlation) || isFALSE(correlation), "`correlation` must be TRUE or FALSE.")
  w <- check_sub_window(window, fit$spec)
  tb <- car_table(fit, w)
  tb <- tb[!is.na(tb$car) & !is.na(tb$var_car), , drop = FALSE]
  N <- nrow(tb)
  es_check(N >= 3, "es_mde() needs at least 3 events with a CAR.", type = "no_events")
  n <- if (is.null(n)) N else vapply(n, check_count, 1, arg = "n", min = 3)
  s <- if (variance == "model") sqrt(mean(tb$var_car)) else stats::sd(tb$car)
  rho <- 0
  if (correlation) {
    R <- residual_cor_matrix(fit, tb$event_id, min(30L, diff(fit$spec$estimation_window) + 1L))
    rho <- sum(R * window_overlap(fit, tb$event_id, w)) / (N * (N - 1))
  }
  se <- s * sqrt((1 + (n - 1) * rho) / (1 - rho))
  mde <- vapply(seq_along(n), function(k) {
    stats::power.t.test(
      n = n[k], sd = se[k], sig.level = alpha, power = power,
      type = "one.sample", alternative = alternative, tol = 1e-10
    )$delta
  }, 0)
  tibble::tibble(
    n = as.integer(n), mde = mde, sd = se, alpha = alpha, power = power,
    window = window_label(w)
  )
}
