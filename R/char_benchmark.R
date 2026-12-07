#' Characteristic-based benchmark returns
#'
#' `r lifecycle::badge("experimental")`
#'
#' Long-horizon abnormal returns against the characteristic-based benchmark
#' of Bessembinder, Cooper and Zhang (2019). `es_char_benchmark()` estimates
#' the expected return of every firm and month of a monthly panel.
#' `es_model_char()` is the same benchmark as an expected-return model for
#' [es_fit()], so [es_car()], [es_bhar()], [es_test()], `tidy()` and
#' `autoplot()` work on the result.
#'
#' @section Method:
#' Each month \eqn{t}, the returns of all stocks are regressed on their
#' characteristics at the end of month \eqn{t-1}, with an intercept. The
#' intercept and slopes are averaged over months \eqn{t - } `width` to
#' \eqn{t-1}, and the expected return is
#' \deqn{E[R_{it}] = \bar b_{0t} + \bar b_t' X_{i,t-1},}
#' which uses only information available before month \eqn{t}. Each month,
#' characteristics are winsorized at the `winsorize` tails and, with
#' `standardize = TRUE`, scaled to mean zero and unit variance; the tail
#' percentiles, mean and standard deviation come from the firms with every
#' characteristic that month. Regressions use those firms. When predicting,
#' a missing characteristic is set to its cross-sectional mean
#' (`impute = TRUE`); a firm-month without any characteristic has no
#' benchmark. Months with no more firms than coefficients are skipped.
#'
#' Bessembinder, Cooper and Zhang (2019) use five characteristics (their
#' C5): log market capitalisation, log book-to-market, the return over
#' months \eqn{t-12} to \eqn{t-2}, return on assets and asset growth, each
#' winsorized at 1% and 99% and standardized monthly, with slopes averaged
#' over 120 months. Build these columns yourself; the functions take any
#' characteristics.
#'
#' Abnormal returns are actual minus expected returns on one scale
#' (`return_type`, or the scale of [es_data()]): log returns against
#' expected log returns, the scale implicit in buy-and-hold returns, or
#' simple returns against expected simple returns, the scale of
#' calendar-time portfolios. Bessembinder, Cooper and Zhang (2019) show
#' that the two can disagree when event firms are more or less volatile
#' than other stocks, and that comparing one scale with the other produces
#' spurious abnormal returns.
#'
#' @section Matched firms:
#' With `n_match`, the benchmark of an event firm in month \eqn{t} is the
#' mean return of the `n_match` firms whose expected return that month is
#' closest to its own (Bessembinder, Cooper and Zhang use 1 and 10). Firms
#' are re-matched every month. Candidates are the firms of `returns` with a
#' return and an expected return that month, except the event firm and any
#' firm with an event of its own between the start of this event's
#' estimation window and the end of its event window. If fewer than
#' `n_match` candidates remain, the benchmark averages those there are.
#' Unexpected returns common to event and matched firms cancel, which
#' tightens the standard errors.
#'
#' @section Long-run tests:
#' Bessembinder, Cooper and Zhang (2019) test the mean monthly abnormal
#' return over the 36 or 60 months after the event, in two ways, both in
#' [es_test()]: `test = "pooled"` weights every event-month equally, with
#' standard errors clustered by calendar month (Petersen 2009);
#' `test = "fama_macbeth"` averages the abnormal returns of event firms
#' within each calendar month and weights months equally (Fama and MacBeth
#' 1973). Their `estimate` is the mean monthly abnormal return. Holding
#' period measures come from [es_car()] (the sum of monthly abnormal
#' returns) and [es_bhar()] (\eqn{\prod_t (1+R_{it}) - \prod_t
#' (1+E[R_{it}])}). The cross-sectional tests of [es_test()] apply to them
#' too, but treat events as independent; when events cluster in calendar
#' time, prefer the two tests above or [es_calendar_time()].
#'
#' @section Data for es_model_char():
#' [es_data()] must use the calendar layout with monthly returns of all
#' stocks, event firms and others, since every stock enters the monthly
#' regressions; event and estimation windows then count months. Nothing is
#' estimated per event: the estimation window only gives each event's
#' residual standard deviation for the standardised tests (Patell, BMP,
#' KP), so lower `min_estimation` from its daily default. The fitted
#' benchmark is kept in `fit$model$benchmark`.
#'
#' @section Standardizing characteristics:
#' Within a month, standardizing is an affine map, so each monthly
#' regression fits the same values either way. The choice matters through
#' the average across months: standardized slopes are premia per
#' cross-sectional standard deviation of a characteristic, raw slopes
#' premia per unit. Bessembinder, Cooper and Zhang (2019) standardize so
#' that slopes are comparable across characteristics and months. Kolari,
#' Pynnonen and Tuncez (2022) argue, for the same normalisation in
#' Bessembinder and Zhang (2013), that when returns are linear in the raw
#' characteristics the monthly transformation distorts the slopes and
#' inflates standard errors, so that economically large abnormal returns
#' can look insignificant. Bessembinder and Zhang (2022) reply that
#' characteristics are heavily skewed, so the true relation is unlikely to
#' be linear in raw values. The two settings agree when the cross-sectional
#' mean and dispersion of each characteristic are stable over time and
#' differ when they drift (firm size, for one, grows over decades), so
#' reporting both (`standardize = FALSE` keeps winsorized raw values) is a
#' cheap robustness check.
#'
#' @section Deviations from the paper:
#' The paper's characteristic data start ten years before its first event,
#' so every benchmark averages a full 120 months; `min_months` below
#' `width` lets shorter histories through. The paper truncates a firm's
#' post-event window at delisting or at its next event of the same type;
#' here missing months follow `max_missing_event` and overlapping events
#' are flagged by [es_data()]. The per-event residual standard deviation
#' (for standardised tests) is an addition; the paper's tests do not use
#' it. Imputing missing characteristics follows the paper's working-paper
#' version (Bessembinder, Cooper and Zhang 2015, footnote 8).
#'
#' @param data Firm-month panel with the `firm`, `date` and `ret` columns
#'   and the characteristic columns `vars`, one row per firm and month.
#' @param chars For `es_model_char()`: data frame with columns `firm`,
#'   `date` and the `vars`, the characteristics observed in month `date`.
#'   Firms and months are matched to the returns of [es_data()].
#' @param vars Characteristic columns.
#' @param firm,date,ret Column names of the firm identifier, the date (any
#'   day of the month) and the simple monthly return.
#' @param n_match For `es_model_char()`: `NULL` (default) benchmarks each
#'   event firm against its own expected return; a number benchmarks it
#'   against the mean return of that many firms with the closest expected
#'   return each month (see "Matched firms").
#' @param width Months over which the monthly intercepts and slopes are
#'   averaged. Default 120.
#' @param min_months Fewest monthly regressions within `width` for a
#'   benchmark. Default `width`, as in the paper.
#' @param winsorize Tail proportion(s) at which characteristics are
#'   winsorized each month: one number for both tails or `c(lower, upper)`;
#'   `NULL` for none. Default 0.01 (1st and 99th percentiles).
#' @param standardize Scale characteristics each month to mean zero and
#'   unit variance? Default `TRUE`, as in the paper; see "Standardizing
#'   characteristics".
#' @param lag Months between the characteristics and the return they
#'   predict. Default 1: characteristics dated month \eqn{t-1} predict the
#'   return of month \eqn{t}. Use 0 if the characteristic columns are
#'   already lagged.
#' @param impute When predicting, set a missing characteristic to its
#'   cross-sectional mean that month? Default `TRUE`, as in the paper.
#'   Regressions always use firms with every characteristic.
#' @param return_type `"simple"` (default) or `"log"`: the scale of returns
#'   and expected returns. `es_model_char()` uses the scale of [es_data()].
#'
#' @return `es_char_benchmark()`: an object of class `es_char_benchmark`, a
#'   list with
#'   \describe{
#'     \item{expected}{tibble with one row per row of `data`: `firm`,
#'       `date`, `ret` (on the `return_type` scale) and `expected`.}
#'     \item{coef}{tibble with one row per month: `date`, `n_firms` and the
#'       month's cross-sectional `intercept` and slopes (`NA` if skipped).}
#'     \item{rolling}{tibble with one row per month: `date`, `n_months` (the
#'       regressions averaged) and the averaged `intercept` and slopes that
#'       give that month's expected returns.}
#'     \item{spec}{the settings.}
#'   }
#'   `tidy()` returns the time-series mean of the monthly intercept and
#'   slopes with Fama-MacBeth standard errors.
#'
#'   `es_model_char()`: an `es_model` object for [es_fit()].
#'
#' @references
#' Bessembinder, H., Cooper, M. J., & Zhang, F. (2015). Characteristic-based
#' expected returns and corporate events. Working paper, University of Utah.
#'
#' Bessembinder, H., Cooper, M. J., & Zhang, F. (2019). Characteristic-based
#' benchmark returns and corporate events. *Review of Financial Studies*,
#' 32(1), 75-125. \doi{10.1093/rfs/hhy037}
#'
#' Bessembinder, H., & Zhang, F. (2013). Firm characteristics and long-run
#' stock returns after corporate events. *Journal of Financial Economics*,
#' 109(1), 83-102. \doi{10.1016/j.jfineco.2013.02.009}
#'
#' Bessembinder, H., & Zhang, F. (2022). Long run stock returns after
#' corporate events revisited. *Critical Finance Review*, 11(1), 169-183.
#' \doi{10.1561/104.00000070}
#'
#' Fama, E. F., & MacBeth, J. D. (1973). Risk, return, and equilibrium:
#' Empirical tests. *Journal of Political Economy*, 81(3), 607-636.
#'
#' Kolari, J. W., Pynnonen, S., & Tuncez, A. M. (2022). On long-run stock
#' returns after corporate events. *Critical Finance Review*, 11(1),
#' 117-167. \doi{10.1561/104.00000049}
#'
#' Petersen, M. A. (2009). Estimating standard errors in finance panel data
#' sets: Comparing approaches. *Review of Financial Studies*, 22(1),
#' 435-480.
#'
#' @seealso [es_calendar_time()], [es_match_controls()],
#'   [es_pseudo_portfolio()] for other long-horizon designs.
#' @family models
#' @export
#' @examples
#' # 120 firms over 72 months; returns load on last month's characteristics
#' set.seed(1)
#' n <- 120
#' months <- seq(as.Date("2010-02-01"), by = "month", length.out = 72) - 1
#' panel <- expand.grid(firm = sprintf("F%03d", 1:n), date = months, stringsAsFactors = FALSE)
#' panel$size <- rnorm(nrow(panel))
#' panel$bm <- rnorm(nrow(panel))
#' last_month <- function(v) c(rep(NA, n), head(v, -n))
#' panel$ret <- 0.01 - 0.004 * last_month(panel$size) + 0.006 * last_month(panel$bm) +
#'   rep(rnorm(72, 0, 0.04), each = n) + rnorm(nrow(panel), 0, 0.08)
#'
#' bench <- es_char_benchmark(panel, vars = c("size", "bm"), width = 36, min_months = 24)
#' bench
#' tidy(bench)
#'
#' # 40 events without any effect, 12 months after each
#' events <- data.frame(
#'   firm = sample(unique(panel$firm), 40),
#'   event_date = sample(months[40:55], 40, TRUE)
#' )
#' d <- es_data(panel[c("firm", "date", "ret")], events,
#'   estimation_window = c(-12, -1), event_window = c(0, 12), min_estimation = 10, quiet = TRUE
#' )
#' fit <- es_fit(d, model = es_model_char(panel, vars = c("size", "bm"), width = 36, min_months = 24))
#' es_test(fit, test = c("pooled", "fama_macbeth", "t"), window = c(1, 12))
#' head(es_bhar(fit, window = c(1, 12)))
#'
#' # benchmark: the ten firms with the closest expected return each month
#' fit10 <- es_fit(d, model = es_model_char(panel,
#'   vars = c("size", "bm"), n_match = 10, width = 36, min_months = 24
#' ))
#' es_test(fit10, test = c("pooled", "fama_macbeth"), window = c(1, 12))
es_char_benchmark <- function(data, vars, firm = "firm", date = "date", ret = "ret",
                              width = 120L, min_months = width, winsorize = 0.01,
                              standardize = TRUE, lag = 1L, impute = TRUE,
                              return_type = c("simple", "log")) {
  quote_columns(c("vars", "firm", "date", "ret"), list(data))
  check_data_frame(data, "data")
  for (a in c("firm", "date", "ret")) check_string(get(a), a)
  check_char_vars(vars)
  check_columns(data, c(firm = firm, date = date, ret = ret, arg_cols(vars, "vars")), "data")
  return_type <- match_choice(return_type, c("simple", "log"), "return_type")
  s <- char_settings(width, min_months, winsorize, standardize, lag, impute)
  r <- data[[ret]]
  check_numeric_col(r, ret, "ret")
  check_return_scale(r, ret, "ret")
  d <- as_date_strict(data[[date]], date, "date")
  es_check(!anyNA(d) && !anyNA(data[[firm]]), "`data` has rows with a missing firm or date.",
    type = "missing_value", fix = "Remove those rows first."
  )
  char_benchmark(
    as.character(data[[firm]]), d, if (return_type == "log") log1p(r) else r,
    char_matrix(data, vars), s, return_type
  )
}

