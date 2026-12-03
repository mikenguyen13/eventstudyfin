#' Value created or destroyed by events, in money
#'
#' Turns each event's abnormal return into a change in shareholder wealth,
#' \eqn{\Delta V_i = AR_i \times MV_i}, the abnormal return over `window`
#' times the firm's market value just before the window (Malatesta 1983;
#' Moeller, Schlingemann and Stulz 2004, 2005). Values can be converted
#' from local currencies into one reporting currency and expressed in
#' constant prices, then aggregated by group with confidence intervals.
#'
#' **Timing.** Market value is taken on event day `mcap_day` (default the
#' day before the window opens), so the event's own price move does not
#' inflate it. If that day has no row (it falls in the gap between the
#' estimation and event windows), the latest earlier day is used. When
#' `mcap` is an event column it is used as given; measure it before the
#' window yourself.
#'
#' **Currencies.** `currency` gives the currency of the market values:
#' one code for all events (`"VND"`) or the name of an event column, so a
#' multi-country sample can mix currencies. With `to` and `fx`, each value
#' is converted at the exchange rate on its market-value date (the latest
#' rate on or before it). Rates are quoted as units of local currency per
#' unit of `to` (`fx_quote = "local_per_target"`, e.g. 25,000 VND per USD)
#' or the reverse. Mixed currencies cannot be summed without `to`.
#'
#' **Constant prices.** With `deflator`, a price index of the reporting
#' currency (e.g. CPI), each value is multiplied by
#' \eqn{I_{base} / I_t}, where \eqn{t} is its market-value date.
#'
#' **Measures.** The BHAR (default) compounds over the window, so it is the
#' exact percentage change in wealth beyond the benchmark; the CAR sums
#' daily abnormal returns (with log returns, \eqn{e^{CAR} - 1} is used).
#'
#' **Inference.** Dollar effects are skewed: a few large firms dominate the
#' total. The summary reports the total, mean, median, trimmed mean, the
#' share of gross value from the five largest events, and the equal- and
#' value-weighted abnormal returns. Standard errors are cross-sectional
#' (clustered by date with `cluster = "date"`). Confidence intervals are
#' \eqn{t_{G-1}} intervals from those standard errors, with \eqn{G} the
#' number of clusters, so they agree with the p-values from `tidy()`. The
#' percentile bootstrap (`ci = "percentile"`) undercovers with skewed
#' values: with 40 events and log-normal market values it misses a zero
#' total about twice as often as it should.
#'
#' @param fit An `es_fit` object.
#' @param window Test window in event time, inside the event window.
#' @param mcap Market value before the event: the name of a numeric event
#'   column, or a data frame with columns `firm`, `date` and `mcap` (daily or
#'   less frequent market values, in the units of `currency`).
#' @param measure `"bhar"` (default) or `"car"`.
#' @param benchmark For `measure = "bhar"`: the model's expected return
#'   (`"model"`) or the market return (`"market"`).
#' @param mcap_day Event day on which market value is measured. Default
#'   `window[1] - 1`.
#' @param currency Currency of the market values: a single code, or the name
#'   of an event column holding codes. `NULL` leaves values unlabelled.
#' @param to Reporting currency code. `NULL` reports in local currency.
#' @param fx Exchange rates: a single number (one local currency), or a data
#'   frame with columns `date`, `rate` and, for several currencies,
#'   `currency`.
#' @param fx_quote How `fx` rates are quoted: `"local_per_target"` (default)
#'   or `"target_per_local"`.
#' @param deflator Optional data frame with columns `date` and `index`, a
#'   price index for the reporting currency.
#' @param base_date Date whose prices values are expressed in. Default the
#'   last date of `deflator`.
#' @param by Optional event column to summarise by (e.g. good versus bad
#'   news). An `"All"` group is always included.
#' @param ci Confidence intervals: `"t"` (default) from the clustered
#'   standard errors, or `"percentile"` bootstrap.
#' @param n_boot Bootstrap draws for `ci = "percentile"`.
#' @param cluster Cluster standard errors and bootstrap resamples by
#'   `"event"` (default) or event `"date"`, which keeps same-day events
#'   together.
#' @param level Confidence level.
#' @param trim Fraction trimmed from each tail for the trimmed mean.
#' @param seed Optional random seed; the global seed is restored afterwards.
#' @param quiet Suppress the message listing events without a value.
#' @return An object of class `es_value` with
#'   * `events`: one row per event: `event_id`, `firm`, `value_date`,
#'     `mcap_local`, `currency`, `fx_rate` (units of `to` per local unit),
#'     `price_factor`, `mcap` (reporting units), `abnormal_return` and
#'     `value`, plus the event columns;
#'   * `summary`: one row per group: `n`, `n_clusters`, `total`, `mean`,
#'     `median`, `trimmed_mean`, `share_positive`, `top5_share`,
#'     `ew_return`, `vw_return`, `total_mcap`, with `*_se`, `*_low`,
#'     `*_high` for the total and the mean;
#'   * `settings`: the choices above, including `unit`.
#'
#'   `tidy()` returns the total and mean per group in the long
#'   `term`/`estimate`/`std_error`/`statistic`/`p_value`/`conf_low`/
#'   `conf_high` shape that table packages expect; `glance()` returns
#'   `summary`.
#' @references
#' Kogan, L., Papanikolaou, D., Seru, A., & Stoffman, N. (2017).
#' Technological innovation, resource allocation, and growth. *Quarterly
#' Journal of Economics*, 132(2), 665-712.
#'
#' Malatesta, P. H. (1983). The wealth effect of merger activity and the
#' objective functions of merging firms. *Journal of Financial Economics*,
#' 11(1-4), 155-181.
#'
#' Moeller, S. B., Schlingemann, F. P., & Stulz, R. M. (2004). Firm size and
#' the gains from acquisitions. *Journal of Financial Economics*, 73(2),
#' 201-228.
#'
#' Moeller, S. B., Schlingemann, F. P., & Stulz, R. M. (2005). Wealth
#' destruction on a massive scale? A study of acquiring-firm returns in the
#' recent merger wave. *Journal of Finance*, 60(2), 757-782.
#' @family analyses
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt", quiet = TRUE))
#' fit$events$mcap <- exp(fit$events$size) * 1e6   # size is log market value
#' v <- es_value(fit, window = c(-1, 1), mcap = "mcap", currency = "USD")
#' v
#' tidy(v)
#'
#' # Market values in Vietnamese dong, reported in constant US dollars
#' fx <- data.frame(date = as.Date("2015-01-01"), rate = 25000)
#' cpi <- data.frame(date = as.Date(c("2015-01-01", "2024-01-01")),
#'                   index = c(100, 130))
#' fit$events$mcap_vnd <- fit$events$mcap * 25000
#' es_value(fit, window = c(-1, 1), mcap = "mcap_vnd", currency = "VND",
#'          to = "USD", fx = fx, deflator = cpi)
es_value <- function(fit, window = c(-1L, 1L), mcap, measure = c("bhar", "car"),
                     benchmark = c("model", "market"), mcap_day = NULL,
                     currency = NULL, to = NULL, fx = NULL,
                     fx_quote = c("local_per_target", "target_per_local"),
                     deflator = NULL, base_date = NULL, by = NULL,
                     ci = c("t", "percentile"), n_boot = 999L,
                     cluster = c("event", "date"), level = 0.95, trim = 0.05,
                     seed = NULL, quiet = FALSE) {
  check_fit(fit)
  es_check(!identical(fit$spec$outcome, "volume"), "Money values need returns, not volume.",
           fix = "Use an es_fit from es_fit(), not es_volume().")
  measure <- match_choice(measure, c("bhar", "car"), "measure")
  benchmark <- match_choice(benchmark, c("model", "market"), "benchmark")
  fx_quote <- match_choice(fx_quote, c("local_per_target", "target_per_local"), "fx_quote")
  cluster <- match_choice(cluster, c("event", "date"), "cluster")
  ci <- match_choice(ci, c("t", "percentile"), "ci")
  window <- check_sub_window(window, fit$spec)
  mcap_day <- if (is.null(mcap_day)) window[1] - 1L else check_window(c(mcap_day, mcap_day), "mcap_day")[1]
  n_boot <- check_count(n_boot, "n_boot", min = 99)
  es_check(is.numeric(level) && length(level) == 1 && level > 0 && level < 1,
           "`level` must be a single number between 0 and 1.", fix = "Use e.g. `level = 0.95`.")
  es_check(is.numeric(trim) && length(trim) == 1 && trim >= 0 && trim < 0.5,
           "`trim` must be a single number in [0, 0.5).", fix = "Use e.g. `trim = 0.05`.")
  check_string(to, "to", null_ok = TRUE)
  check_string(by, "by", null_ok = TRUE)

  tb <- if (measure == "bhar") es_bhar(fit, window, benchmark = benchmark) else car_table(fit, window)
  ar <- if (measure == "bhar") tb$bhar else tb$car
  if (measure == "car" && identical(fit$spec$return_type, "log")) ar <- expm1(ar)
  ev <- fit$events[match(tb$event_id, fit$events$event_id), , drop = FALSE]

  value_date <- value_dates(fit, tb$event_id, mcap_day)
  mcap_local <- lookup_mcap(mcap, ev, value_date)

  cur <- if (is.null(currency)) rep(NA_character_, nrow(ev)) else {
    check_string(currency, "currency")
    if (currency %in% names(ev)) as.character(ev[[currency]]) else rep(currency, nrow(ev))
  }
  fx_rate <- convert_rate(cur, to, fx, fx_quote, value_date)
  es_check(!is.null(to) || length(unique(cur)) <= 1,
           sprintf("Market values are in %d currencies (%s) and cannot be summed.",
                   length(unique(cur)), fmt_vec(unique(cur))),
           fix = "Give a reporting currency `to` and exchange rates `fx`.")
  price_factor <- if (is.null(deflator)) rep(1, nrow(ev)) else deflate_factor(deflator, base_date, value_date)
  base_date <- attr(price_factor, "base_date")
  price_factor <- as.vector(price_factor)

  out <- data.frame(event_id = tb$event_id, firm = tb$firm, value_date = value_date,
                    mcap_local = mcap_local, currency = cur, fx_rate = fx_rate,
                    price_factor = price_factor, stringsAsFactors = FALSE)
  out$mcap <- out$mcap_local * out$fx_rate * out$price_factor
  out$abnormal_return <- ar
  out$value <- out$abnormal_return * out$mcap
  # event columns may share names with computed ones (e.g. `mcap`); keep ours
  out <- add_event_covariates(out, fit$events[c("event_id", setdiff(names(fit$events), names(out)))])

  bad <- is.na(out$value)
  if (any(bad)) es_inform(sprintf("%d event%s without a market value or abnormal return left out: %s.",
                                  sum(bad), plural(sum(bad)), fmt_vec(out$event_id[bad])), quiet)
  es_check(any(!bad), "No event has both a market value and an abnormal return.",
           fix = "Check `mcap`, `mcap_day` and the exchange rates.")
  use <- out[!bad, , drop = FALSE]
  cl <- if (cluster == "date") format(ev$trading_date[!bad]) else use$event_id

  groups <- list(All = seq_len(nrow(use)))
  if (!is.null(by)) {
    check_columns(use, c(by = by), "the event table")
    groups <- c(groups, split(seq_len(nrow(use)), as.character(use[[by]])))
  }
  summary <- with_seed(seed, do.call(rbind, Map(function(g, ix) {
    cbind(group = g, value_summary(use$value[ix], use$mcap[ix], use$abnormal_return[ix],
                                   cl[ix], n_boot, level, trim, ci))
  }, names(groups), groups)))

  unit <- to %||% unique(cur)[1]
  structure(list(events = tibble::as_tibble(out), summary = tibble::as_tibble(summary),
                 settings = list(window = window, measure = measure, benchmark = benchmark,
                                 mcap_day = mcap_day, unit = unit, by = by,
                                 base_date = base_date,
                                 level = level, ci = ci, n_boot = n_boot, cluster = cluster, trim = trim)),
            class = "es_value")
}

