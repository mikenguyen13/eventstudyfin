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
#'
#' **Weighting.** Portfolios are equal-weighted by default. `weights =`
#' names an event column (for example market capitalisation at the event
#' date) for a value-weighted portfolio: each event firm keeps that weight
#' throughout its holding period. Fama (1998) and Mitchell and Stafford
#' (2000) stress that equal- and value-weighted results can differ a lot,
#' because long-run anomalies concentrate in small firms; report both.
#'
#' **Standard errors.** `se = "classical"` (default) is OLS; `"HC1"` is
#' White's heteroskedasticity-robust estimator, useful because the number
#' of firms in the portfolio, and so its variance, changes over time;
#' `"HAC"` is Newey and West (1987) with a Bartlett kernel and `lag` lags
#' (default \eqn{\lfloor 4 (T/100)^{2/9} \rfloor}), robust also to the
#' autocorrelation that overlapping holding periods create.
#'
#' **WLS.** `regression = "wls"` weights each day by the number of firms in
#' the portfolio, since an average of \eqn{n_t} roughly independent
#' residuals has variance \eqn{\sigma^2/n_t}: days with thin portfolios no
#' longer dominate the alpha (Fama 1998; Mitchell and Stafford 2000).
#' Combine with `se = "HC1"` or `"HAC"` if the \eqn{1/n_t} variance model
#' is only approximate, for example under cross-correlation.
#'
#' @param x An `es_data` object in the calendar layout.
#' @param window Holding period `c(start, end)` in trading days relative to
#'   each event. It need not lie inside the event window. Default `c(1, 250)`,
#'   about one trading year after the event.
#' @param model An OLS factor model with intercept (name or object).
#'   Default `"ff3"`, as in Mitchell and Stafford (2000).
#' @param min_firms Minimum number of firms in the portfolio for a date to
#'   enter the regression.
#' @param weights `NULL` (equal weights) or the name of a positive numeric
#'   event column used as value weights.
#' @param regression `"ols"` (default) or `"wls"` (weights proportional to
#'   the number of firms in the portfolio).
#' @param se `"classical"` (default), `"HC1"` or `"HAC"` (Newey-West).
#' @param lag Number of lags for `se = "HAC"`; default
#'   \eqn{\lfloor 4 (T/100)^{2/9} \rfloor}.
#'
#' @return An object of class `es_calendar_time` with elements `coef`
#'   (tibble: `term`, `estimate`, `std_error`, `statistic`, `df`, `p_value`),
#'   `portfolio` (tibble of daily portfolio returns and firm counts),
#'   `model`, `window`, `sigma`, `r_squared`, `n_days`, `n_events`,
#'   `excess` (whether returns were measured in excess of `rf`), `weights`,
#'   `se` and `lag`. `autoplot()` draws the cumulative abnormal portfolio
#'   return over calendar time.
#'
#' @references
#' Newey, W. K., & West, K. D. (1987). A simple, positive semi-definite,
#' heteroskedasticity and autocorrelation consistent covariance matrix.
#' *Econometrica*, 55(3), 703-708.
#'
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
#' autoplot(ct)
#' tidy(ct)
#' # value-weighted (size is log market cap in sim_events), Newey-West errors
#' d$events$mcap <- exp(d$events$size)
#' es_calendar_time(d, window = c(1, 60), model = "market", weights = "mcap",
#'                  se = "HAC")
es_calendar_time <- function(x, window = c(1L, 250L), model = "ff3", min_firms = 1L,
                             weights = NULL, regression = c("ols", "wls"),
                             se = c("classical", "HC1", "HAC"), lag = NULL) {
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
  se <- match_choice(se, c("classical", "HC1", "HAC"), "se")
  regression <- match_choice(regression, c("ols", "wls"), "regression")
  es_check(is.null(weights) || (is.character(weights) && length(weights) == 1),
           "`weights` must be NULL (equal weights) or the name of an event column.",
           fix = "Use e.g. `weights = \"market_cap\"`.")
  if (!is.null(weights)) check_columns(x$events, c(weights = weights), "the event table")

  cal <- x$calendar
  ev <- x$events[!is.na(x$events$trading_date) & x$events$firm %in% x$returns$firm, ,
                 drop = FALSE]
  es_check(nrow(ev) > 0, "No events with a known firm and trading date.", type = "no_events",
           fix = "Check the `events` table against `returns`.")
  wt <- if (is.null(weights)) rep(1, nrow(ev)) else ev[[weights]]
  es_check(is.numeric(wt) && all(wt[!is.na(wt)] > 0),
           sprintf("Column `%s` (`weights`) must be positive numbers.", weights %||% ""),
           type = "column_type", fix = "Use market capitalisation in levels, not logs.")
  r <- x$returns[!is.na(x$returns$ret), , drop = FALSE]
  r_day <- match(r$date, cal)
  by_firm <- split(seq_len(nrow(r)), r$firm)
  e_day <- match(ev$trading_date, cal)
  sel <- lapply(seq_len(nrow(ev)), function(i) {
    ix <- by_firm[[ev$firm[i]]]
    rel <- r_day[ix] - e_day[i]
    ix[rel >= window[1] & rel <= window[2]]
  })
  rows <- unlist(sel, use.names = FALSE)
  es_check(length(rows) > 0, "No event-firm returns fall inside the holding window.",
           type = "no_events", fix = "Check `window` against the return history.")
  p <- r[rows, , drop = FALSE]
  p$w <- rep(wt, lengths(sel))
  # one firm counts once per date even if it has two overlapping events
  p <- p[!duplicated(paste(p$firm, as.numeric(p$date))) & !is.na(p$w), , drop = FALSE]
  key <- as.numeric(p$date)
  # value weights: each event keeps its weight over the holding period (Fama 1998)
  port_ret <- tapply(p$ret * p$w, key, sum) / tapply(p$w, key, sum)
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
  y <- reg$ret - (if (model$linear$excess) reg$rf else 0) -
    (if (!is.null(model$linear$offset)) reg[[model$linear$offset]] else 0)
  X <- cbind(alpha = 1, as.matrix(reg[model$linear$regressors]))
  colnames(X) <- c("alpha", paste0("beta_", model$linear$regressors))
  # A portfolio of n firms has residual variance roughly sigma^2 / n.
  f <- ls_fit(X, y, w = if (regression == "wls") reg$n_firms, se = se, lag = lag)
  coef <- coef_table(f)
  out <- list(coef = coef, vcov = f$vcov, residuals = f$residuals, fitted = y - f$residuals,
              used = which(use), portfolio = tibble::as_tibble(port), model = model,
              window = window, sigma = f$sigma, r_squared = f$r_squared,
              n_days = nrow(reg), n_events = nrow(ev),
              excess = isTRUE(model$linear$excess), min_firms = min_firms,
              weights = weights %||% "equal", regression = regression, se = se,
              lag = if (se == "HAC") lag %||% floor(4 * (nrow(reg) / 100)^(2 / 9)))
  class(out) <- "es_calendar_time"
  out
}

