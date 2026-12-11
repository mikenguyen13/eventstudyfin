# Render an event-study report

Writes a report of an event study: design, abnormal returns, tests,
diagnostics, advice and references, opened by a plain-language summary.
HTML, PDF and Word output are rendered by rmarkdown, which needs pandoc
(and LaTeX for PDF); Markdown output needs only knitr. A format whose
toolchain is missing is skipped with a message.

## Usage

``` r
es_report(
  x,
  file = "event_study_report.html",
  format = c("html", "pdf", "docx", "md"),
  title = "Event study report",
  author = NULL,
  sections = c("summary", "design", "results", "diagnostics", "robustness", "references"),
  advice = TRUE,
  ...
)

es_report_section(
  x,
  section = c("summary", "design", "results", "diagnostics", "robustness", "references"),
  format = NULL,
  advice = TRUE,
  ...
)
```

## Arguments

- x:

  An
  [`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
  result, an
  [`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
  (then tested with the default battery of
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)),
  or an
  [`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
  result (then the robustness section adds the battery and its
  specification curve).

- file:

  Output path. With several formats, its extension is replaced for each.

- format:

  For `es_report()`: one or more of `"html"`, `"pdf"`, `"docx"` and
  `"md"`; default from the extension of `file`. For
  `es_report_section()`: the target format, which sets the escaping;
  default from the document being knitted (`"md"` outside rmarkdown).

- title, author:

  Title and optional author.

- sections, section:

  Sections to include, in order; see Details.

- advice:

  Include
  [`es_advise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md)
  recommendations? `TRUE`, `FALSE`, or an `es_advice` object computed
  earlier (for instance with an `llm`).

- ...:

  Passed to
  [`es_advise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md),
  e.g. `llm`.

## Value

`es_report()`: the paths written, invisibly. `es_report_section()`
prints Markdown (and plots) and returns `x` invisibly.

## Details

The report is the R Markdown template `event_study_report` shipped with
the package, also offered by RStudio under *File \> New File \> R
Markdown \> From Template*; knitted by hand it reports on the bundled
example data. `es_report()` renders a copy in a temporary directory, so
nothing is written into the package library. `es_report_section()`
prints the same sections into a chunk of your own R Markdown or Quarto
document (chunk option `results = "asis"`).

**Sections** (`sections`):

- `"summary"`: the headline result in words, with the joint-hypothesis
  caveat.

- `"design"`: events in and out, windows, model and tests; the sample
  attrition
  ([`es_attrition()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_attrition.md));
  the model fit across events (R-squared, residual standard deviation
  and coefficients, as in
  [`es_export()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_export.md)).

- `"results"`: AAR/CAAR table and plot, the test table
  ([`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md))
  and the distribution of CARs.

- `"diagnostics"`: the
  [`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
  checks and the test-choice advice of
  [`es_advise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md).

- `"robustness"`: which reported tests survive the flagged problems, and
  the robustness advice.

- `"references"`: full citations of the model, tests and advice used.

**Wording.** The summary reads each test's own p-value, never an average
of per-event p-values: `NA` is "not evaluable", p \< 0.01 "strongly
significant", p \< 0.05 "significant", p \< 0.10 "marginally
significant", and otherwise "not statistically significant". The
headline test is the first reported test that survives every problem
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
flags (else the first reported test). Every test of abnormal returns is
a joint test of the event's effect and of the expected-return model
(MacKinlay 1997), and the summary says so.

**Escaping.** Free text (title, author, labels, advice) is escaped for
the output: LaTeX specials for PDF, XML specials for Word and HTML, and
Markdown syntax for all formats.

## References

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

## See also

[`es_export()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_export.md)
for the tables as CSV, Excel, LaTeX, HTML or Markdown;
[`es_advise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md)
for the advice alone.

Other reporting:
[`es_advise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md),
[`es_attrition()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_attrition.md),
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
[`es_export()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_export.md),
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md),
[`es_windows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_windows.md)

## Examples

``` r
es <- event_study(sim_returns, sim_events, market = "mkt", quiet = TRUE)
if (requireNamespace("knitr", quietly = TRUE)) {
  md <- es_report(es, file.path(tempdir(), "report.md"), sections = "summary")
  cat(readLines(md, n = 12), sep = "\n")
}
#> # Event study report
#> 
#> 2026-12-11
#> 
#> ## Summary
#> 
#> The sample has 40 events, of which 40 enter the analysis (0 dropped). Expected-return model: Market model, estimated over (-250,-11); event window (-10,10).
#> 
#> Over (-1,1) the CAAR is 1.86% (median 1.59%, 72% of events positive, N = 40). By the Cross-sectional t test, which survives every problem the diagnostics flag, it is strongly significant (t = 3.14, p = 0.003). 7 of 7 evaluable tests reject a zero CAAR at the 5% level. 
#> 
#> *Every test here is a joint test of the event's effect and of the Market model as the benchmark: a rejection can also mean that the model misprices these firms in the event window (the joint-hypothesis problem; MacKinlay 1997).*
es_report_section(es, "summary")
#> ## Summary
#> 
#> The sample has 40 events, of which 40 enter the analysis (0 dropped). Expected-return model: Market model, estimated over (-250,-11); event window (-10,10).
#> 
#> Over (-1,1) the CAAR is 1.86% (median 1.59%, 72% of events positive, N = 40). By the Cross-sectional t test, which survives every problem the diagnostics flag, it is strongly significant (t = 3.14, p = 0.003). 7 of 7 evaluable tests reject a zero CAAR at the 5% level. 
#> 
#> *Every test here is a joint test of the event's effect and of the Market model as the benchmark: a rejection can also mean that the model misprices these firms in the event window (the joint-hypothesis problem; MacKinlay 1997).*
#> 
if (FALSE) { # \dontrun{
# needs pandoc (and LaTeX for pdf)
es_report(es, file.path(tempdir(), "report.html"),
  format = c("html", "docx", "pdf"),
  author = "A. Researcher"
)
} # }
```
