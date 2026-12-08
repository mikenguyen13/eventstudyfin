#' Publication table of event-study results
#'
#' Turns results into the tables found in most event-study papers.
#'
#' * **Test results** ([es_compare()], [es_split()], [event_study()] or
#'   [es_test()] output): one row per window (and model or group), with the
#'   number of events, the mean (CAAR or mean BHAR), the median, the share
#'   of positive values and one column per test statistic, starred by
#'   significance.
#' * **Regressions** (an [es_cross_section()] or a list of them): one column
#'   per regression, each coefficient with stars and, below it in
#'   parentheses, its t statistic (`stat = "statistic"`), p-value or
#'   standard error (`stat = "std_error"`); then N and R-squared.
#'
#' Output formats use packages in Suggests only: `"markdown"`, `"latex"`
#' and `"html"` call `knitr::kable()` (LaTeX with `booktabs`), `"gt"`
#' returns a `gt` table. The notes (star legend, alternative, N) are added
#' below the table.
#'
#' @param x An [es_compare()], [es_split()] or [event_study()] result, a
#'   tibble from [es_test()] (optionally with a `model` or `group` column),
#'   an [es_cross_section()] or a (named) list of them.
#' @param test Tests to show as columns, in order. Default: all in `x`.
#' @param stat What each test cell shows: `"statistic"` (default, with
#'   stars), `"p_value"`, or `"both"` (`"3.14*** (0.002)"`). For
#'   regressions, what goes in parentheses: `"statistic"`, `"p_value"` or
#'   `"std_error"`.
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
#' es_table(list(
#'   OLS = es_cross_section(fit, car ~ size),
#'   WLS = es_cross_section(fit, car ~ size, weights = "wls")
#' ))
es_table <- function(x, test = NULL, stat = c("statistic", "p_value", "both", "std_error"),
                     digits = 3, percent = TRUE,
                     format = c("data.frame", "markdown", "latex", "html", "gt"),
                     caption = NULL) {
  stat <- match_choice(stat, c("statistic", "p_value", "both", "std_error"), "stat")
  format <- match_choice(format, c("data.frame", "markdown", "latex", "html", "gt"), "format")
  if (inherits(x, "es_cross_section")) x <- list(x)
  if (is.list(x) && !is.data.frame(x) && length(x) && all(vapply(x, inherits, NA, "es_cross_section"))) {
    return(render_table(regression_table(x, stat, digits), format, caption))
  }
  es_check(stat != "std_error", "`stat = \"std_error\"` is for regression tables.",
    fix = "Use \"statistic\", \"p_value\" or \"both\"."
  )
  r <- if (inherits(x, c("es_compare", "es_split"))) x$results else if (inherits(x, "event_study")) x$tests else x
  es_check(is.data.frame(r) && all(c("test", "window", "n", "estimate", "statistic", "p_value") %in% names(r)),
    "`x` must be an es_compare, es_split, event_study, es_cross_section or es_test() result.",
    fix = "Pass the output of es_compare(), es_split(), es_cross_section() or es_test()."
  )
  test <- test %||% unique(r$test)
  es_check(all(test %in% r$test), sprintf(
    "Test%s %s not in `x`.", plural(sum(!test %in% r$test)),
    fmt_vec(setdiff(test, r$test))
  ),
  fix = sprintf("Choose from %s.", fmt_vec(unique(r$test)))
  )
  r <- as.data.frame(r[r$test %in% test, , drop = FALSE])
  lab <- intersect(c("model", "group"), names(r))[1]
  r$.label <- if (is.na(lab)) "" else as.character(r[[lab]])
  key <- paste(r$.label, r$window, sep = "\r")
  keys <- unique(key)
  first <- r[match(keys, key), , drop = FALSE]

  num <- function(v, d = digits) formatC(v, format = "f", digits = d)
  scale <- if (percent) 100 else 1
  what <- if (identical(first$measure[1], "bhar")) "Mean BHAR" else "CAAR"
  pct <- if (percent) " (%)" else ""
  out <- data.frame(
    .label = first$.label, Window = first$window, N = first$n,
    stringsAsFactors = FALSE, check.names = FALSE
  )
  out[[paste0(what, pct)]] <- num(scale * first$estimate)
  if ("median" %in% names(first)) out[[paste0("Median", pct)]] <- num(scale * first$median)
  if ("pct_positive" %in% names(first)) out[["% positive"]] <- num(100 * first$pct_positive, 1)
  for (tn in test) {
    rr <- r[r$test == tn, , drop = FALSE][match(keys, key[r$test == tn]), , drop = FALSE]
    s <- paste0(num(rr$statistic, 2), rr$stars)
    p <- format_p(rr$p_value)
    out[[test_header(tn, rr$distribution[1])]] <- switch(stat,
      statistic = s,
      p_value = p,
      both = sprintf("%s (%s)", s, p)
    )
  }
  if (is.na(lab)) out$.label <- NULL else names(out)[1] <- c(model = "Model", group = "Group")[[lab]]
  notes <- sprintf(
    "N = number of events. %s%s Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (%s).",
    if (stat == "p_value") "Cells are p-values." else "Cells are test statistics",
    if (stat == "both") ", p-values in parentheses." else if (stat == "statistic") "." else "",
    gsub(".", "-", r$alternative[1] %||% "two.sided", fixed = TRUE)
  )
  if ("weights" %in% names(r)) {
    notes <- paste(notes, sprintf(
      "%s and tests weighted %s. Median and %% positive unweighted.", what,
      if (r$weights[1] == "per_firm") "so that each firm counts once" else sprintf("by %s", r$weights[1])
    ))
  }
  render_table(
    structure(out, class = c("es_table", "data.frame"), notes = notes),
    format, caption
  )
}

