#' Intraday returns from bar prices
#'
#' Computes returns from intraday bar prices (for example one-minute closing
#' prices) per firm and trading day: \eqn{r_t = \log(P_t / P_{t-1})}
#' (`type = "log"`, the default, so returns add up over bars) or
#' \eqn{P_t / P_{t-1} - 1} (`"simple"`), where \eqn{t-1} is the firm's
#' previous bar.
#'
#' **Overnight returns.** With `overnight = FALSE` (default) the first bar of
#' each trading day gets `NA` instead of the return from the previous day's
#' last price. That close-to-open return carries everything released while
#' the market was closed (earnings after the close, news from other
#' markets), so keeping it would load overnight news onto the opening bar
#' and make it look like an intraday event. Use `overnight = TRUE` when the
#' opening return belongs to the reaction you study, for example news
#' released before the open.
#'
#' A trading day is the calendar date of `time` in its own time zone, so
#' give `time` the exchange's time zone. A missing price makes its own and
#' the next return `NA`. Bars absent from the data are not filled: the next
#' return runs from the last bar present.
#'
#' @param prices Data frame with one row per firm and bar.
#' @param firm,time,price Column names of the firm id, the bar time stamp
#'   (POSIXct) and the bar's (closing) price.
#' @param type `"log"` (default) or `"simple"`.
#' @param overnight Keep the close-to-open return on the first bar of each
#'   day? Default `FALSE`.
#' @return `prices` as a tibble sorted by firm and time, with a numeric
#'   column `ret` added. The first bar of each firm, and with
#'   `overnight = FALSE` the first bar of each day, has `ret = NA`.
#' @references
#' Barclay, M. J., & Litzenberger, R. H. (1988). Announcement effects of new
#' equity issues and the use of intraday price data. *Journal of Financial
#' Economics*, 21(1), 71-99.
#'
#' Campbell, J. Y., Lo, A. W., & MacKinlay, A. C. (1997). *The Econometrics
#' of Financial Markets*, chapter 1. Princeton University Press.
#' @family analyses
#' @export
#' @examples
#' p <- data.frame(firm = "A",
#'                 time = as.POSIXct(c("2024-03-01 15:58", "2024-03-01 15:59",
#'                                     "2024-03-04 09:30", "2024-03-04 09:31"),
#'                                   tz = "America/New_York"),
#'                 price = c(100, 101, 99, 99.5))
#' es_intraday_returns(p)                    # first bar of each day is NA
#' es_intraday_returns(p, overnight = TRUE)  # keeps the close-to-open return
es_intraday_returns <- function(prices, firm = "firm", time = "time", price = "price",
                                type = c("log", "simple"), overnight = FALSE) {
  check_data_frame(prices, "prices")
  for (a in c("firm", "time", "price")) check_string(get(a), a)
  check_columns(prices, c(firm = firm, time = time, price = price), "prices")
  intraday_check_time(prices[[time]], time, "time")
  check_numeric_col(prices[[price]], price, "price")
  es_check(all(prices[[price]] > 0, na.rm = TRUE),
           sprintf("Column `%s` (`price`) must be positive.", price),
           type = "column_type", fix = "Remove or correct zero and negative prices.")
  type <- match_choice(type, c("log", "simple"), "type")
  es_check(isTRUE(overnight) || isFALSE(overnight), "`overnight` must be TRUE or FALSE.",
           fix = "Use `overnight = FALSE` (default) or `overnight = TRUE`.")
  out <- as.data.frame(prices)
  out <- out[order(out[[firm]], out[[time]]), , drop = FALSE]
  f <- as.character(out[[firm]])
  n <- nrow(out)
  same <- c(FALSE, f[-1] == f[-n])
  dup <- same & c(FALSE, diff(as.numeric(out[[time]])) == 0)
  es_check(!any(dup), sprintf("Firm `%s` has two bars stamped %s.", f[dup][1], format(out[[time]][dup][1])),
           type = "duplicate", fix = "Keep one bar per firm and time stamp.")
  if (!overnight) {
    d <- intraday_clock_parts(out[[time]])$day
    same <- same & c(FALSE, d[-1] == d[-n])
  }
  prev <- c(NA, out[[price]][-n])
  prev[!same] <- NA
  out$ret <- if (type == "log") log(out[[price]] / prev) else out[[price]] / prev - 1
  rownames(out) <- NULL
  tibble::as_tibble(out)
}

