#' Characteristic-matched control firms
#'
#' Builds the per-event control sets used by the control-firm models
#' ([es_model_control()], `"synth"`, ...) and by [es_pseudo_portfolio()]:
#' for each event, the `n` firms closest to the event firm on firm
#' characteristics, optionally within exact-match cells (industry,
#' exchange).
#'
#' * `method = "lbt"`: Lyon, Barber and Tsai (1999) / Barber and Lyon
#'   (1997): candidates with the first variable (size, in levels) within
#'   70%-130% of the event firm's, ranked by the absolute difference in the
#'   second (book-to-market).
#' * `method = "distance"` (default): rank-based Euclidean distance on all
#'   `vars`, each converted to cross-sectional percentile ranks on the
#'   matching date, so variables on different scales count equally.
#'
#' Characteristics are taken point in time: with a `date` column, each
#' firm's latest observation on or before the event's trading date.
#'
#' @param x An `es_data` object (its events and trading dates are used).
#' @param chars Data frame of firm characteristics with a `firm` column, the
#'   `vars`, any `exact` columns, and optionally `date`.
#' @param vars Matching variables (columns of `chars`).
#' @param exact Columns that must match exactly (e.g. `"industry"`).
#' @param n Controls per event.
#' @param method `"distance"` or `"lbt"`.
#' @param exclude_events Drop firms that have an event in `x` (any date)?
#'   [es_model_control()] separately removes firms treated near each event.
#' @return A tibble with `event_id`, `firm` (the control), `rank` and
#'   `distance`, ready for `es_model_control(controls = )`.
#' @references
#' Barber, B. M., & Lyon, J. D. (1997). Detecting long-run abnormal stock
#' returns: The empirical power and specification of test statistics.
#' *Journal of Financial Economics*, 43(3), 341-372.
#'
#' Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
#' tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
#' 165-201.
#' @family causal
#' @export
#' @examples
#' set.seed(1)
#' firms <- unique(sim_returns$firm)
#' chars <- data.frame(firm = firms, size = exp(rnorm(length(firms), 6)),
#'                     btm = runif(length(firms)))
#' d <- es_data(sim_returns, sim_events[1:5, ], market = "mkt")
#' m <- es_match_controls(d, chars, vars = c("size", "btm"), n = 3)
#' head(m)
es_match_controls <- function(x, chars, vars, exact = NULL, n = 10L,
                              method = c("distance", "lbt"), exclude_events = FALSE) {
  es_check(inherits(x, "es_data"), "`x` must be an es_data object.", fix = "Pass es_data(...).")
  check_data_frame(chars, "chars")
  check_columns(chars, stats::setNames(c("firm", vars, exact), c("firm", vars, exact)), "chars")
  n <- check_count(n, "n", min = 1)
  method <- match_choice(method, c("distance", "lbt"), "method")
  es_check(method != "lbt" || length(vars) == 2,
           "`method = \"lbt\"` needs `vars = c(<size>, <book-to-market>)`.")
  chars <- as.data.frame(chars)
  chars$firm <- as.character(chars$firm)
  has_date <- "date" %in% names(chars)
  if (has_date) chars$date <- as_date_strict(chars$date, "date", "chars")
  ev <- x$events[x$events$status == "ok", , drop = FALSE]
  banned <- if (exclude_events) unique(x$events$firm) else character()

  out <- lapply(seq_len(nrow(ev)), function(i) {
    cs <- chars
    if (has_date) {
      # latest observation per firm on or before the event date (point in time)
      cs <- cs[cs$date <= ev$trading_date[i], , drop = FALSE]
      cs <- cs[order(cs$firm, cs$date), , drop = FALSE]
      cs <- cs[!duplicated(cs$firm, fromLast = TRUE), , drop = FALSE]
    }
    cs <- cs[stats::complete.cases(cs[vars]), , drop = FALSE]
    me <- cs[cs$firm == ev$firm[i], , drop = FALSE]
    if (!nrow(me)) return(NULL)
    pool <- cs[cs$firm != ev$firm[i] & !cs$firm %in% banned, , drop = FALSE]
    for (e in exact) pool <- pool[pool[[e]] %in% me[[e]][1], , drop = FALSE]
    if (!nrow(pool)) return(NULL)
    dist <- if (method == "lbt") {
      s <- pool[[vars[1]]] / me[[vars[1]]][1]
      pool <- pool[s >= 0.7 & s <= 1.3, , drop = FALSE]
      abs(pool[[vars[2]]] - me[[vars[2]]][1])
    } else {
      # percentile ranks within this date's cross-section, event firm included
      R <- vapply(vars, function(v) {
        z <- c(me[[v]][1], pool[[v]])
        (rank(z) - 1) / max(length(z) - 1, 1)
      }, numeric(nrow(pool) + 1))
      R <- matrix(R, ncol = length(vars))
      sqrt(rowSums(sweep(R[-1, , drop = FALSE], 2, R[1, ])^2))
    }
    if (!nrow(pool)) return(NULL)
    o <- order(dist)[seq_len(min(n, nrow(pool)))]
    data.frame(event_id = ev$event_id[i], firm = pool$firm[o], rank = seq_along(o),
               distance = dist[o], stringsAsFactors = FALSE)
  })
  res <- do.call(rbind, out)
  es_check(!is.null(res), "No event firm could be matched.", type = "no_events",
           fix = "Check that `chars` covers the event firms (and dates) and that `exact` cells are not empty.")
  miss <- setdiff(ev$event_id, res$event_id)
  if (length(miss)) es_warn(sprintf("%d event%s had no match: %s.", length(miss), plural(length(miss)),
                                    fmt_vec(utils::head(miss, 5))), type = "no_match")
  tibble::as_tibble(res)
}

