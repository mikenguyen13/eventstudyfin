#' Classify trades as buyer- or seller-initiated
#'
#' Matches each trade to the quote prevailing just before it and signs it
#' as a buy (+1) or a sell (-1):
#' * `"lee_ready"`: quote rule (above the midquote is a buy, below a sell),
#'   tick test at the midquote (Lee and Ready 1991);
#' * `"emo"`: at the ask a buy, at the bid a sell, tick test otherwise
#'   (Ellis, Michaely and O'Hara 2000);
#' * `"quote"`: quote rule only, unsigned at the midquote;
#' * `"tick"`: tick test only, needs no quotes: a trade above the last
#'   different price is a buy, below it a sell.
#'
#' The prevailing quote is the last quote of the same firm and day strictly
#' before the trade time minus `quote_lag` seconds. Lee and Ready (1991)
#' used a five-second lag for the reporting delays of 1980s data; with
#' modern millisecond timestamps the prior quote with no lag is the
#' recommended match (Holden and Jacobsen 2014). Quotes with a non-positive
#' bid or an ask at or below the bid are dropped. The tick test looks back
#' only within the same firm and day.
#'
#' @param trades Data frame of trades: firm, time (POSIXct), price, size.
#' @param quotes Data frame of quotes: firm, time, bid, ask. `NULL` only for
#'   `method = "tick"`.
#' @param firm,time,price,size,bid,ask Column names (the same `firm` and
#'   `time` names in both tables).
#' @param method `"lee_ready"`, `"emo"`, `"quote"` or `"tick"`.
#' @param quote_lag Seconds subtracted from the trade time before matching.
#'
#' @return The trades as a tibble with `firm`, `time`, `date`, `price`,
#'   `size`, the matched `bid`, `ask` and `mid`, and `sign` (1, -1 or `NA`),
#'   sorted by firm and time.
#'
#' @references
#' Ellis, K., Michaely, R., & O'Hara, M. (2000). The accuracy of trade
#' classification rules: Evidence from Nasdaq. *Journal of Financial and
#' Quantitative Analysis*, 35(4), 529-551.
#'
#' Holden, C. W., & Jacobsen, S. (2014). Liquidity measurement problems in
#' fast, competitive markets: Expensive and cheap solutions. *Journal of
#' Finance*, 69(4), 1747-1785.
#'
#' Lee, C. M. C., & Ready, M. J. (1991). Inferring trade direction from
#' intraday data. *Journal of Finance*, 46(2), 733-746.
#' @family outcome builders
#' @export
#' @examples
#' t0 <- as.POSIXct("2024-03-01 10:00:00", tz = "America/New_York")
#' quotes <- data.frame(
#'   firm = "A", time = t0 + c(0, 60), bid = c(9.99, 10.00),
#'   ask = c(10.01, 10.02)
#' )
#' trades <- data.frame(
#'   firm = "A", time = t0 + c(30, 40, 90),
#'   price = c(10.01, 10.00, 10.00), size = c(100, 200, 300)
#' )
#' es_sign_trades(trades, quotes)
es_sign_trades <- function(trades, quotes = NULL, firm = "firm", time = "time", price = "price",
                           size = "size", bid = "bid", ask = "ask",
                           method = c("lee_ready", "emo", "quote", "tick"), quote_lag = 0) {
  method <- match_choice(method, c("lee_ready", "emo", "quote", "tick"), "method")
  es_check(is.numeric(quote_lag) && length(quote_lag) == 1 && quote_lag >= 0,
    "`quote_lag` must be a non-negative number of seconds.",
    fix = "Use the default 0."
  )
  tr <- read_trades(trades, firm, time, price, size)
  if (method != "tick" || !is.null(quotes)) {
    es_check(!is.null(quotes), sprintf("`method = \"%s\"` needs quotes.", method),
      fix = "Supply `quotes`, or use `method = \"tick\"`."
    )
    q <- read_quotes(quotes, firm, time, bid, ask)
    m <- match_quotes(tr, q, as.numeric(tr$time) - quote_lag, left_open = TRUE)
    tr$bid <- q$bid[m]
    tr$ask <- q$ask[m]
    tr$mid <- (tr$bid + tr$ask) / 2
  } else {
    tr$bid <- tr$ask <- tr$mid <- NA_real_
  }
  tick <- tick_sign(tr$price, paste(tr$firm, tr$date))
  qs <- sign(tr$price - tr$mid)
  qs[!is.na(qs) & qs == 0] <- NA
  at <- function(a, b) !is.na(b) & abs(a - b) < 1e-9
  tr$sign <- switch(method,
    lee_ready = ifelse(is.na(qs), tick, qs),
    emo = ifelse(at(tr$price, tr$ask), 1, ifelse(at(tr$price, tr$bid), -1, tick)),
    quote = qs,
    tick = tick
  )
  tibble::as_tibble(tr)
}

