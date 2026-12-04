#' Build daily returns from prices
#'
#' Computes simple returns from closing prices, adding cash dividends and
#' undoing splits and other share adjustments:
#' \deqn{R_{it} = \frac{P_{it}/A_{it} + D_{it}/A_{it}}{P_{i,t-1}/A_{i,t-1}} - 1,}
#' where \eqn{P} is the price, \eqn{D} the cash dividend paid on day \eqn{t}
#' (ex-date) and \eqn{A} a cumulative adjustment factor. \eqn{A} follows the
#' CRSP convention (`cfacpr`): dividing a raw price by it gives a series
#' that a split does not break, so \eqn{A} halves on the date of a 2-for-1
#' split. With `adjust = NULL` prices are assumed already
#' adjusted (e.g. an "adjusted close"), and with `dividend = NULL` the
#' return is the price return only. Negative prices (CRSP bid-ask
#' midpoints) are used in absolute value.
#'
#' \eqn{t-1} is the previous date on the trading `calendar`, not the firm's
#' previous row: if a stock has no price on \eqn{t-1} (it did not trade),
#' \eqn{R_{it}} is missing rather than a multi-day return booked on one day,
#' so a non-trading day never shifts the event clock or inflates one day's
#' variance. Thin-trading rules in [es_data()] (`max_missing_event`,
#' `max_zero_returns`) then decide what to do with such events.
#'
#' [es_data()] calls this function when you pass `price =` instead of
#' `ret =`; use it directly to inspect the returns, or to build a market
#' index return from index levels.
#'
#' @param data Data frame with one row per firm and date.
#' @param firm,date,price Column names of the firm id, the date and the
#'   closing price.
#' @param dividend Optional column of cash dividends per share, recorded on
#'   the ex-dividend date (missing means no dividend).
#' @param adjust Optional column of the cumulative price adjustment factor
#'   (CRSP `cfacpr` convention: adjusted price = price / adjust).
#' @param calendar Optional vector of trading dates. Default: every date in
#'   `data`.
#' @param trade_to_trade If `TRUE`, a missing price marks a day without a
#'   trade and the next return runs from the last traded price, spanning the
#'   gap (Maynes and Rumsey 1993). Default `FALSE`: the return after a missing
#'   price is `NA`. Pair with `es_data(trade_to_trade = TRUE)`.
#'
#' @return `data` with a numeric column `ret` added, rows in their original
#'   order. The first date of each firm has `ret = NA`.
#'
#' @references
#' Center for Research in Security Prices (CRSP). *Data Descriptions
#' Guide: CRSP US Stock and Index Databases*, "Returns" and "Factor to
#' Adjust Price".
#'
#' Maynes, E., & Rumsey, J. (1993). Conducting event studies with thinly
#' traded stocks. *Journal of Banking and Finance*, 17(1), 145-157.
#'
#' Campbell, J. Y., Lo, A. W., & MacKinlay, A. C. (1997). *The Econometrics
#' of Financial Markets*, chapter 1. Princeton University Press.
#' @family returns
#' @export
#' @examples
#' p <- data.frame(firm = "A", date = as.Date("2024-01-01") + 0:4,
#'                 price = c(100, 102, 51, 52, 52),
#'                 dividend = c(0, 0, 0, 1, 0),
#'                 adjust = c(2, 2, 1, 1, 1))   # 2-for-1 split on day 3
#' es_returns_from_prices(p, dividend = "dividend", adjust = "adjust")
es_returns_from_prices <- function(data, firm = "firm", date = "date", price = "price",
                                   dividend = NULL, adjust = NULL, calendar = NULL,
                                   trade_to_trade = FALSE) {
  check_data_frame(data, "data")
  cols <- c(firm = firm, date = date, price = price, dividend = dividend, adjust = adjust)
  check_columns(data, cols, "data")
  for (a in names(cols)[-(1:2)]) check_numeric_col(data[[cols[[a]]]], cols[[a]], a)
  d <- as_date_strict(data[[date]], date, "date")
  cal <- sort(unique(if (is.null(calendar)) d else as_date_strict(calendar, "calendar", "calendar")))
  a <- if (is.null(adjust)) 1 else data[[adjust]]
  es_check(all(a > 0, na.rm = TRUE), sprintf("Column `%s` (`adjust`) must be positive.", adjust),
           type = "column_type", fix = "Use the cumulative adjustment factor, e.g. CRSP `cfacpr`.")
  p <- abs(data[[price]]) / a
  dv <- if (is.null(dividend)) 0 else ifelse(is.na(data[[dividend]]), 0, data[[dividend]]) / a
  # Previous trading day of the same firm, looked up by an integer firm-day key
  day <- match(d, cal)
  f <- match(as.character(data[[firm]]), unique(as.character(data[[firm]])))
  key <- f * (length(cal) + 1) + day
  prev <- if (isTRUE(trade_to_trade)) last_trade(f, day, !is.na(p)) else match(key - 1, key)
  data$ret <- (p + dv) / p[prev] - 1
  data
}

# One-line description of the return definition, for print methods.
returns_label <- function(spec) {
  tails <- function(p, what) sprintf(", %s at %g%%/%g%%", what, 100 * p[1], 100 * (1 - p[2]))
  paste0(spec$return_type %||% "simple",
         if (isTRUE(spec$excess)) ", excess of rf" else "",
         if (!is.null(spec$columns$price)) ", built from prices" else "",
         if (!is.null(spec$winsorize)) tails(spec$winsorize, "winsorized") else "",
         if (!is.null(spec$trim)) tails(spec$trim, "trimmed") else "")
}

# Compound returns on the analysis scale: log returns add, simple returns multiply.
compound <- function(x, log) if (log) expm1(sum(x)) else prod(1 + x) - 1

# Row of each firm's previous traded (non-missing price) day, so a return
# spans every day since the last trade (Maynes and Rumsey 1993).
last_trade <- function(f, day, traded) {
  o <- order(f, day)
  pos <- seq_along(o)
  last <- cummax(ifelse(traded[o], pos, 0L))
  prev_pos <- c(0L, last[-length(o)])
  ok <- prev_pos > 0 & c(FALSE, f[o][-1] == f[o][-length(o)]) & f[o][pmax(prev_pos, 1L)] == f[o]
  out <- rep(NA_integer_, length(o))
  out[o[ok]] <- o[prev_pos[ok]]
  out
}
