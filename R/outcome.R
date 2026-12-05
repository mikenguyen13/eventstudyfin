#' Abnormal outcomes: event studies of any firm-level variable
#'
#' Runs the event-study pipeline on any numeric outcome observed per firm
#' and trading day (or per period) instead of returns: bid-ask spreads,
#' illiquidity, order imbalance, number of trades, short interest, fund or
#' foreign-investor flows, implied volatility, CDS or bond yield spreads,
#' analyst coverage, search volume, ownership breadth and so on. Normal
#' levels come from the estimation window, exactly as for returns, and the
#' result is an ordinary `es_fit`: [es_aar()], [es_car()], [es_test()],
#' [es_compare()], [es_table()] and `autoplot()` all work, with "abnormal
#' return" read as "abnormal outcome".
#'
#' @section Transform:
#' Outcomes other than returns are rarely close to normal, so the
#' transform matters more than the test (Ajinkya and Jain 1989; Campbell
#' and Wasley 1996):
#' * `"none"`: the level, for outcomes that are already roughly symmetric
#'   (order imbalance in \eqn{[-1, 1]}, net flows scaled by size).
#' * `"log"`: \eqn{\log(v + c)} for positive, right-skewed outcomes
#'   (spreads, Amihud illiquidity, volume, trade counts, implied
#'   volatility, search volume). Abnormal values are then approximately
#'   percentage deviations from normal. Set `constant` when zeros occur.
#' * `"asinh"`: \eqn{\sinh^{-1}(v)}, log-like for large \eqn{|v|} but
#'   defined at zero and for negative values (net flows in money).
#' * `"diff"`: the change from the previous observation of the same firm,
#'   for persistent levels where the event moves the level once (CDS and
#'   yield spreads, short interest, ownership; Hull, Predescu and White
#'   2004).
#' * any function of one numeric vector.
#'
#' Values that are not finite after the transform are treated as missing,
#' with a message, so the minimum-data rules of [es_data()] apply.
#'
#' @section Normal model:
#' * `"mean"` (default): the estimation-window mean of the transformed
#'   outcome.
#' * `"market"`: a regression on a market-wide series of the same outcome,
#'   \eqn{v_{it} = \alpha_i + \beta_i v_{mt} + \varepsilon_{it}}. The
#'   series is `market` (a date-level column of `data`, e.g. a CDS index or
#'   the market-wide spread, transformed like the outcome) or, when
#'   `market = NULL`, the equal-weighted mean across all firms in `data` of
#'   the transformed outcome in deviation from each firm's mean. Calendar
#'   dates only: in event time every event shares day 0, so an index built
#'   from the events would remove the event effect itself.
#' * `"market_adjusted"`: \eqn{v_{it} - v_{mt}}, the index-adjusted change
#'   used for CDS spreads (Norden and Weber 2004).
#' * `"zero"`: normal value zero, for outcomes that are deviations already
#'   (imbalances, flows, surprises). Its \eqn{\sigma_i} is the root mean
#'   square of the estimation-window values.
#' * an `es_model` object, fitted with the outcome in place of `ret`.
#'
#' @section Low-frequency outcomes:
#' Event time counts the dates of `x`'s calendar. For monthly, quarterly or
#' annual outcomes (fund flows, institutional ownership, analyst coverage)
#' build `x` from a table on that frequency: pass any numeric column as
#' `ret` (e.g. a column of zeros), the outcome dates as `calendar`, and
#' windows in periods, then call `es_outcome()` with the outcome table.
#' Accounting performance has its own matched-firm design in
#' [es_operating()].
#'
#' @param x An `es_data` object; its events, windows and calendar are used.
#' @param outcome Column of `data` holding the outcome.
#' @param data Data frame with the outcome: one row per firm and date
#'   (columns `firm`, `date`), or per event and relative day (columns
#'   `event_id`, `event_time`). `NULL` (default) uses the firm data stored
#'   in `x` (calendar layout: `ret` and `volume`), or `x$panel` in the
#'   event-time layout.
#' @param firm,date Column names in `data`.
#' @param transform `"none"`, `"log"`, `"asinh"`, `"diff"` or a function.
#' @param constant Constant \eqn{c} added before the log.
#' @param model `"mean"`, `"market"`, `"market_adjusted"`, `"zero"` or an
#'   `es_model`.
#' @param market Market-wide series for `"market"`/`"market_adjusted"`: a
#'   column of `data` with one value per date, a numeric vector with one
#'   value per date of `x$market`, or `NULL` for the cross-sectional mean.
#' @param label Name of the outcome in labels and `spec$outcome`.
#' @param quiet Suppress messages about dropped events and missing values.
#'
#' @return An `es_fit` for the abnormal (transformed) outcome, with
#'   `spec$outcome` set to `label`. Buy-and-hold and money measures
#'   ([es_bhar()], [es_value()]) refuse it.
#'
#' @references
#' Ajinkya, B. B., & Jain, P. C. (1989). The behavior of daily stock market
#' trading volume. *Journal of Accounting and Economics*, 11(4), 331-359.
#'
#' Campbell, C. J., & Wasley, C. E. (1996). Measuring abnormal daily trading
#' volume for samples of NYSE/ASE and NASDAQ securities using parametric
#' and nonparametric test statistics. *Review of Quantitative Finance and
#' Accounting*, 6(3), 309-326.
#'
#' Hull, J., Predescu, M., & White, A. (2004). The relationship between
#' credit default swap spreads, bond yields, and credit rating
#' announcements. *Journal of Banking & Finance*, 28(11), 2789-2811.
#'
#' Norden, L., & Weber, M. (2004). Informational efficiency of credit
#' default swap and stock markets: The impact of credit rating
#' announcements. *Journal of Banking & Finance*, 28(11), 2813-2843.
#' @seealso [es_liquidity()], [es_microstructure()], [es_flows()],
#'   [es_consensus()] to build outcomes; [es_volume()] for turnover.
#' @family analyses
#' @export
#' @examples
#' sim <- es_simulate(n_events = 30, volume = TRUE, abnormal_volume = 0.8, seed = 1)
#' d <- es_data(sim$returns, sim$events, market = "mkt")
#' # any firm-date column works; here the simulated turnover
#' ao <- es_outcome(d, "turnover", data = sim$returns, transform = "log",
#'                  constant = 1e-4, model = "market")
#' es_test(ao, test = c("t", "corrado"), window = c(0, 1))
es_outcome <- function(x, outcome, data = NULL, firm = "firm", date = "date",
                       transform = c("none", "log", "asinh", "diff"), constant = 0,
                       model = c("mean", "market", "market_adjusted", "zero"),
                       market = NULL, label = outcome, quiet = FALSE) {
  check_string(label, "label")
  tf <- outcome_transform(transform, constant)
  outcome_fit(x, outcome, data, firm, date, tf, model, market, label, paste0(tf$label, label), quiet)
}