#' Daily market-quality measures from trade and quote data
#'
#' Aggregates intraday trades and quotes (TAQ-style) to one row per firm
#' and day: trading activity, quoted and effective spreads, the realized
#' spread and price impact, depth, order imbalance overall and by trade
#' size, retail order imbalance, and Kyle's lambda. Feed the result to
#' [es_outcome()] to test, for example, whether spreads widen or informed
#' trading rises around announcements (Lee, Mucklow and Ready 1993; Krinsky
#' and Lee 1996).
#'
#' Trades are signed with [es_sign_trades()]. With \eqn{q = \pm 1} the
#' sign, \eqn{p} the price, \eqn{m} the prevailing midquote and
#' \eqn{m_{+h}} the midquote `horizon` seconds later (the last quote of the
#' day if the day ends first), all relative to \eqn{m} and weighted by
#' dollar volume (Holden and Jacobsen 2014):
#' * effective spread \eqn{2q(p - m)/m};
#' * realized spread \eqn{2q(p - m_{+h})/m}, what the liquidity provider
#'   keeps;
#' * price impact \eqn{2q(m_{+h} - m)/m}, the permanent, informational
#'   part, so effective = realized + impact.
#'
#' The quoted spread \eqn{(A - B)/M} and the depth (mean of bid and ask
#' sizes) are weighted by the time each quote stays in force within the day.
#' Order imbalance is \eqn{(B - S)/(B + S)} of buyer- and seller-initiated
#' share volume (`oib`) or trade counts (`oib_trades`) (Chordia, Roll and
#' Subrahmanyam 2002). Trades below and above the two dollar cutoffs in
#' `size_cutoffs` give the small- and large-trade counts and imbalances;
#' trade size identified individual investors in older data (Lee 1992), but
#' after decimalization and order splitting it no longer does.
#'
#' **Retail trades** (`exchange` given): off-exchange trades (venue code
#' `retail_venue`, `"D"` in TAQ) at a price with a fraction of a cent
#' between 0 and 0.4 are retail sells and between 0.6 and 1 retail buys,
#' from the price improvement wholesalers give retail orders (Boehmer,
#' Jones, Zhang and Zhang 2021). The rule misses many retail trades and
#' misclassifies some (Barber, Huang, Jorion, Odean and Schwarz 2024), so
#' treat `retail_oib` as a noisy proxy.
#'
#' **Kyle's lambda**: the slope of \eqn{r_n = \lambda S_n + u_n} over the
#' `interval`-second periods of the day, with \eqn{r_n} the change in the
#' log midquote and \eqn{S_n = \sum_k q_k \sqrt{p_k v_k}} the signed square
#' root of dollar volume (Hasbrouck 2009; Goyenko, Holden and Trzcinka
#' 2009). Missing with fewer than ten periods.
#'
#' @inheritParams es_sign_trades
#' @param bid_size,ask_size Optional quote size columns, for `depth`.
#' @param exchange Optional trade venue column, for retail trades.
#' @param retail_venue Venue code of off-exchange trades.
#' @param horizon Seconds after the trade for the realized spread.
#' @param size_cutoffs Dollar trade sizes separating small, medium and
#'   large trades.
#' @param interval Seconds per period for Kyle's lambda.
#'
#' @return A tibble with one row per firm and day: `firm`, `date`,
#'   `n_trades`, `volume`, `dollar_volume`, `trade_size` and, when the
#'   inputs allow, `quoted_spread`, `depth`, `effective_spread`,
#'   `realized_spread`, `price_impact`, `buy_volume`, `sell_volume`, `oib`,
#'   `oib_trades`, `n_small`, `n_large`, `oib_small`, `oib_large`,
#'   `retail_buy`, `retail_sell`, `retail_oib`, `kyle_lambda`.
#'
#' @references
#' Barber, B. M., Huang, X., Jorion, P., Odean, T., & Schwarz, C. (2024).
#' A (sub)penny for your thoughts: Tracking retail investor activity in
#' TAQ. *Journal of Finance*, 79(4), 2403-2427.
#'
#' Boehmer, E., Jones, C. M., Zhang, X., & Zhang, X. (2021). Tracking
#' retail investor activity. *Journal of Finance*, 76(5), 2249-2305.
#'
#' Chordia, T., Roll, R., & Subrahmanyam, A. (2002). Order imbalance,
#' liquidity, and market returns. *Journal of Financial Economics*, 65(1),
#' 111-130.
#'
#' Goyenko, R. Y., Holden, C. W., & Trzcinka, C. A. (2009). Do liquidity
#' measures measure liquidity? *Journal of Financial Economics*, 92(2),
#' 153-181.
#'
#' Hasbrouck, J. (2009). Trading costs and returns for U.S. equities:
#' Estimating effective costs from daily data. *Journal of Finance*, 64(3),
#' 1445-1477.
#'
#' Krinsky, I., & Lee, J. (1996). Earnings announcements and the components
#' of the bid-ask spread. *Journal of Finance*, 51(4), 1523-1535.
#'
#' Lee, C. M. C. (1992). Earnings news and small traders: An intraday
#' analysis. *Journal of Accounting and Economics*, 15(2-3), 265-302.
#'
#' Lee, C. M. C., Mucklow, B., & Ready, M. J. (1993). Spreads, depths, and
#' the impact of earnings information: An intraday analysis. *Review of
#' Financial Studies*, 6(2), 345-374.
#' @family outcome builders
#' @export
#' @examples
#' set.seed(1)
#' t0 <- as.POSIXct("2024-03-01 09:30:00", tz = "America/New_York")
#' qt <- t0 + sort(runif(400, 0, 23400))
#' mid <- 50 + cumsum(rnorm(400, 0, 0.01))
#' quotes <- data.frame(
#'   firm = "A", time = qt, bid = mid - 0.02, ask = mid + 0.02,
#'   bid_size = 300, ask_size = 500
#' )
#' tt <- t0 + sort(runif(1000, 1, 23400))
#' m <- findInterval(as.numeric(tt), as.numeric(qt), left.open = TRUE)
#' side <- sample(c(-1, 1), 1000, replace = TRUE)
#' trades <- data.frame(
#'   firm = "A", time = tt,
#'   price = mid[pmax(m, 1)] + 0.02 * side,
#'   size = 100 * rpois(1000, 3) + 100
#' )
#' es_microstructure(trades, quotes, bid_size = "bid_size", ask_size = "ask_size")
es_microstructure <- function(trades, quotes = NULL, firm = "firm", time = "time", price = "price",
                              size = "size", bid = "bid", ask = "ask", bid_size = NULL,
                              ask_size = NULL, exchange = NULL, retail_venue = "D",
                              method = c("lee_ready", "emo", "quote", "tick"), quote_lag = 0,
                              horizon = 300, size_cutoffs = c(5000, 50000), interval = 300) {
  method <- match_choice(method, c("lee_ready", "emo", "quote", "tick"), "method")
  for (a in c("horizon", "interval")) {
    es_check(
      is.numeric(get(a)) && length(get(a)) == 1 && get(a) > 0,
      sprintf("`%s` must be a positive number of seconds.", a)
    )
  }
  es_check(is.numeric(size_cutoffs) && length(size_cutoffs) == 2 && size_cutoffs[1] <= size_cutoffs[2],
    "`size_cutoffs` must be two dollar amounts c(small, large).",
    fix = "Use e.g. c(5000, 50000)."
  )
  tr <- es_sign_trades(trades, quotes, firm, time, price, size, bid, ask, method, quote_lag)
  check_string(exchange, "exchange", null_ok = TRUE)
  if (!is.null(exchange)) {
    check_columns(trades, c(exchange = exchange), "trades")
    o <- order(as.character(trades[[firm]]), as.numeric(trades[[time]]))
    tr$exchange <- as.character(trades[[exchange]])[o]
  }

  key <- factor(paste(tr$firm, tr$date, sep = "\r"), levels = unique(paste(tr$firm, tr$date, sep = "\r")))
  first <- !duplicated(key)
  sumk <- function(v) {
    s <- rowsum(rep_len(as.numeric(v), length(key)), key, reorder = FALSE, na.rm = TRUE)[, 1]
    unname(s)
  }
  ratio <- function(a, b) ifelse(b > 0, a / b, NA_real_)
  dv <- tr$price * tr$size
  out <- data.frame(
    firm = tr$firm[first], date = tr$date[first], n_trades = sumk(1),
    volume = sumk(tr$size), dollar_volume = sumk(dv), stringsAsFactors = FALSE
  )
  out$trade_size <- out$volume / out$n_trades

  if (!is.null(quotes)) {
    q <- read_quotes(quotes, firm, time, bid, ask, bid_size, ask_size)
    tw <- quote_time_weights(q)
    qkey <- paste(q$firm, q$date, sep = "\r")
    qsum <- function(v) {
      s <- rowsum(v * tw, qkey, na.rm = TRUE)[, 1]
      unname(s[levels(key)])
    }
    wsum <- qsum(rep(1, nrow(q)))
    out$quoted_spread <- ratio(qsum((q$ask - q$bid) / ((q$ask + q$bid) / 2)), wsum)
    if (!is.null(q$bid_size)) out$depth <- ratio(qsum((q$bid_size + q$ask_size) / 2), wsum)
    later <- match_quotes(tr, q, as.numeric(tr$time) + horizon, left_open = FALSE)
    m_h <- ifelse(q$date[later] == tr$date, (q$bid[later] + q$ask[later]) / 2, NA_real_)
    eff <- 2 * tr$sign * (tr$price - tr$mid) / tr$mid
    rea <- 2 * tr$sign * (tr$price - m_h) / tr$mid
    imp <- 2 * tr$sign * (m_h - tr$mid) / tr$mid
    wavg <- function(v) ratio(sumk(ifelse(is.na(v), 0, v * dv)), sumk(ifelse(is.na(v), 0, dv)))
    out$effective_spread <- wavg(eff)
    out$realized_spread <- wavg(rea)
    out$price_impact <- wavg(imp)
  }

  buy <- !is.na(tr$sign) & tr$sign == 1
  sell <- !is.na(tr$sign) & tr$sign == -1
  imb <- function(sel) {
    ratio(
      sumk(tr$size * (buy & sel)) - sumk(tr$size * (sell & sel)),
      sumk(tr$size * ((buy | sell) & sel))
    )
  }
  out$buy_volume <- sumk(tr$size * buy)
  out$sell_volume <- sumk(tr$size * sell)
  out$oib <- imb(TRUE)
  out$oib_trades <- ratio(sumk(buy) - sumk(sell), sumk(buy | sell))
  small <- dv < size_cutoffs[1]
  large <- dv > size_cutoffs[2]
  out$n_small <- sumk(small)
  out$n_large <- sumk(large)
  out$oib_small <- imb(small)
  out$oib_large <- imb(large)

  if (!is.null(exchange)) {
    # Sub-penny price improvement from wholesalers marks retail orders.
    frac <- (round(tr$price * 10000) %% 100) / 100
    off <- !is.na(tr$exchange) & tr$exchange == retail_venue
    rb <- off & frac > 0.6 & frac < 1
    rs <- off & frac > 0 & frac < 0.4
    out$retail_buy <- sumk(tr$size * rb)
    out$retail_sell <- sumk(tr$size * rs)
    out$retail_oib <- ratio(out$retail_buy - out$retail_sell, out$retail_buy + out$retail_sell)
  }
  if (!is.null(quotes)) out$kyle_lambda <- kyle_lambda(tr, key, interval)
  rownames(out) <- NULL
  tibble::as_tibble(out)
}

