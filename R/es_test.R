#' Test for abnormal returns
#'
#' Step three of the pipeline [es_data()] -> [es_fit()] -> `es_test()`.
#' Runs one or more test statistics (see [es_tests]) on cumulative
#' (`measure = "car"`) or buy-and-hold (`measure = "bhar"`) abnormal returns
#' over one or more windows.
#'
#' Which test? In short: report the cross-sectional `"t"` and `"bmp"` for
#' short windows; prefer `"kp"` when events cluster in calendar time;
#' add `"corrado"`, `"gen_sign"` or `"grank"` when returns are fat-tailed or
#' samples small; use `"skew_adj_t"` for BHARs. See
#' `vignette("complete-guide", package = "eventstudyfin")`, section 6.
#'
#' @param fit An `es_fit` object.
#' @param test Character vector of test names, an `es_test_method`, or a
#'   list mixing both. Default: [es_default_tests()] for the measure.
#' @param window A window `c(start, end)` inside the event window, or a list
#'   of windows. Default (`NULL`): `c(-1, 1)` for CARs, the conventional
#'   three-day announcement window; for BHARs the post-event part of the
#'   event window, as in [es_bhar()]. `"daily"` tests every day of the
#'   event window on its own (the AAR tests), `"cumulative"` every window
#'   from the start of the event window to each day (the CAAR path).
#' @param alternative `"two.sided"` (default), `"greater"` or `"less"`.
#' @param measure `"car"` (default) or `"bhar"`.
#' @param benchmark For `measure = "bhar"`: `"model"` or `"market"`; see
#'   [es_bhar()].
#' @param winsorize,trim Optional tail proportion(s) applied to the
#'   cross-section of CARs (or BHARs) in each window before testing: one
#'   number for both tails or `c(lower, upper)`. Winsorizing clips values
#'   to the percentiles (standardised CARs are recomputed from the clipped
#'   CARs); trimming drops the events. Tests that rank daily abnormal
#'   returns (`"corrado"`) are unaffected. Daily returns are winsorized in
#'   [es_data()] instead.
#' @param p_adjust Multiple-testing adjustment of the p-values across the
#'   windows of each test, any method of [stats::p.adjust()] (e.g. `"holm"`,
#'   `"BH"`). Default `"none"`. Adjusted values go to `p_adjusted`; `stars`
#'   then follow them.
#'
#' @return A tibble with one row per test and window: `test`, `window`, `n`,
#'   `estimate` (mean CAR or BHAR), `statistic`, `p_value`, `stars` (`*`
#'   p < 0.10, `**` p < 0.05, `***` p < 0.01), then `label`, `measure`,
#'   `window_start`, `window_end`, `df`, `distribution`, `alternative`,
#'   `median` (median CAR or BHAR) and `pct_positive` (share of events with
#'   a positive measure). See [es_compare()] and [es_table()] for
#'   comparison and publication tables.
#' @family pipeline
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' es_test(fit, window = c(-1, 1))
#' es_test(fit, test = c("bmp", "kp"), window = list(c(0, 0), c(-1, 1), c(-5, 5)))
#' es_test(fit, measure = "bhar", window = c(0, 10))
es_test <- function(fit, test = NULL, window = NULL,
                    alternative = c("two.sided", "greater", "less"),
                    measure = c("car", "bhar"), benchmark = c("model", "market"),
                    winsorize = NULL, trim = NULL, p_adjust = "none") {
  check_fit(fit)
  p_adjust <- match_choice(p_adjust, stats::p.adjust.methods, "p_adjust")
  es_check(is.null(winsorize) || is.null(trim), "Use `winsorize` or `trim`, not both.")
  winsorize <- check_tails(winsorize, "winsorize")
  trim <- check_tails(trim, "trim")
  alternative <- match_choice(alternative, c("two.sided", "greater", "less"), "alternative")
  measure <- match_choice(measure, c("car", "bhar"), "measure")
  benchmark <- match_choice(benchmark, c("model", "market"), "benchmark")
  test <- test %||% es_default_tests(measure)
  if (inherits(test, "es_test_method")) test <- list(test)
  tests <- lapply(as.list(test), resolve_test)
  for (tm in tests) {
    es_check(measure %in% tm$measures,
             sprintf("Test `%s` does not apply to measure `%s` (it supports: %s).",
                     tm$name, measure, paste(tm$measures, collapse = ", ")),
             type = "test",
             fix = sprintf("For %s use tests such as %s.", measure, fmt_vec(es_default_tests(measure))))
  }
  windows <- resolve_windows(window %||% default_window(fit$spec, measure), fit$spec)

  out <- do.call(rbind, lapply(windows, function(w) {
    tb <- if (measure == "car") car_table(fit, w) else es_bhar(fit, w, benchmark = benchmark)
    # Every test, and the reported estimate, uses the same events: those with
    # a defined measure (and, for CARs, a defined standardised CAR).
    tb <- clip_measure(tb, measure, winsorize, trim)
    values <- if (measure == "car") tb$car else tb$bhar
    usable <- !is.na(values) & (if (measure == "car") !is.na(tb$scar) else TRUE)
    ctx <- list(values = values[usable], table = tb[usable, , drop = FALSE], ar = fit$ar,
                window = w, measure = measure, fit = fit)
    do.call(rbind, lapply(tests, function(tm) {
      res <- run_test(tm, ctx)
      data.frame(test = tm$name, label = tm$label, measure = measure,
                 window = window_label(w), window_start = w[1], window_end = w[2],
                 n = as.integer(res$n %||% sum(usable)),
                 estimate = res$estimate %||% mean(ctx$values),
                 statistic = res$statistic, df = res$df %||% NA_real_,
                 distribution = res$distribution,
                 p_value = p_value(res$statistic, res$distribution, res$df %||% NA_real_, alternative),
                 alternative = alternative, median = stats::median(ctx$values),
                 pct_positive = mean(ctx$values > 0), stringsAsFactors = FALSE)
    }))
  }))
  # each test is one family across its windows
  if (p_adjust != "none") {
    out$p_adjusted <- stats::ave(out$p_value, out$test, FUN = function(p) stats::p.adjust(p, p_adjust))
  }
  out$stars <- sig_stars(out$p_adjusted %||% out$p_value)
  # key columns first so they show when the tibble is printed
  key <- intersect(c("test", "window", "n", "estimate", "statistic", "p_value", "p_adjusted", "stars"), names(out))
  tibble::as_tibble(out[c(key, setdiff(names(out), key))])
}