# Shared by es_outcome() and es_volume(); `desc` names the outcome in the label.
outcome_fit <- function(x, outcome, data, firm, date, tf, model, market, label, desc, quiet) {
  es_check(inherits(x, "es_data"), "`x` must be an es_data object.",
           fix = "Create it with es_data(returns, events, ...), which fixes the events and windows.")
  check_string(outcome, "outcome")
  if (!inherits(model, "es_model")) {
    model <- match_choice(model, c("mean", "market", "market_adjusted", "zero"), "model")
  }
  calendar <- identical(x$spec$layout, "calendar")
  if (is.null(data)) {
    data <- if (calendar) x$returns else x$panel
    firm <- "firm"
    date <- "date"
    by_event <- !calendar
  } else {
    check_data_frame(data, "data")
    by_event <- all(c("event_id", "event_time") %in% names(data)) && !all(c(firm, date) %in% names(data))
  }
  keys <- if (by_event) c("event_id", "event_time") else c(firm, date)
  check_columns(data, c(stats::setNames(keys, keys), outcome = outcome), "data")
  check_numeric_col(data[[outcome]], outcome, "outcome")
  es_check(by_event || calendar, "Firm-date outcome data need an es_data object with calendar dates.",
           fix = "Give `data` the columns `event_id` and `event_time`, or build `x` from dates and events.")

  v <- outcome_series(data, keys, outcome, tf, by_event)
  p <- x$panel
  p$ret <- if (by_event) {
    v[match(paste(p$event_id, p$event_time), paste(data$event_id, data$event_time))]
  } else {
    dkey <- as.numeric(as_date_strict(data[[date]], date, "date"))
    v[match(paste(p$firm, as.numeric(p$date)), paste(data[[firm]], dkey))]
  }
  bad <- sum(!is.finite(p$ret) & !is.na(p$ret))
  p$ret[!is.finite(p$ret)] <- NA_real_
  if (bad) {
    es_inform(sprintf("%d value%s of `%s` not finite after the transform, treated as missing.",
                      bad, plural(bad), outcome), quiet)
  }
  if (is.character(model) && model %in% c("market", "market_adjusted")) {
    p$market <- outcome_market(x, p, data, firm, date, outcome, tf, market, by_event)
  }
  x$panel <- p
  x$spec$outcome <- label
  if (identical(model, "zero")) model <- zero_model()
  f <- es_fit(x, model = model, quiet = quiet)
  f$model$label <- sprintf("%s (%s)", f$model$label, desc)
  f
}