read_trades <- function(trades, firm, time, price, size) {
  check_data_frame(trades, "trades")
  for (a in c("firm", "time", "price", "size")) check_string(get(a), a)
  check_columns(trades, c(firm = firm, time = time, price = price, size = size), "trades")
  es_check(inherits(trades[[time]], "POSIXt"), sprintf("Column `%s` (`time`) must be POSIXct.", time),
    type = "column_type", fix = "Convert with as.POSIXct(x, tz = \"<exchange time zone>\")."
  )
  for (a in c("price", "size")) check_numeric_col(trades[[get(a)]], get(a), a)
  tr <- data.frame(
    firm = as.character(trades[[firm]]), time = as.POSIXct(trades[[time]]),
    price = trades[[price]], size = trades[[size]], stringsAsFactors = FALSE
  )
  tr <- tr[order(tr$firm, as.numeric(tr$time)), , drop = FALSE]
  tr$date <- posix_to_date(tr$time)
  rownames(tr) <- NULL
  tr
}

read_quotes <- function(quotes, firm, time, bid, ask, bid_size = NULL, ask_size = NULL) {
  check_data_frame(quotes, "quotes")
  for (a in c("bid", "ask")) check_string(get(a), a)
  for (a in c("bid_size", "ask_size")) check_string(get(a), a, null_ok = TRUE)
  cols <- c(firm = firm, time = time, bid = bid, ask = ask, bid_size = bid_size, ask_size = ask_size)
  check_columns(quotes, cols, "quotes")
  es_check(inherits(quotes[[time]], "POSIXt"), sprintf("Column `%s` (`time`) of `quotes` must be POSIXct.", time),
    type = "column_type", fix = "Convert with as.POSIXct(x, tz = \"<exchange time zone>\")."
  )
  q <- data.frame(
    firm = as.character(quotes[[firm]]), time = as.POSIXct(quotes[[time]]),
    stringsAsFactors = FALSE
  )
  for (a in setdiff(names(cols), c("firm", "time"))) {
    check_numeric_col(quotes[[cols[[a]]]], cols[[a]], a)
    q[[a]] <- quotes[[cols[[a]]]]
  }
  q <- q[!is.na(q$bid) & !is.na(q$ask) & q$bid > 0 & q$ask > q$bid, , drop = FALSE]
  es_check(nrow(q) > 0, "No valid quotes (positive bid, ask above bid).",
    type = "missing_value",
    fix = "Check the bid and ask columns."
  )
  q <- q[order(q$firm, as.numeric(q$time)), , drop = FALSE]
  q$date <- posix_to_date(q$time)
  rownames(q) <- NULL
  q
}

