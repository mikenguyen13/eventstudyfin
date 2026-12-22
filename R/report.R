#' Render an event-study report
#'
#' Writes a report of an event study: design, abnormal returns, tests,
#' diagnostics, advice and references, opened by a plain-language summary.
#' HTML, PDF and Word output are rendered by rmarkdown, which needs pandoc
#' (and LaTeX for PDF); Markdown output needs only knitr. A format whose
#' toolchain is missing is skipped with a message.
#'
#' The report is the R Markdown template `event_study_report` shipped with
#' the package, also offered by RStudio under *File > New File > R Markdown >
#' From Template*; knitted by hand it reports on the bundled example data.
#' `es_report()` renders a copy in a temporary directory, so nothing is
#' written into the package library. `es_report_section()` prints the same
#' sections into a chunk of your own R Markdown or Quarto document (chunk
#' option `results = "asis"`).
#'
#' **Sections** (`sections`):
#'
#' * `"summary"`: the headline result in words, with the joint-hypothesis
#'   caveat.
#' * `"design"`: events in and out, windows, model and tests; the sample
#'   attrition ([es_attrition()]); the model fit across events (R-squared,
#'   residual standard deviation and coefficients, as in [es_export()]).
#' * `"results"`: AAR/CAAR table and plot, the test table ([es_table()]) and
#'   the distribution of CARs.
#' * `"diagnostics"`: the [es_diagnose()] checks and the test-choice advice
#'   of [es_advise()].
#' * `"robustness"`: which reported tests survive the flagged problems, and
#'   the robustness advice.
#' * `"references"`: full citations of the model, tests and advice used.
#'
#' **Wording.** The summary reads each test's own p-value, never an average
#' of per-event p-values: `NA` is "not evaluable", p < 0.01 "strongly
#' significant", p < 0.05 "significant", p < 0.10 "marginally significant",
#' and otherwise "not statistically significant". The headline test is the
#' first reported test that survives every problem [es_diagnose()] flags
#' (else the first reported test). Every test of abnormal returns is a joint
#' test of the event's effect and of the expected-return model (MacKinlay
#' 1997), and the summary says so.
#'
#' **Escaping.** Free text (title, author, labels, advice) is escaped for
#' the output: LaTeX specials for PDF, XML specials for Word and HTML, and
#' Markdown syntax for all formats.
#'
#' @param x An [event_study()] result, an [es_fit()] (then tested with
#'   the default battery of [es_test()]), or an [es_robustness()] result
#'   (then the robustness section adds the battery and its specification
#'   curve).
#' @param file Output path. With several formats, its extension is replaced
#'   for each.
#' @param format For `es_report()`: one or more of `"html"`, `"pdf"`,
#'   `"docx"` and `"md"`; default from the extension of `file`. For
#'   `es_report_section()`: the target format, which sets the escaping;
#'   default from the document being knitted (`"md"` outside rmarkdown).
#' @param title,author Title and optional author.
#' @param sections,section Sections to include, in order; see Details.
#' @param advice Include [es_advise()] recommendations? `TRUE`, `FALSE`, or
#'   an `es_advice` object computed earlier (for instance with an `llm`).
#' @param ... Passed to [es_advise()], e.g. `llm`.
#'
#' @return `es_report()`: the paths written, invisibly. `es_report_section()`
#'   prints Markdown (and plots) and returns `x` invisibly.
#' @references
#' MacKinlay, A. C. (1997). Event studies in economics and finance.
#' *Journal of Economic Literature*, 35(1), 13-39.
#' @family reporting
#' @seealso [es_export()] for the tables as CSV, Excel, LaTeX, HTML or
#'   Markdown; [es_advise()] for the advice alone.
#' @export
#' @examples
#' es <- event_study(sim_returns, sim_events, market = "mkt", quiet = TRUE)
#' if (requireNamespace("knitr", quietly = TRUE)) {
#'   md <- es_report(es, file.path(tempdir(), "report.md"), sections = "summary")
#'   cat(readLines(md, n = 12), sep = "\n")
#' }
#' es_report_section(es, "summary")
#' \dontrun{
#' # needs pandoc (and LaTeX for pdf)
#' es_report(es, file.path(tempdir(), "report.html"),
#'   format = c("html", "docx", "pdf"),
#'   author = "A. Researcher"
#' )
#' }
es_report <- function(x, file = "event_study_report.html", format = c("html", "pdf", "docx", "md"),
                      title = "Event study report", author = NULL,
                      sections = c(
                        "summary", "design", "results", "diagnostics", "robustness",
                        "references"
                      ),
                      advice = TRUE, ...) {
  x <- report_study(x)
  check_file(file)
  formats <- if (missing(format)) report_format(file) else check_formats(format)
  es_check(is.character(title) && length(title) == 1 && !is.na(title),
    "`title` must be a single string.",
    fix = "Use e.g. `title = \"Dividend announcements\"`."
  )
  es_check(is.null(author) || (is.character(author) && length(author) == 1 && !is.na(author)),
    "`author` must be NULL or a single string.",
    fix = "Use e.g. `author = \"A. Researcher\"`."
  )
  sections <- check_sections(sections)
  adv <- report_advice(x, advice, ...)

  src <- system.file("rmarkdown", "templates", "event_study_report", "skeleton", "skeleton.Rmd",
    package = "eventstudyfin"
  )
  es_check(nzchar(src), "The report template is missing from the installed package.",
    type = "dependency", fix = "Reinstall eventstudyfin."
  )
  tmp <- tempfile("es_report_")
  dir.create(tmp)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  rmd <- file.path(tmp, "report.Rmd")
  file.copy(src, rmd)

  paths <- report_paths(file, formats)
  out <- character()
  for (f in formats) {
    why <- report_toolchain(f)
    if (!is.null(why)) {
      es_inform(sprintf("es_report(): skipping %s output because %s.", f, why))
      next
    }
    params <- list(
      x = x, title = escape_text(title, f), author = escape_text(author %||% "", f),
      sections = sections, advice = adv %||% FALSE
    )
    if (f == "md") knit_md(rmd, paths[[f]], params) else render_rmd(rmd, paths[[f]], f, params, tmp)
    out <- c(out, paths[[f]])
  }
  invisible(out)
}