# The transform as a function plus a label prefix for model labels.
outcome_transform <- function(transform, constant) {
  if (is.function(transform)) return(list(f = transform, label = "transformed ", diff = FALSE))
  transform <- match_choice(transform, c("none", "log", "asinh", "diff"), "transform")
  es_check(is.numeric(constant) && length(constant) == 1 && is.finite(constant) && constant >= 0,
           "`constant` must be a non-negative number.", fix = "Use e.g. `constant = 1` for counts.")
  switch(transform,
         none = list(f = identity, label = "", diff = FALSE),
         log = list(f = function(v) log(v + constant), label = "log ", diff = FALSE),
         asinh = list(f = asinh, label = "asinh ", diff = FALSE),
         diff = list(f = identity, label = "change in ", diff = TRUE))
}

# Transformed outcome for every row of `data`; differences are taken within
# firm (or event) in date order over the full history, so the first panel day
# still has its change from the day before.
outcome_series <- function(data, keys, outcome, tf, by_event) {
  v <- tf$f(data[[outcome]])
  es_check(is.numeric(v) && length(v) == nrow(data),
           "`transform` must return one number per value.", fix = "Use a vectorised function such as log1p.")
  if (!tf$diff) return(v)
  g <- as.character(data[[keys[1]]])
  t <- if (by_event) data$event_time else as.numeric(as_date_strict(data[[keys[2]]], keys[2], "date"))
  o <- order(g, t)
  d <- rep(NA_real_, length(v))
  d[o] <- c(NA, diff(v[o]))
  first <- c(TRUE, g[o][-1] != g[o][-length(o)])
  # In event time a gap between the estimation and event windows is not one step.
  if (by_event) first <- first | c(TRUE, diff(t[o]) != 1)
  d[o][first] <- NA_real_
  d
}

outcome_market <- function(x, p, data, firm, date, outcome, tf, market, by_event) {
  es_check(identical(x$spec$layout, "calendar") && !by_event,
           "Market models for outcomes need calendar dates.", type = "model",
           fix = "Use model = \"mean\", or build `x` from dates and an `events` table.")
  if (is.numeric(market)) {
    es_check(length(market) == nrow(x$market), "`market` must be one value per date of `x$market`.",
             fix = "Pass a column name of `data`, or NULL for the cross-sectional mean.")
    m <- tf$f(market)
    if (tf$diff) m <- c(NA, diff(m))
    return(m[match(p$date, x$market$date)])
  }
  dd <- as_date_strict(data[[date]], date, "date")
  if (is.character(market)) {
    check_string(market, "market")
    check_columns(data, c(market = market), "data")
    keep <- !is.na(data[[market]]) & !duplicated(dd)
    s <- data.frame(date = dd[keep], m = tf$f(data[[market]][keep]))
    s <- s[order(s$date), , drop = FALSE]
    if (tf$diff) s$m <- c(NA, diff(s$m))
    return(s$m[match(p$date, s$date)])
  }
  # Demeaned by firm so the index does not jump as firms with different
  # normal levels enter or leave the data, which would correlate abnormal
  # outcomes across events close in time.
  v <- outcome_series(data, c(firm, date), outcome, tf, FALSE)
  v[!is.finite(v)] <- NA_real_
  v <- v - stats::ave(v, data[[firm]], FUN = function(z) mean(z, na.rm = TRUE))
  mv <- tapply(v, as.numeric(dd), mean, na.rm = TRUE)
  unname(mv[as.character(as.numeric(p$date))])
}

zero_model <- function() {
  es_model("zero",
           fit = function(data) list(coef = numeric(0), sigma = sqrt(mean(data$ret^2)),
                                     df = nrow(data), residuals = data$ret),
           predict = function(fitted, newdata) rep(0, nrow(newdata)),
           label = "Zero normal value", reference = "")
}

# Buy-and-hold and money measures compound returns; other outcomes cannot.
is_return_outcome <- function(spec) is.null(spec$outcome) || identical(spec$outcome, "return")