#' @rdname es_char_benchmark
#' @export
es_model_char <- function(chars, vars, n_match = NULL, width = 120L, min_months = width,
                          winsorize = 0.01, standardize = TRUE, lag = 1L, impute = TRUE) {
  quote_columns("vars", list(chars))
  check_data_frame(chars, "chars")
  check_char_vars(vars)
  check_columns(chars, c(firm = "firm", date = "date", arg_cols(vars, "vars")), "chars")
  s <- char_settings(width, min_months, winsorize, standardize, lag, impute)
  if (!is.null(n_match)) n_match <- check_count(n_match, "n_match", min = 1)
  X <- char_matrix(chars, vars)
  cd <- as_date_strict(chars$date, "date", "chars")
  cf <- as.character(chars$firm)
  es_check(!anyNA(cd) && !anyNA(cf), "`chars` has rows with a missing firm or date.",
    type = "missing_value", fix = "Remove those rows first."
  )
  unprepared <- function(...) {
    es_abort("Model `char` needs the cross-section of returns; use it through es_fit().",
      type = "model", fix = "Call es_fit(es_data(...), model = es_model_char(...))."
    )
  }
  m <- es_model("char",
    fit = unprepared, predict = unprepared,
    label = if (is.null(n_match)) {
      "Characteristic-based expected return"
    } else {
      sprintf("Characteristic-matched firms (%d)", n_match)
    },
    reference = "Bessembinder, Cooper and Zhang (2019)"
  )
  # es_fit() calls prepare(x) once: the benchmark needs every stock's returns.
  m$prepare <- function(x) {
    es_check(identical(x$spec$layout, "calendar") && !is.null(x$returns),
      "The characteristic benchmark needs calendar dates and the full return history.",
      type = "model", fix = "Use the calendar layout of es_data() with the monthly returns of all stocks."
    )
    es_check(!anyDuplicated(month_index(x$calendar)),
      "The characteristic benchmark needs monthly returns, but the calendar has several dates in a month.",
      type = "model", fix = "Aggregate returns to one per firm and month before es_data()."
    )
    r <- x$returns
    firms <- unique(c(r$firm, cf))
    kr <- char_key(match(r$firm, firms), month_index(r$date))
    kc <- char_key(match(cf, firms), month_index(cd))
    es_check(!anyDuplicated(kc), "`chars` has more than one row for some firm and month.",
      type = "duplicate", fix = "Keep one row per firm and month."
    )
    keys <- unique(c(kr, kc))
    ir <- match(keys, kr)
    ic <- match(keys, kc)
    dt <- r$date[ir]
    dt[is.na(ir)] <- cd[ic[is.na(ir)]]
    b <- char_benchmark(firms[keys %/% 1e5], dt, r$ret[ir], X[ic, , drop = FALSE], s, x$spec$return_type)
    es_check(any(!is.na(b$expected$expected)), "No firm-month has a characteristic-based expected return.",
      type = "model",
      fix = sprintf(
        "Check that `chars` covers the months of `returns`, or lower `min_months` (now %d).", s$min_months
      )
    )
    lookup <- function(data) {
      b$expected$expected[match(char_key(match(data$firm, firms), month_index(data$date)), keys)]
    }
    bench <- if (is.null(n_match)) lookup else char_matcher(x, b, lookup, n_match)
    m$fit <- function(data) {
      e <- data$ret - bench(data)
      es_check(sum(!is.na(e)) >= 2,
        "fewer than two estimation-window months with a characteristic benchmark",
        type = "model"
      )
      # nothing is estimated per event, as in the market-adjusted model
      list(coef = numeric(0), sigma = stats::sd(e, na.rm = TRUE), df = sum(!is.na(e)) - 1L, residuals = e)
    }
    m$predict <- function(fitted, newdata) bench(newdata)
    m$benchmark <- b
    m$prepare <- NULL
    m
  }
  m
}