# Date of each event's market value: the latest event day <= mcap_day.
value_dates <- function(fit, ids, mcap_day) {
  ar <- fit$ar[fit$ar$event_time <= mcap_day, c("event_id", "event_time", "date")]
  ar <- ar[order(ar$event_id, -ar$event_time), , drop = FALSE]
  ar <- ar[!duplicated(ar$event_id), , drop = FALSE]
  d <- ar$date[match(ids, ar$event_id)]
  es_check(!anyNA(d), sprintf("No trading day on or before event day %d for %s.", mcap_day,
                              fmt_vec(ids[is.na(d)])),
           fix = "Choose a later `mcap_day`.")
  as.Date(d)
}

# Latest value of `value` on or before `at`, matched by key.
last_on_or_before <- function(key, at, tab_key, tab_date, value) {
  out <- rep(NA_real_, length(key))
  by_key <- split(seq_along(tab_key), tab_key)
  for (k in intersect(unique(key), names(by_key))) {
    ix <- by_key[[k]][order(tab_date[by_key[[k]]])]
    hit <- which(key == k)
    pos <- findInterval(as.numeric(at[hit]), as.numeric(tab_date[ix]))
    out[hit[pos > 0]] <- value[ix[pos[pos > 0]]]
  }
  out
}

lookup_mcap <- function(mcap, ev, value_date) {
  if (is.character(mcap)) {
    check_string(mcap, "mcap")
    check_columns(ev, c(mcap = mcap), "the event table")
    check_numeric_col(ev[[mcap]], mcap, "mcap")
    return(ev[[mcap]])
  }
  check_data_frame(mcap, "mcap")
  check_columns(mcap, c(firm = "firm", date = "date", mcap = "mcap"), "mcap")
  check_numeric_col(mcap$mcap, "mcap", "mcap")
  last_on_or_before(as.character(ev$firm), value_date, as.character(mcap$firm),
                    as_date_strict(mcap$date, "date", "mcap"), mcap$mcap)
}

