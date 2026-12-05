#' World market model
#'
#' The market model of a multi-country study: a firm's return on its home
#' market index and on a world index, optionally with further regressors
#' such as currency returns or the previous day's world return, estimated by
#' OLS on the estimation window (Park 2004):
#' \deqn{R_{it} = \alpha_i + \beta_i R_{mt} + \gamma_i R_{wt} + \sum_j \delta_{ij} X_{jt} + \varepsilon_{it}}
#' \eqn{R_{mt}} is the `market` role, which [es_data()]'s `market_by` sets
#' to each event's home index; \eqn{R_{wt}} is the `world` role.
#'
#' **Local or world.** The market model on local indices
#' (`model = "market"` with `market_by`) is the usual choice and works well
#' in multi-country samples (Campbell, Cowan and Salotti 2010). The world
#' model adds exposure to global and currency shocks, which matters for
#' exporters and cross-listed firms (Park 2004).
#'
#' **Markets that close at different times.** A Tokyo stock on day t has
#' not seen that day's New York session, which closes later, but its price
#' reflects the previous one. Add the previous day's world return, built
#' with [es_lag_returns()], through `extra`.
#'
#' `es_fit(d, model = "world")` uses the defaults.
#'
#' @param world Role of the world index.
#' @param extra Further roles used as regressors, e.g. `"world_lag1"` or a
#'   currency return.
#' @return An `es_model`.
#' @references
#' Campbell, C. J., Cowan, A. R., & Salotti, V. (2010). Multi-country
#' event-study methods. *Journal of Banking and Finance*, 34(12),
#' 3078-3090.
#'
#' Park, N. K. (2004). A guide to using event study methods in
#' multi-country settings. *Strategic Management Journal*, 25(7), 655-668.
#' @family models
#' @export
#' @examples
#' m <- es_model_world(extra = "world_lag1")
#' m
es_model_world <- function(world = "world", extra = character()) {
  check_string(world, "world")
  es_check(is.character(extra), "`extra` must be a character vector of role names.", type = "model",
           fix = "Use e.g. `extra = \"world_lag1\"`.")
  es_linear_model("world", regressors = unique(c("market", world, extra)), label = "World market model",
                  reference = "Park (2004)")
}

#' Lagged and leading returns for markets that close at different times
#'
#' Adds, for each column, the return of its previous (`k = 1`) or next
#' (`k = -1`) trading session as a new column, so models can use it as a
#' regressor. Each column is shifted over its own non-missing dates, so a
#' world index closed on a local trading day still gives the right previous
#' session. Apply it to the date-level data (`market_data`) before
#' [es_data()], then name the new columns as factor roles.
#'
#' @param data Date-level data frame, e.g. the `market_data` of [es_data()].
#' @param cols Columns to shift.
#' @param k Sessions to shift: positive for lags, negative for leads;
#'   several values add several columns.
#' @param date Date column.
#' @return `data` with columns `<col>_lag<k>` and `<col>_lead<k>`.
#' @references
#' Dimson, E. (1979). Risk measurement when shares are subject to infrequent
#' trading. *Journal of Financial Economics*, 7(2), 197-226.
#' @family data sources
#' @export
#' @examples
#' md <- data.frame(date = as.Date("2024-01-01") + 0:4, world = c(0.01, NA, 0.02, -0.01, 0.00))
#' es_lag_returns(md, "world", k = c(1, -1))
es_lag_returns <- function(data, cols, k = 1, date = "date") {
  check_data_frame(data, "data")
  check_columns(data, stats::setNames(c(date, cols), c("date", cols)), "data")
  es_check(is.numeric(k) && length(k) > 0 && all(k != 0 & k == round(k)),
           "`k` must be non-zero whole numbers (positive lags, negative leads).", fix = "Use e.g. `k = 1`.")
  d <- as.numeric(as_date_strict(data[[date]], date, "date"))
  for (cl in cols) {
    v <- data[[cl]]
    check_numeric_col(v, cl, "cols")
    o <- which(!is.na(v) & !is.na(d))
    o <- o[order(d[o])]
    for (kk in k) {
      # sessions strictly before t, or on or before t for leads
      pos <- if (kk > 0) findInterval(d - 0.5, d[o]) - kk + 1 else findInterval(d, d[o]) - kk
      pos[is.na(pos) | pos < 1 | pos > length(o)] <- NA
      data[[paste0(cl, if (kk > 0) "_lag" else "_lead", abs(kk))]] <- v[o][pos]
    }
  }
  data
}