#' @rdname es_report
#' @export
es_report_section <- function(x,
                              section = c("summary", "design", "results", "diagnostics", "robustness", "references"),
                              format = NULL, advice = TRUE, ...) {
  x <- report_study(x)
  section <- check_sections(section)
  format <- if (is.null(format)) {
    knitr_format()
  } else {
    match_choice(format, c("html", "pdf", "docx", "md"), "format")
  }
  ctx <- report_context(x, advice, format, ...)
  for (s in section) {
    for (b in report_blocks(ctx, s)) {
      if (inherits(b, "ggplot")) {
        cat("\n")
        print(b)
        cat("\n\n")
      } else {
        cat(b, sep = "\n")
      }
    }
  }
  invisible(x)
}

report_sections <- c("summary", "design", "results", "diagnostics", "robustness", "references")

check_sections <- function(sections) {
  es_check(is.character(sections) && length(sections) > 0 && all(sections %in% report_sections),
    sprintf("`sections` must name sections among %s.", fmt_vec(report_sections, 6)),
    fix = "Use e.g. `sections = c(\"summary\", \"results\")`."
  )
  unique(sections)
}

check_formats <- function(format) {
  choices <- c("html", "pdf", "docx", "md")
  es_check(is.character(format) && length(format) > 0 && all(format %in% choices),
    sprintf("`format` must be one or more of %s.", fmt_vec(choices)),
    fix = "Use e.g. `format = c(\"html\", \"docx\")`."
  )
  unique(format)
}

report_format <- function(file) {
  ext <- file_ext(file)
  alias <- c(htm = "html", markdown = "md", doc = "docx")
  if (ext %in% names(alias)) ext <- alias[[ext]]
  if (ext %in% c("html", "pdf", "docx", "md")) ext else "html"
}

report_paths <- function(file, formats) {
  ext <- c(html = ".html", pdf = ".pdf", docx = ".docx", md = ".md")
  if (length(formats) == 1 && file_ext(file) != "" && report_format(file) == formats) {
    return(stats::setNames(file, formats))
  }
  stats::setNames(paste0(file_stem(file), ext[formats]), formats)
}

# NULL when `format` can be produced, else why not.
report_toolchain <- function(format) {
  if (!has_pkg("knitr")) {
    return("the knitr package is not installed")
  }
  if (format == "md") {
    return(NULL)
  }
  if (!has_pkg("rmarkdown")) {
    return("the rmarkdown package is not installed")
  }
  if (!rmarkdown::pandoc_available()) {
    return("pandoc is not available")
  }
  if (format == "pdf" && !any(nzchar(Sys.which(c("pdflatex", "xelatex", "lualatex"))))) {
    return("no LaTeX engine (pdflatex, xelatex or lualatex) is on the PATH")
  }
  NULL
}

render_rmd <- function(rmd, path, format, params, tmp) {
  output <- switch(format,
    html = rmarkdown::html_document(toc = TRUE),
    pdf = rmarkdown::pdf_document(toc = TRUE),
    docx = rmarkdown::word_document(toc = TRUE)
  )
  # The template puts title and author in single-quoted YAML strings
  params$title <- gsub("'", "''", params$title, fixed = TRUE)
  params$author <- gsub("'", "''", params$author, fixed = TRUE)
  rmarkdown::render(rmd,
    output_format = output, output_file = basename(path),
    output_dir = normalizePath(dirname(path), winslash = "/"),
    intermediates_dir = tmp, knit_root_dir = tmp, params = params,
    envir = report_env(), quiet = TRUE
  )
}

# The template's chunks see the package without attaching it, and none of the
# user's global variables shadow its names.
report_env <- function() new.env(parent = asNamespace("eventstudyfin"))

# Markdown without pandoc: knit the template with its YAML header replaced by
# a Markdown title, so the output carries no rmarkdown metadata.
knit_md <- function(rmd, path, params) {
  lines <- readLines(rmd, encoding = "UTF-8", warn = FALSE)
  body <- lines[-seq_len(which(lines == "---")[2])]
  stem <- basename(file_stem(path))
  head <- c(
    paste("#", params$title), "", if (nzchar(params$author)) c(params$author, ""),
    format(Sys.Date()), "", "```{r, include = FALSE}",
    sprintf("knitr::opts_chunk$set(fig.path = %s)", deparse(paste0(stem, "_files/"))),
    "```", ""
  )
  md_rmd <- file.path(dirname(rmd), "report-md.Rmd")
  writeLines(enc2utf8(c(head, body)), md_rmd, useBytes = TRUE)
  env <- report_env()
  env$params <- params
  # knitr writes figures relative to the working directory
  owd <- setwd(dirname(path))
  on.exit(setwd(owd), add = TRUE)
  out <- knitr::knit(md_rmd, output = basename(path), envir = env, quiet = TRUE)
  # include = FALSE chunks leave runs of blank lines behind
  md <- readLines(out, encoding = "UTF-8", warn = FALSE)
  md <- md[!(md == "" & c(FALSE, utils::head(md, -1) == ""))]
  writeLines(enc2utf8(md), out, useBytes = TRUE)
  out
}