# Units of `to` per unit of each event's currency, on its value date.
convert_rate <- function(cur, to, fx, quote, value_date) {
  if (is.null(to)) {
    es_check(is.null(fx), "`fx` needs a reporting currency `to`.", fix = "Add e.g. `to = \"USD\"`.")
    return(rep(1, length(cur)))
  }
  es_check(!anyNA(cur), "Converting to `to` needs the currency of every market value.",
           fix = "Give `currency` as a code or an event column.")
  rate <- rep(1, length(cur))
  need <- cur != to
  if (!any(need)) return(rate)
  es_check(!is.null(fx), sprintf("Exchange rates are needed to convert %s into %s.",
                                 fmt_vec(unique(cur[need])), to),
           fix = "Pass `fx` as a number or a data frame with `date` and `rate`.")
  if (is.numeric(fx)) {
    es_check(length(fx) == 1 && fx > 0 && length(unique(cur[need])) == 1,
             "A numeric `fx` must be one positive rate for one local currency.",
             fix = "With several currencies, pass a data frame with `date`, `currency` and `rate`.")
    raw <- rep(fx, sum(need))
  } else {
    check_data_frame(fx, "fx")
    check_columns(fx, c(date = "date", rate = "rate"), "fx")
    check_numeric_col(fx$rate, "rate", "fx")
    fx_cur <- if ("currency" %in% names(fx)) as.character(fx$currency) else {
      es_check(length(unique(cur[need])) == 1,
               "`fx` has no `currency` column but market values are in several currencies.",
               fix = "Add a `currency` column to `fx`.")
      rep(unique(cur[need]), nrow(fx))
    }
    raw <- last_on_or_before(cur[need], value_date[need], fx_cur,
                             as_date_strict(fx$date, "date", "fx"), fx$rate)
    es_check(!anyNA(raw), sprintf("No exchange rate on or before the market-value date for %s.",
                                  fmt_vec(unique(paste(cur[need][is.na(raw)],
                                                       value_date[need][is.na(raw)])))),
             fix = "Extend `fx` back to the earliest market-value date.")
  }
  rate[need] <- if (quote == "local_per_target") 1 / raw else raw
  rate
}

