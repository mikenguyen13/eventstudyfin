#' Calendar-time portfolio regression
#'
#' The calendar-time portfolio (CTP) approach (Jaffe 1974; Mandelker 1974;
#' advocated for long horizons by Fama 1998 and Mitchell and Stafford 2000)
#' forms, on each trading date, an equal-weighted portfolio of all firms
#' whose event happened `window[1]` to `window[2]` trading days earlier, and
#' regresses the portfolio return on the factors of an expected-return model.
#' The intercept (alpha) is the average daily abnormal return of event firms
#' and its t-statistic is robust to cross-sectional correlation, because the
#' portfolio is a single time series.
#'
#' **No survivorship filter.** The portfolio is built from the full return
#' history stored in `x` (`x$returns`), not from the event panel. A firm is
#' in the portfolio on every date of its holding window on which it has a
#' return, and leaves when its returns stop (for example at delisting). No
#' estimation window is needed, so newly listed firms (IPOs) and later
#' delisted firms are kept. Every event with a known firm and a trading date
#' counts, including events that [es_data()] dropped under its
#' estimation-window or event-window rules. A firm counts once per date even
#' if two of its events overlap.
#'
#' **Excess returns.** Factor models with `excess = TRUE` (`"ff3"`,
#' `"carhart"`, `"ff5"`) regress \eqn{R_p - R_f} on the factors. For
#' `model = "market"`, if an `rf` role is available the regression is run in
#' excess returns, \eqn{R_p - R_f = \alpha + \beta (R_m - R_f)} (Jensen's
#' alpha; Fama 1998). Without `rf` it uses raw returns, and the printed
#' output says so.
#'
#' Only OLS factor models with an intercept (built-in `"market"`, `"ff3"`,
#' `"carhart"`, `"ff5"`, or your own [es_linear_model()]) are allowed.
#' Standard errors are classical OLS; value weighting, WLS and HAC errors are
#' on the roadmap.
#'
#' @param x An `es_data` object in the calendar layout.
#' @param window Holding period `c(start, end)` in trading days relative to
#'   each event. It need not lie inside the event window. Default `c(1, 250)`,
#'   about one trading year after the event.
#' @param model An OLS factor model with intercept (name or object).
#'   Default `"ff3"`, as in Mitchell and Stafford (2000).
#' @param min_firms Minimum number of firms in the portfolio for a date to
#'   enter the regression.
#'
#' @return An object of class `es_calendar_time` with elements `coef`
#'   (tibble: `term`, `estimate`, `std_error`, `statistic`, `df`, `p_value`),
#'   `portfolio` (tibble of daily portfolio returns and firm counts),
#'   `model`, `window`, `sigma`, `r_squared`, `n_days`, `n_events` and
#'   `excess` (whether returns were measured in excess of `rf`).
#'
#' @references
#' Fama, E. F. (1998). Market efficiency, long-term returns, and behavioral
#' finance. *Journal of Financial Economics*, 49(3), 283-306.
#'
#' Jaffe, J. F. (1974). Special information and insider trading. *Journal of
#' Business*, 47(3), 410-428.
#'
#' Jensen, M. C. (1968). The performance of mutual funds in the period
#' 1945-1964. *Journal of Finance*, 23(2), 389-416.
#'
#' Mitchell, M. L., & Stafford, E. (2000). Managerial decisions and long-term
#' stock price performance. *Journal of Business*, 73(3), 287-329.
#' @family outputs
#' @export
#' @examples
#' d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf")
#' ct <- es_calendar_time(d, window = c(1, 60), model = "market")
#' ct
#' tidy(ct)
es_calendar_time <- function(x, window = c(1L, 250L), model = "ff3", min_firms = 1L) {
  es_check(inherits(x, "es_data"), "`x` must be an es_data object.",
           fix = "Create it with es_data(returns, events, ...).")
  es_check(identical(x$spec$layout, "calendar") && !is.null(x$returns),
           "Calendar-time portfolios need calendar dates.",
           fix = "Build `x` with the calendar layout (dates plus an `events` table).")
  # A portfolio return is an average of simple returns, not of log returns.
  es_check(!identical(x$spec$return_type, "log"),
           "Calendar-time portfolios need simple returns, but `x` uses log returns.",
           fix = "Rebuild `x` with es_data(..., return_type = \"simple\").")
  model <- resolve_model(model)
  es_check(isTRUE(model$linear$intercept),
           sprintf("Model `%s` is not an OLS factor model with an intercept.", model$name),
           type = "model", fix = "Use \"market\", \"ff3\", \"carhart\", \"ff5\" or es_linear_model(..., intercept = TRUE).")
  have <- setdiff(names(x$market), "date")
  # Jensen's alpha: run the market model in excess returns when rf exists
  if (identical(model$linear$regressors, "market") && !model$linear$excess &&
      is.null(model$linear$offset) && all(c("rf", "mktrf") %in% have)) {
    model <- es_linear_model("market_excess", regressors = "mktrf", excess = TRUE,
                             label = "Market model (excess returns)",
                             reference = "Jensen (1968); Fama (1998)")
  }
  need <- setdiff(model$requires, have)
  es_check(!length(need), sprintf("Model `%s` needs role%s %s.", model$name, plural(length(need)),
                                  fmt_vec(need)),
           type = "missing_role", fix = role_fix(need))
  window <- check_window(window, "window")
  min_firms <- check_count(min_firms, "min_firms", min = 1)

  cal <- x$calendar
  ev <- x$events[!is.na(x$events$trading_date) & x$events$firm %in% x$returns$firm, ,
                 drop = FALSE]
  es_check(nrow(ev) > 0, "No events with a known firm and trading date.", type = "no_events",
           fix = "Check the `events` table against `returns`.")
  r <- x$returns[!is.na(x$returns$ret), , drop = FALSE]
  r_day <- match(r$date, cal)
  by_firm <- split(seq_len(nrow(r)), r$firm)
  e_day <- match(ev$trading_date, cal)
  rows <- unlist(lapply(seq_len(nrow(ev)), function(i) {
    ix <- by_firm[[ev$firm[i]]]
    rel <- r_day[ix] - e_day[i]
    ix[rel >= window[1] & rel <= window[2]]
  }), use.names = FALSE)
  es_check(length(rows) > 0, "No event-firm returns fall inside the holding window.",
           type = "no_events", fix = "Check `window` against the return history.")
  p <- r[rows, , drop = FALSE]
  # one firm counts once per date even if it has two overlapping events
  p <- p[!duplicated(paste(p$firm, as.numeric(p$date))), , drop = FALSE]
  key <- as.numeric(p$date)
  port_ret <- tapply(p$ret, key, mean)
  n_firms <- tapply(p$ret, key, length)
  dates <- as.Date(as.numeric(names(port_ret)), origin = "1970-01-01")
  roles <- model$requires
  port <- data.frame(date = dates, n_firms = as.integer(n_firms),
                     ret = as.numeric(port_ret), stringsAsFactors = FALSE)
  m <- match(dates, x$market$date)
  for (rl in roles) port[[rl]] <- x$market[[rl]][m]
  port <- port[order(port$date), , drop = FALSE]
  use <- port$n_firms >= min_firms & stats::complete.cases(port[c("ret", roles)])
  reg <- port[use, , drop = FALSE]
  k <- length(model$linear$regressors) + 1L
  es_check(nrow(reg) > k + 1,
           sprintf("Only %d portfolio days are available, too few for %d coefficients.", nrow(reg), k),
           type = "no_events", fix = "Use more events, a longer holding window, or a lower `min_firms`.")
  f <- model$fit(reg)
  se <- f$sigma * sqrt(diag(f$XtX_inv))
  stat <- f$coef / se
  coef <- tibble::tibble(term = names(f$coef), estimate = unname(f$coef),
                         std_error = unname(se), statistic = unname(stat),
                         df = f$df,
                         p_value = 2 * stats::pt(-abs(unname(stat)), df = f$df))
  y <- reg$ret - (if (model$linear$excess) reg$rf else 0) -
    (if (!is.null(model$linear$offset)) reg[[model$linear$offset]] else 0)
  r2 <- 1 - sum(f$residuals^2) / sum((y - mean(y))^2)
  out <- list(coef = coef, portfolio = tibble::as_tibble(port), model = model,
              window = window, sigma = f$sigma, r_squared = r2,
              n_days = nrow(reg), n_events = nrow(ev),
              excess = isTRUE(model$linear$excess), min_firms = min_firms)
  class(out) <- "es_calendar_time"
  out
}

