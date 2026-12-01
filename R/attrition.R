#' Sample attrition table
#'
#' Counts how many events each screen removed, in the order the rules run, for the
#' "sample construction" table most papers report: events
#' in the input, each drop reason (firm not found, non-trading date,
#' overlap, insufficient estimation data, thin trading, missing event-window
#' returns, model could not be fitted), and the final sample.
#'
#' @param x An `es_data`, `es_fit`, `event_study` or `es_compare` object.
#' @return A tibble with `step`, `n_dropped` and `n_remaining`.
#' @family reporting
#' @export
#' @examples
#' d <- es_data(sim_returns, sim_events, market = "mkt", max_zero_returns = 0.01)
#' es_attrition(d)
es_attrition <- function(x) {
  ev <- if (inherits(x, "event_study")) x$fit$events else if (inherits(x, "es_compare")) x$events else
    if (inherits(x, c("es_data", "es_fit"))) x$events else NULL
  es_check(!is.null(ev), "`x` must be an es_data, es_fit, event_study or es_compare object.")
  why <- sub(" \\(.*$", "", ev$reason[ev$status == "dropped"])
  # Order reasons as the rules run: es_data() screens, then es_fit(), then comparisons
  rules <- c("firm not found", "event date outside", "event date is not", "overlap",
             "insufficient estimation data", "thin trading", "missing event-window returns",
             "model fit failed", "zero or undefined", "not fitted by every")
  r <- unique(why)
  pos <- vapply(r, function(z) c(which(startsWith(z, rules)), length(rules) + 1)[1], 1)
  tab <- table(factor(why, levels = r[order(pos)]))
  n <- nrow(ev)
  k <- as.integer(tab)
  tibble::tibble(step = c("Events in input", if (length(k)) paste("Dropped:", names(tab)), "Final sample"),
                 n_dropped = c(NA, k, NA),
                 n_remaining = c(n, n - cumsum(k), sum(ev$status == "ok")))
}
