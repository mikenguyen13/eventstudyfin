study <- function(n = 12, seed = 1, ...) {
  sim <- small_sim(n = n, seed = seed)
  event_study(sim$returns, sim$events, market = "mkt", estimation_window = c(-130, -11),
              event_window = c(-5, 10), min_estimation = 60, quiet = TRUE, ...)
}

section <- function(x, ...) capture.output(es_report_section(x, ...))

test_that("p-values are worded on the cut points of the significance stars", {
  p <- c(NA, 0.001, 0.0099, 0.01, 0.049, 0.05, 0.099, 0.10, 0.5)
  expect_equal(p_wording(p),
               c("not evaluable", rep("strongly significant", 2), rep("significant", 2),
                 rep("marginally significant", 2), rep("not statistically significant", 2)))
  expect_equal(sig_stars(p)[p_wording(p) == "significant"], c("**", "**"))
})

test_that("the summary reads the headline test's own p-value", {
  es <- study()
  i <- match("t", es$tests$test)   # robust to every flagged problem here
  for (case in list(c(0.004, "strongly significant (t = %.2f, p = 0.004)"),
                    c(0.03, "it is significant (t = %.2f, p = 0.030)"),
                    c(0.07, "marginally significant (t = %.2f, p = 0.070)"),
                    c(0.4, "not statistically significant (t = %.2f, p = 0.400)"))) {
    es$tests$p_value[i] <- as.numeric(case[1])
    out <- paste(section(es, "summary", advice = FALSE), collapse = " ")
    expect_match(out, "By the Cross-sectional t test, which survives every problem", fixed = TRUE)
    expect_match(out, sprintf(case[2], es$tests$statistic[i]), fixed = TRUE)
  }
  es$tests$p_value[i] <- NA
  expect_match(paste(section(es, "summary", advice = FALSE), collapse = " "),
               "By the Cross-sectional t test it is not evaluable", fixed = TRUE)
})

test_that("the summary counts rejections, names the caveat and falls back to the first test", {
  es <- study()
  es$tests$p_value <- c(0.01, 0.2, 0.02, 0.3, NA, 0.04, 0.5)
  out <- paste(section(es, "summary", advice = FALSE), collapse = " ")
  expect_match(out, "3 of 6 evaluable tests reject a zero CAAR at the 5% level", fixed = TRUE)
  expect_match(out, "joint-hypothesis problem; MacKinlay 1997", fixed = TRUE)
  expect_match(out, sprintf("the CAAR is %.2f%%", 100 * es$tests$estimate[1]), fixed = TRUE)

  # Patell is unreliable with 12 events, so it heads the summary only as a fallback
  es$tests <- es$tests[es$tests$test == "patell", ]
  out <- paste(section(es, "summary", advice = FALSE), collapse = " ")
  expect_match(out, "By the Patell standardised residual test, it is", fixed = TRUE)
  expect_match(out, "No reported test survives every flagged problem", fixed = TRUE)
})

test_that("es_report writes Markdown with every section without pandoc", {
  skip_if_not_installed("knitr")
  es <- study()
  dir <- withr::local_tempdir()
  p <- es_report(es, file.path(dir, "rep.md"), title = "R&D_100% *test*", author = "A. <B>")
  expect_equal(p, file.path(dir, "rep.md"))
  md <- readLines(p)
  expect_equal(md[1], "# R&D\\_100% \\*test\\*")
  expect_equal(md[3], "A. \\<B\\>")
  expect_equal(md[grepl("^## ", md)], paste("##", c("Summary", "Design", "Results", "Diagnostics",
                                                    "Robustness", "References")))
  expect_true(any(grepl("^- \\*\\*Warning: few events\\.\\*\\* Only 12 events", md)))
  expect_true(any(startsWith(md, "MacKinlay, A. C. (1997). Event studies in economics and finance.")))
  figs <- regmatches(md, regexpr("rep_files/[^)]+\\.png", md))
  expect_length(figs, 2)
  expect_true(all(file.exists(file.path(dir, figs))))
  expect_false(any(grepl("params", md, fixed = TRUE)))   # no YAML left over
})

test_that("es_report takes formats from the file or as given, and skips missing toolchains", {
  skip_if_not_installed("knitr")
  es <- study()
  dir <- withr::local_tempdir()
  p <- es_report(es, file.path(dir, "a.html"), format = "md", sections = "summary", advice = FALSE)
  expect_equal(basename(p), "a.md")
  expect_equal(report_paths("x/r.html", c("html", "docx")), c(html = "x/r.html", docx = "x/r.docx"))
  expect_equal(report_format("r.markdown"), "md")
  expect_equal(report_format("report"), "html")
  skip_if(rmarkdown::pandoc_available())
  expect_message(p <- es_report(es, file.path(dir, "b.html"), format = c("html", "md"),
                                sections = "summary", advice = FALSE),
                 "skipping html output because pandoc is not available")
  expect_equal(basename(p), "b.md")
})

test_that("es_report renders html and docx with pandoc, pdf with LaTeX", {
  skip_on_cran()
  skip_if_not_installed("rmarkdown")
  skip_if_not(rmarkdown::pandoc_available())
  es <- study()
  dir <- withr::local_tempdir()
  p <- es_report(es, file.path(dir, "rep.html"), format = c("html", "docx"), title = "Q&A <1>")
  expect_equal(basename(p), c("rep.html", "rep.docx"))
  expect_true(all(file.exists(p)))
  expect_true(any(grepl("Q&amp;A &lt;1&gt;", readLines(p[1], warn = FALSE), fixed = TRUE)))
  skip_if_not(any(nzchar(Sys.which(c("pdflatex", "xelatex", "lualatex")))))
  expect_true(file.exists(es_report(es, file.path(dir, "rep.pdf"), title = "50% of R&D_x")))
})

