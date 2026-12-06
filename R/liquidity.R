#' Daily liquidity measures
#'
#' Builds firm-day liquidity and trading-cost measures from daily data
#' (prices, high and low, closing bid and ask, volume), ready for
#' [es_outcome()]. Every measure for day \eqn{t} uses only data up to
#' \eqn{t}, so an event-day value cannot reflect what happens after it.
#'
#' * `quoted_spread`: closing relative quoted spread \eqn{(A_t -
#'   B_t)/M_t} with \eqn{M_t = (A_t + B_t)/2}, a good proxy for the
#'   intraday effective spread (Chung and Zhang 2014).
#' * `amihud`: \eqn{|r_t| / DV_t \times 10^6}, the price move per million
#'   of dollar volume (Amihud 2002). `DV` is `dollar_volume`, or `close`
#'   times `volume`. Missing on days without volume.
#' * `cs_spread`: the Corwin and Schultz (2012) high-low spread from days
#'   \eqn{t-1} and \eqn{t}, with their overnight adjustment (day \eqn{t}'s
#'   high and low shifted by the gap to the previous close) and negative
#'   two-day estimates set to zero.
#' * `ar_spread`: the Abdi and Ranaldo (2017) close-high-low spread,
#'   \eqn{\sqrt{\max\{4(c_{t-1} - \eta_{t-1})(c_{t-1} - \eta_t), 0\}}},
#'   with \eqn{c} the log close and \eqn{\eta} the log mid-range. Single-day
#'   values are noisy; the cumulative abnormal value over a window is the
#'   quantity to test.
#' * `roll`: \eqn{2\sqrt{-\mathrm{cov}(r_k, r_{k-1})}} over the
#'   `roll_window` days ending at \eqn{t} (Roll 1984), zero when the
#'   autocovariance is positive, missing with fewer than half the window.
#' * `zero_return`: indicator of a zero return, whose mean is the
#'   Lesmond, Ogden and Trzcinka (1999) zero-return frequency.
#' * `parkinson`: range-based volatility \eqn{\ln(H_t/L_t)/\sqrt{4\ln 2}}
#'   (Parkinson 1980), a daily volatility proxy that needs no intraday data.
#'
#' Spreads are proportions (0.01 = 1%). Spreads, Amihud and the range are
#' right-skewed: use `transform = "log"` in [es_outcome()], with a small
#' `constant` for the zero-floored `cs_spread`, `ar_spread` and `roll`.
#'
#' @param data Data frame with one row per firm and trading day.
#' @param firm,date Column names of the firm id and date.
#' @param ret,close,high,low,bid,ask,volume,dollar_volume Column names of the
#'   daily return, closing price, high, low, closing bid and ask, share
#'   volume and dollar volume; `NULL` if not available.
#' @param measures Measures to build; default every measure the columns
#'   allow.
#' @param roll_window Days in the rolling window of `roll`.
#'
#' @return A tibble with `firm`, `date` and one column per measure, sorted
#'   by firm and date.
#'
#' @references
#' Abdi, F., & Ranaldo, A. (2017). A simple estimation of bid-ask spreads
#' from daily close, high, and low prices. *Review of Financial Studies*,
#' 30(12), 4437-4480.
#'
#' Amihud, Y. (2002). Illiquidity and stock returns: Cross-section and
#' time-series effects. *Journal of Financial Markets*, 5(1), 31-56.
#'
#' Chung, K. H., & Zhang, H. (2014). A simple approximation of intraday
#' spreads using daily data. *Journal of Financial Markets*, 17, 94-120.
#'
#' Corwin, S. A., & Schultz, P. (2012). A simple way to estimate bid-ask
#' spreads from daily high and low prices. *Journal of Finance*, 67(2),
#' 719-760.
#'
#' Lesmond, D. A., Ogden, J. P., & Trzcinka, C. A. (1999). A new estimate of
#' transaction costs. *Review of Financial Studies*, 12(5), 1113-1141.
#'
#' Parkinson, M. (1980). The extreme value method for estimating the
#' variance of the rate of return. *Journal of Business*, 53(1), 61-65.
#'
#' Roll, R. (1984). A simple implicit measure of the effective bid-ask
#' spread in an efficient market. *Journal of Finance*, 39(4), 1127-1139.
#' @seealso [es_outcome()] to test the measures around events;
#'   [es_microstructure()] for spreads from trade and quote data.
#' @family outcome builders
#' @export
#' @examples
#' set.seed(1)
#' n <- 60
#' close <- 20 * exp(cumsum(rnorm(n, 0, 0.01)))
#' px <- data.frame(
#'   firm = "A", date = as.Date("2020-01-01") + 0:(n - 1),
#'   close = close, high = close * 1.01, low = close * 0.99,
#'   bid = close - 0.01, ask = close + 0.01,
#'   volume = rpois(n, 1e5)
#' )
#' px$ret <- c(NA, diff(px$close) / px$close[-n])
#' liq <- es_liquidity(px,
#'   ret = "ret", close = "close", high = "high",
#'   low = "low", bid = "bid", ask = "ask", volume = "volume"
#' )
#' head(liq)
es_liquidity <- function(data, firm = "firm", date = "date", ret = NULL, close = NULL,
                         high = NULL, low = NULL, bid = NULL, ask = NULL, volume = NULL,
                         dollar_volume = NULL, measures = NULL, roll_window = 21L) {
  args <- c("firm", "date", "ret", "close", "high", "low", "bid", "ask", "volume", "dollar_volume")
  quote_columns(args, list(data))
  check_data_frame(data, "data")
  for (a in args) check_string(get(a), a, null_ok = !a %in% c("firm", "date"))
  cols <- unlist(mget(args))
  check_columns(data, cols, "data")
  for (a in setdiff(names(cols), c("firm", "date"))) check_numeric_col(data[[cols[[a]]]], cols[[a]], a)
  roll_window <- check_count(roll_window, "roll_window", min = 4)

  has <- names(cols)
  if ("close" %in% has && "volume" %in% has) has <- c(has, "dollar_volume")
  need <- list(
    quoted_spread = c("bid", "ask"), amihud = c("ret", "dollar_volume"),
    cs_spread = c("high", "low", "close"), ar_spread = c("high", "low", "close"),
    roll = "ret", zero_return = "ret", parkinson = c("high", "low")
  )
  can <- names(need)[vapply(need, function(n) all(n %in% has), logical(1))]
  if (is.null(measures)) {
    es_check(length(can) > 0, "The columns given allow no liquidity measure.",
      fix = "Supply at least `ret`, `bid` and `ask`, or `high` and `low`."
    )
    measures <- can
  }
  es_check(
    is.character(measures) && all(measures %in% names(need)),
    sprintf("`measures` must be among %s.", fmt_vec(names(need), 10))
  )
  miss <- setdiff(measures, can)
  es_check(!length(miss),
    sprintf(
      "Measure%s %s need%s columns that were not given.", plural(length(miss)), fmt_vec(miss),
      if (length(miss) == 1) "s" else ""
    ),
    type = "missing_column",
    fix = paste(vapply(miss, function(m) sprintf("%s needs %s", m, paste(need[[m]], collapse = ", ")), ""),
      collapse = "; "
    )
  )

  d <- data.frame(
    firm = as.character(data[[firm]]), date = as_date_strict(data[[date]], date, "date"),
    stringsAsFactors = FALSE
  )
  for (a in setdiff(names(cols), c("firm", "date"))) d[[a]] <- data[[cols[[a]]]]
  check_firm_dates(d, "data")
  d <- d[order(d$firm, d$date), , drop = FALSE]
  g <- d$firm
  if (is.null(d$dollar_volume) && !is.null(d$volume) && !is.null(d$close)) d$dollar_volume <- d$close * d$volume

  out <- d[c("firm", "date")]
  for (m in measures) {
    out[[m]] <- switch(m,
      quoted_spread = ifelse(d$ask >= d$bid & d$bid > 0, (d$ask - d$bid) / ((d$ask + d$bid) / 2), NA_real_),
      amihud = ifelse(d$dollar_volume > 0, abs(d$ret) / d$dollar_volume * 1e6, NA_real_),
      cs_spread = cs_spread(d$high, d$low, d$close, g),
      ar_spread = ar_spread(d$high, d$low, d$close, g),
      roll = roll_spread(d$ret, g, roll_window),
      zero_return = as.numeric(d$ret == 0),
      parkinson = log(d$high / d$low) / sqrt(4 * log(2))
    )
  }
  rownames(out) <- NULL
  tibble::as_tibble(out)
}