#' Intraday event study: percentile test with a data-driven event window
#'
#' Tests whether an intraday event moved the price, and for how long, with
#' the nonparametric procedure of Rinaudo and Saha (2014), the percentile
#' test that eventstudytools.com describes for intraday event studies.
#' Intraday returns are far from
#' normal and their volatility follows a strong intraday pattern (Andersen
#' and Bollerslev 1997), so the event-day cumulative abnormal return (CAR)
#' is compared with CARs over the *same clock times* on control days rather
#' than with a parametric distribution.
#'
#' For each event:
#' 1. Bar 0 is the first bar at or after the event time on the event day, as
#'    in [es_event_time()]. An event before the open is tested from the
#'    first bar of the day; build returns with
#'    `es_intraday_returns(overnight = TRUE)` so that bar carries the opening
#'    gap (the control days' opening gaps are then its reference).
#' 2. The event-day CAR over the first `init_window` bars is compared with
#'    the CARs over the same clock minutes on every control day.
#' 3. It is significant if it lies beyond the control-day percentiles
#'    (`alternative`).
#' 4. If it is significant, the window grows one bar at a time while the CAR
#'    stays significant. It stops at the first bar whose window is not
#'    significant, at the bar before the firm's next event that day, or at
#'    the last bar of the trading day. The length of the significant window,
#'    which is also the index of the stopping bar, is the estimated duration
#'    of the effect.
#'
#' Keep `init_window` no longer than the shortest effect you want to detect:
#' a price impact that reverses within the initial window cancels out of its
#' CAR.
#'
#' **Clock time.** Bars are matched across days by their clock minute (HH:MM
#' in the time zone of `time`), never by position, so a missing bar on one
#' day does not shift the others; give `data` one bar per minute (or per
#' 5 minutes, ...). Within a day's trading span (first to last bar) a
#' missing bar or an `NA` value counts as a zero return: no recorded price
#' change, as with previous-tick prices. A control day that does not trade
#' over the whole window (late open, early close) is left out of the
#' reference distribution for that window. No window crosses a day
#' boundary, on the event day or on control days.
#'
#' **Percentiles and p-values.** With \eqn{N} control-day CARs and tail
#' probability \eqn{a} (\eqn{p/2} two-sided, \eqn{p} one-sided), the lower
#' threshold is the \eqn{j}-th smallest control CAR and the upper threshold
#' the \eqn{j}-th largest, \eqn{j = \lfloor a(N+1) \rfloor}. The p-value is
#' the percentile rank of the event CAR, \eqn{(1 + \#\{C_d \le CAR\})/(N+1)}
#' for the lower tail, its mirror image for the upper tail, and twice the
#' smaller of the two (at most 1) for a two-sided test; the CAR is
#' significant exactly when this p-value is at most `p`. If the event day is
#' exchangeable with the control days under the null, the test rejects with
#' probability at most `p`, and exactly `p` when \eqn{a(N+1)} is a whole
#' number (Davison and Hinkley 1997, ch. 4). Interpolated sample quantiles
#' would over-reject with the 20 to 60 control days typical of intraday
#' studies. Rejection needs at least \eqn{\lceil 1/a \rceil - 1} control
#' days (39 for a two-sided 5% test).
#'
#' **Abnormal returns.** `value` may hold abnormal returns already, or raw
#' returns tested as they are (`model = "none"`). With a `market` column,
#' `model = "market_adjusted"` subtracts the market return and
#' `model = "market"` (the default when `market` is given) subtracts
#' \eqn{\hat\alpha_i + \hat\beta_i R_{mt}}, estimated by OLS per firm on
#' control-day bars only, so the event cannot contaminate its own
#' benchmark. Marshall, Nguyen and Visaltanachoti (2019) find mean-,
#' market- and matched-firm-adjusted intraday returns well specified over
#' intervals up to an hour.
#'
#' **Volatility and volume.** `value` may be any per-bar quantity, not only
#' returns: squared or absolute returns test for abnormal volatility, and
#' share turnover or log volume for abnormal trading activity. Both follow
#' a U-shaped intraday pattern (Andersen and Bollerslev 1997), which the
#' same-clock-time control days absorb, so no seasonal adjustment is
#' needed. Use `model = "none"` and, for a rise, `alternative = "greater"`.
#'
#' **Control days.** By default every day of the firm in `data` on which it
#' has no event. `control_days` restricts them, for example to the 60
#' trading days before the event. The firm's event days are always removed.
#' For a parametric intraday study that counts bars across days, use
#' [es_event_time()] and [es_data()].
#'
#' @param data Data frame of intraday returns (for example from
#'   [es_intraday_returns()]) with one row per firm and bar.
#' @param events Data frame with one row per event: `firm` and `event_time`
#'   (POSIXct) columns, and optionally `event_id`. A firm may have several
#'   events, also on the same day.
#' @param firm,time,value Column names in `data` of the firm id, the bar time
#'   stamp (POSIXct) and the (abnormal) return. `firm` also names the firm
#'   column of `events`.
#' @param event_time Column of `events` with the event time stamps. Clock
#'   times are read in the time zone of `data[[time]]`.
#' @param event_id Column of `events` with event ids, or `NULL` to build
#'   `"<firm>_<event time>"`.
#' @param control_days `NULL` (default: all days without an event of the
#'   firm), a vector of dates used for every firm, or a data frame with the
#'   `firm` column and a `date` column.
#' @param market Optional column of `data` with the market (index) return
#'   of the same bar.
#' @param model Benchmark: `"none"` (use `value` as is; default without
#'   `market`), `"market_adjusted"` or `"market"` (market model estimated on
#'   control days; default with `market`).
#' @param init_window Number of bars in the initial window, \eqn{m}.
#' @param p Significance level of the test.
#' @param alternative `"two.sided"` (default), `"less"` (negative effect) or
#'   `"greater"` (positive effect).
#'
#' @return An object of class `es_intraday_test`, a list with
#' * `events`: tibble with one row per event: `event_id`, `firm`,
#'   `event_time`, `status` (`"ok"` if tested, otherwise why not:
#'   `"no_data"`, `"after_close"`, `"short_window"`, `"no_controls"`),
#'   `significant`, `car` (over the significant window, or over the initial
#'   window if not significant), `duration` (bars in the significant window,
#'   0 if not significant), `duration_minutes`, `p_value`, `lower` and
#'   `upper` thresholds and `n_control` (control days) for that window,
#'   `n_bars` (bars in that window), `start` and `end` (clock times of its
#'   first and last bar) and `stop` (why the window stopped growing:
#'   `"not_significant"`, `"next_event"` or `"day_end"`);
#' * `path`: tibble with one row per tested event and bar until the day's
#'   end or the next event: `event_id`, `firm`, `bar` (bars since the event;
#'   the window covers bars 0 to `bar`), `time`, `car`, `lower`, `upper`,
#'   `p_value`, `n_control`, `significant` (at that window) and `in_window`
#'   (inside the data-driven event window);
#' * `models`: per-firm market-model coefficients (`model = "market"`);
#' * `control_days`: tibble of the control days of each firm;
#' * the settings `p`, `alternative`, `init_window` and `model`.
#'
#' `tidy()` returns the event table, `glance()` a one-row summary and
#' `autoplot()` the CAR path against the control-day band, one panel per
#' event.
#'
#' @references
#' Rinaudo, A., & Saha, A. (2014). An intraday event study methodology for
#' determining loss causation. *Journal of Financial Perspectives*, 2(2),
#' July 2014. EY Global Financial Services Institute.
#'
#' Andersen, T. G., & Bollerslev, T. (1997). Intraday periodicity and
#' volatility persistence in financial markets. *Journal of Empirical
#' Finance*, 4(2-3), 115-158.
#'
#' Davison, A. C., & Hinkley, D. V. (1997). *Bootstrap Methods and their
#' Application*, chapter 4. Cambridge University Press.
#'
#' Marshall, B. R., Nguyen, N. H., & Visaltanachoti, N. (2019). A note on
#' intraday event studies. *European Accounting Review*, 28(3), 605-619.
#' \doi{10.1080/09638180.2018.1530606}
#' @family analyses
#' @export
#' @examples
#' set.seed(1)
#' g <- expand.grid(minute = 0:59, day = as.Date("2024-03-01") + 0:39)
#' bars <- data.frame(firm = "A",
#'                    time = as.POSIXct(paste(g$day, "10:00"), tz = "UTC") + 60 * g$minute,
#'                    ret = rnorm(nrow(g), 0, 0.001))
#' ev <- data.frame(firm = "A", event_time = as.POSIXct("2024-03-20 10:15", tz = "UTC"))
#' # the price jumps 1% at the event and gives it back 8 bars later
#' at <- match(ev$event_time + 60 * c(0, 8), bars$time)
#' bars$ret[at] <- bars$ret[at] + c(0.01, -0.01)
#' it <- es_intraday_test(bars, ev, init_window = 3)
#' it
#' tidy(it)
#' autoplot(it, bars = 30)
es_intraday_test <- function(data, events, firm = "firm", time = "time", value = "ret",
                             event_time = "event_time", event_id = NULL, control_days = NULL,
                             market = NULL, model = NULL, init_window = 5L, p = 0.05,
                             alternative = c("two.sided", "less", "greater")) {
  check_data_frame(data, "data")
  check_data_frame(events, "events")
  for (a in c("firm", "time", "value", "event_time")) check_string(get(a), a)
  check_string(event_id, "event_id", null_ok = TRUE)
  check_string(market, "market", null_ok = TRUE)
  check_columns(data, c(firm = firm, time = time, value = value, market = market), "data")
  check_columns(events, c(firm = firm, event_time = event_time, event_id = event_id), "events")
  intraday_check_time(data[[time]], time, "time")
  intraday_check_time(events[[event_time]], event_time, "event_time")
  check_numeric_col(data[[value]], value, "value")
  if (!is.null(market)) check_numeric_col(data[[market]], market, "market")
  model <- match_choice(model %||% if (is.null(market)) "none" else "market",
                        c("none", "market_adjusted", "market"), "model")
  es_check(model == "none" || !is.null(market),
           sprintf("`model = \"%s\"` needs a market return column.", model), type = "missing_role",
           fix = "Set `market =` to the column of market (index) returns in `data`.")
  init_window <- check_count(init_window, "init_window", min = 1)
  es_check(is.numeric(p) && length(p) == 1 && !is.na(p) && p > 0 && p < 1,
           "`p` must be a single number between 0 and 1.", fix = "Use e.g. `p = 0.05`.")
  alternative <- match_choice(alternative, c("two.sided", "less", "greater"), "alternative")
  tail <- if (alternative == "two.sided") p / 2 else p

  tz <- posix_tz(data[[time]])
  fid <- as.character(data[[firm]])
  ck <- intraday_clock_parts(data[[time]])
  dup <- duplicated((match(fid, unique(fid)) * 1e5 + ck$day) * 1440 + ck$minute)
  es_check(!any(dup),
           sprintf("%d bar%s share a clock minute with another bar of the same firm, e.g. firm `%s` at %s.",
                   sum(dup), plural(sum(dup)), fid[dup][1],
                   format(data[[time]][dup][1], "%Y-%m-%d %H:%M")),
           type = "duplicate", fix = "Aggregate to one bar per minute (e.g. the last price of each minute).")
  ret <- as.numeric(data[[value]])
  mkt <- if (is.null(market)) rep(NA_real_, length(ret)) else as.numeric(data[[market]])

  # Clock times of events are read in the data's time zone; bar 0 is the
  # first whole minute at or after the event, as in es_event_time().
  et <- as.POSIXct(events[[event_time]])
  attr(et, "tzone") <- tz
  ek <- intraday_clock_parts(et)
  ev <- data.frame(event_id = if (is.null(event_id)) {
                     paste(events[[firm]], format(events[[event_time]], "%Y-%m-%d %H:%M:%S"), sep = "_")
                   } else as.character(events[[event_id]]),
                   firm = as.character(events[[firm]]), day = ek$day,
                   slot = ek$minute + (as.numeric(et) %% 60 > 0), stringsAsFactors = FALSE)
  ev$event_time <- events[[event_time]]
  es_check(!anyDuplicated(ev$event_id), "Event ids are not unique.", type = "duplicate",
           fix = "Supply a unique `event_id` column.")
  ev <- ev[order(ev$firm, as.numeric(ev$event_time)), , drop = FALSE]
  cd <- intraday_control_days(control_days, firm)

  rows <- split(seq_along(fid), fid)
  res <- lapply(unique(ev$firm), function(f) {
    ix <- rows[[f]] %||% integer()
    allowed <- if (is.null(cd)) NULL else cd$day[is.na(cd$firm) | cd$firm == f]
    intraday_firm(f, ck$day[ix], ck$minute[ix], ret[ix], mkt[ix], ev[ev$firm == f, , drop = FALSE],
                  allowed, model, init_window, tail, alternative, tz)
  })
  out <- do.call(rbind, lapply(res, `[[`, "events"))
  ok <- out$status == "ok"
  if (any(!ok)) {
    tab <- table(out$status[!ok])
    msg <- sprintf("%d of %d event%s not tested (%s).", sum(!ok), nrow(out), plural(nrow(out)),
                   paste(sprintf("%s: %d", names(tab), as.integer(tab)), collapse = ", "))
    es_check(any(ok), msg, type = "no_events",
             fix = "Check that events fall in trading hours of days in `data`, that each firm has control days, and that `init_window` bars fit before the close.")
    es_warn(msg, type = "not_tested")
  }
  few <- ok & floor(tail * (out$n_control + 1) + 1e-9) < 1
  if (any(few)) {
    es_warn(sprintf("%d event%s ha%s fewer than %d control days, too few to reject at p = %g.",
                    sum(few), plural(sum(few)), if (sum(few) == 1) "s" else "ve",
                    ceiling(1 / tail - 1e-9) - 1, p), type = "few_controls")
  }
  bind <- function(x) tibble::as_tibble(do.call(rbind, lapply(res, `[[`, x)))
  structure(list(events = tibble::as_tibble(out), path = bind("path"),
                 models = if (model == "market") bind("model"), control_days = bind("controls"),
                 p = p, alternative = alternative, init_window = init_window, model = model),
            class = "es_intraday_test")
}