test_that("free text is escaped for each output format", {
  d <- small_data(n = 6)
  m <- es_linear_model("odd", "market", label = "Mkt & 100% beta_1 <x>", reference = "Doe & Roe (2020)")
  f <- es_fit(d, model = m)
  summary_in <- function(format) section(f, "summary", format = format, advice = FALSE)
  expect_true(any(grepl("Mkt \\& 100\\% beta\\_1 \\<x\\>", summary_in("pdf"), fixed = TRUE)))
  expect_true(any(grepl("Mkt &amp; 100% beta\\_1 &lt;x&gt;", summary_in("docx"), fixed = TRUE)))
  expect_true(any(grepl("Mkt & 100% beta\\_1 \\<x\\>", summary_in("md"), fixed = TRUE)))
  # unknown references are kept verbatim, known ones in full
  refs <- section(f, "references", format = "md", advice = FALSE)
  expect_true("Doe & Roe (2020)" %in% refs)
  expect_true(any(startsWith(refs, "Patell, J. M. (1976).")))

  expect_equal(escape_text("a_b & c\\d", "pdf"), "a\\_b \\& c\\textbackslash{}d")
  expect_equal(escape_text("*x* <y> & 'z'", "html"), "\\*x\\* &lt;y&gt; &amp; &#39;z&#39;")
  expect_equal(escape_text(NA, "md"), "NA")
  expect_equal(cite_md("Doe, J. (2020). *A & B*. Press.", "pdf"), "Doe, J. (2020). *A \\& B*. Press.")
})

test_that("references are expanded and every built-in citation is known", {
  expect_equal(split_refs(c("Brown and Warner (1980, 1985); Patell (1976)", "", NA)),
               c("Brown and Warner (1980)", "Brown and Warner (1985)", "Patell (1976)"))
  keys <- split_refs(c(es_list_tests()$reference, es_list_models()$reference,
                       vapply(advice_rules(), `[[`, "", "reference")))
  expect_equal(setdiff(keys, names(es_bib())), character())
})

test_that("diagnostics and robustness sections show checks, advice and an interpretation", {
  es <- study()
  adv <- es_advise(es)
  attr(adv, "interpretation") <- "Rank tests are safer here."
  out <- section(es, c("diagnostics", "robustness"), advice = adv)
  expect_true("## Diagnostics" %in% out && "## Robustness" %in% out)
  expect_true(any(grepl("^\\|sample\\\\_size +\\|events +\\| +12\\|", out)))
  expect_true("### Interpretation" %in% out && "Rank tests are safer here." %in% out)
  expect_true(any(grepl("^- \\*\\*Info: check size\\.\\*\\*", out)))
  expect_true(any(grepl("^\\|Patell standardised residual .*\\|no +\\|$", out)))
  no_adv <- section(es, "diagnostics", advice = FALSE)
  expect_false(any(grepl("### Test choice", no_adv, fixed = TRUE)))
})

test_that("design and results sections report the fit and the tables", {
  es <- study()
  out <- section(es, c("design", "results"), advice = FALSE)
  expect_true(any(grepl("^\\|Events analysed +\\|12 +\\|$", out)))
  r2 <- stats::median(model_stats(es$fit)$r_squared)
  expect_true(any(grepl(sprintf("^\\|R-squared .*\\| +%s\\|", formatC(r2, digits = 3, format = "fg")), out)))
  expect_true("Table: Tests over (-1,1)" %in% out)
  expect_true(any(grepl("^\\|\\(-1,1\\) +\\| 12\\|", out)))
  expect_equal(sum(grepl("^\\|-?[0-9]+ +\\| 12\\|", out)), 16)   # one AAR row per event day
})

test_that("an es_fit is reported with the default tests, and tiny samples skip diagnostics", {
  f <- es_fit(small_data(n = 6))
  out <- section(f, "design", advice = FALSE)
  expect_true(any(grepl("Kolari-Pynnonen generalized rank", out, fixed = TRUE)))
  tiny <- es_fit(small_data(n = 2))
  out <- suppressWarnings(section(tiny, "diagnostics"))
  expect_true("Diagnostics need at least 3 events with a defined measure." %in% out)
})

test_that("es_report checks its arguments", {
  es <- study()
  dir <- withr::local_tempdir()
  f <- file.path(dir, "r.md")
  expect_error(es_report(1, f), "event_study or es_fit")
  expect_error(es_report(es, f, format = "odt"), "one or more of")
  expect_error(es_report(es, f, sections = "appendix"), "`sections`")
  expect_error(es_report(es, f, title = NA), "`title`")
  expect_error(es_report(es, f, advice = "yes"), "`advice`")
  expect_error(es_report(es, file.path(dir, "no", "r.md")), "does not exist")
})

test_that("the template is an RStudio template", {
  path <- system.file("rmarkdown", "templates", "event_study_report", package = "eventstudyfin")
  yml <- readLines(file.path(path, "template.yaml"))
  expect_true(any(startsWith(yml, "name: Event study report")))
  expect_true(any(startsWith(yml, "description:")))
  expect_true("create_dir: false" %in% yml)
  rmd <- readLines(file.path(path, "skeleton", "skeleton.Rmd"))
  expect_true("  x: null" %in% rmd)
  expect_true(any(grepl("es_report_section(", rmd, fixed = TRUE)))
})
