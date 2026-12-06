#' Spillover portfolios: rivals, suppliers and customers
#'
#' Builds, for each event, a portfolio of firms related to the event firm,
#' so the standard pipeline measures how the event moves *them*: industry
#' rivals (contagion versus competitive effects; Lang and Stulz 1992), or
#' suppliers and customers from a link table (Cohen and Frazzini 2008).
#' Each portfolio is one pseudo-firm whose return on a date is the
#' (`weight`-weighted) mean return of the related firms that traded.
#' Portfolio returns average away firm-specific noise and keep the
#' cross-sectional dependence of related firms out of the test statistics.
#'
#' @param returns Data frame of firm returns, one row per firm and date.
#' @param events Data frame of events with `firm` and `event_date`.
#' @param firm,date,ret,event_date Column names.
#' @param event_id Optional column of `events` with event ids; default
#'   `"<firm>_<event_date>"`.
#' @param industry Column of `returns` with the industry code; rivals are
#'   firms with the event firm's industry (each firm's last non-missing
#'   value).
#' @param links Alternative to `industry`: a data frame with columns `firm`
#'   (named as in `returns`) and `related`, one row per related pair, e.g.
#'   major customers of each supplier.
#' @param weight Optional column of `returns` with portfolio weights, such
#'   as the previous day's market value; equal weights if `NULL`.
#' @param exclude_days Related firms with an event of their own within this
#'   many calendar days of the event are left out (`NULL` keeps them).
#' @param min_firms Events with fewer related firms are dropped.
#' @param span Calendar days of portfolio returns kept on each side of the
#'   event, enough for the estimation window; `NULL` keeps all dates.
#'
#' @return A list with `returns` (`firm`, `date`, `ret`, `n_firms`; `firm`
#'   is `"<event_id>|related"`) and `events` (`event_id`, `firm`,
#'   `event_date`, `event_firm`, `n_related`), ready for
#'   `es_data(s$returns, s$events, market_data = ...)`.
#'
#' @references
#' Cohen, L., & Frazzini, A. (2008). Economic links and predictable
#' returns. *Journal of Finance*, 63(4), 1977-2011.
#'
#' Lang, L. H. P., & Stulz, R. M. (1992). Contagion and competitive
#' intra-industry effects of bankruptcy announcements. *Journal of
#' Financial Economics*, 32(1), 45-60.
#' @family analyses
#' @export
#' @examples
#' sim <- es_simulate(n_events = 20, seed = 3)
#' r <- sim$returns
#' r$industry <- as.integer(factor(r$firm)) %% 2
#' s <- es_spillover(r, sim$events[1:4, ], industry = "industry", exclude_days = NULL)
#' mkt <- unique(sim$returns[c("date", "mkt")])
#' d <- es_data(s$returns, s$events, market_data = mkt, market = "mkt")
#' es_test(es_fit(d), window = c(0, 0))
es_spillover <- function(returns, events, firm = "firm", date = "date", ret = "ret",
                         event_date = "event_date", event_id = NULL, industry = NULL, links = NULL,
                         weight = NULL, exclude_days = 10, min_firms = 1L, span = 550) {
  quote_columns(c("firm", "date", "ret", "industry", "weight"), list(returns))
  check_data_frame(returns, "returns")
  check_data_frame(events, "events")
  for (a in c("firm", "date", "ret", "event_date")) check_string(get(a), a)
  for (a in c("event_id", "industry", "weight")) check_string(get(a), a, null_ok = TRUE)
  es_check(xor(is.null(industry), is.null(links)), "Supply exactly one of `industry` and `links`.",
           fix = "Rivals: `industry = \"<column>\"`; suppliers or customers: `links = <data frame>`.")
  check_columns(returns, c(firm = firm, date = date, ret = ret, industry = industry, weight = weight), "returns")
  check_columns(events, c(firm = firm, event_date = event_date, event_id = event_id), "events")
  check_numeric_col(returns[[ret]], ret, "ret")
  min_firms <- check_count(min_firms, "min_firms", min = 1)

  r <- data.frame(firm = as.character(returns[[firm]]), date = as_date_strict(returns[[date]], date, "date"),
                  ret = returns[[ret]], w = if (is.null(weight)) 1 else returns[[weight]],
                  stringsAsFactors = FALSE)
  ev <- data.frame(firm = as.character(events[[firm]]),
                   event_date = as_date_strict(events[[event_date]], event_date, "event_date"),
                   stringsAsFactors = FALSE)
  ev$event_id <- if (is.null(event_id)) paste(ev$firm, format(ev$event_date), sep = "_") else
    as.character(events[[event_id]])
  es_check(!anyDuplicated(ev$event_id), "Event ids must be unique.", type = "duplicate",
           fix = "Remove duplicated events or supply a unique `event_id` column.")

  related <- if (!is.null(links)) {
    check_data_frame(links, "links")
    check_columns(links, c(firm = firm, related = "related"), "links")
    lk <- split(as.character(links$related), as.character(links[[firm]]))
    lapply(ev$firm, function(f) unique(lk[[f]]))
  } else {
    o <- order(r$firm, r$date)
    ind <- as.character(returns[[industry]])[o]
    last <- tapply(ind, r$firm[o], function(z) utils::tail(z[!is.na(z)], 1)[1])
    by_ind <- split(names(last), last)
    lapply(ev$firm, function(f) if (is.na(last[f])) character() else by_ind[[last[f]]])
  }
  rows <- split(seq_len(nrow(r)), r$firm)
  port <- vector("list", nrow(ev))
  ev$n_related <- 0L
  for (i in seq_len(nrow(ev))) {
    rel <- setdiff(related[[i]], ev$firm[i])
    if (!is.null(exclude_days)) {
      busy <- ev$firm[abs(as.numeric(ev$event_date - ev$event_date[i])) <= exclude_days]
      rel <- setdiff(rel, busy)
    }
    rel <- intersect(rel, names(rows))
    ev$n_related[i] <- length(rel)
    if (length(rel) < min_firms) next
    x <- r[unlist(rows[rel], use.names = FALSE), , drop = FALSE]
    if (!is.null(span)) x <- x[abs(as.numeric(x$date - ev$event_date[i])) <= span, , drop = FALSE]
    x <- x[!is.na(x$ret) & !is.na(x$w), , drop = FALSE]
    if (!nrow(x)) next
    k <- as.character(as.numeric(x$date))
    sw <- rowsum(x$w, k)[, 1]
    port[[i]] <- data.frame(firm = paste0(ev$event_id[i], "|related"), date = as.Date(as.numeric(names(sw)), origin = "1970-01-01"),
                            ret = rowsum(x$w * x$ret, k)[, 1] / sw,
                            n_firms = as.integer(rowsum(rep(1, nrow(x)), k)[, 1]), stringsAsFactors = FALSE)
  }
  keep <- !vapply(port, is.null, logical(1))
  es_check(any(keep), "No event has enough related firms with returns.", type = "no_events",
           fix = "Check the industry codes or links, or lower `min_firms`.")
  out_r <- do.call(rbind, port[keep])
  rownames(out_r) <- NULL
  out_e <- data.frame(event_id = ev$event_id, firm = paste0(ev$event_id, "|related"),
                      event_date = ev$event_date, event_firm = ev$firm, n_related = ev$n_related,
                      stringsAsFactors = FALSE)[keep, , drop = FALSE]
  rownames(out_e) <- NULL
  list(returns = tibble::as_tibble(out_r), events = tibble::as_tibble(out_e))
}