# Row of `q` with the last quote of the same firm and day before time `at`
# (strictly before when `left_open`), or NA.
match_quotes <- function(tr, q, at, left_open) {
  out <- rep(NA_integer_, nrow(tr))
  qrows <- split(seq_len(nrow(q)), q$firm)
  for (f in intersect(names(qrows), unique(tr$firm))) {
    i <- which(tr$firm == f)
    j <- qrows[[f]]
    k <- findInterval(at[i], as.numeric(q$time[j]), left.open = left_open)
    out[i] <- ifelse(k > 0, j[pmax(k, 1)], NA_integer_)
  }
  same <- !is.na(out) & q$date[pmax(out, 1)] == tr$date
  ifelse(same | is.na(out), out, NA_integer_)
}

# Tick test: sign of the last nonzero price change within each group;
# zero ticks inherit it.
tick_sign <- function(p, g) {
  n <- length(p)
  start <- c(TRUE, g[-1] != g[-n])
  d <- sign(c(NA, diff(p)))
  d[start | (!is.na(d) & d == 0)] <- NA
  i <- seq_len(n)
  last <- cummax(ifelse(is.na(d), 0L, i))
  from <- cummax(ifelse(start, i, 0L))
  ifelse(last >= from & last > 0, d[pmax(last, 1L)], NA_real_)
}

