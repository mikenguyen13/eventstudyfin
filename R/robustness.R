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
#'   (Rademacher \eqn{\pm 1}, or Webb's six-point weights when there are
#'   fewer than 12 clusters), and recomputes \eqn{t^* = \bar x^*/se^*}.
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
#' @param window A window `c(start, end)` or a list of windows. Default as
#'   in [es_test()].
#' @param measure `"car"` (default) or `"bhar"`.
#' @param method `"t"` (default), `"percentile"`, `"skew_adj"` or `"wild"`.
#' @param cluster `"event"` (default) or `"date"`: the resampling unit.
#' @param n_boot Number of bootstrap draws. Default 999.
#' @param level Confidence level of the interval. Default 0.95.
#' @param subsample For `method = "skew_adj"`, resample size as a share of
#'   N. Default 0.25, as in Lyon, Barber and Tsai (1999).
#' @param benchmark For BHARs: `"model"` or `"market"`, see [es_bhar()].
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
#' Webb, M. D. (2023). Reworking wild bootstrap-based inference for
#' clustered errors. *Canadian Journal of Economics*, 56(3), 839-858.
#' @family robustness
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' es_bootstrap(fit, window = list(c(0, 0), c(-1, 1)), n_boot = 499, seed = 1)
#' es_bootstrap(fit, window = c(0, 10), measure = "bhar", method = "skew_adj",
#'              n_boot = 499, seed = 1)
es_bootstrap <- function(fit, window = NULL, measure = c("car", "bhar"),
                         method = c("t", "percentile", "skew_adj", "wild"),
                         cluster = c("event", "date"), n_boot = 999L, level = 0.95,
                         subsample = 0.25, benchmark = c("model", "market"), seed = NULL) {
  check_fit(fit)
  measure <- match_choice(measure, c("car", "bhar"), "measure")
  method <- match_choice(method, c("t", "percentile", "skew_adj", "wild"), "method")
  cluster <- match_choice(cluster, c("event", "date"), "cluster")
  benchmark <- match_choice(benchmark, c("model", "market"), "benchmark")
  n_boot <- check_count(n_boot, "n_boot", min = 99)
  es_check(is.numeric(subsample) && subsample > 0 && subsample <= 1, "`subsample` must be in (0, 1].")
  window <- window %||% default_window(fit$spec, measure)
  windows <- lapply(if (is.list(window)) window else list(window), check_sub_window, spec = fit$spec)
  a <- (1 - level) / 2
  with_seed(seed, {
    res <- lapply(windows, function(w) {
      tb <- if (measure == "car") car_table(fit, w) else es_bhar(fit, w, benchmark = benchmark)
      y <- if (measure == "car") tb$car else tb$bhar
      cl <- if (cluster == "date") format(fit$events$trading_date[match(tb$event_id, fit$events$event_id)]) else
        tb$event_id
      ok <- !is.na(y)
      y <- y[ok]
      cl <- cl[ok]
      boot_mean(y, cl, method, n_boot, a, subsample)
    })
    result <- do.call(rbind, Map(function(r, w) cbind(window = window_label(w), r$summary), res, windows))
    result$method <- method
    result$cluster <- cluster
    result$n_boot <- n_boot
    structure(list(result = tibble::as_tibble(result), draws = lapply(res, `[[`, "draws"),
                   measure = measure, level = level),
              class = "es_bootstrap")
  })
}

