#' Bond returns and matched-portfolio benchmarks
#'
#' Daily corporate bond returns with the matched-portfolio benchmark that
#' Bessembinder, Kahle, Maxwell and Xu (2009) found best specified for bond
#' event studies, aggregated to the issuer, ready for an event study of
#' bondholder wealth effects.
#'
#' * **Return** of bond \eqn{j} from its previous observation:
#'   \eqn{r_{jt} = (P_t + AI_t + C_t)/(P_{t-1} + AI_{t-1}) - 1}, with
#'   clean price \eqn{P}, accrued interest \eqn{AI} and coupon \eqn{C} paid
#'   since the previous observation. Returns spanning more than `max_gap`
#'   dates of the data's calendar are dropped: bonds trade rarely, and a
#'   multi-day return is not comparable with a one-day benchmark.
#' * **Benchmark**: the `amount`-weighted mean return on the same date of
#'   bonds in the same rating class and maturity bucket, without the
#'   issuer's own bonds (`exclude_issuer`).
#' * **Issuer level**: `amount`-weighted means across the issuer's bonds
#'   with a return that day, the firm-level measure BKMX recommend.
#'
#' The result works directly with the pipeline:
#' `d <- es_data(br, events, firm = "issuer", min_estimation = 30)` builds
#' the windows from bond returns, then
#' `es_outcome(d, "abnormal", data = br, firm = "issuer", model = "zero")`
#' tests the benchmark-adjusted returns. For yield or CDS spread changes,
#' use [es_outcome()] with `transform = "diff"` and a spread index as
#' `market`.
#'
#' @param data Data frame with one row per bond and date.
#' @param bond,issuer,date,price Column names of the bond id, issuer
#'   (firm) id, date and clean price.
#' @param accrued,coupon Optional columns of accrued interest and coupon
#'   cash flows, per 100 of face value like `price`.
#' @param rating Column of the rating class (e.g. letter grade).
#' @param maturity Column of the remaining maturity in years.
#' @param amount Optional column of the amount outstanding, the weights;
#'   equal weights if `NULL`.
#' @param maturity_breaks Breaks of the maturity buckets in years.
#' @param max_gap Most calendar dates a return may span.
#' @param exclude_issuer Leave the issuer's own bonds out of its benchmark.
#'
#' @return A tibble with one row per issuer and date: `issuer`, `date`,
#'   `ret`, `benchmark`, `abnormal` and `n_bonds`.
#'
#' @references
#' Bessembinder, H., Kahle, K. M., Maxwell, W. F., & Xu, D. (2009).
#' Measuring abnormal bond performance. *Review of Financial Studies*,
#' 22(10), 4219-4258.
#' @family outcome builders
#' @export
#' @examples
#' set.seed(1)
#' days <- as.Date("2024-01-01") + 0:39
#' b <- expand.grid(bond = sprintf("b%d", 1:8), date = days, stringsAsFactors = FALSE)
#' b$issuer <- sprintf("i%d", (as.integer(factor(b$bond)) + 1) %/% 2)
#' b$rating <- ifelse(as.integer(factor(b$bond)) <= 4, "A", "BBB")
#' b$maturity <- 5
#' b$price <- ave(rnorm(nrow(b), 0, 0.2), b$bond, FUN = cumsum) + 100
#' head(es_bond_returns(b, rating = "rating", maturity = "maturity"))
es_bond_returns <- function(data, bond = "bond", issuer = "issuer", date = "date", price = "price",
                            accrued = NULL, coupon = NULL, rating = "rating", maturity = "maturity",
                            amount = NULL, maturity_breaks = c(0, 3, 7, Inf), max_gap = 1L,
                            exclude_issuer = TRUE) {
  args <- c("bond", "issuer", "date", "price", "accrued", "coupon", "rating", "maturity", "amount")
  quote_columns(args, list(data))
  check_data_frame(data, "data")
  for (a in args) check_string(get(a), a, null_ok = a %in% c("accrued", "coupon", "amount"))
  cols <- unlist(mget(args))
  check_columns(data, cols, "data")
  for (a in intersect(names(cols), c("price", "accrued", "coupon", "maturity", "amount"))) {
    check_numeric_col(data[[cols[[a]]]], cols[[a]], a)
  }
  es_check(is.numeric(maturity_breaks) && length(maturity_breaks) >= 2 && !is.unsorted(maturity_breaks),
           "`maturity_breaks` must be increasing numbers.", fix = "Use e.g. c(0, 3, 7, Inf).")
  max_gap <- check_count(max_gap, "max_gap", min = 1)

  d <- data.frame(bond = as.character(data[[bond]]), issuer = as.character(data[[issuer]]),
                  date = as_date_strict(data[[date]], date, "date"),
                  dirty = data[[price]] + (if (is.null(accrued)) 0 else data[[accrued]]),
                  coupon = if (is.null(coupon)) 0 else data[[coupon]],
                  cell = paste(data[[rating]], cut(data[[maturity]], maturity_breaks)),
                  w = if (is.null(amount)) 1 else data[[amount]], stringsAsFactors = FALSE)
  d$coupon[is.na(d$coupon)] <- 0
  d <- d[!is.na(d$dirty) & !is.na(d$date), , drop = FALSE]
  dup <- duplicated(d[c("bond", "date")])
  es_check(!any(dup), sprintf("`data` has %d duplicated bond-date rows.", sum(dup)), type = "duplicate",
           fix = "Keep one price per bond and date (e.g. the last trade or the volume-weighted price).")
  d <- d[order(d$bond, d$date), , drop = FALSE]
  cal <- sort(unique(d$date))
  day <- match(d$date, cal)
  gap <- day - lag_within(day, d$bond)
  d$ret <- ifelse(!is.na(gap) & gap <= max_gap, (d$dirty + d$coupon) / lag_within(d$dirty, d$bond) - 1, NA_real_)

  ok <- !is.na(d$ret) & !is.na(d$w) & !grepl("NA", d$cell, fixed = TRUE)
  cd <- paste(d$cell, d$date)
  wr <- ifelse(ok, d$w * d$ret, 0)
  ww <- ifelse(ok, d$w, 0)
  s <- stats::ave(wr, cd, FUN = sum)
  w <- stats::ave(ww, cd, FUN = sum)
  if (exclude_issuer) {
    cdi <- paste(cd, d$issuer)
    s <- s - stats::ave(wr, cdi, FUN = sum)
    w <- w - stats::ave(ww, cdi, FUN = sum)
  }
  d$benchmark <- ifelse(ok & w > 0, s / w, NA_real_)

  use <- !is.na(d$ret) & !is.na(d$benchmark)
  key <- paste(d$issuer, as.numeric(d$date), sep = "\r")[use]
  du <- d[use, , drop = FALSE]
  sw <- rowsum(du$w, key, reorder = FALSE)[, 1]
  out <- data.frame(issuer = du$issuer[!duplicated(key)], date = du$date[!duplicated(key)],
                    ret = rowsum(du$w * du$ret, key, reorder = FALSE)[, 1] / sw,
                    benchmark = rowsum(du$w * du$benchmark, key, reorder = FALSE)[, 1] / sw,
                    n_bonds = as.integer(rowsum(rep(1, nrow(du)), key, reorder = FALSE)[, 1]),
                    stringsAsFactors = FALSE)
  out$abnormal <- out$ret - out$benchmark
  out <- out[order(out$issuer, out$date), c("issuer", "date", "ret", "benchmark", "abnormal", "n_bonds")]
  rownames(out) <- NULL
  tibble::as_tibble(out)
}