# Previous value of `x` within groups `g` (data sorted by group).
lag_within <- function(x, g) {
  n <- length(x)
  out <- c(NA, x[-n])
  out[c(TRUE, g[-1] != g[-n])] <- NA
  out
}

check_firm_dates <- function(d, arg) {
  es_check(!anyNA(d$firm) && !anyNA(d$date), sprintf("`%s` has missing firm ids or dates.", arg),
    type = "missing_value", fix = "Remove rows with missing ids or dates."
  )
  dup <- duplicated(d[c("firm", "date")])
  es_check(!any(dup), sprintf(
    "`%s` has %d duplicated firm-date rows, e.g. firm `%s` on %s.", arg,
    sum(dup), d$firm[dup][1], format(d$date[dup][1])
  ),
  type = "duplicate", fix = "Keep one row per firm and date."
  )
}

cs_spread <- function(h, l, c, g) {
  c0 <- lag_within(c, g)
  h0 <- lag_within(h, g)
  l0 <- lag_within(l, g)
  # Overnight adjustment: a gap between the previous close and today's range
  # is a price change, not part of the spread.
  shift <- ifelse(!is.na(c0) & l > c0, l - c0, ifelse(!is.na(c0) & h < c0, h - c0, 0))
  h <- h - shift
  l <- l - shift
  beta <- log(h0 / l0)^2 + log(h / l)^2
  gamma <- log(pmax(h0, h) / pmin(l0, l))^2
  k <- 3 - 2 * sqrt(2)
  alpha <- (sqrt(2 * beta) - sqrt(beta)) / k - sqrt(gamma / k)
  s <- 2 * (exp(alpha) - 1) / (1 + exp(alpha))
  pmax(s, 0)
}

ar_spread <- function(h, l, c, g) {
  eta <- (log(h) + log(l)) / 2
  c0 <- lag_within(log(c), g)
  eta0 <- lag_within(eta, g)
  sqrt(pmax(4 * (c0 - eta0) * (c0 - eta), 0))
}

roll_spread <- function(r, g, w) {
  r0 <- lag_within(r, g)
  out <- rep(NA_real_, length(r))
  for (idx in split(seq_along(r), factor(g, levels = unique(g)))) {
    for (j in seq_along(idx)) {
      k <- idx[max(1, j - w + 1):j]
      ok <- !is.na(r[k]) & !is.na(r0[k])
      if (sum(ok) < w / 2) next
      cv <- stats::cov(r[k][ok], r0[k][ok])
      out[idx[j]] <- 2 * sqrt(max(-cv, 0))
    }
  }
  out
}