#' Market-wide event studies: announcement-day regressions
#'
#' Events that hit the whole market on one date (central bank meetings,
#' macroeconomic releases, elections) leave no unaffected firms to compare
#' with, so the cross-sectional machinery does not apply. The standard
#' design is a time-series regression of a market-level outcome (an index
#' return, a yield or exchange-rate change) on event-day dummies,
#' \deqn{y_t = a + \sum_{k} b_k D_{t,k} + e_t,}
#' where \eqn{D_{t,k} = 1} if date \eqn{t} is \eqn{k} trading days from an
#' event; \eqn{b_0} is the extra mean outcome on announcement days (Savor
#' and Wilson 2013) and leads capture pre-announcement drift (Lucca and
#' Moench 2015). Standard errors are Newey-West by default because daily
#' outcomes are autocorrelated and heteroskedastic.
#'
#' With `surprise`, the summed outcome over `window` is also regressed on
#' the surprise across events, \eqn{\sum_k y_{e+k} = c + \gamma s_e + u_e}
#' with HC1 errors: the response to news, as for monetary policy surprises
#' measured from futures prices (Kuttner 2001; Gurkaynak, Sack and Swanson
#' 2005) or macro surprises against survey medians (Andersen, Bollerslev,
#' Diebold and Vega 2003; see [es_surprise()]).
#'
#' @param data Date-level data frame with `date` and the outcome column(s).
#' @param events Event dates: a Date vector, or a data frame with
#'   `event_date` (and `surprise`).
#' @param outcome Outcome column(s) of `data`.
#' @param date,event_date Column names.
#' @param surprise Optional column of `events` with the news surprise.
#' @param window Event days `c(start, end)` with their own dummy. Events
#'   on non-trading dates move to the next date in `data`.
#' @param se `"HAC"` (Newey-West), `"HC1"` or `"classical"` errors for the
#'   dummy regression.
#' @param lag Newey-West lag; default \eqn{\lfloor 4(n/100)^{2/9}\rfloor}.
#'
#' @return An object of class `es_market_event` with `days` (per outcome
#'   and event day: `estimate`, `std_error`, `statistic`, `p_value`),
#'   `cumulative` (the sum of the event-day coefficients over `window`),
#'   `surprise` (if given: intercept and slope per outcome) and `n_events`.
#'   `tidy()` returns `days`; `autoplot()` plots the event-day coefficients.
#'
#' @references
#' Andersen, T. G., Bollerslev, T., Diebold, F. X., & Vega, C. (2003).
#' Micro effects of macro announcements: Real-time price discovery in
#' foreign exchange. *American Economic Review*, 93(1), 38-62.
#'
#' Gurkaynak, R. S., Sack, B., & Swanson, E. T. (2005). Do actions speak
#' louder than words? The response of asset prices to monetary policy
#' actions and statements. *International Journal of Central Banking*,
#' 1(1), 55-93.
#'
#' Kuttner, K. N. (2001). Monetary policy surprises and interest rates:
#' Evidence from the Fed funds futures market. *Journal of Monetary
#' Economics*, 47(3), 523-544.
#'
#' Lucca, D. O., & Moench, E. (2015). The pre-FOMC announcement drift.
#' *Journal of Finance*, 70(1), 329-371.
#'
#' Newey, W. K., & West, K. D. (1987). A simple, positive semi-definite,
#' heteroskedasticity and autocorrelation consistent covariance matrix.
#' *Econometrica*, 55(3), 703-708.
#'
#' Savor, P., & Wilson, M. (2013). How much do investors care about
#' macroeconomic risk? Evidence from scheduled economic announcements.
#' *Journal of Financial and Quantitative Analysis*, 48(2), 343-375.
#' @family analyses
#' @export
#' @examples
#' set.seed(1)
#' days <- seq(as.Date("2020-01-01"), by = "day", length.out = 1000)
#' mkt <- data.frame(date = days, ret = rnorm(1000, 0.0003, 0.01))
#' fomc <- data.frame(event_date = days[seq(20, 1000, by = 45)])
#' fomc$surprise <- rnorm(nrow(fomc), 0, 0.05)
#' hit <- match(fomc$event_date, days)
#' mkt$ret[hit] <- mkt$ret[hit] + 0.004 - 0.05 * fomc$surprise
#' me <- es_market_event(mkt, fomc, "ret", surprise = "surprise", window = c(-1, 1))
#' me
es_market_event <- function(data, events, outcome, date = "date", event_date = "event_date",
                            surprise = NULL, window = c(0L, 0L), se = c("HAC", "HC1", "classical"),
                            lag = NULL) {
  check_data_frame(data, "data")
  check_string(date, "date")
  es_check(is.character(outcome) && length(outcome) >= 1, "`outcome` must name column(s) of `data`.")
  check_columns(data, c(date = date, arg_cols(outcome, "outcome")), "data")
  for (o in outcome) check_numeric_col(data[[o]], o, "outcome")
  window <- check_window(window, "window")
  se <- match_choice(se, c("HAC", "HC1", "classical"), "se")
  if (!is.data.frame(events)) {
    events <- stats::setNames(data.frame(as_date_strict(events, "events", "events")), event_date)
  }
  check_columns(events, c(event_date = event_date, surprise = surprise), "events")
  dts <- as_date_strict(data[[date]], date, "date")
  es_check(!anyDuplicated(dts), "`data` must have one row per date.", type = "duplicate",
           fix = "Aggregate to one market-level observation per date.")
  o <- order(dts)
  data <- data[o, , drop = FALSE]
  dts <- dts[o]
  ed <- as_date_strict(events[[event_date]], event_date, "event_date")
  idx <- findInterval(as.numeric(ed) - 0.5, as.numeric(dts)) + 1L
  ok <- !is.na(idx) & idx <= length(dts)
  es_check(any(ok), "No event date falls inside the dates of `data`.", type = "no_events")
  events <- events[ok, , drop = FALSE]
  idx <- idx[ok]
  ks <- seq(window[1], window[2])
  D <- vapply(ks, function(k) {
    z <- numeric(length(dts))
    at <- idx + k
    z[at[at >= 1 & at <= length(dts)]] <- 1
    z
  }, numeric(length(dts)))
  D <- matrix(D, ncol = length(ks), dimnames = list(NULL, paste0("day_", ks)))

  days <- cum <- sur <- list()
  for (y in outcome) {
    use <- !is.na(data[[y]])
    f <- ls_fit(cbind(`(Intercept)` = 1, D)[use, , drop = FALSE], data[[y]][use], se = se, lag = lag)
    tab <- coef_table(f)
    tab <- tab[-1, , drop = FALSE]
    days[[y]] <- tibble::tibble(outcome = y, event_time = ks, estimate = tab$estimate, std_error = tab$std_error,
                                statistic = tab$statistic, p_value = tab$p_value)
    a <- c(0, rep(1, length(ks)))
    est <- sum(a * f$coef)
    s <- sqrt(drop(t(a) %*% f$vcov %*% a))
    cum[[y]] <- tibble::tibble(outcome = y, window = window_label(window), estimate = est, std_error = s,
                               statistic = est / s, p_value = 2 * stats::pt(-abs(est / s), f$df),
                               n_events = length(idx))
    if (!is.null(surprise)) {
      cy <- vapply(idx, function(i) {
        at <- i + ks
        if (any(at < 1 | at > length(dts))) NA_real_ else sum(data[[y]][at])
      }, numeric(1))
      sv <- events[[surprise]]
      u <- !is.na(cy) & !is.na(sv)
      g <- ls_fit(cbind(`(Intercept)` = 1, surprise = sv[u]), cy[u], se = "HC1")
      sur[[y]] <- cbind(outcome = y, coef_table(g)[c("term", "estimate", "std_error", "statistic", "p_value")],
                        n_events = sum(u))
    }
  }
  structure(list(days = do.call(rbind, days), cumulative = do.call(rbind, cum),
                 surprise = if (length(sur)) tibble::as_tibble(do.call(rbind, sur)),
                 n_events = length(idx), window = window, se = se),
            class = "es_market_event")
}