#' Pseudo-portfolio (Ikenberry) bootstrap for long-run returns
#'
#' Ikenberry, Lakonishok and Vermaelen (1995) bootstrap: the mean
#' buy-and-hold abnormal return of the event firms is compared with the
#' distribution of means of *pseudo-portfolios*, each formed by replacing
#' every event firm with a randomly drawn matched firm (from `controls`)
#' over the same dates. Benchmark problems that affect any firm with those
#' characteristics (new-listing, rebalancing and skewness biases; Barber and
#' Lyon 1997) appear in the pseudo-portfolios too, so the comparison removes
#' them.
#'
#' @param x An `es_data` object (calendar layout) whose `returns` include
#'   the control firms.
#' @param controls Per-event control pools: a data frame with `event_id` and
#'   `firm`, e.g. from [es_match_controls()].
#' @param window Holding window `c(start, end)` in trading days relative to
#'   the event, inside the event window. Default: the post-event part.
#' @param n_sims Number of pseudo-portfolios.
#' @param seed Seed (restored afterwards).
#' @return An object of class `es_pseudo`: `estimate` (mean event BHAR),
#'   `pseudo_mean`, `adjusted` (estimate minus pseudo mean), `p_value`
#'   (two-sided, from the pseudo distribution), `draws` (pseudo means),
#'   `events` (per-event BHAR and pool size). Methods: print, tidy, glance,
#'   autoplot. BHARs are against the market role (missing days reinvested in
#'   the market).
#' @references
#' Ikenberry, D., Lakonishok, J., & Vermaelen, T. (1995). Market
#' underreaction to open market share repurchases. *Journal of Financial
#' Economics*, 39(2-3), 181-208.
#'
#' Barber, B. M., & Lyon, J. D. (1997). Detecting long-run abnormal stock
#' returns. *Journal of Financial Economics*, 43(3), 341-372.
#' @family robustness
#' @export
#' @examples
#' set.seed(1)
#' firms <- unique(sim_returns$firm)
#' chars <- data.frame(firm = firms, size = rnorm(length(firms)))
#' d <- es_data(sim_returns, sim_events[1:10, ], market = "mkt", event_window = c(-10, 20))
#' pool <- es_match_controls(d, chars, vars = "size", n = 5)
#' ps <- es_pseudo_portfolio(d, pool, window = c(0, 20), n_sims = 200, seed = 1)
#' ps
es_pseudo_portfolio <- function(x, controls, window = NULL, n_sims = 1000L, seed = NULL) {
  es_check(inherits(x, "es_data") && identical(x$spec$layout, "calendar"),
           "`x` must be an es_data object in the calendar layout.", fix = "Pass es_data(returns, events, ...).")
  es_check("market" %in% names(x$market), "The pseudo-portfolio bootstrap needs the market role.",
           type = "missing_role", fix = "Supply `market =` in es_data().")
  check_columns(controls, c(event_id = "event_id", firm = "firm"), "controls")
  n_sims <- check_count(n_sims, "n_sims", min = 99)
  window <- check_sub_window(window %||% default_window(x$spec, "bhar"), x$spec)
  ev <- x$events[x$events$status == "ok" & x$events$event_id %in% controls$event_id, , drop = FALSE]
  es_check(nrow(ev) > 0, "No event has a control pool.", type = "no_events",
           fix = "Build `controls` with es_match_controls(x, ...).")
  cal <- x$calendar
  mkt <- x$market$market[match(cal, x$market$date)]
  lg <- identical(x$spec$return_type, "log")
  r <- x$returns
  key <- paste(r$firm, as.numeric(r$date))
  bhar <- function(firm, days) {
    ret <- r$ret[match(paste(firm, as.numeric(cal[days])), key)]
    ret <- ifelse(is.na(ret), mkt[days], ret)   # reinvest in the market (Lyon et al. 1999)
    compound(ret, lg) - compound(mkt[days], lg)
  }
  per <- lapply(seq_len(nrow(ev)), function(i) {
    days <- match(ev$trading_date[i], cal) + seq(window[1], window[2])
    if (any(days < 1 | days > length(cal)) || anyNA(mkt[days])) return(NULL)
    pool <- unique(controls$firm[controls$event_id == ev$event_id[i]])
    list(id = ev$event_id[i], actual = bhar(ev$firm[i], days),
         pseudo = vapply(pool, bhar, 0, days = days))
  })
  per <- Filter(function(p) !is.null(p) && length(p$pseudo), per)
  es_check(length(per) > 0, "No event has a holding window inside the return history.",
           type = "no_events", fix = "Shorten `window` or extend the return history.")
  actual <- mean(vapply(per, `[[`, 0, "actual"))
  draws <- with_seed(seed, vapply(seq_len(n_sims), function(s) {
    mean(vapply(per, function(p) p$pseudo[sample.int(length(p$pseudo), 1)], 0))
  }, 0))
  p <- min(1, 2 * min(mean(draws >= actual), mean(draws <= actual)) + 1 / (n_sims + 1))
  structure(list(estimate = actual, pseudo_mean = mean(draws), adjusted = actual - mean(draws),
                 p_value = p, draws = draws, window = window, n_events = length(per),
                 events = tibble::tibble(event_id = vapply(per, `[[`, "", "id"),
                                         bhar = vapply(per, `[[`, 0, "actual"),
                                         pool_size = vapply(per, function(p) length(p$pseudo), 0L))),
            class = "es_pseudo")
}