# ---------------------------------------------------------------------------
# Internals

# Months since year 0, so returns and characteristics dated on any day of a
# month line up.
month_index <- function(d) {
  lt <- as.POSIXlt(d)
  (lt$year + 1900L) * 12L + lt$mon
}

# Numeric firm-month key; month indices stay far below 1e5.
char_key <- function(firm_id, month) firm_id * 1e5 + month

check_char_vars <- function(vars) {
  es_check(is.character(vars) && length(vars) > 0 && !anyNA(vars) && !anyDuplicated(vars),
    "`vars` must name one or more distinct characteristic columns.",
    fix = "Use e.g. `vars = c(\"log_size\", \"log_bm\", \"momentum\", \"roa\", \"asset_growth\")`."
  )
  clash <- intersect(vars, c("intercept", "date", "n_firms", "n_months"))
  es_check(!length(clash), sprintf("`vars` uses reserved name%s %s.", plural(length(clash)), fmt_vec(clash)),
    fix = "Rename those columns."
  )
}

char_settings <- function(width, min_months, winsorize, standardize, lag, impute) {
  width <- check_count(width, "width", min = 1)
  min_months <- check_count(min_months, "min_months", min = 1)
  es_check(min_months <= width, sprintf("`min_months` (%d) exceeds `width` (%d).", min_months, width),
    fix = sprintf("Use `min_months = %d` or a larger `width`.", width)
  )
  es_check(isTRUE(standardize) || isFALSE(standardize), "`standardize` must be TRUE or FALSE.")
  es_check(isTRUE(impute) || isFALSE(impute), "`impute` must be TRUE or FALSE.")
  list(
    width = width, min_months = min_months, winsorize = check_tails(winsorize, "winsorize"),
    standardize = standardize, lag = check_count(lag, "lag", min = 0), impute = impute
  )
}

