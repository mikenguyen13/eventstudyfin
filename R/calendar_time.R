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
#' throughout its holding period. For value weights updated every period,
#' as in Fama (1998), give time-varying weights instead: a data frame with
#' columns `firm`, `date` and `weight`, such as daily or monthly market
#' capitalisation. A firm's weight on date \eqn{t} is then its latest weight dated before
#' \eqn{t}, so the portfolio uses no information from \eqn{t}, as in
#' [es_market_return()]. Missing weights are skipped, and a firm with no
#' earlier weight stays out of the portfolio until it has one. Fama (1998) and
#' Mitchell and Stafford (2000) stress that equal- and value-weighted
#' results can differ a lot, because long-run anomalies concentrate in
#' small firms. Report both.
#'
#' **Rebalancing.** `rebalance = "fixed"` (default) resets every member to
#' its weight each period: equal weights rebalanced daily, or the
#' event-date value held throughout. Rebalancing to equal or other fixed
#' weights biases the mean portfolio return upward, because bid-ask bounce
#' and other noise in prices add to the measured return of the rebalanced
#' portfolio (Blume and Stambaugh 1983; Roll 1983). `rebalance =
#' "buy_hold"` lets each member's weight grow with its own gross return
#' since the weight was set. For equal or event-column weights that is the
#' date the firm entered the portfolio, so equal weights give the
#' buy-and-hold equal-weighted portfolio and market capitalisation at the
#' event tracks each member's current market value. For time-varying
#' weights it is the date of the latest weight: with daily market values
#' the two settings agree, and with monthly ones the weights are reset each
#' month and drift in between. A missing return leaves the weight
#' unchanged. Members leave when their returns stop (for example at
#' delisting) and the weights of the others are renormalised. Holding
#' periods and lags count periods of the trading calendar, so the same rules
#' apply to monthly returns.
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
#' **Time-varying loadings.** One regression gives the portfolio constant
#' factor loadings, although its members, and so its exposures, change from
#' day to day (Fama 1998; Mitchell and Stafford 2000). With
#' `loadings = "firm"` each member keeps its own loadings, estimated by
#' [es_fit()] on its estimation window: its abnormal return on day \eqn{t}
#' is \eqn{AR_{it} = R_{it} - R_{ft} - \hat b_i' f_t}, without the
#' estimation-window intercept, so the portfolio's benchmark moves with its
#' composition. The daily portfolio abnormal return is the (weighted) mean
#' over current members, the calendar-time abnormal return of Jaffe (1974)
#' and Mandelker (1974) and the mean monthly abnormal return of Lyon, Barber
#' and Tsai (1999), and `alpha` is its time-series mean, tested with the
#' same `regression`, `se` and `lag` choices. Events without an estimation
#' window (IPOs) have no loadings and are left out; their number is
#' reported.
#'
#' @param x An `es_data` object in the calendar layout.
#' @param window Holding period `c(start, end)` in trading days relative to
#'   each event. It need not lie inside the event window. Default `c(1, 250)`,
#'   about one trading year after the event.
#' @param model An OLS factor model with intercept (name or object).
#'   Default `"ff3"`, as in Mitchell and Stafford (2000).
#' @param min_firms Minimum number of firms in the portfolio for a date to
#'   enter the regression.
#' @param weights `NULL` (equal weights), the name of a positive numeric
#'   event column used as value weights, or time-varying weights: a data
#'   frame with columns `firm`, `date` and `weight`, used lagged one period
#'   (see Details).
#' @param regression `"ols"` (default) or `"wls"` (weights proportional to
#'   the number of firms in the portfolio).
#' @param loadings `"constant"` (default: one regression of the portfolio
#'   return on the factors) or `"firm"` (each member's own pre-event
#'   loadings; see Details).
#' @param se `"classical"` (default), `"HC1"` or `"HAC"` (Newey-West).
#' @param lag Number of lags for `se = "HAC"`; default
#'   \eqn{\lfloor 4 (T/100)^{2/9} \rfloor}.
#' @param rebalance `"fixed"` (default: each member is reset to its weight
#'   every period) or `"buy_hold"` (weights drift with each member's return
#'   since the weight was set). See Details.
#'
#' @return An object of class `es_calendar_time` with elements `coef`
#'   (tibble: `term`, `estimate`, `std_error`, `statistic`, `df`, `p_value`),
#'   `portfolio` (tibble of daily portfolio returns and firm counts),
#'   `model`, `window`, `sigma`, `r_squared`, `n_days`, `n_events`,
#'   `excess` (whether returns were measured in excess of `rf`), `weights`
#'   (`"equal"`, the column name, or `"table"` for a data frame),
#'   `lagged_weights`, `rebalance`, `loadings`, `n_no_loadings` (events left out for lack of an estimation
#'   window), `se` and `lag`. With `loadings = "firm"`, `portfolio` also has
#'   the daily abnormal return `ar`, and `coef` has only `alpha`. `autoplot()` draws the cumulative abnormal portfolio
#'   return over calendar time.
#'
#' @references
#' Blume, M. E., & Stambaugh, R. F. (1983). Biases in computed returns: An
#' application to the size effect. *Journal of Financial Economics*, 12(3),
#' 387-404.
#'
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
#' Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
#' tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
#' 165-201.
#'
#' Mandelker, G. (1974). Risk and return: The case of merging firms.
#' *Journal of Financial Economics*, 1(4), 303-335.
#'
#' Jensen, M. C. (1968). The performance of mutual funds in the period
#' 1945-1964. *Journal of Finance*, 23(2), 389-416.
#'
#' Mitchell, M. L., & Stafford, E. (2000). Managerial decisions and long-term
#' stock price performance. *Journal of Business*, 73(3), 287-329.
#'
#' Roll, R. (1983). On computing mean returns and the small firm premium.
#' *Journal of Financial Economics*, 12(3), 371-386.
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
#' es_calendar_time(d,
#'   window = c(1, 60), model = "market", weights = "mcap",
#'   se = "HAC"
#' )
#' # each member's own pre-event beta instead of one portfolio beta
#' es_calendar_time(d, window = c(1, 60), model = "market", loadings = "firm")
#' # buy-and-hold equal weights: equal at entry, then drifting with returns
#' es_calendar_time(d, window = c(1, 60), model = "market", rebalance = "buy_hold")
#' # value weights updated daily from lagged market values (a made-up path:
#' # the event-date value compounded with the firm's returns)
#' mv <- sim_returns[order(sim_returns$firm, sim_returns$date), c("firm", "date", "ret")]
#' mv$weight <- d$events$mcap[match(mv$firm, d$events$firm)] *
#'   stats::ave(1 + mv$ret, mv$firm, FUN = cumprod)
#' es_calendar_time(d, window = c(1, 60), model = "market", weights = mv)
es_calendar_time <- function(x, window = c(1L, 250L), model = "ff3", min_firms = 1L,
                             weights = NULL, regression = c("ols", "wls"),
                             loadings = c("constant", "firm"),
                             se = c("classical", "HC1", "HAC"), lag = NULL,
                             rebalance = c("fixed", "buy_hold")) {
  es_check(inherits(x, "es_data"), "`x` must be an es_data object.",
    fix = "Create it with es_data(returns, events, ...)."
  )
  es_check(identical(x$spec$layout, "calendar") && !is.null(x$returns),
    "Calendar-time portfolios need calendar dates.",
    fix = "Build `x` with the calendar layout (dates plus an `events` table)."
  )
  # A portfolio return is an average of simple returns, not of log returns.
  es_check(!identical(x$spec$return_type, "log"),
    "Calendar-time portfolios need simple returns, but `x` uses log returns.",
    fix = "Rebuild `x` with es_data(..., return_type = \"simple\")."
  )
  model <- resolve_model(model)
  es_check(isTRUE(model$linear$intercept),
    sprintf("Model `%s` is not an OLS factor model with an intercept.", model$name),
    type = "model", fix = "Use \"market\", \"ff3\", \"carhart\", \"ff5\" or es_linear_model(..., intercept = TRUE)."
  )
  have <- setdiff(names(x$market), "date")
  # Jensen's alpha: run the market model in excess returns when rf exists
  jensen <- identical(model$linear$regressors, "market") && !model$linear$excess &&
    is.null(model$linear$offset) && all(c("rf", "mktrf") %in% have)
  if (jensen) {
    model <- es_linear_model("market_excess",
      regressors = "mktrf", excess = TRUE,
      label = "Market model (excess returns)",
      reference = "Jensen (1968); Fama (1998)"
    )
  }
  need <- setdiff(model$requires, have)
  es_check(!length(need), sprintf(
    "Model `%s` needs role%s %s.", model$name, plural(length(need)),
    fmt_vec(need)
  ),
  type = "missing_role", fix = role_fix(need)
  )
  window <- check_window(window, "window")
  min_firms <- check_count(min_firms, "min_firms", min = 1)
  se <- match_choice(se, c("classical", "HC1", "HAC"), "se")
  regression <- match_choice(regression, c("ols", "wls"), "regression")
  loadings <- match_choice(loadings, c("constant", "firm"), "loadings")
  rebalance <- match_choice(rebalance, c("fixed", "buy_hold"), "rebalance")
  es_check(is.null(weights) || is.data.frame(weights) || (is.character(weights) && length(weights) == 1),
    "`weights` must be NULL (equal weights), an event column name, or a data frame of time-varying weights.",
    fix = "Use e.g. `weights = \"market_cap\"`."
  )
  wtab <- if (is.data.frame(weights)) {
    check_columns(weights, c(firm = "firm", date = "date", weight = "weight"), "weights")
    data.frame(
      firm = as.character(weights$firm), date = as_date_strict(weights$date, "date", "weights"),
      weight = weights$weight, stringsAsFactors = FALSE
    )
  }
  if (is.null(wtab) && !is.null(weights)) check_columns(x$events, c(weights = weights), "the event table")
  if (!is.null(wtab)) {
    es_check(is.numeric(wtab$weight) && all(wtab$weight[!is.na(wtab$weight)] > 0),
      "Time-varying `weights` must be positive numbers.",
      type = "column_type", fix = "Use market capitalisation in levels, not logs."
    )
    wtab <- wtab[!is.na(wtab$weight) & !is.na(wtab$date), , drop = FALSE]
    es_check(!anyDuplicated(paste(wtab$firm, as.numeric(wtab$date))),
      "Time-varying `weights` have duplicated firm-date rows.",
      type = "duplicate", fix = "Keep one weight per firm and date."
    )
  }

  cal <- x$calendar
  ev <- x$events[!is.na(x$events$trading_date) & x$events$firm %in% x$returns$firm, ,
    drop = FALSE
  ]
  es_check(nrow(ev) > 0, "No events with a known firm and trading date.",
    type = "no_events",
    fix = "Check the `events` table against `returns`."
  )
  wt <- if (is.null(weights) || !is.null(wtab)) rep(1, nrow(ev)) else ev[[weights]]
  es_check(is.numeric(wt) && all(wt[!is.na(wt)] > 0),
    sprintf("Column `%s` (`weights`) must be positive numbers.", weights %||% ""),
    type = "column_type", fix = "Use market capitalisation in levels, not logs."
  )
  r <- x$returns[!is.na(x$returns$ret), , drop = FALSE]
  r_day <- match_date(r$date, cal)
  by_firm <- split(seq_len(nrow(r)), r$firm)
  e_day <- match_date(ev$trading_date, cal)
  sel <- lapply(seq_len(nrow(ev)), function(i) {
    ix <- by_firm[[ev$firm[i]]]
    rel <- r_day[ix] - e_day[i]
    ix[rel >= window[1] & rel <= window[2]]
  })
  rows <- unlist(sel, use.names = FALSE)
  es_check(length(rows) > 0, "No event-firm returns fall inside the holding window.",
    type = "no_events", fix = "Check `window` against the return history."
  )
  p <- r[rows, , drop = FALSE]
  p$ev <- rep(seq_len(nrow(ev)), lengths(sel))
  if (is.null(wtab)) {
    p$w <- rep(wt, lengths(sel))
    # buy-and-hold from entry: drift with the event's own holding-window returns
    if (rebalance == "buy_hold") p$w <- p$w * hold_drift(p$ret, p$ev, p$date)
  } else {
    # drift from the date of the latest weight, through returns before entry too
    h <- which(r$firm %in% ev$firm)
    at <- latest_before(r$firm[h], r$date[h], wtab$firm, wtab$date)
    rw <- rep(NA_real_, nrow(r))
    rw[h] <- wtab$weight[at]
    if (rebalance == "buy_hold") rw[h] <- rw[h] * hold_drift(r$ret[h], ifelse(is.na(at), 0L, at), r$date[h])
    p$w <- rw[rows]
  }
  # one firm counts once per date even if it has two overlapping events
  p <- p[!duplicated(paste(p$firm, as.numeric(p$date))) & !is.na(p$w), , drop = FALSE]
  lin <- model$linear
  n_no_loadings <- 0L
  if (loadings == "firm") {
    prm <- es_fit(x, model = model, quiet = TRUE)$params
    b <- as.matrix(prm[match(ev$event_id[p$ev], prm$event_id), paste0("beta_", lin$regressors)])
    mk <- x$market[match_date(p$date, x$market$date), , drop = FALSE]
    p$ar <- p$ret - (if (lin$excess) mk$rf else 0) - (if (!is.null(lin$offset)) mk[[lin$offset]] else 0) -
      rowSums(b * as.matrix(mk[lin$regressors]))
    n_no_loadings <- sum(!ev$event_id %in% prm$event_id)
    p <- p[!is.na(p$ar), , drop = FALSE]
    es_check(nrow(p) > 0, "No event with an estimation window has returns in the holding window.",
      type = "no_events", fix = "Use `loadings = \"constant\"`, or check the estimation window."
    )
  }
  key <- as.numeric(p$date)
  wmean <- function(v) as.numeric(tapply(v * p$w, key, sum) / tapply(p$w, key, sum))
  n_firms <- tapply(p$ret, key, length)
  dates <- as.Date(as.numeric(names(n_firms)), origin = "1970-01-01")
  roles <- model$requires
  port <- data.frame(
    date = dates, n_firms = as.integer(n_firms), ret = wmean(p$ret),
    stringsAsFactors = FALSE
  )
  if (loadings == "firm") port$ar <- wmean(p$ar)
  m <- match_date(dates, x$market$date)
  for (rl in roles) port[[rl]] <- x$market[[rl]][m]
  port <- port[order(port$date), , drop = FALSE]
  use <- port$n_firms >= min_firms & stats::complete.cases(port[c("ret", roles)])
  reg <- port[use, , drop = FALSE]
  k <- if (loadings == "firm") 1L else length(lin$regressors) + 1L
  es_check(nrow(reg) > k + 1,
    sprintf("Only %d portfolio days are available, too few for %d coefficients.", nrow(reg), k),
    type = "no_events", fix = "Use more events, a longer holding window, or a lower `min_firms`."
  )
  if (loadings == "firm") {
    # the factors are already netted out firm by firm, so alpha is the mean
    y <- reg$ar
    X <- cbind(alpha = rep(1, nrow(reg)))
  } else {
    y <- reg$ret - (if (lin$excess) reg$rf else 0) - (if (!is.null(lin$offset)) reg[[lin$offset]] else 0)
    X <- cbind(alpha = 1, as.matrix(reg[lin$regressors]))
    colnames(X) <- c("alpha", paste0("beta_", lin$regressors))
  }
  # A portfolio of n firms has residual variance roughly sigma^2 / n.
  f <- ls_fit(X, y, w = if (regression == "wls") reg$n_firms, se = se, lag = lag)
  coef <- coef_table(f)
  out <- list(
    coef = coef, vcov = f$vcov, residuals = f$residuals, fitted = y - f$residuals,
    used = which(use), portfolio = tibble::as_tibble(port), model = model,
    window = window, sigma = f$sigma,
    r_squared = if (loadings == "firm") NA_real_ else f$r_squared,
    n_days = nrow(reg), n_events = nrow(ev) - n_no_loadings,
    excess = isTRUE(lin$excess), min_firms = min_firms,
    weights = if (is.data.frame(weights)) "table" else weights %||% "equal",
    lagged_weights = !is.null(wtab), rebalance = rebalance, regression = regression,
    loadings = loadings, n_no_loadings = n_no_loadings, se = se,
    lag = if (se == "HAC") lag %||% floor(4 * (nrow(reg) / 100)^(2 / 9))
  )
  class(out) <- "es_calendar_time"
  out
}