test_header <- function(name, distribution) {
  short <- c(
    t = "t", crude = "Crude t", patell = "Patell z", bmp = "BMP t", kp = "KP t",
    corrado = "Corrado z", sign = "Sign z", gen_sign = "Gen. sign z", grank = "GRANK t",
    skew_adj_t = "Skew-adj. t", cluster = "Clustered t"
  )
  if (name %in% names(short)) {
    return(short[[name]])
  }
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
      type = "dependency", fix = "install.packages(\"gt\")"
    )
    g <- gt::tab_source_note(gt::gt(df), notes)
    return(if (is.null(caption)) g else gt::tab_header(g, title = caption))
  }
  es_check(requireNamespace("knitr", quietly = TRUE),
    sprintf("`format = \"%s\"` needs the knitr package.", format),
    type = "dependency", fix = "install.packages(\"knitr\")"
  )
  align <- ifelse(names(df) %in% c("Model", "Group", "Window", "Term"), "l", "r")
  k <- if (format == "latex") {
    knitr::kable(df, format = "latex", booktabs = TRUE, caption = caption, align = align)
  } else {
    knitr::kable(df,
      format = if (format == "markdown") "pipe" else "html",
      caption = caption, align = align
    )
  }
  note <- switch(format,
    latex = sprintf("\\par\\footnotesize %s", notes),
    markdown = c("", notes),
    html = sprintf("<p><small>%s</small></p>", notes)
  )
  structure(c(k, note), format = attr(k, "format"), class = "knitr_kable")
}

#' @export
print.es_table <- function(x, ...) {
  if (!is.null(attr(x, "caption"))) cat(attr(x, "caption"), "\n")
  print(structure(as.data.frame(unclass(x), check.names = FALSE), notes = NULL, caption = NULL),
    row.names = FALSE, right = FALSE
  )
  cat(attr(x, "notes"), "\n")
  invisible(x)
}

# Regression table: one column per model, coefficient with stars over a
# bracketed statistic, then N and R-squared.
regression_table <- function(models, stat, digits) {
  nm <- names(models) %||% rep("", length(models))
  nm[!nzchar(nm)] <- sprintf("(%d)", which(!nzchar(nm)))
  es_check(!anyDuplicated(nm),
    sprintf("Model names must be unique, and %s repeats.", fmt_vec(unique(nm[duplicated(nm)]))),
    fix = "Name each model in the list once, e.g. `list(fall = m1, pause = m2)`."
  )
  terms <- unique(unlist(lapply(models, function(m) m$coef$term)))
  num <- function(v) formatC(v, format = "f", digits = digits)
  below <- c(
    statistic = "statistic", p_value = "p_value", std_error = "std_error",
    both = "statistic"
  )[[stat]]
  cols <- lapply(models, function(m) {
    cf <- m$coef[match(terms, m$coef$term), , drop = FALSE]
    b <- ifelse(is.na(cf$estimate), "", paste0(num(cf$estimate), cf$stars))
    s <- ifelse(is.na(cf$estimate), "",
      sprintf("(%s)", if (below == "p_value") {
        format_p(cf$p_value)
      } else {
        formatC(cf[[below]], format = "f", digits = if (below == "statistic") 2 else digits)
      })
    )
    c(as.vector(rbind(b, s)), as.character(m$n), formatC(m$r_squared, format = "f", digits = 3))
  })
  out <- data.frame(
    Term = c(as.vector(rbind(terms, "")), "N", "R-squared"),
    stringsAsFactors = FALSE, check.names = FALSE
  )
  for (j in seq_along(cols)) out[[nm[j]]] <- cols[[j]]
  se <- unique(vapply(models, function(m) m$se, ""))
  what <- c(statistic = "t statistics", p_value = "p-values", std_error = "standard errors")[[below]]
  notes <- sprintf(
    paste(
      "Dependent variable: %s. Values in parentheses: %s. Standard errors: %s.",
      "Stars: * p < 0.10, ** p < 0.05, *** p < 0.01."
    ),
    paste(unique(vapply(models, function(m) toupper(m$measure), "")), collapse = ", "),
    what, paste(se, collapse = ", ")
  )
  wts <- unique(vapply(models, function(m) m$weights, ""))
  if (!all(wts %in% c("ols", "wls"))) {
    notes <- paste(notes, sprintf("Estimation: %s.", paste(vapply(wts, weights_label, ""), collapse = ", ")))
  }
  structure(out, class = c("es_table", "data.frame"), notes = notes)
}