# One firm `f`: its bars (day number, clock minute, return, market return),
# its events `e` and the allowed control days (NULL: any).
intraday_firm <- function(f, day, slot, ret, mkt, e, allowed, model, m, tail, alternative, tz) {
  days <- sort(unique(day))
  ctrl <- days[!days %in% e$day & (is.null(allowed) | days %in% allowed)]
  fit <- NULL
  if (model == "market" && length(day)) {
    est <- day %in% ctrl & is.finite(ret) & is.finite(mkt)
    cf <- if (sum(est) >= 3) stats::lm.fit(cbind(1, mkt[est]), ret[est])$coefficients else c(NA, NA)
    es_check(all(is.finite(cf)),
             sprintf("The market model for firm `%s` cannot be estimated from its control-day bars.", f),
             type = "model", fix = "Supply more control days, or use `model = \"market_adjusted\"`.")
    ret <- ret - cf[[1]] - cf[[2]] * mkt
    fit <- data.frame(firm = f, alpha = cf[[1]], beta = cf[[2]], n_bars = sum(est),
                      stringsAsFactors = FALSE)
  } else if (model == "market_adjusted") {
    ret <- ret - mkt
  }

  # Day x clock-minute matrix. Inside a day's span a missing bar is a zero
  # return; outside it the market was closed (NA), so cumulative sums over
  # a window the day does not cover are NA and drop out.
  grid <- sort(unique(slot))
  ix <- cbind(match(day, days), match(slot, grid))
  M <- matrix(NA_real_, length(days), length(grid))
  M[ix] <- ret
  first <- vapply(split(ix[, 2], ix[, 1]), min, 0L)
  last <- vapply(split(ix[, 2], ix[, 1]), max, 0L)
  inside <- col(M) >= first[row(M)] & col(M) <= last[row(M)]
  M[inside & is.na(M)] <- 0
  M[!inside] <- NA
  width <- if (length(grid) > 1) stats::median(diff(grid)) else 1

  ne <- nrow(e)
  r <- match(e$day, days)
  s0 <- pmax(findInterval(e$slot - 1, grid) + 1L, first[r])
  status <- ifelse(is.na(r), "no_data", ifelse(s0 > last[r], "after_close", "ok"))
  # a window ends before the firm's next event on the same day
  s_end <- vapply(seq_len(ne), function(i) {
    if (status[i] != "ok") return(NA_integer_)
    as.integer(min(last[r[i]], s0[status == "ok" & r == r[i] & s0 > s0[i]] - 1L))
  }, 0L)
  status[status == "ok" & s_end - s0 + 1L < m] <- "short_window"
  ctrl_rows <- match(ctrl, days)

  sig1 <- rep(NA, ne)
  car1 <- pv1 <- lo1 <- up1 <- mins <- rep(NA_real_, ne)
  dur <- nb <- nc <- first_slot <- last_slot <- rep(NA_integer_, ne)
  stop <- rep(NA_character_, ne)
  paths <- vector("list", ne)
  for (i in which(status == "ok")) {
    cols <- s0[i]:s_end[i]
    L <- length(cols)
    car <- cumsum(M[r[i], cols])
    C <- M[ctrl_rows, cols, drop = FALSE]
    for (k in seq_len(L)[-1]) C[, k] <- C[, k - 1] + C[, k]
    n <- as.integer(colSums(!is.na(C)))
    if (n[m] == 0) {
      status[i] <- "no_controls"
      next
    }
    E <- matrix(car, nrow(C), L, byrow = TRUE)
    lo <- colSums(C <= E, na.rm = TRUE)
    hi <- colSums(C >= E, na.rm = TRUE)
    j <- floor(tail * (n + 1) + 1e-9)
    pl <- (1 + lo) / (n + 1)
    ph <- (1 + hi) / (n + 1)
    pv <- switch(alternative, two.sided = pmin(1, 2 * pmin(pl, ph)), less = pl, greater = ph)
    # counts, not floating p-values, decide: lo < j is exactly pl <= tail
    sig <- switch(alternative, two.sided = lo < j | hi < j, less = lo < j, greater = hi < j)
    thr <- function(k, decreasing) if (j[k] >= 1) sort(C[, k], decreasing = decreasing)[j[k]] else NA_real_
    lower <- if (alternative == "greater") rep(NA_real_, L) else vapply(seq_len(L), thr, 0, FALSE)
    upper <- if (alternative == "less") rep(NA_real_, L) else vapply(seq_len(L), thr, 0, TRUE)
    nx <- if (sig[m]) which(!sig[m:L])[1] else NA_integer_
    k <- if (!sig[m]) m else if (is.na(nx)) L else m + nx - 2L
    d <- if (sig[m]) k else 0L
    if (sig[m]) {
      stop[i] <- if (!is.na(nx)) "not_significant" else if (s_end[i] < last[r[i]]) "next_event" else "day_end"
    }
    sig1[i] <- sig[m]
    car1[i] <- car[k]
    pv1[i] <- pv[k]
    lo1[i] <- lower[k]
    up1[i] <- upper[k]
    nc[i] <- n[k]
    nb[i] <- k
    dur[i] <- d
    mins[i] <- if (d > 0) grid[cols[d]] - grid[cols[1]] + width else 0
    first_slot[i] <- grid[cols[1]]
    last_slot[i] <- grid[cols[k]]
    paths[[i]] <- list(bar = seq_len(L) - 1L, slot = grid[cols], car = car, lower = lower,
                       upper = upper, p_value = pv, n_control = n, significant = sig,
                       in_window = seq_len(L) <= d)
  }
  ok <- status == "ok"
  events <- data.frame(event_id = e$event_id, firm = rep(f, ne), event_time = e$event_time,
                       status = status, significant = sig1, car = car1, duration = dur,
                       duration_minutes = mins, p_value = pv1, lower = lo1, upper = up1,
                       n_control = nc, n_bars = nb, start = intraday_clock(e$day, first_slot, tz),
                       end = intraday_clock(e$day, last_slot, tz), stop = stop,
                       stringsAsFactors = FALSE)
  path <- NULL
  if (any(ok)) {
    pa <- paths[ok]
    fld <- function(x) unlist(lapply(pa, `[[`, x), use.names = FALSE)
    len <- lengths(lapply(pa, `[[`, "bar"))
    path <- data.frame(event_id = rep(e$event_id[ok], len), firm = f, bar = fld("bar"),
                       time = intraday_clock(rep(e$day[ok], len), fld("slot"), tz), car = fld("car"),
                       lower = fld("lower"), upper = fld("upper"), p_value = fld("p_value"),
                       n_control = fld("n_control"), significant = fld("significant"),
                       in_window = fld("in_window"), stringsAsFactors = FALSE)
  }
  list(events = events, path = path, model = fit,
       controls = data.frame(firm = rep(f, length(ctrl)), date = .Date(ctrl), stringsAsFactors = FALSE))
}

