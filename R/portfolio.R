#' Event portfolios: one return series per group of events
#'
#' Collapses the events of an [es_data()] object into portfolios and returns
#' a new `es_data` whose events are the portfolios, so any model, test or
#' plot runs on them unchanged. A portfolio's return on relative day
#' \eqn{\tau} is the weighted mean of its members' returns that day, and its
#' market and factor returns are the same mean of the members' own, so the
#' portfolio's benchmark follows its members even when their dates differ.
#'
#' **Why.** Events that share a date, such as a regulation that hits a
#' whole industry, have cross-correlated abnormal returns, and tests that
#' treat them as independent overstate significance. A portfolio's
#' estimation-window variance includes that covariance (Jaffe 1974; Brown
#' and Warner 1980, 1985; MacKinlay 1997). Choose the groups with `by`:
#'
#' * `"event_date"` (default): one portfolio per calendar date, for
#'   clustered events.
#' * Any other column of the events table: an industry, a country or the id
#'   of a regulatory event that touched several firms on different days.
#' * `"firm"`: one portfolio per firm, for repeated events of the same firm,
#'   so serial announcers count once.
#' * `NULL`: every event in one portfolio, the crude dependence adjustment
#'   of Brown and Warner (1980).
#'
#' The cost is power: a test on G portfolios has G observations, not N
#' events. Members missing a return on a day drop out of that day's mean,
#' and the benchmark is averaged over the same members.
#'
#' **Rebalancing.** With `rebalance = "fixed"` (default) each member keeps
#' its weight on every day, so the portfolio is rebalanced to its initial
#' weights daily. Rebalancing to equal or other fixed weights biases the
#' mean return upward, because bid-ask bounce and other noise in prices add
#' to the measured return of the rebalanced portfolio (Blume and Stambaugh
#' 1983; Roll 1983). `rebalance = "buy_hold"` holds the initial positions
#' instead: member \eqn{i}'s weight on relative day \eqn{\tau} is
#' proportional to \eqn{w_i \prod_{s < \tau} (1 + R_{is})}, the product
#' running over the earlier days of the same window. The weights restart at
#' \eqn{w_i} on the first day of the estimation window and again on the
#' first day of the event window, so the event-window portfolio is a
#' buy-and-hold position from its first day, and the estimation window the
#' models are fitted on is formed the same way. With equal weights this is
#' the buy-and-hold equal-weighted portfolio. A missing return leaves a
#' member's weight unchanged. A member whose returns stop, for example at a
#' delisting, leaves the portfolio, and the weights are renormalised over
#' the members still trading. The benchmark is averaged with the same
#' weights.
#'
#' The result has the event-time layout, since a portfolio has no single
#' firm or calendar to look up: calendar-time portfolios, BHARs from
#' `es_data()`, control-firm models and matching need the firm-level object.
#'
#' @param x An `es_data` object.
#' @param by Columns of `x$events` whose values define the portfolios, or
#'   `NULL` for one portfolio of all events.
#' @param weights `NULL` (default) for equal weights, or a column of
#'   `x$events` holding non-negative weights, such as market capitalisation
#'   before the event.
#' @param rebalance `"fixed"` (default) keeps each member's weight constant
#'   over the window, or `"buy_hold"` lets it drift with the member's own
#'   return. See Details.
#' @return An `es_data` object with one event per portfolio. `events` gains
#'   `n_members`; the element `members` lists each member's portfolio,
#'   `event_id`, `firm` and normalised (initial) `weight`. `spec$portfolio`
#'   records `by`, `weights` and `rebalance`.
#' @references
#' Blume, M. E., & Stambaugh, R. F. (1983). Biases in computed returns: An
#' application to the size effect. *Journal of Financial Economics*, 12(3),
#' 387-404.
#'
#' Brown, S. J., & Warner, J. B. (1980). Measuring security price
#' performance. *Journal of Financial Economics*, 8(3), 205-258.
#'
#' Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case
#' of event studies. *Journal of Financial Economics*, 14(1), 3-31.
#'
#' Jaffe, J. F. (1974). Special information and insider trading. *Journal
#' of Business*, 47(3), 410-428.
#'
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#'
#' Roll, R. (1983). On computing mean returns and the small firm premium.
#' *Journal of Financial Economics*, 12(3), 371-386.
#' @family analyses
#' @export
#' @examples
#' d <- es_data(sim_returns, sim_events, market = "mkt")
#' # two size groups, equal weights
#' d$events$big <- d$events$size > stats::median(d$events$size)
#' p <- es_portfolio(d, by = "big")
#' p$members
#' es_test(es_fit(p), test = "t", window = c(-1, 1))
#' # buy-and-hold value weights: each member's weight drifts with its return
#' d$events$mcap <- exp(d$events$size)
#' es_portfolio(d, by = "big", weights = "mcap", rebalance = "buy_hold")
es_portfolio <- function(x, by = "event_date", weights = NULL, rebalance = c("fixed", "buy_hold")) {
  es_check(inherits(x, "es_data"), "`x` must be an es_data object.", fix = "Create it with es_data().")
  es_check(!isTRUE(x$spec$trade_to_trade), "Trade-to-trade returns cannot be pooled into portfolios.",
    fix = "Build es_data() without `trade_to_trade`."
  )
  rebalance <- match_choice(rebalance, c("fixed", "buy_hold"), "rebalance")
  ev <- x$events[x$events$status == "ok", , drop = FALSE]
  if (!is.null(by)) {
    es_check(is.character(by) && length(by) > 0, "`by` must name columns of `x$events`, or be NULL.",
      fix = "Use e.g. `by = \"event_date\"`."
    )
    check_columns(ev, stats::setNames(by, by), "x$events")
    es_check(!anyNA(ev[by]), "Some events have no value in the `by` columns.",
      type = "missing_value", fix = "Fill them, or drop those events first."
    )
  }
  grp <- if (is.null(by)) {
    rep("all", nrow(ev))
  } else {
    do.call(paste, c(lapply(ev[by], as.character), sep = " | "))
  }
  w <- if (is.null(weights)) {
    rep(1, nrow(ev))
  } else {
    check_string(weights, "weights")
    check_columns(ev, c(weights = weights), "x$events")
    v <- ev[[weights]]
    es_check(is.numeric(v) && all(is.finite(v) & v >= 0),
      sprintf("`%s` must hold finite, non-negative weights for every event.", weights),
      fix = "Drop or fill events without a weight first."
    )
    v
  }
  total <- tapply(w, grp, sum)
  es_check(all(total > 0), sprintf("Portfolio %s has zero total weight.", fmt_vec(names(total)[total <= 0])),
    fix = "Give each portfolio at least one member with a positive weight."
  )

  p <- x$panel[x$panel$event_id %in% ev$event_id, , drop = FALSE]
  i <- match(p$event_id, ev$event_id)
  cell <- paste(grp[i], p$event_time, sep = "\r")
  k <- match(cell, unique(cell))
  first <- match(seq_len(max(k)), k)
  out <- data.frame(
    event_id = grp[i][first], firm = grp[i][first], event_time = p$event_time[first],
    stringsAsFactors = FALSE
  )
  if ("date" %in% names(p)) {
    # a day keeps its date only when every member has the same one
    n_dates <- as.vector(tapply(as.numeric(p$date), k, function(z) length(unique(z))))
    out$date <- p$date[first]
    out$date[n_dates > 1] <- NA
  }
  out$window <- p$window[first]
  wi <- w[i]
  if (rebalance == "buy_hold") {
    wi <- wi * hold_drift(p$ret, paste(p$event_id, p$window), p$event_time, identical(x$spec$return_type, "log"))
  }
  for (v in setdiff(names(p)[vapply(p, is.numeric, logical(1))], "event_time")) {
    ok <- !is.na(p$ret) & !is.na(p[[v]])
    num <- rowsum(ifelse(ok, wi * p[[v]], 0), k)
    den <- rowsum(ifelse(ok, wi, 0), k)
    out[[v]] <- ifelse(den > 0, num / den, NA_real_)[, 1]
  }
  out <- out[order(out$event_id, out$event_time), intersect(names(p), names(out)), drop = FALSE]

  ids <- sort(unique(grp))
  pev <- data.frame(
    event_id = ids, firm = ids, event_date = group_common(ev$event_date, grp, ids),
    trading_date = group_common(ev$trading_date, grp, ids), status = "ok",
    reason = NA_character_, stringsAsFactors = FALSE
  )
  for (b in setdiff(by, names(pev))) pev[[b]] <- ev[[b]][match(ids, grp)]
  pev$n_members <- as.integer(table(factor(grp, ids)))
  pev$overlap <- "none"
  # portfolio days carry a date only when every member shares it
  spec <- x$spec
  spec$layout <- "event_time"
  pev <- apply_count_rules(pev, out, spec)
  es_check(any(pev$status == "ok"),
    sprintf("No usable portfolios: all %d were dropped (%s).", nrow(pev), summarise_reasons(pev)),
    type = "no_events", fix = "Relax `min_estimation` or `max_missing_event` in es_data()."
  )
  spec$portfolio <- list(by = by, weights = weights, rebalance = rebalance)
  members <- data.frame(
    portfolio = grp, event_id = ev$event_id, firm = ev$firm,
    weight = w / as.vector(total[grp]), stringsAsFactors = FALSE
  )
  structure(
    list(
      panel = tibble::as_tibble(out[out$event_id %in% pev$event_id[pev$status == "ok"], ]),
      events = tibble::as_tibble(pev), spec = spec, calendar = NULL, returns = NULL,
      market = NULL, members = tibble::as_tibble(members[order(members$portfolio), ])
    ),
    class = "es_data"
  )
}

# Per group, the value all members share, or NA when they differ.
group_common <- function(v, grp, ids) {
  out <- v[match(ids, grp)]
  n <- tapply(as.numeric(v), grp, function(z) length(unique(z)))[ids]
  out[n > 1] <- NA
  out
}

# Growth of a buy-and-hold position since its group began: the product of the
# group's earlier gross returns in `time` order. A missing return leaves the
# position unchanged. Excess returns are used as stored: rf is common to all
# members, so it all but cancels when the weights are normalised. Running
# sums of logs instead of ave(): one group per daily weight would be slow.
hold_drift <- function(ret, group, time, log_returns = FALSE) {
  # integer codes: order() sorts character keys by locale, without radix
  group <- match(group, unique(group))
  o <- order(group, as.numeric(time))
  g <- (if (log_returns) exp(ret) else 1 + ret)[o]
  g[is.na(g)] <- 1
  zero <- g == 0
  lg <- ifelse(zero, 0, log(g))
  cl <- cumsum(lg) - lg
  cz <- cumsum(zero) - zero
  first <- match(group[o], group[o])
  out <- numeric(length(g))
  out[o] <- exp(cl - cl[first]) * (cz == cz[first])
  out
}