# Seconds each quote stays in force before the next quote of the same firm
# and day; the last quote of the day gets no weight, or weight 1 if alone.
quote_time_weights <- function(q) {
  n <- nrow(q)
  g <- paste(q$firm, q$date)
  t <- as.numeric(q$time)
  w <- c(diff(t), 0)
  w[c(g[-1] != g[-n], TRUE)] <- 0
  alone <- !duplicated(g) & !duplicated(g, fromLast = TRUE)
  w[alone] <- 1
  w
}

kyle_lambda <- function(tr, key, interval) {
  bucket <- floor(as.numeric(tr$time) / interval)
  ik <- paste(as.integer(key), bucket)
  last <- !duplicated(ik, fromLast = TRUE)
  s <- rowsum(ifelse(is.na(tr$sign), 0, tr$sign * sqrt(tr$price * tr$size)), ik, reorder = FALSE)[, 1]
  per <- data.frame(key = as.integer(key)[last], s = unname(s[ik[last]]), lm = log(tr$mid[last]))
  per$r <- per$lm - lag_within(per$lm, per$key)
  ok <- !is.na(per$r) & !is.na(per$s)
  sxy <- tapply((per$r * per$s)[ok], per$key[ok], sum)
  sxx <- tapply((per$s^2)[ok], per$key[ok], sum)
  n <- tapply(ok[ok], per$key[ok], length)
  lam <- ifelse(n >= 10 & sxx > 0, sxy / sxx, NA_real_)
  unname(lam[as.character(seq_along(levels(key)))])
}