knitr_format <- function() {
  to <- if (has_pkg("knitr")) knitr::pandoc_to() else NULL
  if (is.null(to)) {
    return("md")
  }
  if (to %in% c("latex", "beamer")) {
    return("pdf")
  }
  if (to %in% c("docx", "odt", "pptx")) {
    return("docx")
  }
  if (startsWith(to, "html")) "html" else "md"
}

# An es_fit becomes an event_study tested with the defaults. An
# es_robustness reports its study with the battery attached.
report_study <- function(x) {
  if (inherits(x, "es_robustness")) {
    st <- x$study
    attr(st, "robustness") <- x
    return(st)
  }
  if (inherits(x, "event_study")) {
    return(x)
  }
  es_check(inherits(x, "es_fit"), "`x` must be an event_study, es_fit or es_robustness object.",
    fix = "Run event_study() or es_fit() first."
  )
  w <- default_window(x$spec, "car")
  structure(
    list(
      data = NULL, fit = x, tests = es_test(x, window = w), aar = es_aar(x),
      car = es_car(x, w), window = w, measure = "car", bhar = NULL
    ),
    class = "event_study"
  )
}

report_advice <- function(x, advice, ...) {
  if (inherits(advice, "es_advice")) {
    return(advice)
  }
  es_check(isTRUE(advice) || isFALSE(advice), "`advice` must be TRUE, FALSE or an es_advice object.",
    fix = "Use `advice = es_advise(x, llm = my_llm)` to reuse advice."
  )
  if (isFALSE(advice)) {
    return(NULL)
  }
  # es_diagnose() needs three events; the report then says so instead
  tryCatch(es_advise(x, ...), eventstudyfin_error_no_events = function(e) NULL)
}

report_context <- function(x, advice, format, ...) {
  adv <- report_advice(x, advice, ...)
  dg <- attr(adv, "diagnose") %||%
    tryCatch(es_diagnose(x, window = x$window, measure = x$measure %||% "car"),
      eventstudyfin_error_no_events = function(e) NULL
    )
  list(
    x = x, fit = x$fit, dg = dg, adv = adv, format = format,
    e = function(s) escape_text(s, format)
  )
}

report_blocks <- function(ctx, section) {
  switch(section,
    summary = rb_summary(ctx),
    design = rb_design(ctx),
    results = rb_results(ctx),
    diagnostics = rb_diagnostics(ctx),
    robustness = rb_robustness(ctx),
    references = rb_references(ctx)
  )
}

# Calibrated wording of a p-value, on the cut points of sig_stars().
p_wording <- function(p) {
  out <- as.character(cut(p, c(-Inf, 0.01, 0.05, 0.10, Inf),
    c(
      "strongly significant", "significant", "marginally significant",
      "not statistically significant"
    ),
    right = FALSE
  ))
  out[is.na(p)] <- "not evaluable"
  out
}

pct <- function(v, digits = 2) sprintf("%.*f%%", digits, 100 * v)
num <- function(v, digits = 3) ifelse(is.na(v), "NA", formatC(v, digits = digits, format = "fg"))
f2 <- function(v) ifelse(is.na(v), "NA", sprintf("%.2f", v))
f3 <- function(v) ifelse(is.na(v), "NA", sprintf("%.3f", v))
cap1 <- function(s) paste0(toupper(substring(s, 1, 1)), substring(s, 2))
# Adjusted p-values when es_test() made them; a tibble warns on `$` of a missing column.
test_p <- function(tt) if ("p_adjusted" %in% names(tt)) tt$p_adjusted else tt$p_value

rb_summary <- function(ctx) {
  e <- ctx$e
  x <- ctx$x
  fit <- x$fit
  tt <- x$tests
  what <- if (identical(x$measure, "bhar")) "mean BHAR" else "CAAR"
  alpha <- ctx$dg$alpha %||% 0.05
  robust <- ctx$dg$recommended
  intro <- sprintf(
    paste(
      "The sample has %d events, of which %d enter the analysis (%d dropped).",
      "Expected-return model: %s, estimated over %s; event window %s."
    ),
    nrow(fit$events), nrow(fit$params), sum(fit$events$status == "dropped"),
    fit$model$label, window_label(fit$spec$estimation_window),
    window_label(fit$spec$event_window)
  )
  windows <- vapply(unique(tt$window), function(w) {
    r <- tt[tt$window == w, , drop = FALSE]
    p <- test_p(r)
    i <- match(TRUE, r$test %in% robust)
    survives <- !is.na(i)
    if (!survives) i <- 1L
    lead <- sprintf(
      "Over %s the %s is %s (median %s, %s of events positive, N = %d).", w, what,
      pct(r$estimate[i]), pct(r$median[i]), pct(r$pct_positive[i], 0), r$n[i]
    )
    verdict <- if (is.na(p[i])) {
      sprintf("By the %s test it is not evaluable (the statistic is undefined).", r$label[i])
    } else {
      sprintf(
        "By the %s test%s, it is %s (%s = %.2f, p %s).", r$label[i],
        if (survives) ", which survives every problem the diagnostics flag" else "",
        p_wording(p[i]), if (identical(r$distribution[i], "t")) "t" else "z", r$statistic[i],
        if (p[i] < 0.001) "< 0.001" else sprintf("= %.3f", p[i])
      )
    }
    agree <- sprintf(
      "%d of %d evaluable tests reject a zero %s at the %s level.",
      sum(p < alpha, na.rm = TRUE), sum(!is.na(p)), what, pct(alpha, 0)
    )
    paste(
      lead, verdict, agree,
      if (!survives && length(robust) && any(ctx$dg$checks$flagged)) {
        "No reported test survives every flagged problem; see Diagnostics."
      }
    )
  }, "")
  caveat <- sprintf(
    paste(
      "Every test here is a joint test of the event's effect and of the %s as the",
      "benchmark: a rejection can also mean that the model misprices these firms in the",
      "event window (the joint-hypothesis problem; MacKinlay 1997)."
    ),
    fit$model$label
  )
  adv <- ctx$adv
  told <- if (!is.null(adv) && nrow(adv)) {
    n <- table(factor(adv$severity, c("error", "warning", "info")))
    n <- n[n > 0]
    sprintf(
      "The advisor raised %d point%s (%s); see Diagnostics and Robustness.", nrow(adv),
      plural(nrow(adv)),
      paste(sprintf("%d %s%s", n, names(n), ifelse(n > 1 & names(n) != "info", "s", "")),
        collapse = ", "
      )
    )
  }
  list(c(
    "## Summary", "", e(intro), "", as.vector(rbind(e(windows), "")),
    paste0("*", e(caveat), "*"), "", if (!is.null(told)) c(e(told), "")
  ))
}