deflate_factor <- function(deflator, base_date, value_date) {
  check_data_frame(deflator, "deflator")
  check_columns(deflator, c(date = "date", index = "index"), "deflator")
  dd <- as_date_strict(deflator$date, "date", "deflator")
  check_numeric_col(deflator$index, "index", "deflator")
  idx <- deflator$index
  base_date <- if (is.null(base_date)) max(dd) else as_date_strict(base_date, "base_date", "base_date")
  one <- rep("all", length(dd))
  i_t <- last_on_or_before(rep("all", length(value_date)), value_date, one, dd, idx)
  i_b <- last_on_or_before("all", base_date, one, dd, idx)
  es_check(!anyNA(i_t) && !is.na(i_b), "The price index does not cover every market-value date.",
           fix = "Extend `deflator` back to the earliest market-value date.")
  structure(i_b / i_t, base_date = base_date)
}

# Totals and means with clustered standard errors, and t or percentile
# bootstrap intervals (clusters resampled whole).
value_summary <- function(v, mcap, ar, cl, B, level, trim, ci) {
  n <- length(v)
  groups <- split(seq_len(n), cl)
  G <- length(groups)
  se_mean <- if (G > 1) {
    s <- vapply(groups, function(ix) sum(v[ix] - mean(v)), 0)
    sqrt(G / (G - 1) * sum(s^2)) / n
  } else NA_real_
  a <- (1 - level) / 2
  lim <- if (G < 2) matrix(NA_real_, 2, 2) else if (ci == "t") {
    h <- stats::qt(1 - a, G - 1) * se_mean
    rbind(n * (mean(v) + c(-h, h)), mean(v) + c(-h, h))
  } else {
    draws <- replicate(B, {
      ix <- unlist(groups[sample.int(G, G, replace = TRUE)], use.names = FALSE)
      c(sum(v[ix]), mean(v[ix]))
    })
    t(apply(draws, 1, stats::quantile, probs = c(a, 1 - a), names = FALSE))
  }
  top <- sort(abs(v), decreasing = TRUE)
  data.frame(n = n, n_clusters = G,
             total = sum(v), total_se = n * se_mean, total_low = lim[1, 1], total_high = lim[1, 2],
             mean = mean(v), mean_se = se_mean, mean_low = lim[2, 1], mean_high = lim[2, 2],
             median = stats::median(v), trimmed_mean = mean(v, trim = trim),
             share_positive = mean(v > 0),
             top5_share = if (sum(top) > 0) sum(utils::head(top, 5)) / sum(top) else NA_real_,
             ew_return = mean(ar), vw_return = sum(v) / sum(mcap), total_mcap = sum(mcap),
             stringsAsFactors = FALSE)
}