char_matrix <- function(df, vars) {
  for (v in vars) check_numeric_col(df[[v]], v, "vars")
  matrix(as.numeric(unlist(df[vars], use.names = FALSE)), nrow(df), dimnames = list(NULL, vars))
}

# Fit the benchmark on firm-month vectors and wrap it as an es_char_benchmark.
char_benchmark <- function(firm, date, ret, X, s, return_type) {
  month <- month_index(date)
  fid <- match(firm, unique(firm))
  es_check(!anyDuplicated(char_key(fid, month)), "The panel has more than one row for some firm and month.",
    type = "duplicate", fix = "Keep one row per firm and month; aggregate daily returns to months first."
  )
  e <- char_engine(fid, month, ret, X, s)
  # one date per month (the earliest seen) labels the coefficient tables
  o <- order(month, date)
  first <- o[!duplicated(month[o])]
  at <- match(e$months, month[first])
  keep <- !is.na(at)
  tab <- function(count, M) {
    out <- data.frame(date = date[first][at[keep]], n = count[[1]][keep])
    names(out)[2] <- names(count)
    tibble::as_tibble(cbind(out, as.data.frame(M[keep, , drop = FALSE], optional = TRUE)))
  }
  structure(
    list(
      expected = tibble::tibble(firm = firm, date = date, ret = ret, expected = e$expected),
      coef = tab(list(n_firms = e$n_firms), e$coef),
      rolling = tab(list(n_months = e$n_months), e$rolling),
      spec = c(s, list(vars = colnames(X), return_type = return_type))
    ),
    class = "es_char_benchmark"
  )
}