rb_design <- function(ctx) {
  e <- ctx$e
  x <- ctx$x
  fit <- x$fit
  ev <- fit$events
  ids <- fit$params$event_id
  dates <- if ("trading_date" %in% names(ev)) ev$trading_date[match(ids, ev$event_id)]
  design <- data.frame(
    Item = c(
      "Events in input", "Events analysed", "Events dropped", "Firms", "Distinct event dates",
      "Expected-return model", "Estimation window", "Median estimation days", "Event window",
      "Test window", "Measure", "Return type", "Tests", "Alternative"
    ),
    Value = c(
      nrow(ev), length(ids), sum(ev$status == "dropped"), length(unique(fit$params$firm)),
      if (is.null(dates) || all(is.na(dates))) {
        "n/a (event time)"
      } else {
        length(unique(stats::na.omit(dates)))
      },
      fit$model$label, window_label(fit$spec$estimation_window),
      stats::median(fit$params$n_estimation), window_label(fit$spec$event_window),
      paste(unique(x$tests$window), collapse = ", "),
      if (identical(x$measure, "bhar")) "BHAR" else "CAR", fit$spec$return_type %||% "simple",
      paste(unique(x$tests$label), collapse = "; "), paste(unique(x$tests$alternative), collapse = ", ")
    ),
    stringsAsFactors = FALSE
  )
  att <- as.data.frame(es_attrition(fit))
  att <- data.frame(
    Step = att$step, Dropped = ifelse(is.na(att$n_dropped), "", att$n_dropped),
    Remaining = att$n_remaining, stringsAsFactors = FALSE
  )
  ms <- model_stats(fit)
  keep <- setdiff(names(ms), c("event_id", "firm", "n_estimation", "df"))
  keep <- keep[vapply(ms[keep], is.numeric, NA)]
  ps <- param_summary(ms[c("event_id", "firm", keep)])
  lab <- c(r_squared = "R-squared", sigma = "Residual SD")
  fit_tab <- data.frame(
    Parameter = ifelse(ps$parameter %in% names(lab), lab[ps$parameter], ps$parameter),
    Mean = num(ps$mean), Min = num(ps$min), Q25 = num(ps$q25), Median = num(ps$median),
    Q75 = num(ps$q75), Max = num(ps$max), stringsAsFactors = FALSE
  )
  list(c(
    "## Design", "", md_table(design, "Study design", e, align = "ll"),
    md_table(att, "Sample construction", e),
    md_table(fit_tab, sprintf("%s: fit across events", fit$model$label), e,
      notes = paste(
        "R-squared: share of estimation-window return variance the model removes.",
        "Residual SD: standard deviation of estimation-window abnormal returns."
      )
    )
  ))
}

rb_results <- function(ctx) {
  e <- ctx$e
  x <- ctx$x
  a <- x$aar
  shown <- seq_len(nrow(a))
  thin <- nrow(a) > 41
  if (thin) shown <- sort(unique(c(round(seq(1, nrow(a), length.out = 41)), which(a$event_time == 0))))
  a <- a[shown, , drop = FALSE]
  aar <- data.frame(
    Day = a$event_time, N = a$n, `AAR (%)` = f3(100 * a$aar), t = f2(a$t),
    p = format_p(a$p_value), `CAAR (%)` = f3(100 * a$caar),
    `CAAR 95% CI (%)` = sprintf("[%s, %s]", f3(100 * a$caar_low), f3(100 * a$caar_high)),
    check.names = FALSE, stringsAsFactors = FALSE
  )
  tab <- es_table(x)
  w <- window_label(x$window)
  list(
    c(
      "## Results", "",
      md_table(aar, "Average and cumulative average abnormal returns by relative day", e,
        notes = c(
          paste(
            "t and p: cross-sectional test of the AAR on each day. CAAR band:",
            "pointwise, from the cross-section of cumulative abnormal returns."
          ),
          if (thin) {
            paste(
              "Long event window: a subset of days is shown; es_aar() or",
              "es_export() give every day."
            )
          }
        )
      )
    ),
    ggplot2::autoplot(x),
    c(paste0("*", e("Figure: CAAR by relative day with a 95% pointwise confidence band."), "*"), ""),
    md_table(as.data.frame(unclass(tab), check.names = FALSE, stringsAsFactors = FALSE),
      sprintf("Tests over %s", paste(unique(x$tests$window), collapse = ", ")), e,
      notes = attr(tab, "notes")
    ),
    ggplot2::autoplot(x, type = "car_dist"),
    c(paste0("*", e(sprintf(paste(
      "Figure: distribution of event CARs over %s; the solid line marks the",
      "mean, the dashed line zero."
    ), w)), "*"), "")
  )
}