# 1234567 -> "1.23M"
fmt_money <- function(x, digits = 3) {
  s <- c(1, 1e3, 1e6, 1e9, 1e12)
  k <- pmax(1, findInterval(abs(x), s))
  ifelse(is.na(x), "NA", paste0(formatC(x / s[k], digits = digits, format = "fg"),
                                c("", "K", "M", "B", "T")[k]))
}

#' @export
print.es_value <- function(x, ...) {
  s <- x$settings
  cat(sprintf("<es_value> %s%s x market value on day %d, in %s%s\n", toupper(s$measure),
              window_label(s$window), s$mcap_day, if (is.na(s$unit)) "local units" else s$unit,
              if (is.null(s$base_date)) "" else sprintf(" at %s prices", format(s$base_date))))
  m <- x$summary
  print(data.frame(group = m$group, n = m$n, total = fmt_money(m$total),
                   ci = sprintf("[%s, %s]", fmt_money(m$total_low), fmt_money(m$total_high)),
                   mean = fmt_money(m$mean), median = fmt_money(m$median),
                   top5 = sprintf("%.0f%%", 100 * m$top5_share),
                   ew_ar = sprintf("%.2f%%", 100 * m$ew_return),
                   vw_ar = sprintf("%.2f%%", 100 * m$vw_return)),
        row.names = FALSE, right = FALSE)
  cat(if (s$ci == "t") sprintf("  %.0f%% t intervals, standard errors clustered by %s.\n",
                               100 * s$level, s$cluster)
      else sprintf("  %.0f%% percentile bootstrap intervals, %d draws, resampling %ss.\n",
                   100 * s$level, s$n_boot, s$cluster))
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_value <- function(x, ...) {
  m <- x$summary
  long <- do.call(rbind, lapply(c("total", "mean"), function(t) {
    data.frame(group = m$group, term = t, estimate = m[[t]], std_error = m[[paste0(t, "_se")]],
               conf_low = m[[paste0(t, "_low")]], conf_high = m[[paste0(t, "_high")]],
               n = m$n, n_clusters = m$n_clusters, stringsAsFactors = FALSE)
  }))
  long$statistic <- long$estimate / long$std_error
  long$p_value <- 2 * stats::pt(-abs(long$statistic), df = pmax(long$n_clusters - 1, 1))
  long$unit <- x$settings$unit
  long <- long[order(match(long$group, m$group)), c("group", "term", "estimate", "std_error",
                                                    "statistic", "p_value", "conf_low",
                                                    "conf_high", "n", "n_clusters", "unit")]
  tibble::as_tibble(long)
}

#' @rdname es_tidiers
#' @exportS3Method generics::glance
glance.es_value <- function(x, ...) x$summary

#' @rdname es_autoplot
#' @exportS3Method ggplot2::autoplot
autoplot.es_value <- function(object, ...) {
  e <- object$events[!is.na(object$events$value), , drop = FALSE]
  grp <- if (is.null(object$settings$by)) rep("All", nrow(e)) else as.character(e[[object$settings$by]])
  d <- do.call(rbind, lapply(split(e$value, grp), function(v) {
    v <- v[order(-abs(v))]
    data.frame(rank = seq_along(v), cumulative = cumsum(v))
  }))
  d$group <- rep(names(split(e$value, grp)), lengths(split(e$value, grp)))
  ggplot2::ggplot(d, ggplot2::aes(.data$rank, .data$cumulative)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
    ggplot2::geom_step(colour = "#4C72B0", linewidth = 0.8) +
    ggplot2::facet_wrap(~group, scales = "free") +
    ggplot2::scale_y_continuous(labels = function(y) fmt_money(y)) +
    ggplot2::labs(x = "Events, largest absolute value first",
                  y = sprintf("Cumulative value (%s)",
                              if (is.na(object$settings$unit)) "local units" else object$settings$unit),
                  title = "How much of the total comes from the largest events") +
    ggplot2::theme_minimal(base_size = 11)
}