# A window, a list of windows, or "daily" / "cumulative" over the event window.
resolve_windows <- function(window, spec) {
  if (is.character(window)) {
    window <- match_choice(window, c("daily", "cumulative"), "window")
    ew <- spec$event_window
    days <- seq(ew[1], ew[2])
    window <- lapply(days, function(t) c(if (window == "daily") t else ew[1], t))
  }
  lapply(if (is.list(window)) window else list(window), check_sub_window, spec = spec)
}

# Winsorize or trim the cross-section of CARs/BHARs; SCAR follows the CAR.
clip_measure <- function(tb, measure, winsorize, trim) {
  if (is.null(winsorize %||% trim)) return(tb)
  col <- if (measure == "car") "car" else "bhar"
  tb[[col]] <- clip_tails(tb[[col]], winsorize, trim)
  if (measure == "car") tb$scar <- tb$car / tb$sd_car
  tb[!is.na(tb[[col]]), , drop = FALSE]
}

# Run a test function and check it returned a usable result.
run_test <- function(tm, ctx) {
  res <- tm$fn(ctx)
  es_check(is.list(res) && !is.null(res$statistic) && !is.null(res$distribution),
           sprintf("Test `%s` must return a list with `statistic` and `distribution`.", tm$name),
           type = "test", fix = "See ?es_test_method.")
  es_check(res$distribution %in% c("normal", "t"),
           sprintf("Test `%s` returned unknown distribution `%s`.", tm$name, res$distribution),
           type = "test", fix = "Use \"normal\" or \"t\" (with `df`).")
  es_check(res$distribution == "normal" || !is.null(res$df),
           sprintf("Test `%s` uses a t distribution but returned no `df`.", tm$name),
           type = "test", fix = "Return `df` along with the statistic.")
  res$statistic <- as.numeric(res$statistic)[1]
  res
}

# Default test window: the three-day announcement window c(-1, 1) for CARs
# (clipped to the event window); the post-event window for BHARs.
default_window <- function(spec, measure) {
  ew <- spec$event_window
  if (measure == "bhar") return(c(max(0L, ew[1]), ew[2]))
  w <- c(max(-1L, ew[1]), min(1L, ew[2]))
  if (w[1] > w[2]) ew else w
}