rb_diagnostics <- function(ctx) {
  e <- ctx$e
  dg <- ctx$dg
  if (is.null(dg)) {
    return(list(c("## Diagnostics", "", e("Diagnostics need at least 3 events with a defined measure."), "")))
  }
  ck <- dg$checks
  tab <- data.frame(
    Check = ck$check, Statistic = ck$statistic, Value = num(ck$value),
    `Implied size` = ifelse(is.na(ck$size), "", sprintf("%.1f%%", 100 * ck$size)),
    Status = ifelse(ck$flagged, "flagged", "ok"), check.names = FALSE,
    stringsAsFactors = FALSE
  )
  robust <- if (length(dg$recommended)) {
    sprintf("Tests robust to every flagged problem: %s.", paste(dg$recommended, collapse = ", "))
  } else {
    "No built-in test is robust to every flagged problem; see es_bootstrap() and es_calendar_time()."
  }
  bad <- ck[ck$flagged, , drop = FALSE]
  details <- if (nrow(bad)) c(sprintf("- **%s**: %s", e(bad$check), e(bad$detail)), "")
  adv <- ctx$adv
  it <- attr(adv, "interpretation")
  size_note <- sprintf(
    paste(
      "Implied size: how often a nominal %s test that ignores the problem rejects a",
      "true null. Rules of thumb, not guarantees: es_placebo() measures sizes on your data."
    ),
    pct(dg$alpha, 0)
  )
  llm_note <- paste(
    "Written by the supplied llm function; sentences whose numbers match no diagnostic value",
    "were removed."
  )
  list(c(
    "## Diagnostics", "",
    md_table(tab, sprintf("Assumption checks for %s %s", toupper(dg$measure), window_label(dg$window)), e,
      align = "llrrl", notes = size_note
    ),
    e(robust), "", details,
    if (!is.null(adv)) c("### Test choice", "", advice_md(adv[adv$category == "test choice", ], e)),
    if (!is.null(it)) c("### Interpretation", "", paste0("*", e(llm_note), "*"), "", e(it), "")
  ))
}

rb_robustness <- function(ctx) {
  e <- ctx$e
  tt <- ctx$x$tests
  dg <- ctx$dg
  p <- test_p(tt)
  ok <- if (is.null(dg)) rep(NA, nrow(tt)) else tt$test %in% dg$recommended
  tab <- data.frame(
    Test = tt$label, Window = tt$window, Statistic = f2(tt$statistic),
    p = format_p(p), Reading = p_wording(p),
    `Robust to flagged problems` = ifelse(is.na(ok), "n/a", ifelse(ok, "yes", "no")),
    check.names = FALSE, stringsAsFactors = FALSE
  )
  n_ok <- length(unique(tt$test[ok %in% TRUE]))
  lead <- if (!is.null(dg)) {
    sprintf(
      "%d of %d reported tests survive every problem the diagnostics flag.",
      n_ok, length(unique(tt$test))
    )
  }
  adv <- ctx$adv
  rob <- attr(ctx$x, "robustness")
  c(
    list(c(
      "## Robustness", "", md_table(tab, "Reported tests against the diagnostics", e, align = "llrrll"),
      if (!is.null(lead)) c(e(lead), ""),
      if (!is.null(adv)) advice_md(adv[adv$category == "robustness", ], e),
      if (is.null(rob)) {
        c(e(paste(
          "Further checks: es_robustness() reruns the study under other tests, models, windows,",
          "estimation windows, bootstrap and placebo inference, and reports which survive."
        )), "")
      } else {
        rb_battery(rob, e)
      }
    )),
    if (!is.null(rob)) {
      list(ggplot2::autoplot(rob), c(paste0("*", e(paste(
        "Figure: specification curve. Each point is one specification of the battery,",
        "filled when significant. The dashed line marks the baseline."
      )), "*"), ""))
    }
  )
}

rb_battery <- function(rob, e) {
  tl <- robustness_tally(rob)
  b <- rob$baseline
  tab <- data.frame(
    Check = tl$check, Specifications = tl$specs,
    `Same sign` = sprintf("%d/%d", tl$same_sign, tl$specs),
    `Same sign and significant` = sprintf("%d/%d", tl$significant, tl$specs),
    check.names = FALSE, stringsAsFactors = FALSE
  )
  lead <- sprintf(
    "The battery reruns the baseline (%s, %s test, window %s, estimate %s, p = %s) under each alternative below.",
    b$spec, b$test, b$window, num(b$estimate), format_p(b$p_value)
  )
  c(
    e(lead), "",
    if (nrow(tab)) md_table(tab, sprintf("Robustness battery (significance at %s)", rob$alpha), e, align = "lrrr"),
    if (nrow(rob$skipped)) {
      c(e(paste0("Skipped: ", paste(rob$skipped$check, rob$skipped$reason, sep = " (", collapse = "), "), ").")), "")
    }
  )
}

rb_references <- function(ctx) {
  list(c("## References", "", as.vector(rbind(report_references(ctx), ""))))
}

