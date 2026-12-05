#' Export event-study results to CSV, Excel, LaTeX, HTML or Markdown
#'
#' Writes the tables behind an event study to disk: for a co-author's
#' spreadsheet, a replication package or a paper's appendix.
#'
#' **Tables** (`tables`):
#'
#' * `"ar"`: event-window abnormal returns, one row per event and relative
#'   day: `event_id`, `firm`, `date`, `event_time`, `ret`, `expected`, `ar`,
#'   `var_ar` (prediction-error variance) and `sar` (see [es_ar()]).
#' * `"car"`: one row per event over the test window, from [es_car()]: `car`,
#'   `sd_car`, the standardised CAR `scar` (a t statistic with `df` degrees of
#'   freedom under the null) and its two-sided `p_value`, then the event
#'   covariates.
#' * `"aar"`: AAR and CAAR by relative day with standard errors and
#'   confidence bands ([es_aar()]).
#' * `"tests"`: the [es_test()] results stored in an [event_study()].
#' * `"models"`: expected-return model fit per event: `n_estimation`, `df`,
#'   `sigma` (residual standard deviation), `r_squared`, the coefficients
#'   (`alpha`, `beta_*`) and any model-specific parameters.
#'
#' `r_squared` is \eqn{1 - \sum_t e_t^2 / \sum_t (R_t - \bar R)^2} over the
#' estimation window: the share of return variance the model removes, which
#' sets how noisy the abnormal returns are (MacKinlay 1997). It is the OLS
#' R-squared for the market model and zero for the constant-mean model; it
#' can be negative for the market-adjusted model, and for excess-return
#' models it is measured on raw returns.
#'
#' **Formats** (`format`, else the extension of `file`):
#'
#' * `"csv"`: one UTF-8 file per table, `<base>_<table>.csv`.
#' * `"xlsx"`: one workbook with a sheet per table (writexl, else openxlsx).
#' * `"tex"`, `"html"`, `"md"`: one document with a captioned table per
#'   table. The test table is laid out by [es_table()], the others by
#'   `knitr::kable()`. The LaTeX file is a complete document (booktabs,
#'   longtable).
#'
#' @param x An [event_study()] result, or an [es_fit()] (which holds no
#'   test results, so `"tests"` is left out).
#' @param file Output path. For `"csv"` the extension is replaced by
#'   `_<table>.csv`.
#' @param format `"csv"`, `"xlsx"`, `"tex"`, `"html"` or `"md"`. Default:
#'   from the extension of `file`.
#' @param tables Tables to write, in order; see Details.
#' @param digits Significant digits for numeric columns. `NULL` (default)
#'   keeps full precision in `"csv"` and `"xlsx"` and uses 4 in documents.
#'
#' @return The paths written, invisibly.
#' @references
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#' @family reporting
#' @seealso [es_report()] for a rendered report, [es_table()] for a single
#'   publication table.
#' @export
#' @examples
#' es <- event_study(sim_returns, sim_events, market = "mkt", quiet = TRUE)
#' out <- es_export(es, file.path(tempdir(), "announcement.csv"))
#' basename(out)
#' md <- es_export(es, file.path(tempdir(), "announcement.md"), tables = c("car", "tests"))
#' cat(readLines(md, n = 8), sep = "\n")
es_export <- function(x, file, format = NULL, tables = c("ar", "car", "aar", "tests", "models"),
                      digits = NULL) {
  es_check(inherits(x, c("event_study", "es_fit")), "`x` must be an event_study or es_fit object.",
           fix = "Run event_study() or es_fit() first.")
  check_file(file)
  format <- export_format(file, format)
  all_tables <- c("ar", "car", "aar", "tests", "models")
  es_check(is.character(tables) && length(tables) > 0 && all(tables %in% all_tables),
           sprintf("`tables` must name tables among %s.", fmt_vec(all_tables)),
           fix = "Use e.g. `tables = c(\"car\", \"tests\")`.")
  study <- inherits(x, "event_study")
  if (!study && missing(tables)) tables <- setdiff(tables, "tests")
  es_check(study || !"tests" %in% tables, "An es_fit holds no test results.",
           fix = "Pass the event_study() result, or leave \"tests\" out of `tables`.")
  if (!is.null(digits)) digits <- check_count(digits, "digits", min = 1)

  fit <- if (study) x$fit else x
  window <- if (study) x$window else default_window(fit$spec, "car")
  tabs <- export_tables(x, fit, window, unique(tables))
  if (!is.null(digits)) tabs <- lapply(tabs, signif_df, digits)
  paths <- switch(format,
                  csv = write_csv_tables(tabs, file),
                  xlsx = write_xlsx_tables(tabs, file),
                  write_doc_tables(tabs, file, format, fit, window, digits %||% 4L))
  invisible(paths)
}