# Monthly cross-sectional regressions of returns on lagged characteristics,
# slopes averaged over the previous `width` months, and expected returns.
char_engine <- function(fid, month, ret, X, s) {
  k <- ncol(X)
  tr <- char_transform(X, month, s)
  # characteristics of month t - lag predict the return of month t
  src <- match(char_key(fid, month - s$lag), char_key(fid, month))
  P <- tr$z[src, , drop = FALSE]
  months <- seq(min(month), max(month))
  use <- !is.na(ret) & stats::complete.cases(P)
  rows <- unname(split(which(use), factor(month[use], levels = months)))
  B <- t(vapply(rows, function(ix) {
    if (length(ix) <= k + 1) {
      return(rep(NA_real_, k + 1))
    }
    q <- qr(cbind(1, P[ix, , drop = FALSE]))
    if (q$rank < k + 1) rep(NA_real_, k + 1) else qr.coef(q, ret[ix])
  }, numeric(k + 1)))
  colnames(B) <- c("intercept", colnames(X))
  done <- !is.na(B[, 1])
  # mean of the estimated months t - width .. t - 1, from running sums
  cs <- rbind(0, apply(replace(B, is.na(B), 0), 2, cumsum))
  cn <- c(0, cumsum(done))
  g <- seq_along(months)
  lo <- pmax(g - s$width, 1)
  n_avg <- cn[g] - cn[lo]
  A <- (cs[g, , drop = FALSE] - cs[lo, , drop = FALSE]) / n_avg
  A[n_avg < s$min_months, ] <- NA
  Z <- P
  if (s$impute) Z[is.na(P)] <- tr$fill[src, , drop = FALSE][is.na(P)]
  Z[rowSums(!is.na(P)) == 0, ] <- NA
  Am <- A[month - months[1] + 1, , drop = FALSE]
  list(
    expected = Am[, 1] + rowSums(Am[, -1, drop = FALSE] * Z), months = months,
    coef = B, n_firms = lengths(rows), rolling = A, n_months = n_avg
  )
}