advice_md <- function(adv, e) {
  if (!nrow(adv)) {
    return(c(e("No rule fired."), ""))
  }
  c(sprintf(
    "- **%s: %s.** %s *%s* %s (%s)", e(cap1(adv$severity)), e(gsub("_", " ", adv$id)),
    e(adv$finding), e("Advice:"), e(adv$recommendation), e(adv$reference)
  ), "")
}

# A pipe table: every cell, header and note escaped for `format`. `align`
# is one letter per column, e.g. "lrr"; default: first left, rest right.
md_table <- function(df, caption, e, notes = NULL, align = NULL) {
  df <- as.data.frame(df, stringsAsFactors = FALSE, check.names = FALSE)
  df[] <- lapply(df, function(v) e(as.character(v)))
  names(df) <- e(names(df))
  align <- if (is.null(align)) c("l", rep("r", ncol(df) - 1)) else strsplit(align, "")[[1]]
  k <- knitr::kable(df, format = "pipe", align = align, caption = e(caption), row.names = FALSE)
  c("", as.character(k), if (length(notes)) c("", e(notes)), "")
}

# Markdown that pandoc converts further: LaTeX specials for PDF, XML
# specials for Word and HTML; Markdown syntax is neutralised in all.
escape_text <- function(x, format) {
  x <- as.character(x)
  x[is.na(x)] <- "NA"
  switch(format,
    pdf = escape_md(escape_latex(x), "`*\\[\\]|<>@"),
    docx = ,
    html = escape_xml(escape_md(x, "\\\\`*_{}\\[\\]#|$~^@")),
    md = escape_md(x)
  )
}

report_references <- function(ctx) {
  tests <- unique(ctx$x$tests$test)
  test_refs <- vapply(tests, function(t) tryCatch(resolve_test(t)$reference, error = function(e) ""), "")
  keys <- split_refs(c("MacKinlay (1997)", ctx$fit$model$reference, test_refs, ctx$adv$reference))
  bib <- es_bib()
  known <- keys %in% names(bib)
  refs <- c(vapply(bib[keys[known]], cite_md, "", format = ctx$format), ctx$e(keys[!known]))
  unname(refs[order(tolower(refs))])
}

# One reference per year: "A (1980, 1985); B (1992)" gives A (1980), A (1985) and B (1992).
split_refs <- function(refs) {
  parts <- trimws(unlist(strsplit(as.character(refs), ";", fixed = TRUE)))
  parts <- parts[!is.na(parts) & nzchar(parts)]
  unique(unlist(lapply(parts, function(p) {
    m <- regmatches(p, regexec("^(.*) \\(([0-9]{4}[a-z]?(, *[0-9]{4}[a-z]?)+)\\)$", p))[[1]]
    if (!length(m)) {
      return(p)
    }
    sprintf("%s (%s)", m[2], trimws(strsplit(m[3], ",", fixed = TRUE)[[1]]))
  })))
}

# Citations carry *italics*; escape the text between the asterisks only.
cite_md <- function(s, format) {
  paste(escape_text(strsplit(s, "*", fixed = TRUE)[[1]], format), collapse = "*")
}