#' @export
print.es_market_event <- function(x, ...) {
  cat(sprintf("<es_market_event> %d events, window %s, %s errors\n", x$n_events, window_label(x$window), x$se))
  for (i in seq_len(nrow(x$cumulative))) {
    cm <- x$cumulative[i, ]
    cat(sprintf("  %s: cumulative event effect %.5f (t = %.2f, p = %s)\n", cm$outcome, cm$estimate,
                cm$statistic, format_p(cm$p_value)))
    if (!is.null(x$surprise)) {
      s <- x$surprise[x$surprise$outcome == cm$outcome & x$surprise$term == "surprise", ]
      cat(sprintf("    response to surprise %.4f (t = %.2f, p = %s, %d events)\n", s$estimate, s$statistic,
                  format_p(s$p_value), s$n_events))
    }
  }
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_market_event <- function(x, ...) as_broom(x$days)

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_market_event <- function(object, ...) {
  d <- object$days
  d$low <- d$estimate - 1.96 * d$std_error
  d$high <- d$estimate + 1.96 * d$std_error
  ggplot2::ggplot(d, ggplot2::aes(x = .data$event_time, y = .data$estimate)) +
    ggplot2::geom_hline(yintercept = 0, linetype = "dashed", colour = "grey40") +
    ggplot2::geom_pointrange(ggplot2::aes(ymin = .data$low, ymax = .data$high), colour = "#4C72B0") +
    ggplot2::facet_wrap(~ outcome, scales = "free_y") +
    ggplot2::labs(x = "Trading day relative to event", y = "Extra mean outcome (95% CI)",
                  title = "Market-wide event effects")
}