#' Probability of informed trading (PIN)
#'
#' Estimates the Easley, Kiefer, O'Hara and Paperman (1996) model from daily
#' counts of buyer- and seller-initiated trades, by maximum likelihood, for
#' each firm or each firm and period (`by`, e.g. pre- and post-event). On a
#' day without news, buys and sells arrive at rates \eqn{\epsilon_b} and
#' \eqn{\epsilon_s}; with probability \eqn{\alpha} there is news, bad with
#' probability \eqn{\delta}, and informed traders add rate \eqn{\mu} to the
#' sells (bad news) or buys (good news). The probability that a trade is
#' informed is \eqn{PIN = \alpha\mu/(\alpha\mu + \epsilon_b + \epsilon_s)}.
#'
#' The likelihood is computed on the log scale, which avoids the overflow
#' of the original formula on busy stocks, and maximised from a grid of
#' starting values in the style of Yan and Zhang (2012), keeping the best
#' optimum. PIN needs many days (a quarter or more) per estimate.
#'
#' @param data Data frame with one row per firm and day.
#' @param buys,sells Columns with the daily counts of buys and sells (e.g.
#'   from [es_microstructure()] trade signs).
#' @param firm Column of the firm id.
#' @param by Optional column(s) defining separate estimation periods.
#'
#' @return A tibble with one row per firm (and `by` group): `n_days`,
#'   `alpha`, `delta`, `mu`, `eps_b`, `eps_s`, `pin`, `loglik` and
#'   `converged`.
#'
#' @references
#' Easley, D., Kiefer, N. M., O'Hara, M., & Paperman, J. B. (1996).
#' Liquidity, information, and infrequently traded stocks. *Journal of
#' Finance*, 51(4), 1405-1436.
#'
#' Yan, Y., & Zhang, S. (2012). An improved estimation method and empirical
#' properties of the probability of informed trading. *Journal of Banking
#' & Finance*, 36(2), 454-467.
#' @family outcome builders
#' @export
#' @examples
#' set.seed(1)
#' n <- 250
#' news <- runif(n) < 0.3
#' bad <- runif(n) < 0.5
#' d <- data.frame(
#'   firm = "A",
#'   buys = rpois(n, 40 + 30 * (news & !bad)),
#'   sells = rpois(n, 40 + 30 * (news & bad))
#' )
#' es_pin(d, "buys", "sells")
es_pin <- function(data, buys, sells, firm = "firm", by = NULL) {
  check_data_frame(data, "data")
  check_columns(
    data, c(buys = buys, sells = sells, firm = firm, arg_cols(by, "by")),
    "data"
  )
  for (a in c("buys", "sells")) {
    v <- data[[get(a)]]
    check_numeric_col(v, get(a), a)
    es_check(all(v >= 0 & v == round(v), na.rm = TRUE), sprintf("Column `%s` (`%s`) must hold counts.", get(a), a),
      type = "column_type", fix = "Use daily numbers of buyer- or seller-initiated trades."
    )
  }
  grp <- data[c(firm, by)]
  key <- do.call(paste, c(unname(as.list(grp)), sep = "\r"))
  rows <- split(seq_len(nrow(data)), factor(key, levels = unique(key)))
  res <- lapply(rows, function(i) {
    ok <- i[!is.na(data[[buys]][i]) & !is.na(data[[sells]][i])]
    fit_pin(data[[buys]][ok], data[[sells]][ok])
  })
  out <- cbind(
    grp[vapply(rows, `[`, 1L, 1), , drop = FALSE],
    do.call(rbind, lapply(res, as.data.frame))
  )
  rownames(out) <- NULL
  tibble::as_tibble(out)
}