intraday_check_time <- function(x, col, arg) {
  es_check(inherits(x, "POSIXt"),
           sprintf("Column `%s` (`%s`) must be a date-time (POSIXct), not %s.", col, arg, class(x)[1]),
           type = "column_type",
           fix = "Convert with as.POSIXct(x, tz = \"America/New_York\") (the exchange's time zone).")
  es_check(!anyNA(x), sprintf("Column `%s` (`%s`) has missing time stamps.", col, arg),
           type = "column_type", fix = "Drop rows without a time stamp.")
}

# Day number (days since 1970-01-01) and minute of the day in the time zone
# of `x`, as posix_to_date() and posix_hhmm() read them, but from one POSIXlt
# pass: format() is too slow for millions of bars.
intraday_clock_parts <- function(x) {
  lt <- as.POSIXlt(x, tz = posix_tz(x))
  list(day = as.numeric(as.Date(lt)), minute = 60L * lt$hour + lt$min)
}

# Date-time of a clock minute on a day number; NA minutes give NA.
intraday_clock <- function(day, minute, tz) {
  as.POSIXct(sprintf("%s %02d:%02d", format(.Date(day)), minute %/% 60L, minute %% 60L),
             format = "%Y-%m-%d %H:%M", tz = tz)
}

# NULL, or a data frame (firm, day number) where firm NA means every firm.
intraday_control_days <- function(x, firm) {
  if (is.null(x)) return(NULL)
  if (is.data.frame(x)) {
    check_columns(x, c(firm = firm, date = "date"), "control_days")
    return(data.frame(firm = as.character(x[[firm]]),
                      day = as.numeric(as_date_strict(x$date, "date", "control_days"))))
  }
  es_check(inherits(x, c("Date", "POSIXt", "character")),
           "`control_days` must be NULL, a vector of dates, or a data frame with firm and `date` columns.",
           fix = "Use e.g. `control_days = as.Date(\"2024-01-02\") + 0:59`.")
  data.frame(firm = NA_character_, day = as.numeric(as_date_strict(x, "control_days", "control_days")))
}