#' @export
print.es_calendar_time <- function(x, ...) {
  a <- x$coef[x$coef$term == "alpha", ]
  cat(sprintf("<es_calendar_time> %s, holding window %s, %s-weighted, %s, %s standard errors%s\n",
              x$model$label, window_label(x$window),
              if (identical(x$weights %||% "equal", "equal")) "equal" else sprintf("value (`%s`)", x$weights),
              toupper(x$regression %||% "ols"),
              x$se %||% "classical", if (!is.null(x$lag)) sprintf(" (%d lags)", x$lag) else ""))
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
tidy.es_calendar_time <- function(x, conf.int = FALSE, conf.level = 0.95, ...) {
  as_broom(x$coef, conf.int, conf.level)
}

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_calendar_time <- function(x, ...) {
  a <- x$coef[x$coef$term == "alpha", ]
  tibble::tibble(r.squared = x$r_squared, sigma = x$sigma, df.residual = x$coef$df[1],
                 nobs = x$n_days, model = x$model$name, window = window_label(x$window),
                 weights = x$weights %||% "equal", regression = x$regression %||% "ols",
                 se = x$se %||% "classical",
                 n_events = x$n_events, n_days = x$n_days,
                 mean_firms = mean(x$portfolio$n_firms), excess = x$excess,
                 alpha = a$estimate, alpha_statistic = a$statistic,
                 alpha_p_value = a$p_value)
}

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_calendar_time <- function(object, ...) {
  lin <- object$model$linear
  p <- object$portfolio
  p <- p[p$n_firms >= (object$min_firms %||% 1L) &
           stats::complete.cases(p[c("ret", object$model$requires)]), , drop = FALSE]
  b <- object$coef$estimate[match(paste0("beta_", lin$regressors), object$coef$term)]
  y <- p$ret - (if (lin$excess) p$rf else 0) - (if (!is.null(lin$offset)) p[[lin$offset]] else 0)
  # Abnormal portfolio return = alpha + residual; its running sum drifts at slope alpha
  p$cum <- cumsum(y - drop(as.matrix(p[lin$regressors]) %*% b))
  a <- object$coef[object$coef$term == "alpha", ]
  p$drift <- a$estimate * seq_len(nrow(p))
  ggplot2::ggplot(p, ggplot2::aes(x = .data$date)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey50") +
    ggplot2::geom_line(ggplot2::aes(y = .data$drift), linetype = "dashed", colour = "#C44E52") +
    ggplot2::geom_line(ggplot2::aes(y = .data$cum), colour = "#4C72B0") +
    ggplot2::labs(x = NULL, y = "Cumulative abnormal portfolio return",
                  title = "Calendar-time portfolio",
                  subtitle = sprintf("%s, %s-weighted; daily alpha %.5f (t = %.2f)",
                                     object$model$label,
                                     if (identical(object$weights, "equal")) "equal" else "value",
                                     a$estimate, a$statistic),
                  caption = "Dashed: alpha x portfolio days")
}