# Row of the table holding each firm's latest value dated strictly before
# `date`, so a weight for t uses no information from t (as es_market_return()).
# One sorted numeric firm-date key, not a loop over firms.
latest_before <- function(firm, date, tab_firm, tab_date) {
  ids <- unique(c(tab_firm, firm))
  key <- match(tab_firm, ids) * 1e6 + as.numeric(tab_date)
  o <- order(key)
  pos <- findInterval(match(firm, ids) * 1e6 + as.numeric(date) - 0.5, key[o])
  at <- o[ifelse(pos > 0, pos, NA)]
  at[which(tab_firm[at] != firm)] <- NA
  at
}

#' @export
print.es_calendar_time <- function(x, ...) {
  a <- x$coef[x$coef$term == "alpha", ]
  firm <- identical(x$loadings, "firm")
  cat(sprintf(
    "<es_calendar_time> %s, holding window %s, %s-weighted%s%s, %s, %s standard errors%s\n",
    x$model$label, window_label(x$window),
    if (identical(x$weights %||% "equal", "equal")) {
      "equal"
    } else {
      sprintf("value (`%s`%s)", x$weights, if (isTRUE(x$lagged_weights)) ", lagged" else "")
    },
    if (identical(x$rebalance, "buy_hold")) ", buy-and-hold" else "",
    if (firm) ", firm loadings" else "", toupper(x$regression %||% "ols"),
    x$se %||% "classical", if (!is.null(x$lag)) sprintf(" (%d lags)", x$lag) else ""
  ))
  cat(sprintf(
    "  %d events, %d portfolio days, mean %.1f firms per day, %s\n",
    x$n_events %||% NA_integer_, x$n_days, mean(x$portfolio$n_firms),
    if (firm) {
      sprintf(
        "%d event%s without an estimation window left out",
        x$n_no_loadings, plural(x$n_no_loadings)
      )
    } else {
      sprintf("R-squared %.3f", x$r_squared)
    }
  ))
  cat(sprintf(
    "  Daily alpha = %.5f (t = %.2f, p = %s)%s\n", a$estimate, a$statistic,
    format.pval(a$p_value, digits = 3, eps = 1e-4),
    if (isTRUE(x$excess)) {
      ", excess returns"
    } else {
      ", raw returns (no `rf` role supplied)"
    }
  ))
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
  tibble::tibble(
    r.squared = x$r_squared, sigma = x$sigma, df.residual = x$coef$df[1],
    nobs = x$n_days, model = x$model$name, window = window_label(x$window),
    weights = x$weights %||% "equal", rebalance = x$rebalance %||% "fixed",
    regression = x$regression %||% "ols",
    loadings = x$loadings %||% "constant", se = x$se %||% "classical",
    n_events = x$n_events, n_days = x$n_days,
    mean_firms = mean(x$portfolio$n_firms), excess = x$excess,
    alpha = a$estimate, alpha_statistic = a$statistic,
    alpha_p_value = a$p_value
  )
}

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_calendar_time <- function(object, ...) {
  lin <- object$model$linear
  p <- object$portfolio
  keep <- p$n_firms >= (object$min_firms %||% 1L) & stats::complete.cases(p[c("ret", object$model$requires)])
  p <- p[keep, , drop = FALSE]
  # Abnormal portfolio return = alpha + residual; its running sum drifts at slope alpha
  p$cum <- cumsum(if (identical(object$loadings, "firm")) {
    p$ar
  } else {
    b <- object$coef$estimate[match(paste0("beta_", lin$regressors), object$coef$term)]
    p$ret - (if (lin$excess) p$rf else 0) - (if (!is.null(lin$offset)) p[[lin$offset]] else 0) -
      drop(as.matrix(p[lin$regressors]) %*% b)
  })
  a <- object$coef[object$coef$term == "alpha", ]
  p$drift <- a$estimate * seq_len(nrow(p))
  ggplot2::ggplot(p, ggplot2::aes(x = .data$date)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey50") +
    ggplot2::geom_line(ggplot2::aes(y = .data$drift), linetype = "dashed", colour = "#C44E52") +
    ggplot2::geom_line(ggplot2::aes(y = .data$cum), colour = "#4C72B0") +
    ggplot2::labs(
      x = NULL, y = "Cumulative abnormal portfolio return",
      title = "Calendar-time portfolio",
      subtitle = sprintf(
        "%s, %s-weighted; daily alpha %.5f (t = %.2f)",
        object$model$label,
        if (identical(object$weights, "equal")) "equal" else "value",
        a$estimate, a$statistic
      ),
      caption = "Dashed: alpha x portfolio days"
    )
}
