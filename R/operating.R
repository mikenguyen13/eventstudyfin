#' Abnormal operating performance
#'
#' Event study of accounting performance (return on assets, margins,
#' sales growth, leverage, investment) around an event, against control
#' firms matched on pre-event performance and industry, the design Barber
#' and Lyon (1996) found well specified and powerful. Performance is
#' persistent and mean-reverting, so firms that run into events after
#' unusual years need controls with similar pre-event levels; industry
#' matching alone is misspecified.
#'
#' For each event, controls are firms (other than the event firm) with
#' performance in the `base` period within `tolerance` of the event firm's
#' (90-110% with the default 0.1), taken from the first of:
#' 1. the same `industry` value, trying each column of `industry` from the
#'    finest to the coarsest (e.g. `c("sic2", "sic1")`);
#' 2. all firms;
#' 3. the single firm in the finest industry (or overall) with the closest
#'    base-period performance.
#'
#' The control value is the median over controls. For relative period
#' \eqn{k}, `abnormal` is \eqn{P_{ik} - \mathrm{med}_c P_{ck}} and
#' `abnormal_change` is \eqn{(P_{ik} - P_{i,base}) - \mathrm{med}_c
#' (P_{ck} - P_{c,base})}. Accounting ratios are skewed, so the summary
#' reports medians with the Wilcoxon signed-rank test and the sign test
#' next to the mean and its t test; Barber and Lyon recommend the
#' nonparametric tests.
#'
#' @param data Data frame with one row per firm and period (fiscal year or
#'   quarter), with the outcome and industry columns.
#' @param events Data frame with one row per event: `firm` and the event
#'   period.
#' @param outcome Column of `data` with the performance measure.
#' @param firm,period Column names of the firm id and the period (a whole
#'   number, e.g. fiscal year or a running quarter index) in `data`.
#' @param event_period Column of `events` with the event period.
#' @param industry Optional industry column(s) of `data`, finest first.
#' @param base Relative period that defines the match (default -1, the last
#'   year before the event).
#' @param window Relative periods to report, `c(start, end)`.
#' @param tolerance Proportional matching band on base performance.
#' @param exclude_events If `TRUE`, firms with an event within `window` of
#'   the event are not used as its controls.
#'
#' @return An object of class `es_operating` with `events` (one row per
#'   event and relative period: `event_id`, `firm`, `rel_period`, `value`,
#'   `control`, `n_controls`, `abnormal`, `abnormal_change`, `match`) and
#'   `summary` (per relative period and measure: `n`, `mean`, `t`,
#'   `p_t`, `median`, `p_wilcoxon`, `share_positive`, `p_sign`). `tidy()`
#'   returns `summary`; `autoplot()` plots the median abnormal value.
#'
#' @references
#' Barber, B. M., & Lyon, J. D. (1996). Detecting abnormal operating
#' performance: The empirical power and specification of test statistics.
#' *Journal of Financial Economics*, 41(3), 359-399.
#'
#' Loughran, T., & Ritter, J. R. (1997). The operating performance of firms
#' conducting seasoned equity offerings. *Journal of Finance*, 52(5),
#' 1823-1850.
#' @family analyses
#' @export
#' @examples
#' set.seed(1)
#' firms <- sprintf("f%02d", 1:60)
#' acc <- expand.grid(firm = firms, year = 2010:2020, stringsAsFactors = FALSE)
#' acc$sic2 <- as.integer(factor(acc$firm)) %% 4
#' acc$roa <- 0.05 + rnorm(nrow(acc), 0, 0.02)
#' ev <- data.frame(firm = firms[1:15], year = 2015)
#' hit <- acc$firm %in% ev$firm & acc$year >= 2015
#' acc$roa[hit] <- acc$roa[hit] - 0.02
#' op <- es_operating(acc, ev, "roa", period = "year", event_period = "year",
#'                    industry = "sic2")
#' op
es_operating <- function(data, events, outcome, firm = "firm", period = "period",
                         event_period = "event_period", industry = NULL, base = -1L,
                         window = c(-3L, 3L), tolerance = 0.1, exclude_events = TRUE) {
  check_data_frame(data, "data")
  check_data_frame(events, "events")
  for (a in c("outcome", "firm", "period", "event_period")) check_string(get(a), a)
  check_columns(data, c(firm = firm, period = period, outcome = outcome,
                        arg_cols(industry, "industry")), "data")
  check_columns(events, c(firm = firm, event_period = event_period), "events")
  check_numeric_col(data[[outcome]], outcome, "outcome")
  window <- check_window(window, "window")
  es_check(is.numeric(base) && length(base) == 1 && base == round(base), "`base` must be a whole number.",
           fix = "Use e.g. -1 for the last period before the event.")
  es_check(is.numeric(tolerance) && length(tolerance) == 1 && tolerance > 0,
           "`tolerance` must be a positive proportion.", fix = "Use e.g. 0.1 for 90-110%.")
  for (p in list(data[[period]], events[[event_period]])) {
    es_check(is.numeric(p) && all(p == round(p), na.rm = TRUE),
             "Periods must be whole numbers (fiscal year or a running quarter index).", type = "column_type",
             fix = "Convert dates to years, or quarters to year * 4 + quarter.")
  }

  d <- data.frame(firm = as.character(data[[firm]]), period = data[[period]], value = data[[outcome]],
                  stringsAsFactors = FALSE)
  for (j in seq_along(industry)) d[[paste0("ind", j)]] <- as.character(data[[industry[j]]])
  check_firm_period(d)
  ev <- data.frame(firm = as.character(events[[firm]]), period = events[[event_period]],
                   stringsAsFactors = FALSE)
  ev$event_id <- paste(ev$firm, ev$period, sep = "_")
  es_check(!anyDuplicated(ev$event_id), "`events` has duplicated firm-period events.", type = "duplicate",
           fix = "Keep one event per firm and period.")
  val <- function(f, p) d$value[match(paste(f, p), paste(d$firm, d$period))]

  rows <- lapply(seq_len(nrow(ev)), function(i) {
    f <- ev$firm[i]
    p0 <- ev$period[i] + base
    b <- d[d$period == p0 & !is.na(d$value), , drop = FALSE]
    own <- b[b$firm == f, , drop = FALSE]
    if (!nrow(own)) return(NULL)
    pool <- b[b$firm != f, , drop = FALSE]
    if (exclude_events) {
      near <- ev$firm[abs(ev$period - ev$period[i]) <= max(abs(window))]
      pool <- pool[!pool$firm %in% near, , drop = FALSE]
    }
    if (!nrow(pool)) return(NULL)
    m <- match_performance(own, pool, tolerance, length(industry))
    ks <- seq(window[1], window[2])
    y <- val(f, ev$period[i] + ks)
    yb <- own$value
    stats_k <- vapply(ks, function(k) {
      yc <- val(m$firms, ev$period[i] + k)
      ybc <- val(m$firms, p0)
      c(stats::median(yc, na.rm = TRUE), sum(!is.na(yc)), stats::median(yc - ybc, na.rm = TRUE))
    }, numeric(3))
    data.frame(event_id = ev$event_id[i], firm = f, rel_period = ks, value = y, control = stats_k[1, ],
               n_controls = as.integer(stats_k[2, ]),
               abnormal = y - stats_k[1, ], abnormal_change = (y - yb) - stats_k[3, ], match = m$level,
               stringsAsFactors = FALSE)
  })
  kept <- !vapply(rows, is.null, logical(1))
  es_check(any(kept), "No event has base-period performance and candidate controls.", type = "no_events",
           fix = "Check that `base` periods exist in `data` for the event firms.")
  res <- do.call(rbind, rows[kept])
  rownames(res) <- NULL
  summ <- do.call(rbind, lapply(c("abnormal", "abnormal_change"), function(v) {
    do.call(rbind, lapply(split(res[[v]], res$rel_period), function(x) {
      x <- x[!is.na(x)]
      n <- length(x)
      t <- if (n > 1) mean(x) / (stats::sd(x) / sqrt(n)) else NA_real_
      np <- sum(x > 0)
      nz <- sum(x != 0)
      data.frame(n = n, mean = if (n) mean(x) else NA_real_, t = t,
                 p_t = if (n > 1) 2 * stats::pt(-abs(t), n - 1) else NA_real_,
                 median = if (n) stats::median(x) else NA_real_,
                 p_wilcoxon = if (n > 1) suppressWarnings(stats::wilcox.test(x, exact = FALSE)$p.value) else NA_real_,
                 share_positive = if (n) np / n else NA_real_,
                 p_sign = if (nz) stats::binom.test(np, nz)$p.value else NA_real_)
    }))
  }))
  ks <- sort(unique(res$rel_period))
  summ <- cbind(measure = rep(c("abnormal", "abnormal_change"), each = length(ks)), rel_period = ks, summ)
  rownames(summ) <- NULL
  structure(list(events = tibble::as_tibble(res), summary = tibble::as_tibble(summ), outcome = outcome,
                 base = base, n_events = sum(kept), n_dropped = sum(!kept)),
            class = "es_operating")
}