#' Option-implied announcement move
#'
#' The market's expected price move on an event day, from the term
#' structure of implied volatility before a scheduled announcement (Patell
#' and Wolfson 1979; Dubinsky, Johannes, Kaeck and Seeger 2019). With two
#' expiries after the event, \eqn{\tau_1 < \tau_2} trading days away and
#' annualised implied volatilities \eqn{\sigma_1, \sigma_2}, total
#' variances \eqn{V_i = \sigma_i^2\tau_i/N} split into a daily diffusive
#' part and one event-day jump:
#' \deqn{\sigma_d^2 = \frac{V_2 - V_1}{\tau_2 - \tau_1}, \qquad
#'       \sigma_E^2 = V_1 - \sigma_d^2(\tau_1 - 1).}
#' `event_vol` is \eqn{\sigma_E} (missing when the estimate is negative,
#' i.e. no event premium in the term structure); `ratio` is
#' \eqn{\sigma_E/\sigma_d}, how many normal days the event is worth. With
#' an at-the-money straddle price, `straddle_move` is straddle over spot,
#' the expected absolute move to expiry.
#'
#' For implied volatility itself around events (the rise before and the
#' crush after), pass the IV column to [es_outcome()] with
#' `transform = "log"`.
#'
#' @param data Data frame with one row per firm and date.
#' @param iv1,tau1,iv2,tau2 Columns of the implied volatilities (annualised,
#'   decimal) and trading days to expiry of the near and far expiries.
#' @param firm,date Column names.
#' @param straddle,spot Optional columns of the ATM straddle price and the
#'   stock price.
#' @param days_per_year Trading days per year \eqn{N}.
#'
#' @return A tibble with `firm`, `date`, `event_var`, `event_vol`,
#'   `diffusive_vol` (daily), `ratio` and, if given, `straddle_move`.
#'
#' @references
#' Dubinsky, A., Johannes, M., Kaeck, A., & Seeger, N. J. (2019). Option
#' pricing of earnings announcement risks. *Review of Financial Studies*,
#' 32(2), 646-687.
#'
#' Patell, J. M., & Wolfson, M. A. (1979). Anticipated information releases
#' reflected in call option prices. *Journal of Accounting and Economics*,
#' 1(2), 117-140.
#' @family outcome builders
#' @export
#' @examples
#' iv <- data.frame(firm = "A", date = as.Date("2024-04-20"),
#'                  iv1 = 0.60, tau1 = 5, iv2 = 0.40, tau2 = 25)
#' es_implied_move(iv, "iv1", "tau1", "iv2", "tau2")
es_implied_move <- function(data, iv1, tau1, iv2, tau2, firm = "firm", date = "date",
                            straddle = NULL, spot = NULL, days_per_year = 252) {
  check_data_frame(data, "data")
  for (a in c("iv1", "tau1", "iv2", "tau2", "firm", "date")) check_string(get(a), a)
  for (a in c("straddle", "spot")) check_string(get(a), a, null_ok = TRUE)
  es_check(is.null(straddle) == is.null(spot), "`straddle` and `spot` go together.")
  cols <- c(iv1 = iv1, tau1 = tau1, iv2 = iv2, tau2 = tau2, straddle = straddle, spot = spot)
  check_columns(data, c(firm = firm, date = date, cols), "data")
  for (a in names(cols)) check_numeric_col(data[[cols[[a]]]], cols[[a]], a)
  t1 <- data[[tau1]]
  t2 <- data[[tau2]]
  es_check(all(t1 >= 1 & t2 > t1, na.rm = TRUE), "Expiries must satisfy 1 <= tau1 < tau2.", type = "column_type",
           fix = "Use the two nearest expiries after the event, in trading days.")
  v1 <- data[[iv1]]^2 * t1 / days_per_year
  v2 <- data[[iv2]]^2 * t2 / days_per_year
  vd <- (v2 - v1) / (t2 - t1)
  ve <- v1 - vd * (t1 - 1)
  out <- data.frame(firm = as.character(data[[firm]]), date = as_date_strict(data[[date]], date, "date"),
                    event_var = ve, event_vol = ifelse(ve > 0, sqrt(pmax(ve, 0)), NA_real_),
                    diffusive_vol = ifelse(vd > 0, sqrt(pmax(vd, 0)), NA_real_), stringsAsFactors = FALSE)
  out$ratio <- out$event_vol / out$diffusive_vol
  if (!is.null(straddle)) out$straddle_move <- data[[straddle]] / data[[spot]]
  tibble::as_tibble(out)
}