# Full citations for the short references of models, tests and advice.
es_bib <- function() {
  # Citations are wrapped in the source; squish the line breaks away.
  bib <- c(
    "Abadie, Diamond and Hainmueller (2010)" =
      "Abadie, A., Diamond, A., & Hainmueller, J. (2010). Synthetic control methods for comparative
      case studies: Estimating the effect of California's tobacco control program. *Journal of the
      American Statistical Association*, 105(490), 493-505.",
    "Arkhangelsky et al. (2021)" =
      "Arkhangelsky, D., Athey, S., Hirshberg, D. A., Imbens, G. W., & Wager, S. (2021). Synthetic
      difference-in-differences. *American Economic Review*, 111(12), 4088-4118.",
    "Asness and Frazzini (2013)" =
      "Asness, C., & Frazzini, A. (2013). The devil in HML's details. *Journal of Portfolio
      Management*, 39(4), 49-68.",
    "Barber and Lyon (1997)" =
      "Barber, B. M., & Lyon, J. D. (1997). Detecting long-run abnormal stock returns: The empirical
      power and specification of test statistics. *Journal of Financial Economics*, 43(3), 341-372.",
    "Barillas and Shanken (2018)" =
      "Barillas, F., & Shanken, J. (2018). Comparing asset pricing models. *Journal of Finance*,
      73(2), 715-754.",
    "Bessembinder, Cooper and Zhang (2019)" =
      "Bessembinder, H., Cooper, M. J., & Zhang, F. (2019). Characteristic-based benchmark returns and
      corporate events. *Review of Financial Studies*, 32(1), 75-125.",
    "Boehmer, Musumeci and Poulsen (1991)" =
      "Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study methodology under conditions of
      event-induced variance. *Journal of Financial Economics*, 30(2), 253-272.",
    "Bollerslev (1986)" =
      "Bollerslev, T. (1986). Generalized autoregressive conditional heteroskedasticity. *Journal of
      Econometrics*, 31(3), 307-327.",
    "Brown and Warner (1980)" =
      "Brown, S. J., & Warner, J. B. (1980). Measuring security price performance. *Journal of
      Financial Economics*, 8(3), 205-258.",
    "Brown and Warner (1985)" =
      "Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The case of event studies.
      *Journal of Financial Economics*, 14(1), 3-31.",
    "Cameron, Gelbach and Miller (2008)" =
      "Cameron, A. C., Gelbach, J. B., & Miller, D. L. (2008). Bootstrap-based improvements for
      inference with clustered errors. *Review of Economics and Statistics*, 90(3), 414-427.",
    "Canay, Romano and Shaikh (2017)" =
      "Canay, I. A., Romano, J. P., & Shaikh, A. M. (2017). Randomization tests under an approximate
      symmetry assumption. *Econometrica*, 85(3), 1013-1030.",
    "Carhart (1997)" =
      "Carhart, M. M. (1997). On persistence in mutual fund performance. *Journal of Finance*, 52(1),
      57-82.",
    "Chernozhukov, Wuthrich and Zhu (2021)" =
      "Chernozhukov, V., Wuthrich, K., & Zhu, Y. (2021). An exact and robust conformal inference method
      for counterfactual and synthetic controls. *Journal of the American Statistical Association*,
      116(536), 1849-1864.",
    "Chow (1960)" =
      "Chow, G. C. (1960). Tests of equality between sets of coefficients in two linear regressions.
      *Econometrica*, 28(3), 591-605.",
    "Corrado (1989)" =
      "Corrado, C. J. (1989). A nonparametric test for abnormal security-price performance in event
      studies. *Journal of Financial Economics*, 23(2), 385-395.",
    "Corrado and Zivney (1992)" =
      "Corrado, C. J., & Zivney, T. L. (1992). The specification and power of the sign test in event
      study hypothesis tests using daily stock returns. *Journal of Financial and Quantitative
      Analysis*, 27(3), 465-478.",
    "Cowan (1992)" =
      "Cowan, A. R. (1992). Nonparametric event study tests. *Review of Quantitative Finance and
      Accounting*, 2(4), 343-358.",
    "Daniel, Hirshleifer and Sun (2020)" =
      "Daniel, K., Hirshleifer, D., & Sun, L. (2020). Short- and long-horizon behavioral factors.
      *Review of Financial Studies*, 33(4), 1673-1736.",
    "Dimson (1979)" =
      "Dimson, E. (1979). Risk measurement when shares are subject to infrequent trading. *Journal of
      Financial Economics*, 7(2), 197-226.",
    "Doudchenko and Imbens (2016)" =
      "Doudchenko, N., & Imbens, G. W. (2016). Balancing, regression, difference-in-differences and
      synthetic control methods: A synthesis. NBER Working Paper 22791.",
    "Dutta, Knif, Kolari and Pynnonen (2018)" =
      "Dutta, A., Knif, J., Kolari, J. W., & Pynnonen, S. (2018). A robust and powerful test of
      abnormal stock returns in long-horizon event studies. *Journal of Empirical Finance*, 47, 1-24.",
    "Efron and Tibshirani (1993)" =
      "Efron, B., & Tibshirani, R. J. (1993). *An Introduction to the Bootstrap*. Chapman & Hall.",
    "Engle (2002)" =
      "Engle, R. F. (2002). Dynamic conditional correlation: A simple class of multivariate
      generalized autoregressive conditional heteroskedasticity models. *Journal of Business &
      Economic Statistics*, 20(3), 339-350.",
    "Engle and Sheppard (2001)" =
      "Engle, R. F., & Sheppard, K. (2001). Theoretical and empirical properties of dynamic
      conditional correlation multivariate GARCH. NBER Working Paper 8554.",
    "Fama (1998)" =
      "Fama, E. F. (1998). Market efficiency, long-term returns, and behavioral finance. *Journal of
      Financial Economics*, 49(3), 283-306.",
    "Fama, Fisher, Jensen and Roll (1969)" =
      "Fama, E. F., Fisher, L., Jensen, M. C., & Roll, R. (1969). The adjustment of stock prices to
      new information. *International Economic Review*, 10(1), 1-21.",
    "Fama and French (1993)" =
      "Fama, E. F., & French, K. R. (1993). Common risk factors in the returns on stocks and bonds.
      *Journal of Financial Economics*, 33(1), 3-56.",
    "Fama and French (2015)" =
      "Fama, E. F., & French, K. R. (2015). A five-factor asset pricing model. *Journal of Financial
      Economics*, 116(1), 1-22.",
    "Fama and French (2018)" =
      "Fama, E. F., & French, K. R. (2018). Choosing factors. *Journal of Financial Economics*,
      128(2), 234-252.",
    "Fama and MacBeth (1973)" =
      "Fama, E. F., & MacBeth, J. D. (1973). Risk, return, and equilibrium: Empirical tests. *Journal
      of Political Economy*, 81(3), 607-636.",
    "Fisher (1935)" =
      "Fisher, R. A. (1935). *The Design of Experiments*. Oliver and Boyd.",
    "Gelbach, Helland and Klick (2013)" =
      "Gelbach, J. B., Helland, E., & Klick, J. (2013). Valid inference in single-firm, single-event
      studies. *American Law and Economics Review*, 15(2), 495-541.",
    "Glosten, Jagannathan and Runkle (1993)" =
      "Glosten, L. R., Jagannathan, R., & Runkle, D. E. (1993). On the relation between the expected
      value and the volatility of the nominal excess return on stocks. *Journal of Finance*, 48(5),
      1779-1801.",
    "Goldsmith-Pinkham and Lyu (2025)" =
      "Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial event studies.
      arXiv:2511.15123.",
    "Hall (1992)" =
      "Hall, P. (1992). On the removal of skewness by transformation. *Journal of the Royal
      Statistical Society: Series B*, 54(1), 221-228.",
    "Hou, Mo, Xue and Zhang (2021)" =
      "Hou, K., Mo, H., Xue, C., & Zhang, L. (2021). An augmented q-factor model with expected
      growth. *Review of Finance*, 25(1), 1-41.",
    "Hou, Xue and Zhang (2015)" =
      "Hou, K., Xue, C., & Zhang, L. (2015). Digesting anomalies: An investment approach. *Review of
      Financial Studies*, 28(3), 650-705.",
    "Jaffe (1974)" =
      "Jaffe, J. F. (1974). Special information and insider trading. *Journal of Business*, 47(3),
      410-428.",
    "Jensen (1968)" =
      "Jensen, M. C. (1968). The performance of mutual funds in the period 1945-1964. *Journal of
      Finance*, 23(2), 389-416.",
    "Jensen, Kelly and Pedersen (2023)" =
      "Jensen, T. I., Kelly, B., & Pedersen, L. H. (2023). Is there a replication crisis in finance?
      *Journal of Finance*, 78(5), 2465-2518.",
    "Johnson (1978)" =
      "Johnson, N. J. (1978). Modified t tests and confidence intervals for asymmetrical populations.
      *Journal of the American Statistical Association*, 73(363), 536-544.",
    "Kolari, Pape and Pynnonen (2018)" =
      "Kolari, J. W., Pape, B., & Pynnonen, S. (2018). Event study testing with cross-sectional
      correlation due to partially overlapping event windows. SSRN Working Paper 3167271.",
    "Kolari and Pynnonen (2010)" =
      "Kolari, J. W., & Pynnonen, S. (2010). Event study testing with cross-sectional correlation of
      abnormal returns. *Review of Financial Studies*, 23(11), 3996-4025.",
    "Kolari and Pynnonen (2011)" =
      "Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event studies. *Journal of
      Empirical Finance*, 18(5), 953-971.",
    "Kothari and Warner (2007)" =
      "Kothari, S. P., & Warner, J. B. (2007). Econometrics of event studies. In B. E. Eckbo (Ed.),
      *Handbook of Empirical Corporate Finance* (Vol. 1, pp. 3-36). Elsevier.",
    "Kozak, Nagel and Santosh (2020)" =
      "Kozak, S., Nagel, S., & Santosh, S. (2020). Shrinking the cross-section. *Journal of Financial
      Economics*, 135(2), 271-292.",
    "Lamb (1995)" =
      "Lamb, R. P. (1995). An exposure-based analysis of property-liability insurer stock values around
      Hurricane Andrew. *Journal of Risk and Insurance*, 62(1), 111-123.",
    "Lyon, Barber and Tsai (1999)" =
      "Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for tests of long-run
      abnormal stock returns. *Journal of Finance*, 54(1), 165-201.",
    "MacKinlay (1997)" =
      "MacKinlay, A. C. (1997). Event studies in economics and finance. *Journal of Economic
      Literature*, 35(1), 13-39.",
    "Maynes and Rumsey (1993)" =
      "Maynes, E., & Rumsey, J. (1993). Conducting event studies with thinly traded stocks. *Journal
      of Banking & Finance*, 17(1), 145-157.",
    "Nelson (1991)" =
      "Nelson, D. B. (1991). Conditional heteroskedasticity in asset returns: A new approach.
      *Econometrica*, 59(2), 347-370.",
    "Newey and West (1987)" =
      "Newey, W. K., & West, K. D. (1987). A simple, positive semi-definite, heteroskedasticity and
      autocorrelation consistent covariance matrix. *Econometrica*, 55(3), 703-708.",
    "Park (2004)" =
      "Park, N. K. (2004). A guide to using event study methods in multi-country settings.
      *Strategic Management Journal*, 25(7), 655-668.",
    "Patell (1976)" =
      "Patell, J. M. (1976). Corporate forecasts of earnings per share and stock price behavior:
      Empirical tests. *Journal of Accounting Research*, 14(2), 246-276.",
    "Petersen (2009)" =
      "Petersen, M. A. (2009). Estimating standard errors in finance panel data sets: Comparing
      approaches. *Review of Financial Studies*, 22(1), 435-480.",
    "Romano (1990)" =
      "Romano, J. P. (1990). On the behavior of randomization tests without a group invariance
      assumption. *Journal of the American Statistical Association*, 85(411), 686-692.",
    "Sanders and Robins (1991)" =
      "Sanders, R. W., Jr., & Robins, R. P. (1991). Discriminating between wealth and information
      effects in event studies in accounting and finance research. *Review of Quantitative Finance
      and Accounting*, 1(3), 307-329.",
    "Savickas (2003)" =
      "Savickas, R. (2003). Event-induced volatility and tests for abnormal performance. *Journal of
      Financial Research*, 26(2), 165-178.",
    "Scholes and Williams (1977)" =
      "Scholes, M., & Williams, J. (1977). Estimating betas from nonsynchronous data. *Journal of
      Financial Economics*, 5(3), 309-327.",
    "Sharpe (1964)" =
      "Sharpe, W. F. (1964). Capital asset prices: A theory of market equilibrium under conditions of
      risk. *Journal of Finance*, 19(3), 425-442.",
    "Stambaugh and Yuan (2017)" =
      "Stambaugh, R. F., & Yuan, Y. (2017). Mispricing factors. *Review of Financial Studies*, 30(4),
      1270-1315.",
    "Webb (2023)" =
      "Webb, M. D. (2023). Reworking wild bootstrap-based inference for clustered errors. *Canadian
      Journal of Economics*, 56(3), 839-858.",
    "Wilcoxon (1945)" =
      "Wilcoxon, F. (1945). Individual comparisons by ranking methods. *Biometrics Bulletin*, 1(6),
      80-83.",
    "Xu (2017)" =
      "Xu, Y. (2017). Generalized synthetic control method: Causal inference with interactive fixed
      effects models. *Political Analysis*, 25(1), 57-76."
  )
  gsub("\\s+", " ", bib)
}
