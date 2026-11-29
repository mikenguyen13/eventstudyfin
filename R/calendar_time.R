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
#' Only OLS factor models with an intercept (built-in `"market"`, `"ff3"`,
#' `"carhart"`, `"ff5"`, or your own [es_linear_model()]) are allowed. The
#' portfolio uses the event-window returns already in `x`, so set
#' `event_window` in [es_data()] wide enough to contain `window`. Standard
#' errors are classical OLS; value weighting, WLS and HAC errors are on the
#' roadmap.
#'
#' @param x An `es_data` object in the calendar layout.
#' @param window Holding period `c(start, end)` in trading days relative to
#'   each event (inside the event window). Default: post-event part of the
#'   event window, `c(1, end)`.
#' @param model An OLS factor model with intercept (name or object).
#'   Default `"ff3"`, as in Mitchell and Stafford (2000).
#' @param min_firms Minimum number of firms in the portfolio for a date to
#'   enter the regression.
#'
#' @return An object of class `es_calendar_time` with elements `coef`
#'   (tibble: `term`, `estimate`, `std_error`, `statistic`, `df`, `p_value`),
#'   `portfolio` (tibble of daily portfolio returns and firm counts),
#'   `model`, `window`, `sigma` and `r_squared`.
#'
#' @references
#' Fama, E. F. (1998). Market efficiency, long-term returns, and behavioral
#' finance. *Journal of Financial Economics*, 49(3), 283-306.
#'
#' Jaffe, J. F. (1974). Special information and insider trading. *Journal of
#' Business*, 47(3), 410-428.
#'
#' Mitchell, M. L., & Stafford, E. (2000). Managerial decisions and long-term
#' stock price performance. *Journal of Business*, 73(3), 287-329.
#' @family outputs
#' @export
#' @examples
#' d <- es_data(sim_returns, sim_events, market = "mkt",
#'              event_window = c(-5, 60))
#' ct <- es_calendar_time(d, window = c(1, 60), model = "market")
#' ct
#' tidy(ct)
es_calendar_time <- function(x, window = NULL, model = "ff3", min_firms = 1L) {
  if (!inherits(x, "es_data")) {
    es_abort("`x` must be an es_data object.", type = "input",
             fix = "Create it with es_data(returns, events, ...).")
  }
  if (!identical(x$spec$layout, "calendar")) {
    es_abort("Calendar-time portfolios need calendar dates.", type = "input",
             fix = "Build `x` with the calendar layout (dates plus an `events` table).")
  }
  model <- resolve_model(model)
  if (is.null(model$linear) || !isTRUE(model$linear$intercept)) {
    es_abort(sprintf("Model `%s` is not an OLS factor model with an intercept.", model$name),
             type = "model",
             fix = "Use \"market\", \"ff3\", \"carhart\", \"ff5\" or es_linear_model(..., intercept = TRUE).")
  }
  need <- setdiff(model$requires, available_roles(x))
  if (length(need)) {
    es_abort(sprintf("Model `%s` needs role%s %s.", model$name,
                     if (length(need) > 1) "s" else "", fmt_vec(need)),
             type = "missing_role", fix = role_fix(need))
  }
  if (is.null(window)) window <- c(1L, x$spec$event_window[2])
  window <- check_sub_window(window, x$spec)
  min_firms <- check_count(min_firms, "min_firms", min = 1)

  p <- x$panel[x$panel$window == "event" & x$panel$event_time >= window[1] &
                 x$panel$event_time <= window[2] & !is.na(x$panel$ret) &
                 !is.na(x$panel$date), , drop = FALSE]
  if (!nrow(p)) {
    es_abort("No event-firm returns fall inside the holding window.", type = "no_events",
             fix = "Check `window` and `event_window`.")
  }
  # one firm counts once per date even if it has two overlapping events
  p <- p[!duplicated(p[c("firm", "date")]), , drop = FALSE]
  port_ret <- tapply(p$ret, p$date, mean)
  n_firms <- tapply(p$ret, p$date, length)
  dates <- as.Date(names(port_ret))
  roles <- setdiff(model$requires, character())
  fac <- p[!duplicated(p$date), c("date", roles), drop = FALSE]
  fac <- fac[match(dates, fac$date), , drop = FALSE]
  port <- data.frame(date = dates, n_firms = as.integer(n_firms),
                     ret = as.numeric(port_ret), stringsAsFactors = FALSE)
  for (r in roles) port[[r]] <- fac[[r]]
  port <- port[order(port$date), , drop = FALSE]
  use <- port$n_firms >= min_firms & stats::complete.cases(port[c("ret", roles)])
  reg <- port[use, , drop = FALSE]
  k <- length(model$linear$regressors) + 1L
  if (nrow(reg) <= k + 1) {
    es_abort(sprintf("Only %d portfolio days are available, too few for %d coefficients.",
                     nrow(reg), k), type = "no_events",
             fix = "Use more events, a longer holding window, or a lower `min_firms`.")
  }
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
              n_days = nrow(reg), min_firms = min_firms)
  class(out) <- "es_calendar_time"
  out
}

#' @export
print.es_calendar_time <- function(x, ...) {
  a <- x$coef[x$coef$term == "alpha", ]
  cat(sprintf("<es_calendar_time> %s, holding window %s\n", x$model$label,
              window_label(x$window)))
  cat(sprintf("  %d portfolio days, mean %.1f firms per day, R-squared %.3f\n",
              x$n_days, mean(x$portfolio$n_firms), x$r_squared))
  cat(sprintf("  Daily alpha = %.5f (t = %.2f, p = %s)\n", a$estimate, a$statistic,
              format.pval(a$p_value, digits = 3, eps = 1e-4)))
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
                 n_days = x$n_days, mean_firms = mean(x$portfolio$n_firms),
                 alpha = a$estimate, alpha_statistic = a$statistic,
                 alpha_p_value = a$p_value, sigma = x$sigma, r_squared = x$r_squared)
}