check_firm_period <- function(d) {
  dup <- duplicated(d[c("firm", "period")])
  es_check(!any(dup), sprintf("`data` has %d duplicated firm-period rows, e.g. firm `%s` in %s.", sum(dup),
                              d$firm[dup][1], d$period[dup][1]),
           type = "duplicate", fix = "Keep one row per firm and period.")
}

# Barber and Lyon (1996) performance-matched controls, falling back from
# industry to all firms to the single closest firm.
match_performance <- function(own, pool, tolerance, n_ind) {
  close <- abs(pool$value - own$value) <= tolerance * abs(own$value)
  for (j in seq_len(n_ind)) {
    col <- paste0("ind", j)
    hit <- close & !is.na(pool[[col]]) & pool[[col]] == own[[col]]
    if (any(hit)) return(list(firms = pool$firm[hit], level = paste0("industry", j)))
  }
  if (any(close)) return(list(firms = pool$firm[close], level = "performance"))
  cand <- if (n_ind && any(same <- !is.na(pool$ind1) & pool$ind1 == own$ind1)) pool[same, , drop = FALSE] else pool
  list(firms = cand$firm[which.min(abs(cand$value - own$value))], level = "closest")
}

#' @export
print.es_operating <- function(x, ...) {
  cat(sprintf("<es_operating> %s, %d events (%d without base-period data or controls), matched in period %+d\n",
              x$outcome, x$n_events, x$n_dropped, x$base))
  s <- x$summary[x$summary$measure == "abnormal", ]
  cat("  Abnormal level by relative period (median, Wilcoxon p; mean, t p):\n")
  for (i in seq_len(nrow(s))) {
    cat(sprintf("    %+3d  n=%-4d median %9.4f (p %s)   mean %9.4f (p %s)\n", s$rel_period[i], s$n[i], s$median[i],
                format_p(s$p_wilcoxon[i]), s$mean[i], format_p(s$p_t[i])))
  }
  tab <- table(x$events$match[!duplicated(x$events$event_id)])
  cat(sprintf("  Matches: %s\n", paste(sprintf("%s %d", names(tab), tab), collapse = ", ")))
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_operating <- function(x, ...) as_broom(x$summary)

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_operating <- function(object, ...) {
  d <- object$summary
  ggplot2::ggplot(d, ggplot2::aes(x = .data$rel_period, y = .data$median, colour = .data$measure)) +
    ggplot2::geom_hline(yintercept = 0, linetype = "dashed", colour = "grey40") +
    ggplot2::geom_vline(xintercept = 0, linetype = "dotted", colour = "grey40") +
    ggplot2::geom_line() +
    ggplot2::geom_point() +
    ggplot2::labs(x = "Period relative to event", y = sprintf("Median abnormal %s", object$outcome),
                  colour = NULL, title = "Abnormal operating performance",
                  subtitle = "Controls matched on base-period performance (Barber and Lyon 1996)")
}
