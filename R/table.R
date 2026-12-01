#' Publication table of event-study results
#'
#' Turns test results into the wide table found in most event-study papers:
#' one row per window (and model), with the number of events, the mean
#' (CAAR or mean BHAR), the median, the share of positive values and one
#' column per test statistic, starred by significance.
#'
#' Output formats use packages in Suggests only: `"markdown"`, `"latex"`
#' and `"html"` call `knitr::kable()` (LaTeX with `booktabs`), `"gt"`
#' returns a `gt` table. The notes (star legend, alternative, N) are added
#' below the table.
#'
#' @param x An [es_compare()] result, an [event_study()], or a tibble from
#'   [es_test()] (optionally with a `model` column).
#' @param test Tests to show as columns, in order. Default: all in `x`.
#' @param stat What each test cell shows: `"statistic"` (default, with
#'   stars), `"p_value"`, or `"both"` (`"3.14*** (0.002)"`).
#' @param digits Decimal places.
#' @param percent Show the mean and median in percent? Default `TRUE`.
#' @param format `"data.frame"` (default), `"markdown"`, `"latex"`,
#'   `"html"` or `"gt"`.
#' @param caption Optional table caption.
#'
#' @return A data frame of class `es_table` (formatted character columns,
#'   notes in `attr(, "notes")`), a `knitr_kable` object, or a `gt_tbl`.
#' @family reporting
#' @export
#' @examples
#' fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
#' tt <- es_test(fit, test = c("t", "bmp", "corrado"), window = es_windows(fit))
#' es_table(tt)
#' es_table(tt, stat = "both", format = "markdown")
#' cat(es_table(tt, format = "latex", caption = "Announcement returns"))
es_table <- function(x, test = NULL, stat = c("statistic", "p_value", "both"),
                     digits = 3, percent = TRUE,
                     format = c("data.frame", "markdown", "latex", "html", "gt"),
                     caption = NULL) {
  stat <- match_choice(stat, c("statistic", "p_value", "both"), "stat")
  format <- match_choice(format, c("data.frame", "markdown", "latex", "html", "gt"), "format")
  r <- if (inherits(x, "es_compare")) x$results else if (inherits(x, "event_study")) x$tests else x
  es_check(is.data.frame(r) && all(c("test", "window", "n", "estimate", "statistic", "p_value") %in% names(r)),
           "`x` must be an es_compare, an event_study or an es_test() result.",
           fix = "Pass the output of es_compare() or es_test().")
  test <- test %||% unique(r$test)
  es_check(all(test %in% r$test), sprintf("Test%s %s not in `x`.", plural(sum(!test %in% r$test)),
                                          fmt_vec(setdiff(test, r$test))),
           fix = sprintf("Choose from %s.", fmt_vec(unique(r$test))))
  r <- as.data.frame(r[r$test %in% test, , drop = FALSE])
  if (!"model" %in% names(r)) r$model <- ""
  key <- paste(r$model, r$window, sep = "\r")
  keys <- unique(key)
  first <- r[match(keys, key), , drop = FALSE]

  num <- function(v, d = digits) formatC(v, format = "f", digits = d)
  scale <- if (percent) 100 else 1
  what <- if (identical(first$measure[1], "bhar")) "Mean BHAR" else "CAAR"
  pct <- if (percent) " (%)" else ""
  out <- data.frame(Model = first$model, Window = first$window, N = first$n,
                    stringsAsFactors = FALSE, check.names = FALSE)
  out[[paste0(what, pct)]] <- num(scale * first$estimate)
  if ("median" %in% names(first)) out[[paste0("Median", pct)]] <- num(scale * first$median)
  if ("pct_positive" %in% names(first)) out[["% positive"]] <- num(100 * first$pct_positive, 1)
  for (tn in test) {
    rr <- r[r$test == tn, , drop = FALSE][match(keys, key[r$test == tn]), , drop = FALSE]
    s <- paste0(num(rr$statistic, 2), rr$stars)
    p <- format_p(rr$p_value)
    out[[test_header(tn, rr$distribution[1])]] <- switch(stat, statistic = s, p_value = p,
                                                         both = sprintf("%s (%s)", s, p))
  }
  if (all(!nzchar(out$Model))) out$Model <- NULL
  notes <- sprintf("N = number of events. %s%s Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (%s).",
                   if (stat == "p_value") "Cells are p-values." else "Cells are test statistics",
                   if (stat == "both") ", p-values in parentheses." else if (stat == "statistic") "." else "",
                   gsub(".", "-", r$alternative[1] %||% "two.sided", fixed = TRUE))
  render_table(structure(out, class = c("es_table", "data.frame"), notes = notes),
               format, caption)
}

test_header <- function(name, distribution) {
  short <- c(t = "t", crude = "Crude t", patell = "Patell z", bmp = "BMP t", kp = "KP t",
             corrado = "Corrado z", sign = "Sign z", gen_sign = "Gen. sign z", grank = "GRANK t",
             skew_adj_t = "Skew-adj. t", cluster = "Clustered t")
  if (name %in% names(short)) return(short[[name]])
  paste(name, if (identical(distribution, "t")) "t" else "z")
}

format_p <- function(p) ifelse(is.na(p), "NA", ifelse(p < 0.001, "<0.001", sprintf("%.3f", p)))

render_table <- function(tab, format, caption) {
  if (format == "data.frame") {
    attr(tab, "caption") <- caption
    return(tab)
  }
  notes <- attr(tab, "notes")
  df <- as.data.frame(unclass(tab), stringsAsFactors = FALSE, check.names = FALSE)
  if (format == "gt") {
    es_check(requireNamespace("gt", quietly = TRUE), "`format = \"gt\"` needs the gt package.",
             type = "dependency", fix = "install.packages(\"gt\")")
    g <- gt::tab_source_note(gt::gt(df), notes)
    return(if (is.null(caption)) g else gt::tab_header(g, title = caption))
  }
  es_check(requireNamespace("knitr", quietly = TRUE),
           sprintf("`format = \"%s\"` needs the knitr package.", format),
           type = "dependency", fix = "install.packages(\"knitr\")")
  align <- ifelse(names(df) %in% c("Model", "Window"), "l", "r")
  k <- if (format == "latex") {
    knitr::kable(df, format = "latex", booktabs = TRUE, caption = caption, align = align)
  } else {
    knitr::kable(df, format = if (format == "markdown") "pipe" else "html",
                 caption = caption, align = align)
  }
  note <- switch(format, latex = sprintf("\\par\\footnotesize %s", notes),
                 markdown = c("", notes), html = sprintf("<p><small>%s</small></p>", notes))
  structure(c(k, note), format = attr(k, "format"), class = "knitr_kable")
}

#' @export
print.es_table <- function(x, ...) {
  if (!is.null(attr(x, "caption"))) cat(attr(x, "caption"), "\n")
  print(structure(as.data.frame(unclass(x), check.names = FALSE), notes = NULL, caption = NULL),
        row.names = FALSE, right = FALSE)
  cat(attr(x, "notes"), "\n")
  invisible(x)
}
