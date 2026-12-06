#' Order and fund flow measures
#'
#' Builds firm-day (or fund-period) flow outcomes for [es_outcome()]:
#'
#' * **Buy and sell volumes** (`buy`, `sell`): any investor group whose
#'   purchases and sales you observe, such as foreign investors (reported
#'   daily on many emerging markets, including Vietnam), insiders, short
#'   sellers or institutions. `net = buy - sell`; `imbalance = (buy -
#'   sell)/(buy + sell)`, the net purchase ratio of Lakonishok and Lee
#'   (2001); with `scale` (shares outstanding or market value in the same
#'   units), `net_scaled = net/scale`.
#' * **Fund flows** (`tna`, `ret`): the net new money of Sirri and Tufano
#'   (1998), \eqn{F_t = TNA_t - TNA_{t-1}(1 + r_t)} (`dollar_flow`) and
#'   \eqn{f_t = F_t/TNA_{t-1}} (`flow`), with \eqn{r_t} the fund's return
#'   over the period. Fund mergers show up as flows; remove them first.
#'
#' Imbalances and scaled flows are already deviations, so `model = "mean"`
#' or `"zero"` with `transform = "none"` in [es_outcome()] is natural;
#' dollar flows are heavy-tailed, so use `transform = "asinh"`.
#'
#' @param data Data frame with one row per firm (or fund) and date.
#' @param firm,date Column names of the id and date.
#' @param buy,sell Columns of purchase and sale volumes.
#' @param scale Optional column scaling the net flow.
#' @param tna,ret Columns of total net assets and the period return, for
#'   fund flows.
#'
#' @return A tibble with `firm`, `date` and the flow columns the inputs
#'   allow (`net`, `imbalance`, `net_scaled`, `dollar_flow`, `flow`), sorted
#'   by firm and date.
#'
#' @references
#' Lakonishok, J., & Lee, I. (2001). Are insider trades informative?
#' *Review of Financial Studies*, 14(1), 79-111.
#'
#' Sirri, E. R., & Tufano, P. (1998). Costly search and mutual fund flows.
#' *Journal of Finance*, 53(5), 1589-1622.
#' @family outcome builders
#' @export
#' @examples
#' foreign <- data.frame(firm = "A", date = as.Date("2024-01-01") + 0:3,
#'                       buy = c(100, 50, 0, 80), sell = c(20, 50, 10, 0),
#'                       shares = 1e4)
#' es_flows(foreign, buy = "buy", sell = "sell", scale = "shares")
#'
#' funds <- data.frame(firm = "F1", date = as.Date("2024-01-31") + c(0, 29, 60),
#'                     tna = c(100, 112, 110), ret = c(NA, 0.02, -0.03))
#' es_flows(funds, tna = "tna", ret = "ret")
es_flows <- function(data, firm = "firm", date = "date", buy = NULL, sell = NULL, scale = NULL,
                     tna = NULL, ret = NULL) {
  args <- c("firm", "date", "buy", "sell", "scale", "tna", "ret")
  quote_columns(args, list(data))
  check_data_frame(data, "data")
  for (a in args) check_string(get(a), a, null_ok = !a %in% c("firm", "date"))
  cols <- unlist(mget(args))
  check_columns(data, cols, "data")
  for (a in setdiff(names(cols), c("firm", "date"))) check_numeric_col(data[[cols[[a]]]], cols[[a]], a)
  trade <- !is.null(buy) || !is.null(sell)
  fund <- !is.null(tna) || !is.null(ret)
  es_check(trade || fund, "Supply `buy` and `sell`, or `tna` and `ret`.",
           fix = "Name the purchase and sale columns, or the fund's TNA and return columns.")
  es_check(!trade || (!is.null(buy) && !is.null(sell)), "`buy` and `sell` go together.")
  es_check(!fund || (!is.null(tna) && !is.null(ret)), "`tna` and `ret` go together.")
  es_check(is.null(scale) || trade, "`scale` applies to buy and sell flows.")

  d <- data.frame(firm = as.character(data[[firm]]), date = as_date_strict(data[[date]], date, "date"),
                  stringsAsFactors = FALSE)
  for (a in setdiff(names(cols), c("firm", "date"))) d[[a]] <- data[[cols[[a]]]]
  check_firm_dates(d, "data")
  d <- d[order(d$firm, d$date), , drop = FALSE]
  out <- d[c("firm", "date")]
  if (trade) {
    out$net <- d$buy - d$sell
    tot <- d$buy + d$sell
    out$imbalance <- ifelse(tot > 0, out$net / tot, NA_real_)
    if (!is.null(scale)) out$net_scaled <- ifelse(d$scale > 0, out$net / d$scale, NA_real_)
  }
  if (fund) {
    tna0 <- lag_within(d$tna, d$firm)
    out$dollar_flow <- d$tna - tna0 * (1 + d$ret)
    out$flow <- ifelse(tna0 > 0, out$dollar_flow / tna0, NA_real_)
  }
  rownames(out) <- NULL
  tibble::as_tibble(out)
}