# Winsorize and standardize each month, with tails, mean and standard
# deviation from that month's firms with every characteristic. `fill` is the
# transformed cross-sectional mean, used to impute missing values.
char_transform <- function(X, month, s) {
  z <- X
  fill <- X
  fill[] <- NA_real_
  cc <- stats::complete.cases(X)
  for (ix in split(seq_len(nrow(X)), month)) {
    ref <- cc[ix]
    if (sum(ref) < 2) {
      z[ix, ] <- NA
      next
    }
    for (j in seq_len(ncol(X))) {
      v <- X[ix, j]
      if (!is.null(s$winsorize)) {
        q <- stats::quantile(v[ref], c(s$winsorize[1], 1 - s$winsorize[2]), names = FALSE)
        v <- pmin(pmax(v, q[1]), q[2])
      }
      mu <- mean(v[ref])
      if (s$standardize) {
        sdv <- stats::sd(v[ref])
        v <- if (sdv > 0) (v - mu) / sdv else NA_real_
        mu <- 0
      }
      z[ix, j] <- v
      fill[ix, j] <- mu
    }
  }
  list(z = z, fill = fill)
}

# Benchmark = mean return of the n firms with the closest expected return in
# the month, excluding the event firm and firms with events in its span.
char_matcher <- function(x, b, lookup, n_match) {
  ex <- b$expected
  ok <- !is.na(ex$ret) & !is.na(ex$expected)
  pools <- lapply(split(which(ok), month_index(ex$date[ok])), function(ix) ix[order(ex$expected[ix])])
  ev <- x$events[!is.na(x$events$trading_date), c("firm", "trading_date")]
  if (!is.null(x$exclude_events)) ev <- rbind(ev, x$exclude_events[c("firm", "trading_date")])
  span <- lapply(split(x$panel$date, x$panel$event_id), range, na.rm = TRUE)
  function(data) {
    d <- span[[data$event_id[1]]]
    ban <- unique(c(data$firm[1], ev$firm[ev$trading_date >= d[1] & ev$trading_date <= d[2]]))
    e <- lookup(data)
    mo <- as.character(month_index(data$date))
    # the n nearest eligible firms lie among the n + length(ban) nearest overall
    reach <- n_match + length(ban)
    vapply(seq_len(nrow(data)), function(i) {
      p <- pools[[mo[i]]]
      if (is.na(e[i]) || is.null(p)) {
        return(NA_real_)
      }
      pos <- findInterval(e[i], ex$expected[p])
      cand <- p[seq(max(1, pos - reach + 1), min(length(p), pos + reach))]
      cand <- cand[!ex$firm[cand] %in% ban]
      if (!length(cand)) {
        return(NA_real_)
      }
      near <- cand[order(abs(ex$expected[cand] - e[i]))]
      mean(ex$ret[near[seq_len(min(n_match, length(near)))]])
    }, 0)
  }
}