check_file <- function(file) {
  es_check(is.character(file) && length(file) == 1 && !is.na(file) && nzchar(file),
           "`file` must be a single file path.", fix = "Use e.g. `file = \"results.xlsx\"`.")
  es_check(dir.exists(dirname(file)), sprintf("Directory `%s` does not exist.", dirname(file)),
           fix = "Create it first with dir.create(), or write elsewhere.")
}

# Lower-case extension of a path, "" if none.
file_ext <- function(file) {
  b <- basename(file)
  if (grepl(".", b, fixed = TRUE)) tolower(sub(".*\\.", "", b)) else ""
}

# Path without its extension.
file_stem <- function(file) sub("\\.[^./\\\\]*$", "", file)

export_format <- function(file, format) {
  choices <- c("csv", "xlsx", "tex", "html", "md")
  if (!is.null(format)) return(match_choice(format, choices, "format"))
  ext <- file_ext(file)
  alias <- c(htm = "html", latex = "tex", markdown = "md")
  if (ext %in% names(alias)) ext <- alias[[ext]]
  es_check(ext %in% choices, sprintf("Cannot tell the format from the extension of `%s`.", basename(file)),
           fix = "End `file` in .csv, .xlsx, .tex, .html or .md, or set `format`.")
  ext
}

export_tables <- function(x, fit, window, tables) {
  study <- inherits(x, "event_study")
  make <- list(
    ar = function() {
      a <- es_ar(fit)
      a[intersect(c("event_id", "firm", "date", "event_time", "ret", "expected", "ar", "var_ar", "sar"),
                  names(a))]
    },
    car = function() {
      cr <- if (study) x$car else es_car(fit, window)
      # SCAR is t(df) under the null (Patell 1976), so each event gets its own p-value
      cr$p_value <- 2 * stats::pt(-abs(cr$scar), cr$df)
      key <- c("event_id", "firm", "window_start", "window_end", "n_days", "car", "var_car", "sd_car",
               "scar", "p_value", "df")
      cr[c(key, setdiff(names(cr), key))]
    },
    aar = function() if (study) x$aar else es_aar(fit),
    tests = function() x$tests,
    models = function() model_stats(fit)
  )
  lapply(stats::setNames(tables, tables), function(t) tibble::as_tibble(make[[t]]()))
}

# Per-event model fit: fit$params plus the estimation-window R-squared,
# computed from the stored residuals (fit$ar holds them in the estimation
# window) because the models do not report it.
model_stats <- function(fit) {
  p <- as.data.frame(fit$params)
  est <- fit$ar[fit$ar$window == "estimation" & !is.na(fit$ar$ar) & !is.na(fit$ar$ret), , drop = FALSE]
  ssr <- tapply(est$ar^2, est$event_id, sum)
  sst <- tapply(est$ret, est$event_id, function(r) sum((r - mean(r))^2))
  p$r_squared <- as.vector((1 - ssr / sst)[as.character(p$event_id)])
  key <- c("event_id", "firm", "n_estimation", "df", "sigma", "r_squared")
  tibble::as_tibble(p[c(key, setdiff(names(p), key))])
}

signif_df <- function(df, digits) {
  num <- vapply(df, function(v) is.numeric(v) && !is.integer(v), NA)
  df[num] <- lapply(df[num], signif, digits)
  df
}

has_pkg <- function(pkg) requireNamespace(pkg, quietly = TRUE)

write_csv_tables <- function(tabs, file) {
  paths <- sprintf("%s_%s.csv", file_stem(file), names(tabs))
  for (i in seq_along(tabs)) {
    utils::write.csv(tabs[[i]], paths[i], row.names = FALSE, na = "", fileEncoding = "UTF-8")
  }
  paths
}