#' @export
print.es_calendar_time <- function(x, ...) {
  a <- x$coef[x$coef$term == "alpha", ]
  cat(sprintf("<es_calendar_time> %s, holding window %s\n", x$model$label,
              window_label(x$window)))
  cat(sprintf("  %d events, %d portfolio days, mean %.1f firms per day, R-squared %.3f\n",
              x$n_events %||% NA_integer_, x$n_days, mean(x$portfolio$n_firms), x$r_squared))
  cat(sprintf("  Daily alpha = %.5f (t = %.2f, p = %s)%s\n", a$estimate, a$statistic,
              format.pval(a$p_value, digits = 3, eps = 1e-4),
              if (isTRUE(x$excess)) ", excess returns" else
                ", raw returns (no `rf` role supplied)"))
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_calendar_time <- function(x, ...) x$coef

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_calendar_time <- function(x, ...) {
  a <- x$coef[x$coef$term == "alpha", ]
  tibble::tibble(model = x$model$name, window = window_label(x$window),
                 n_events = x$n_events, n_days = x$n_days,
                 mean_firms = mean(x$portfolio$n_firms), excess = x$excess,
                 alpha = a$estimate, alpha_statistic = a$statistic,
                 alpha_p_value = a$p_value, sigma = x$sigma, r_squared = x$r_squared)
}