#' @export
print.es_char_benchmark <- function(x, ...) {
  s <- x$spec
  cat(sprintf(
    "<es_char_benchmark> %d characteristic%s (%s), %s returns\n", length(s$vars),
    plural(length(s$vars)), if (s$standardize) "standardized" else "raw", s$return_type
  ))
  cat(sprintf(
    "  %d monthly regressions; slopes averaged over %d months (min %d); characteristics lagged %d month%s\n",
    sum(!is.na(x$coef$intercept)), s$width, s$min_months, s$lag, plural(s$lag)
  ))
  cat(sprintf(
    "  Expected returns for %d of %d firm-months\n", sum(!is.na(x$expected$expected)),
    nrow(x$expected)
  ))
  invisible(x)
}

#' @rdname es_tidiers
#' @exportS3Method generics::tidy
tidy.es_char_benchmark <- function(x, conf.int = FALSE, conf.level = 0.95, ...) {
  B <- as.matrix(x$coef[c("intercept", x$spec$vars)])
  B <- B[stats::complete.cases(B), , drop = FALSE]
  n <- nrow(B)
  est <- colMeans(B)
  se <- apply(B, 2, stats::sd) / sqrt(n)
  as_broom(tibble::tibble(
    term = colnames(B), estimate = unname(est), std_error = unname(se),
    statistic = unname(est / se), df = n - 1, p_value = unname(2 * stats::pt(-abs(est / se), n - 1)),
    n_months = n
  ), conf.int, conf.level)
}
