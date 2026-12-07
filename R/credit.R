#' Spread and yield changes for bond and CDS event studies
#'
#' Turns levels of credit default swap spreads, bond yield spreads or yields
#' into changes between consecutive quotes, so the usual pipeline measures
#' abnormal changes instead of abnormal returns. Pass the changes to
#' [es_data()] as `ret`, and the change of a matching index (a CDS index, or
#' a rating and maturity benchmark) as the market:
#' `model = "market_adjusted"` then gives the abnormal spread change, the
#' firm's change minus the index's (Hull, Predescu and White 2004; Norden
#' and Weber 2004), and `es_car()` the cumulative abnormal change.
#'
#' * `change = "absolute"`: \eqn{S_t - S_{t-1}}, in decimals whatever the
#'   quote unit (25 basis points become 0.0025), so multiply by 10,000 to
#'   report basis points.
#' * `change = "relative"`: \eqn{S_t / S_{t-1} - 1}, which scales with the
#'   spread level and suits samples that mix safe and distressed names.
#'
#' A change runs from the previous quote of the same series, so a day
#' without a quote neither breaks the series nor counts as no change.
#' Changes add up over a window but do not compound, so use CARs, not
#' BHARs, and keep simple returns (`return_type = "simple"`). Spreads move
#' opposite to prices: bad news widens them.
#'
#' For bond *returns* instead (Bessembinder, Kahle, Maxwell and Xu 2009),
#' build them from dirty prices (clean price plus accrued interest) with
#' coupons as dividends, `es_returns_from_prices(price = "dirty", dividend =
#' "coupon")`, and benchmark each bond against its rating and maturity
#' portfolio with `es_data(market_by = )`.
#'
#' @param data Quotes in long format: firm-level spreads, or date-level index
#'   levels (`firm = NULL`).
#' @param cols Columns holding the levels; each gains a column
#'   `<col>_change`.
#' @param firm Firm column, or `NULL` when every row is a date of the same
#'   series.
#' @param date Date column.
#' @param unit Quote unit of absolute changes: `"bp"` (default),
#'   `"percent"` or `"decimal"`. Not used for relative changes.
#' @param change `"absolute"` (default) or `"relative"`.
#' @param level `r lifecycle::badge("deprecated")` Use `cols`.
#' @return `data` with the change columns.
#' @references
#' Bessembinder, H., Kahle, K. M., Maxwell, W. F., & Xu, D. (2009).
#' Measuring abnormal bond performance. *Review of Financial Studies*,
#' 22(10), 4219-4258.
#'
#' Hull, J., Predescu, M., & White, A. (2004). The relationship between
#' credit default swap spreads, bond yields, and credit rating
#' announcements. *Journal of Banking and Finance*, 28(11), 2789-2811.
#'
#' Norden, L., & Weber, M. (2004). Informational efficiency of credit
#' default swap and stock markets: The impact of credit rating
#' announcements. *Journal of Banking and Finance*, 28(11), 2813-2843.
#' @family data sources
#' @export
#' @examples
#' cds <- data.frame(firm = "A", date = as.Date("2024-03-01") + 0:3, spread = c(120, 125, NA, 150))
#' es_spread_changes(cds)
#' es_spread_changes(cds, change = "relative")
es_spread_changes <- function(data, cols = "spread", firm = "firm", date = "date",
                              unit = c("bp", "percent", "decimal"), change = c("absolute", "relative"),
                              level = deprecated()) {
  if (lifecycle::is_present(level)) {
    lifecycle::deprecate_warn("1.0.0", "es_spread_changes(level)", "es_spread_changes(cols)")
    cols <- level
  }
  unit <- match_choice(unit, c("bp", "percent", "decimal"), "unit")
  change <- match_choice(change, c("absolute", "relative"), "change")
  check_data_frame(data, "data")
  check_columns(
    data, stats::setNames(c(date, cols, firm), c("date", cols, if (!is.null(firm)) "firm")),
    "data"
  )
  d <- as.numeric(as_date_strict(data[[date]], date, "date"))
  series <- if (is.null(firm)) rep("", nrow(data)) else as.character(data[[firm]])
  scale <- c(bp = 1e-4, percent = 1e-2, decimal = 1)[[unit]]
  for (cl in cols) {
    v <- data[[cl]]
    check_numeric_col(v, cl, "level")
    es_check(change == "absolute" || all(is.na(v) | v > 0),
      sprintf("Relative changes need positive levels in `%s`.", cl),
      fix = "Use `change = \"absolute\"`, or drop non-positive quotes."
    )
    # previous quote of the same series, skipping days without one
    o <- order(series, d)
    o <- o[!is.na(v[o]) & !is.na(d[o])]
    prev <- rep(NA_real_, nrow(data))
    same <- c(FALSE, series[o][-1] == series[o][-length(o)])
    prev[o] <- ifelse(same, c(NA, v[o][-length(o)]), NA)
    es_check(!any(duplicated(paste(series[o], d[o]))),
      sprintf("`%s` has more than one quote per %s and date.", cl, if (is.null(firm)) "series" else "firm"),
      type = "duplicate", fix = "Keep one quote per firm and date."
    )
    data[[paste0(cl, "_change")]] <- if (change == "absolute") (v - prev) * scale else v / prev - 1
  }
  data
}