#' @export
print.es_pseudo <- function(x, ...) {
  cat(sprintf("<es_pseudo> Ikenberry pseudo-portfolio bootstrap, BHAR%s, %d events, %d draws\n",
              window_label(x$window), x$n_events, length(x$draws)))
  cat(sprintf("  Mean BHAR %.4f; pseudo-portfolio mean %.4f; adjusted %.4f; p = %s\n",
              x$estimate, x$pseudo_mean, x$adjusted, format_p(x$p_value)))
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_pseudo <- function(x, ...) {
  tibble::tibble(term = paste0("BHAR", window_label(x$window)), estimate = x$estimate,
                 pseudo_mean = x$pseudo_mean, adjusted = x$adjusted, p.value = x$p_value,
                 conf.low = x$estimate - unname(stats::quantile(x$draws - x$pseudo_mean, 0.975)),
                 conf.high = x$estimate - unname(stats::quantile(x$draws - x$pseudo_mean, 0.025)))
}

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_pseudo <- function(x, ...) {
  tibble::tibble(nobs = x$n_events, n_sims = length(x$draws),
                 median_pool = stats::median(x$events$pool_size))
}

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_pseudo <- function(object, ...) {
  ggplot2::ggplot(data.frame(draw = object$draws), ggplot2::aes(.data$draw)) +
    ggplot2::geom_histogram(bins = 40, fill = "grey70", colour = "white") +
    ggplot2::geom_vline(xintercept = object$estimate, colour = "#C44E52", linewidth = 0.9) +
    ggplot2::labs(x = sprintf("Mean BHAR%s", window_label(object$window)), y = "Pseudo-portfolios",
                  title = "Event-firm BHAR against matched pseudo-portfolios",
                  subtitle = sprintf("Line: event firms (%.4f); p = %s", object$estimate,
                                     format_p(object$p_value)))
}

#' Align returns of any frequency to event time
#'
#' Turns timestamped returns (intraday bars, daily, weekly or monthly) and
#' event timestamps into the event-time layout of [es_data()], counting
#' *bars* relative to the event: bar 0 is the first bar of the firm's series
#' at or after the event time. This is how intraday (minute-level) event
#' studies run in the package: align, then
#' `es_data(aligned, event_time = "event_time", event_id = "event_id", ...)`.
#'
#' Bars are counted on each firm's own timestamps, so use a regular grid
#' (fill bars without trades with a zero or `NA` return) when trading is
#' sparse; overnight gaps count as one bar.
#'
#' @param returns Data frame with `firm`, `time` (POSIXct, Date or numeric)
#'   and return columns (plus any market or factor columns).
#' @param events Data frame with `firm` and `event_time` (same type as
#'   `time`), and optionally `event_id`.
#' @param window Bars to keep, `c(start, end)` relative to the event (cover
#'   your estimation and event windows).
#' @param firm,time,event_time Column names.
#' @param event_id Column of `events` with event ids, or `NULL` to build
#'   `"<firm>_<time>"`.
#' @return A tibble with `event_id`, `firm`, `event_time` (integer bars),
#'   `time` and the other columns of `returns`.
#' @family pipeline
#' @export
#' @examples
#' set.seed(1)
#' t0 <- as.POSIXct("2024-03-01 09:30", tz = "UTC")
#' bars <- data.frame(firm = "A", time = t0 + 60 * (0:599),
#'                    ret = rnorm(600, 0, 0.001), mkt = rnorm(600, 0, 0.0008))
#' ev <- data.frame(firm = "A", event_time = t0 + 60 * 450 + 20)
#' al <- es_event_time(bars, ev, window = c(-400, 60))
#' d <- es_data(al, event_time = "event_time", event_id = "event_id", market = "mkt",
#'              estimation_window = c(-400, -31), event_window = c(-30, 60))
#' es_test(es_fit(d), window = c(0, 5))
es_event_time <- function(returns, events, window, firm = "firm", time = "time",
                          event_time = "event_time", event_id = NULL) {
  check_data_frame(returns, "returns")
  check_data_frame(events, "events")
  check_columns(returns, c(firm = firm, time = time), "returns")
  check_columns(events, c(firm = firm, event_time = event_time, event_id = event_id), "events")
  window <- check_window(window, "window")
  r <- as.data.frame(returns)
  r <- r[order(r[[firm]], r[[time]]), , drop = FALSE]
  by_firm <- split(seq_len(nrow(r)), as.character(r[[firm]]))
  ids <- if (is.null(event_id)) paste(events[[firm]], format(events[[event_time]], "%Y-%m-%d %H:%M:%S"), sep = "_") else
    as.character(events[[event_id]])
  es_check(!anyDuplicated(ids), "Event ids are not unique.", type = "duplicate",
           fix = "Supply a unique `event_id` column.")
  out <- lapply(seq_len(nrow(events)), function(i) {
    ix <- by_firm[[as.character(events[[firm]][i])]]
    if (is.null(ix)) return(NULL)
    t <- r[[time]][ix]
    zero <- which(t >= events[[event_time]][i])[1]   # first bar at or after the event
    if (is.na(zero)) return(NULL)
    rel <- seq_along(ix) - zero
    keep <- rel >= window[1] & rel <= window[2]
    rows <- r[ix[keep], , drop = FALSE]
    names(rows)[names(rows) == time] <- "time"
    names(rows)[names(rows) == firm] <- "firm"
    rows$firm <- as.character(rows$firm)
    rows$event_id <- ids[i]
    rows$event_time <- as.integer(rel[keep])
    rows
  })
  out <- do.call(rbind, out)
  es_check(!is.null(out), "No event could be aligned to the returns.", type = "no_events",
           fix = "Check firm ids and that event times fall inside each firm's series.")
  front <- c("event_id", "firm", "event_time", "time")
  tibble::as_tibble(out[c(front, setdiff(names(out), front))])
}