#' @export
print.es_intraday_test <- function(x, ...) {
  e <- x$events
  ok <- e$status == "ok"
  cat(sprintf("<es_intraday_test> Rinaudo-Saha percentile test, %s, p = %g, initial window %d bar%s, %s\n",
              x$alternative, x$p, x$init_window, plural(x$init_window), intraday_model_label(x$model)))
  cat(sprintf("  %d event%s, %d tested, %d significant; median %g control days\n",
              nrow(e), plural(nrow(e)), sum(ok), sum(e$significant, na.rm = TRUE),
              stats::median(e$n_control[ok])))
  show <- data.frame(firm = e$firm, event_time = format(e$event_time, "%Y-%m-%d %H:%M"),
                     car = ifelse(ok, sprintf("%.4f", e$car), ""),
                     bars = ifelse(ok, e$duration, NA), minutes = ifelse(ok, e$duration_minutes, NA),
                     p = ifelse(ok, format_p(e$p_value), ""),
                     sig = ifelse(ok & e$significant, "*", ""),
                     stop = ifelse(ok, ifelse(is.na(e$stop), "", e$stop), e$status))
  names(show)[4:5] <- c("duration", "minutes")
  print(utils::head(show, 10), row.names = FALSE, right = FALSE)
  if (nrow(e) > 10) cat(sprintf("  ... %d more; see tidy()\n", nrow(e) - 10))
  invisible(x)
}

