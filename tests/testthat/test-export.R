study <- function(n = 12, seed = 1, ...) {
  sim <- small_sim(n = n, seed = seed)
  event_study(sim$returns, sim$events, market = "mkt", estimation_window = c(-130, -11),
              event_window = c(-5, 10), min_estimation = 60, quiet = TRUE, ...)
}

test_that("es_export writes one csv per table with the package's numbers", {
  es <- study()
  dir <- withr::local_tempdir()
  p <- es_export(es, file.path(dir, "res.csv"))
  expect_equal(basename(p), paste0("res_", c("ar", "car", "aar", "tests", "models"), ".csv"))
  expect_true(all(file.exists(p)))

  ar <- utils::read.csv(p[1])
  expect_equal(names(ar), c("event_id", "firm", "date", "event_time", "ret", "expected", "ar", "var_ar", "sar"))
  expect_equal(nrow(ar), nrow(es_ar(es$fit)))
  expect_equal(ar$ar, es_ar(es$fit)$ar, tolerance = 1e-10)

  car <- utils::read.csv(p[2])
  expect_equal(car$car, es$car$car, tolerance = 1e-10)
  expect_equal(car$p_value, 2 * stats::pt(-abs(es$car$scar), es$car$df), tolerance = 1e-10)
  expect_true(all(c("size", "true_beta") %in% names(car)))   # event covariates kept

  expect_equal(utils::read.csv(p[3])$caar, es$aar$caar, tolerance = 1e-10)
  expect_equal(utils::read.csv(p[4])$statistic, es$tests$statistic, tolerance = 1e-10)
  expect_equal(utils::read.csv(p[5])$beta_market, es$fit$params$beta_market, tolerance = 1e-10)
})

test_that("the models table adds an R-squared that matches lm()", {
  d <- small_data(n = 4)
  f <- es_fit(d)
  m <- model_stats(f)
  expect_equal(names(m)[1:6], c("event_id", "firm", "n_estimation", "df", "sigma", "r_squared"))
  expect_true(all(c("alpha", "beta_market") %in% names(m)))
  h <- hand_market_model(d, f$params$event_id[2])
  expect_equal(m$r_squared[2], summary(h$model)$r.squared, tolerance = 1e-10)
  expect_equal(m$sigma[2], h$sigma, tolerance = 1e-10)
  # the constant-mean model removes no variance
  expect_equal(model_stats(es_fit(d, model = "mean"))$r_squared, rep(0, nrow(f$params)), tolerance = 1e-10)
})

test_that("es_export writes an xlsx sheet per table", {
  skip_if_not_installed("readxl")
  skip_if_not_installed("writexl")
  es <- study()
  dir <- withr::local_tempdir()
  p <- es_export(es, file.path(dir, "res.xlsx"))
  expect_equal(readxl::excel_sheets(p), c("ar", "car", "aar", "tests", "models"))
  expect_equal(readxl::read_xlsx(p, "car")$car, es$car$car, tolerance = 1e-10)
})

test_that("es_export falls back to openxlsx", {
  skip_if_not_installed("readxl")
  skip_if_not_installed("openxlsx")
  es <- study()
  dir <- withr::local_tempdir()
  local_mocked_bindings(has_pkg = function(pkg) pkg != "writexl")
  p <- es_export(es, file.path(dir, "res2.xlsx"), tables = c("tests", "models"))
  expect_equal(readxl::excel_sheets(p), c("tests", "models"))
  expect_equal(readxl::read_xlsx(p, "tests")$p_value, es$tests$p_value, tolerance = 1e-10)
})

test_that("es_export says which package Excel output needs", {
  local_mocked_bindings(has_pkg = function(pkg) FALSE)
  dir <- withr::local_tempdir()
  expect_error(es_export(study(), file.path(dir, "res.xlsx")), "writexl or openxlsx",
               class = "eventstudyfin_error_dependency")
})

test_that("es_export writes captioned Markdown, LaTeX and HTML documents", {
  skip_if_not_installed("knitr")
  es <- study()
  dir <- withr::local_tempdir()
  md <- readLines(es_export(es, file.path(dir, "res.md"), tables = c("car", "tests")))
  expect_equal(md[1], "# Event study results")
  expect_true(any(md == "Table: Cumulative abnormal returns over (-1,1) by event"))
  expect_true(any(md == "Table: Tests of the CAAR"))
  expect_true(any(grepl("BMP t", md, fixed = TRUE)))   # laid out by es_table()

  tex <- readLines(es_export(es, file.path(dir, "res.tex"), tables = c("models", "tests")))
  expect_equal(tex[1], "\\documentclass{article}")
  expect_equal(utils::tail(tex, 1), "\\end{document}")
  expect_true(any(grepl("\\begin{longtable}", tex, fixed = TRUE)))
  expect_true(any(grepl("event\\_id", tex, fixed = TRUE)))
  expect_true(any(grepl("\\caption{Expected-return model by event: Market model}", tex, fixed = TRUE)))

  html <- readLines(es_export(es, file.path(dir, "res.html"), tables = "aar", digits = 3))
  expect_true(any(grepl("<caption>Average (AAR)", html, fixed = TRUE)))
  expect_equal(utils::tail(html, 1), "</html>")
})

test_that("es_export rounds to significant digits but keeps integers", {
  es <- study()
  dir <- withr::local_tempdir()
  car <- utils::read.csv(es_export(es, file.path(dir, "r.csv"), tables = "car", digits = 3))
  expect_equal(car$car, signif(es$car$car, 3))
  expect_equal(car$n_days, es$car$n_days)
  expect_error(es_export(es, file.path(dir, "r.csv"), digits = 0), "digits")
})

test_that("es_export takes the format from the extension, or as given", {
  es <- study()
  dir <- withr::local_tempdir()
  expect_error(es_export(es, file.path(dir, "res.txt")), "Cannot tell the format")
  p <- es_export(es, file.path(dir, "res.txt"), format = "csv", tables = "aar")
  expect_equal(basename(p), "res_aar.csv")
  expect_error(es_export(es, file.path(dir, "res.csv"), format = "pdf"), "not a valid option")
  expect_error(es_export(es, file.path(dir, "nowhere", "res.csv")), "does not exist")
  expect_error(es_export(es, file.path(dir, "res.csv"), tables = "bhar"), "`tables`")
  expect_error(es_export(es$tests, file.path(dir, "res.csv")), "event_study or es_fit")
})

test_that("an es_fit exports without tests", {
  es <- study()
  dir <- withr::local_tempdir()
  p <- es_export(es$fit, file.path(dir, "fit.csv"))
  expect_equal(basename(p), paste0("fit_", c("ar", "car", "aar", "models"), ".csv"))
  # the default test window of es_test()
  expect_equal(unique(utils::read.csv(p[2])$window_start), -1)
  expect_error(es_export(es$fit, file.path(dir, "fit.csv"), tables = "tests"), "no test results")
})

test_that("escapers neutralise LaTeX, XML and Markdown specials", {
  expect_equal(escape_latex("a_b & 50% {x} #1 $ ~ ^ \\"),
               "a\\_b \\& 50\\% \\{x\\} \\#1 \\$ \\textasciitilde{} \\textasciicircum{} \\textbackslash{}")
  expect_equal(escape_xml("<a href='x'>R&D \"q\""), "&lt;a href=&#39;x&#39;&gt;R&amp;D &quot;q&quot;")
  expect_equal(escape_md("*a_b* [c] `d` #e |f"), "\\*a\\_b\\* \\[c\\] \\`d\\` \\#e \\|f")
})