# Bootstrap of a (cluster-)mean. Draws whole clusters; se is the clustered
# standard error of the mean (the cross-sectional one when clusters are events).
boot_mean <- function(y, cl, method, B, a, subsample) {
  n <- length(y)
  groups <- split(seq_len(n), cl)
  G <- length(groups)
  se_fn <- function(v, g) {
    s <- vapply(g, function(ix) sum(v[ix] - mean(v)), 0)   # cluster sums of deviations
    sqrt(length(g) / (length(g) - 1) * sum(s^2)) / length(v)
  }
  m <- mean(y)
  se <- se_fn(y, groups)
  if (method == "wild") {
    # Null imposed: under H0 the restricted residuals are y itself, so each
    # draw flips whole clusters; Webb's six-point weights when G < 12.
    gid <- match(cl, names(groups))
    pts <- if (G < 12) c(-sqrt(1.5), -1, -sqrt(0.5), sqrt(0.5), 1, sqrt(1.5)) else c(-1, 1)
    draws <- replicate(B, {
      v <- y * sample(pts, G, replace = TRUE)[gid]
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
    ci <- c(NA_real_, NA_real_)   # Lyon, Barber and Tsai test only; no interval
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
  list(summary = data.frame(n = n, n_clusters = G, estimate = m, std_error = se, statistic = stat,
                            p_value = p, conf_low = ci[1], conf_high = ci[2]),
       draws = draws)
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
  cat(sprintf("<es_bootstrap> %s of the mean %s, %d draws, resampling %ss\n",
              c(t = "Bootstrap-t", percentile = "Percentile bootstrap",
                skew_adj = "Skewness-adjusted bootstrap")[[r$method[1]]],
              toupper(x$measure), r$n_boot[1], r$cluster[1]))
  print(data.frame(window = r$window, n = r$n, clusters = r$n_clusters,
                   estimate = sprintf("%.5f", r$estimate), statistic = sprintf("%.2f", r$statistic),
                   p_boot = format_p(r$p_value),
                   ci = sprintf("[%.5f, %.5f]", r$conf_low, r$conf_high)),
        row.names = FALSE, right = FALSE)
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
  obs <- data.frame(window = factor(r$window, levels = r$window),
                    value = if (r$method[1] == "percentile") r$estimate else r$statistic)
  ggplot2::ggplot(d, ggplot2::aes(x = .data$draw)) +
    ggplot2::geom_histogram(bins = 40, fill = "#4C72B0", colour = "white", alpha = 0.85) +
    ggplot2::geom_vline(data = obs, ggplot2::aes(xintercept = .data$value), colour = "#C44E52",
                        linewidth = 0.9) +
    ggplot2::facet_wrap(~window, scales = "free") +
    ggplot2::labs(x = if (r$method[1] == "percentile") "Bootstrap mean" else "Bootstrap statistic under the null",
                  y = "Draws", title = "Bootstrap distribution",
                  subtitle = "Red line: observed value")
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
#' are drawn so that the estimation and event windows fit in the firm's
#' return history and are at least `exclude` trading days from any actual
#' event of the firm.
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
#' d <- es_data(sim_returns, sim_events, market = "mkt",
#'              estimation_window = c(-120, -11))
#' pl <- es_placebo(d, n_sims = 20, abnormal = c(0, 0.01),
#'                  test = c("t", "bmp"), seed = 1)
#' pl
#' }
es_placebo <- function(x, n_sims = 100L, abnormal = 0, abnormal_window = c(0L, 0L),
                       model = "market", test = c("t", "bmp", "corrado"), window = NULL,
                       alternative = "two.sided", measure = "car", alpha = 0.05,
                       exclude = NULL, seed = NULL) {
  check_calendar_data(x)
  n_sims <- check_count(n_sims, "n_sims", min = 1)
  es_check(is.numeric(abnormal) && length(abnormal) > 0, "`abnormal` must be a numeric vector.")
  abnormal_window <- check_sub_window(abnormal_window, x$spec, "abnormal_window")
  window <- window %||% default_window(x$spec, measure)
  sp <- x$spec
  exclude <- exclude %||% (diff(sp$event_window) + 1L)
  actual <- es_test(es_fit(x, model, quiet = TRUE), test = test, window = window,
                    alternative = alternative, measure = measure)
  cal <- x$calendar
  ev <- x$events[x$events$status == "ok", , drop = FALSE]
  r <- x$returns[!is.na(x$returns$ret), , drop = FALSE]
  span <- tapply(match(r$date, cal), r$firm, range, simplify = FALSE)
  taken <- split(match(x$events$trading_date, cal), x$events$firm)
  lo <- min(sp$estimation_window[1], sp$event_window[1])
  hi <- max(sp$estimation_window[2], sp$event_window[2])
  # Candidate days per firm: both windows inside the firm's history, away
  # from every actual event of the firm.
  cand <- lapply(unique(ev$firm), function(f) {
    s <- span[[f]]
    d <- seq(s[1] - lo, s[2] - hi)
    d[vapply(d, function(z) all(abs(z - taken[[f]]) >= exclude, na.rm = TRUE), NA)]
  })
  names(cand) <- unique(ev$firm)
  es_check(any(lengths(cand) > 0), "No firm has room for a pseudo-event.", type = "no_events",
           fix = "Use a longer return history, a shorter estimation window or a smaller `exclude`.")
  with_seed(seed, {
    raw <- list()
    for (s in seq_len(n_sims)) {
      ok <- lengths(cand[ev$firm]) > 0
      day <- vapply(cand[ev$firm[ok]], function(v) v[sample.int(length(v), 1)], 1L)
      pe <- data.frame(firm = ev$firm[ok], event_date = cal[day],
                       event_id = paste0(ev$event_id[ok], "_p", s), stringsAsFactors = FALSE)
      d <- tryCatch(rebuild_es_data(x, pe), error = function(e) NULL)
      if (is.null(d)) next
      for (a in abnormal) {
        dd <- inject_abnormal(d, a, abnormal_window)
        f <- tryCatch(es_fit(dd, model, quiet = TRUE), error = function(e) NULL)
        if (is.null(f)) next
        tt <- es_test(f, test = test, window = window, alternative = alternative, measure = measure)
        raw[[length(raw) + 1]] <- data.frame(abnormal = a, sim = s, test = tt$test, window = tt$window,
                                             statistic = tt$statistic, p_value = tt$p_value,
                                             estimate = tt$estimate, stringsAsFactors = FALSE)
      }
    }
  })
  es_check(length(raw) > 0, "No placebo sample could be fitted.", type = "no_events")
  raw <- do.call(rbind, raw)
  summ <- rejection_summary(raw, alpha)
  null <- raw[raw$abnormal == 0, , drop = FALSE]
  actual$empirical_p <- vapply(seq_len(nrow(actual)), function(i) {
    z <- null$statistic[null$test == actual$test[i] & null$window == actual$window[i]]
    if (!length(z)) NA_real_ else boot_p(abs(z) >= abs(actual$statistic[i]))
  }, 0)
  structure(list(summary = tibble::as_tibble(summ), raw = tibble::as_tibble(raw), actual = actual,
                 settings = list(n_sims = n_sims, n_events = nrow(ev),
                                 model = if (is.character(model)) model else model$name,
                                 window = if (is.list(window)) window[[1]] else window,
                                 alpha = alpha, alternative = alternative, exclude = exclude)),
            class = c("es_placebo", "es_brown_warner"))
}

rejection_summary <- function(raw, alpha) {
  key <- paste(raw$abnormal, raw$test, sep = "\r")
  grp <- split(raw, factor(key, levels = unique(key)))
  out <- do.call(rbind, lapply(grp, function(g) {
    p <- mean(g$p_value < alpha, na.rm = TRUE)
    n <- sum(!is.na(g$p_value))
    data.frame(abnormal = g$abnormal[1], test = g$test[1], n_sims = n, rejection_rate = p,
               mc_se = sqrt(p * (1 - p) / n), mean_statistic = mean(g$statistic, na.rm = TRUE),
               sd_statistic = stats::sd(g$statistic, na.rm = TRUE), stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out
}

#' @export
print.es_placebo <- function(x, ...) {
  NextMethod()
  a <- x$actual
  cat("Actual events, with empirical p-values from the placebo distribution:\n")
  print(data.frame(test = a$test, window = a$window, statistic = sprintf("%.2f", a$statistic),
                   p_value = format_p(a$p_value), empirical_p = format_p(a$empirical_p)),
        row.names = FALSE, right = FALSE)
  invisible(x)
}

check_calendar_data <- function(x) {
  es_check(inherits(x, "es_data") && identical(x$spec$layout, "calendar") && !is.null(x$returns),
           "`x` must be an es_data object in the calendar layout.",
           fix = "Build it with es_data(returns, events, ...) using calendar dates.")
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
    factors = if (length(fac)) stats::setNames(fac, fac), calendar = x$calendar,
    event_id = if ("event_id" %in% names(events)) "event_id",
    volume = if ("volume" %in% names(x$returns)) "volume",
    estimation_window = sp$estimation_window, event_window = sp$event_window,
    min_estimation = sp$min_estimation, max_missing_event = sp$max_missing_event,
    nontrading_event = sp$nontrading_event, overlap = sp$overlap,
    max_zero_returns = sp$max_zero_returns %||% 1, quiet = TRUE), list(...))
  d <- suppressMessages(do.call(es_data, args))
  # the stored history is already on the analysis scale; keep its flags
  keep <- c("return_type", "excess", "winsorize", "trim")
  d$spec[keep] <- sp[keep]
  d$spec$columns[c("price", "dividend", "adjust")] <- sp$columns[c("price", "dividend", "adjust")]
  d
}

inject_abnormal <- function(d, a, window) {
  if (a == 0) return(d)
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
#' s <- es_sensitivity(d, lengths = c(100, 200), gaps = c(0, 20),
#'                     test = c("t", "bmp"), windows = list(c(-1, 1)))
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
    d <- rebuild_es_data(x, ev, estimation_window = c(ew[1] - g - L, ew[1] - g - 1L),
                      min_estimation = min(x$spec$min_estimation, ceiling(0.8 * L)))
    es_fit(d, model, quiet = TRUE)
  })
  names(fits) <- sprintf("L=%d, gap=%d", specs$L, specs$gap)
  es_compare(fits, test = test, windows = windows, measure = measure,
             common_events = common_events, ...)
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
#' pw <- es_power(n_events = c(20, 50), abnormal = c(0, 0.005, 0.01),
#'                n_sims = 20, test = c("t", "bmp"), seed = 1)
#' pw
#' autoplot(pw)
#' }
es_power <- function(n_events = c(25L, 50L, 100L), abnormal = c(0, 0.0025, 0.005, 0.01),
                     n_sims = 100L, ..., seed = NULL) {
  es_check(is.numeric(n_events) && length(n_events) > 0 && all(n_events >= 3),
           "`n_events` must be sample sizes of at least 3.")
  with_seed(seed, {
    summ <- do.call(rbind, lapply(n_events, function(n) {
      b <- es_brown_warner(n_sims = n_sims, n_events = n, abnormal = abnormal, ...)
      cbind(n_events = as.integer(n), b$summary)
    }))
  })
  structure(list(summary = tibble::as_tibble(summ),
                 settings = list(n_sims = n_sims, alpha = list(...)$alpha %||% 0.05)),
            class = "es_power")
}

#' @export
print.es_power <- function(x, ...) {
  s <- x$summary
  cat(sprintf("<es_power> %d replications per cell; rejection rates (size at AR=0)\n", x$settings$n_sims))
  w <- stats::reshape(as.data.frame(s[c("n_events", "test", "abnormal", "rejection_rate")]),
                      idvar = c("n_events", "test"), timevar = "abnormal", direction = "wide")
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
  ggplot2::ggplot(s, ggplot2::aes(x = .data$abnormal, y = .data$rejection_rate,
                                  colour = .data$n_events)) +
    ggplot2::geom_hline(yintercept = object$settings$alpha, linetype = "dashed", colour = "grey40") +
    ggplot2::geom_line() +
    ggplot2::geom_point() +
    ggplot2::facet_wrap(~test) +
    ggplot2::labs(x = "Injected abnormal return", y = "Rejection rate", colour = "Events",
                  title = "Power and size by sample size",
                  subtitle = "Dashed line: nominal size")
}

# Bootstrap p-value (1 + #exceedances) / (B + 1): never exactly zero
# (Davison and Hinkley 1997, eq. 4.11).
boot_p <- function(hit) (1 + sum(hit, na.rm = TRUE)) / (1 + sum(!is.na(hit)))