fit_pin <- function(b, s) {
  n <- length(b)
  failed <- list(
    n_days = n, alpha = NA_real_, delta = NA_real_, mu = NA_real_, eps_b = NA_real_,
    eps_s = NA_real_, pin = NA_real_, loglik = NA_real_, converged = FALSE
  )
  if (n < 10) {
    return(failed)
  }
  nll <- function(th) {
    a <- stats::plogis(th[1])
    d <- stats::plogis(th[2])
    mu <- exp(th[3])
    eb <- exp(th[4])
    es <- exp(th[5])
    pb <- stats::dpois(b, eb, log = TRUE)
    ps <- stats::dpois(s, es, log = TRUE)
    l <- cbind(
      log1p(-a) + pb + ps,
      log(a) + log(d) + pb + stats::dpois(s, es + mu, log = TRUE),
      log(a) + log1p(-d) + stats::dpois(b, eb + mu, log = TRUE) + ps
    )
    m <- apply(l, 1, max)
    -sum(m + log(rowSums(exp(l - m))))
  }
  eb_bar <- mean(b)
  es_bar <- mean(s)
  grid <- expand.grid(a = c(0.2, 0.5, 0.8), d = c(0.2, 0.5, 0.8), g = c(0.2, 0.5, 0.8))
  best <- NULL
  for (k in seq_len(nrow(grid))) {
    a <- grid$a[k]
    d <- grid$d[k]
    eb <- grid$g[k] * eb_bar
    mu <- (eb_bar - eb) / (a * (1 - d))
    es <- es_bar - a * d * mu
    if (!is.finite(mu) || mu <= 0 || es <= 0) next
    o <- tryCatch(
      stats::optim(c(stats::qlogis(a), stats::qlogis(d), log(mu), log(eb), log(es)), nll,
        method = "BFGS", control = list(maxit = 500)
      ),
      error = function(e) NULL
    )
    if (!is.null(o) && is.finite(o$value) && (is.null(best) || o$value < best$value)) best <- o
  }
  if (is.null(best)) {
    return(failed)
  }
  th <- best$par
  a <- stats::plogis(th[1])
  mu <- exp(th[3])
  eb <- exp(th[4])
  es <- exp(th[5])
  list(
    n_days = n, alpha = a, delta = stats::plogis(th[2]), mu = mu, eps_b = eb, eps_s = es,
    pin = a * mu / (a * mu + eb + es), loglik = -best$value, converged = best$convergence == 0
  )
}