write_xlsx_tables <- function(tabs, file) {
  if (has_pkg("writexl")) {
    writexl::write_xlsx(tabs, file)
  } else if (has_pkg("openxlsx")) {
    openxlsx::write.xlsx(tabs, file, overwrite = TRUE)
  } else {
    es_abort("Excel output needs the writexl or openxlsx package.", type = "dependency",
             fix = "install.packages(\"writexl\")")
  }
  file
}

write_doc_tables <- function(tabs, file, format, fit, window, digits) {
  es_check(has_pkg("knitr"), sprintf("`format = \"%s\"` needs the knitr package.", format),
           type = "dependency", fix = "install.packages(\"knitr\")")
  what <- if (identical(tabs$tests$measure[1], "bhar")) "mean BHAR" else "CAAR"
  captions <- c(ar = "Abnormal returns by event and relative day",
                car = sprintf("Cumulative abnormal returns over %s by event", window_label(window)),
                aar = "Average (AAR) and cumulative average (CAAR) abnormal returns by relative day",
                tests = sprintf("Tests of the %s", what),
                models = sprintf("Expected-return model by event: %s", fit$model$label))
  esc <- switch(format, tex = escape_latex, html = escape_xml, md = escape_md)
  body <- unlist(lapply(names(tabs), function(nm) {
    cap <- esc(captions[[nm]])
    k <- if (nm == "tests") {
      es_table(tabs$tests, format = c(tex = "latex", html = "html", md = "markdown")[[format]],
               caption = cap)
    } else {
      tb <- signif_df(as.data.frame(tabs[[nm]]), digits)
      if (format == "tex") {
        knitr::kable(tb, format = "latex", booktabs = TRUE, longtable = TRUE, caption = cap,
                     row.names = FALSE)
      } else if (format == "html") {
        knitr::kable(tb, format = "html", caption = cap, row.names = FALSE)
      } else {
        # pipe tables do not escape cells, and a `|` would split a column
        chr <- vapply(tb, is.character, NA)
        tb[chr] <- lapply(tb[chr], function(v) gsub("|", "\\|", v, fixed = TRUE))
        knitr::kable(tb, format = "pipe", caption = cap, row.names = FALSE)
      }
    }
    c(as.character(k), "")
  }))
  doc <- switch(
    format,
    tex = c("\\documentclass{article}", "\\usepackage{booktabs}", "\\usepackage{longtable}",
            "\\usepackage[margin=2cm]{geometry}", "\\begin{document}", "", body, "\\end{document}"),
    html = c("<!DOCTYPE html>", "<html>", "<head>", "<meta charset=\"utf-8\">",
             "<title>Event study results</title>",
             "<style>",
             "body {font-family: sans-serif; max-width: 60em; margin: auto}",
             "table {border-collapse: collapse; margin: 1em 0}",
             "th, td {padding: 2px 8px; text-align: right; border-bottom: 1px solid #ddd}",
             "caption {font-weight: bold; text-align: left}",
             "</style>",
             "</head>", "<body>", body, "</body>", "</html>"),
    md = c("# Event study results", "", body)
  )
  writeLines(enc2utf8(doc), file, useBytes = TRUE)
  file
}

# Escapers. escape_latex() and escape_xml() target raw LaTeX and HTML/XML;
# escape_md() makes text literal in Markdown. escape_text() (report.R)
# combines them for Markdown that pandoc converts further.
escape_latex <- function(x) {
  x <- gsub("\\", "\001", as.character(x), fixed = TRUE)
  x <- gsub("([&%$#_{}])", "\\\\\\1", x)
  x <- gsub("~", "\\textasciitilde{}", x, fixed = TRUE)
  x <- gsub("^", "\\textasciicircum{}", x, fixed = TRUE)
  gsub("\001", "\\textbackslash{}", x, fixed = TRUE)
}

escape_xml <- function(x) {
  x <- gsub("&", "&amp;", as.character(x), fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  x <- gsub("\"", "&quot;", x, fixed = TRUE)
  gsub("'", "&#39;", x, fixed = TRUE)
}

escape_md <- function(x, chars = "\\\\`*_{}\\[\\]#|$<>~^@") {
  gsub(sprintf("([%s])", chars), "\\\\\\1", as.character(x), perl = TRUE)
}