#' Analyst consensus, dispersion and revisions
#'
#' Turns individual analyst forecasts (IBES detail style) into a daily
#' consensus per firm, the input for event studies of analyst coverage,
#' forecast dispersion and revisions (Womack 1996; Kelly and Ljungqvist
#' 2012). On each date the consensus uses each analyst's latest forecast
#' issued within the last `horizon` days, so stale forecasts drop out as
#' IBES does.
#'
#' Columns: `n_analysts`, the consensus `mean` and `median`, `sd`,
#' `dispersion` (\eqn{sd/|mean|}, missing at a zero mean; scale `sd` by
#' price yourself when the mean can be near zero, as for EPS), `revision`
#' (change of the mean from the previous date), and `n_up` / `n_down`,
#' the number of analysts raising or cutting their own forecast that day
#' (forecasts dated between two output dates count on the next one).
#'
#' @param forecasts Data frame with one row per forecast.
#' @param dates Dates to report (e.g. the trading calendar). Each firm gets
#'   the dates from its first forecast to `horizon` days after its last.
#' @param firm,analyst,date,value Column names of the firm, analyst id,
#'   forecast (announcement) date and forecast value.
#' @param target Optional column of the forecast target (e.g. fiscal period
#'   end); consensus is then built per firm and target.
#' @param horizon Days a forecast stays active.
#'
#' @return A tibble with `firm`, `target` (if given), `date` and the
#'   columns above.
#'
#' @references
#' Kelly, B., & Ljungqvist, A. (2012). Testing asymmetric-information asset
#' pricing models. *Review of Financial Studies*, 25(5), 1366-1413.
#'
#' Womack, K. L. (1996). Do brokerage analysts' recommendations have
#' investment value? *Journal of Finance*, 51(1), 137-167.
#' @family outcome builders
#' @export
#' @examples
#' fc <- data.frame(firm = "A", analyst = c("x", "y", "x", "z"),
#'                  date = as.Date(c("2024-01-02", "2024-01-05", "2024-01-10", "2024-01-10")),
#'                  value = c(1.00, 1.20, 1.10, 0.90))
#' es_consensus(fc, dates = as.Date("2024-01-01") + 0:14)
es_consensus <- function(forecasts, dates, firm = "firm", analyst = "analyst", date = "date",
                         value = "value", target = NULL, horizon = 90) {
  args <- c("firm", "analyst", "date", "value", "target")
  quote_columns(args, list(forecasts))
  check_data_frame(forecasts, "forecasts")
  for (a in args) check_string(get(a), a, null_ok = a == "target")
  cols <- unlist(mget(args))
  check_columns(forecasts, cols, "forecasts")
  check_numeric_col(forecasts[[value]], value, "value")
  horizon <- check_count(horizon, "horizon", min = 1)
  dates <- sort(unique(as_date_strict(dates, "dates", "dates")))
  f <- data.frame(firm = as.character(forecasts[[firm]]), analyst = as.character(forecasts[[analyst]]),
                  date = as_date_strict(forecasts[[date]], date, "date"), value = forecasts[[value]],
                  target = if (is.null(target)) "" else as.character(forecasts[[target]]),
                  stringsAsFactors = FALSE)
  f <- f[!is.na(f$value) & !is.na(f$date), , drop = FALSE]
  es_check(nrow(f) > 0, "No forecasts with a date and a value.", type = "missing_value")
  f <- f[order(f$firm, f$target, f$analyst, f$date), , drop = FALSE]
  prev <- lag_within(f$value, paste(f$firm, f$target, f$analyst))
  f$dir <- sign(f$value - prev)

  groups <- split(f, list(f$firm, f$target), drop = TRUE)
  out <- lapply(groups, function(g) {
    dd <- dates[dates >= min(g$date) & dates <= max(g$date) + horizon]
    if (!length(dd)) return(NULL)
    cp <- sort(unique(c(g$date, g$date + horizon)))
    st <- t(vapply(cp, function(t) {
      a <- g[g$date <= t, , drop = FALSE]
      a <- a[!duplicated(a$analyst, fromLast = TRUE), , drop = FALSE]
      v <- a$value[a$date > t - horizon]
      c(length(v), if (length(v)) c(mean(v), stats::median(v)) else c(NA, NA),
        if (length(v) > 1) stats::sd(v) else NA)
    }, numeric(4)))
    k <- findInterval(as.numeric(dd), as.numeric(cp))
    res <- data.frame(firm = g$firm[1], target = g$target[1], date = dd, n_analysts = st[k, 1],
                      mean = st[k, 2], median = st[k, 3], sd = st[k, 4], stringsAsFactors = FALSE)
    res$dispersion <- ifelse(!is.na(res$mean) & res$mean != 0, res$sd / abs(res$mean), NA_real_)
    res$revision <- c(NA, diff(res$mean))
    on <- findInterval(as.numeric(g$date) - 0.5, as.numeric(dd)) + 1L
    res$n_up <- tabulate(on[!is.na(g$dir) & g$dir > 0], length(dd))
    res$n_down <- tabulate(on[!is.na(g$dir) & g$dir < 0], length(dd))
    res
  })
  out <- do.call(rbind, out)
  if (is.null(target)) out$target <- NULL
  rownames(out) <- NULL
  tibble::as_tibble(out)
}