#' Convert returns to another currency
#'
#' Turns local-currency returns into returns to an investor in currency
#' `to`:
#' \deqn{1 + R^{to}_t = (1 + R_t) \, S_t / S_{t-1}}
#' with \eqn{S_t} the price of one unit of the local currency in `to` (US
#' dollars per yen, say) at date t, and \eqn{S_{t-1}} the rate at the
#' series' previous observation, so the currency return spans the same days
#' as the stock return. The latest rate on or before a date is used when a
#' date has none.
#'
#' Convert every firm and index to one currency for a study in common-currency
#' terms; keep local returns with local indices to leave currency noise out of
#' the abnormal returns (Campbell, Cowan and Salotti 2010).
#'
#' @param data Data frame of returns: firm-level `returns` or date-level
#'   `market_data`.
#' @param fx Exchange rates with columns `date`, `currency` and `rate`
#'   (units of `to` per unit of `currency`).
#' @param ret Return columns to convert.
#' @param currency Column of `data` with each row's currency, or one
#'   currency code for every row.
#' @param to Target currency; rows already in it are left unchanged.
#' @param firm Optional firm column, so each firm's previous observation
#'   sets its own interval.
#' @param date Date column.
#' @return `data` with the `ret` columns in currency `to`.
#' @references
#' Campbell, C. J., Cowan, A. R., & Salotti, V. (2010). Multi-country
#' event-study methods. *Journal of Banking and Finance*, 34(12),
#' 3078-3090.
#' @family data sources
#' @export
#' @examples
#' r <- data.frame(firm = "7203.T", date = as.Date("2024-01-04") + 0:2, ret = c(0.01, 0, -0.02),
#'                 currency = "JPY")
#' fx <- data.frame(date = as.Date("2024-01-03") + 0:3, currency = "JPY",
#'                  rate = c(0.00700, 0.00707, 0.00700, 0.00700))
#' es_convert_currency(r, fx, firm = "firm")
es_convert_currency <- function(data, fx, ret = "ret", currency = "currency", to = "USD", firm = NULL,
                                date = "date") {
  check_data_frame(data, "data")
  check_data_frame(fx, "fx")
  check_columns(fx, c(date = "date", currency = "currency", rate = "rate"), "fx")
  check_columns(data, stats::setNames(c(date, ret, firm), c("date", ret, if (!is.null(firm)) "firm")), "data")
  es_check(is.character(to) && length(to) == 1 && !is.na(to), "`to` must be one currency code.",
           fix = "Use e.g. `to = \"USD\"`.")
  es_check(is.character(currency) && length(currency) == 1, "`currency` must be a column name or one currency code.",
           fix = "Use e.g. `currency = \"currency\"` or `currency = \"JPY\"`.")
  cur <- if (currency %in% names(data)) as.character(data[[currency]]) else rep(currency, nrow(data))
  rate <- as.numeric(fx$rate)
  es_check(all(is.na(rate) | rate > 0), "Exchange rates in `fx$rate` must be positive.",
           fix = "Quote rates as units of `to` per unit of the local currency.")
  fx_cur <- as.character(fx$currency)
  miss <- setdiff(unique(cur[!is.na(cur) & cur != to]), fx_cur)
  es_check(!length(miss), sprintf("`fx` has no rates for %s.", fmt_vec(miss)), type = "missing_value",
           fix = "Add their exchange rates to `fx`.")
  d <- as.numeric(as_date_strict(data[[date]], date, "date"))
  fd <- as.numeric(as_date_strict(fx$date, "date", "fx$date"))
  # each row's previous observation in its own series (firm, or currency for date-level data)
  series <- paste(if (is.null(firm)) "" else data[[firm]], cur)
  o <- order(series, d)
  same <- c(FALSE, series[o][-1] == series[o][-length(o)])
  prev <- rep(NA_real_, nrow(data))
  prev[o] <- ifelse(same, c(NA, d[o][-length(o)]), NA)
  growth <- ifelse(cur %in% to, 1, NA_real_)
  for (cc in setdiff(unique(stats::na.omit(cur)), to)) {
    i <- which(cur == cc)
    j <- which(fx_cur == cc & !is.na(rate) & !is.na(fd))
    j <- j[order(fd[j])]
    at <- function(t) {
      p <- findInterval(t, fd[j])
      rate[j][ifelse(!is.na(p) & p > 0, p, NA)]
    }
    growth[i] <- at(d[i]) / at(ifelse(is.na(prev[i]), d[i] - 0.5, prev[i]))
  }
  for (cl in ret) {
    check_numeric_col(data[[cl]], cl, "ret")
    data[[cl]] <- (1 + data[[cl]]) * growth - 1
  }
  data
}