intraday_model_label <- function(model) {
  switch(model, none = "returns as given", market_adjusted = "market-adjusted",
         market = "market model (control days)")
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_intraday_test <- function(x, ...) {
  e <- x$events
  names(e)[names(e) == "car"] <- "estimate"
  as_broom(e)
}

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_intraday_test <- function(x, ...) {
  e <- x$events[x$events$status == "ok", , drop = FALSE]
  s <- e$significant
  tibble::tibble(n_events = nrow(x$events), n_tested = nrow(e), n_significant = sum(s),
                 share_significant = mean(s),
                 median_duration = if (any(s)) stats::median(as.numeric(e$duration[s])) else NA_real_,
                 median_duration_minutes = if (any(s)) stats::median(e$duration_minutes[s]) else NA_real_,
                 mean_car = mean(e$car), median_control = stats::median(e$n_control),
                 p = x$p, alternative = x$alternative, init_window = x$init_window, model = x$model)
}

#' @rdname es_autoplot
#' @param bars For an `es_intraday_test`: show only the first `bars` bars
#'   after each event (default: until the day's end or the next event).
#' @exportS3Method ggplot2::autoplot
autoplot.es_intraday_test <- function(object, bars = NULL, ...) {
  pa <- object$path
  if (!is.null(bars)) pa <- pa[pa$bar < check_count(bars, "bars", min = 1), , drop = FALSE]
  pa$event <- factor(pa$event_id, levels = unique(object$events$event_id))
  g <- ggplot2::ggplot(pa, ggplot2::aes(x = .data$bar)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey50")
  if (object$alternative == "two.sided") {
    g <- g + ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$lower, ymax = .data$upper),
                                  fill = "grey85", na.rm = TRUE)
  }
  g + ggplot2::geom_line(ggplot2::aes(y = .data$lower), linetype = "dashed", colour = "grey40",
                         na.rm = TRUE) +
    ggplot2::geom_line(ggplot2::aes(y = .data$upper), linetype = "dashed", colour = "grey40",
                       na.rm = TRUE) +
    ggplot2::geom_line(ggplot2::aes(y = .data$car), colour = "#4C72B0") +
    ggplot2::geom_point(data = pa[pa$in_window, , drop = FALSE], ggplot2::aes(y = .data$car),
                        colour = "#C44E52", size = 1.2) +
    ggplot2::facet_wrap(~event, scales = "free") +
    ggplot2::labs(x = "Bars since event", y = "Cumulative abnormal return",
                  title = "Intraday percentile test (Rinaudo and Saha 2014)",
                  subtitle = sprintf("Dashed: control-day percentiles (%s, p = %g); red: data-driven event window",
                                     object$alternative, object$p))
}
