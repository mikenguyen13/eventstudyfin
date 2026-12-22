fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt", quiet = TRUE), quiet = TRUE)
es <- event_study(sim_returns, sim_events, market = "mkt", quiet = TRUE)
cs <- es_cross_section(fit, car ~ size)
broom_cols <- c("term", "estimate", "std.error", "statistic", "p.value")

test_that("coefficient tidiers use broom column names and honour conf.int", {
  for (x in list(es, fit, cs)) {
    td <- tidy(x)
    expect_true(all(broom_cols %in% names(td)))
    expect_false(any(c("p_value", "std_error", "stars") %in% names(td)))
    ci <- tidy(x, conf.int = TRUE, conf.level = 0.9)
    expect_true(all(ci$conf.low <= ci$estimate & ci$estimate <= ci$conf.high, na.rm = TRUE))
  }
  expect_equal(tidy(es)$std.error, abs(es$tests$estimate / es$tests$statistic))
  expect_equal(tidy(fit)$term[1], "AAR[-10]")
  expect_error(tidy(cs, conf.int = TRUE, conf.level = 2), class = "eventstudyfin_error")
})

test_that("glance reports nobs and broom fit statistics", {
  g <- glance(cs)
  expect_equal(g$nobs, nobs(cs))
  expect_equal(g$r.squared, cs$r_squared)
  expect_equal(glance(fit)$nobs, nobs(fit))
  expect_equal(nobs(es), nrow(es$fit$params))
})

test_that("regression accessors agree with lm()", {
  tab <- cs$data
  m <- lm(car ~ size, data = tab)
  expect_equal(coef(cs), coef(m))
  expect_equal(unname(fitted(cs)), unname(fitted(m)))
  expect_equal(unname(residuals(cs)), unname(residuals(m)))
  expect_equal(df.residual(cs), df.residual(m))
  cl <- es_cross_section(fit, car ~ size, se = "classical")
  expect_equal(vcov(cl), vcov(m), ignore_attr = TRUE)
  expect_equal(confint(cl), confint(m), ignore_attr = TRUE)
  ti <- tidy(cl, conf.int = TRUE)
  expect_equal(ti$conf.low, unname(confint(m)[, 1]))
  au <- augment(cs)
  expect_equal(nrow(au), nobs(cs))
  expect_equal(au$.fitted + au$.resid, au$car)
})

test_that("calendar-time fits expose vcov, residuals and augment", {
  ct <- es_calendar_time(es$data, window = c(0, 20), model = "market")
  expect_equal(sqrt(diag(vcov(ct))), stats::setNames(ct$coef$std_error, ct$coef$term))
  expect_equal(length(residuals(ct)), nobs(ct))
  expect_equal(nrow(augment(ct)), nobs(ct))
  expect_equal(colnames(confint(ct)), c("2.5 %", "97.5 %"))
})

test_that("portfolio cross-section stores a covariance matching its standard errors", {
  pf <- es_cross_section(fit, car ~ size, portfolio = TRUE)
  expect_equal(unname(sqrt(diag(vcov(pf)))), pf$coef$std_error)
})

test_that("lmtest::coeftest and modelsummary read the fits", {
  skip_if_not_installed("lmtest")
  ct <- lmtest::coeftest(cs)
  expect_equal(unname(ct[, "Std. Error"]), tidy(cs)$std.error)
  skip_if_not_installed("modelsummary")
  skip_if_not_installed("broom") # modelsummary reads goodness of fit through broom
  ms <- modelsummary::modelsummary(list(cs, es), output = "data.frame", gof_map = "nobs")
  expect_true(any(grepl("^\\(", ms[[4]]))) # standard errors rendered in parentheses
  expect_true("Num.Obs." %in% ms$term)
})

test_that("texreg, gtsummary and car read the fits", {
  td <- tidy(cs)
  skip_if_not_installed("texreg")
  # texreg drops glance()'s text columns, with a warning
  tr <- suppressWarnings(texreg::extract(cs))
  expect_equal(tr@coef, td$estimate)
  expect_equal(tr@se, td$std.error)
  skip_if_not_installed("car")
  lh <- car::linearHypothesis(cs, "size")
  expect_equal(lh$Chisq[2], td$statistic[td$term == "size"]^2)
  skip_if_not_installed("gtsummary")
  skip_if_not_installed("broom.helpers")
  tb <- suppressMessages(gtsummary::tbl_regression(cs, intercept = TRUE))$table_body
  expect_equal(tb$estimate, td$estimate)
  expect_equal(tb$std.error, td$std.error)
})

test_that("causalverse sets tables and figures in a journal's style", {
  skip_if_not_installed("causalverse", "1.1.0")
  # causalverse is GitHub-only with heavy dependencies, so it is looked up at
  # run time rather than declared in Suggests.
  cv <- function(f) getExportedValue("causalverse", f)
  jt <- cv("journal_table")(list("CAR" = cs), journal = "jf")
  expect_true("size" %in% jt$body[, 1])
  expect_true("AAR[0]" %in% cv("journal_table")(tidy(fit), journal = "jf")$body[, 1])
  p <- autoplot(fit) + cv("theme_journal")("jf")
  expect_equal(nrow(cv("journal_check")(p, "jf", width = 6.5)), 0)
})

test_that("augment, as_tibble and fortify bridge to dplyr and ggplot2", {
  au <- augment(fit)
  expect_equal(au$.resid, au$ar)
  expect_s3_class(tibble::as_tibble(fit), "tbl_df")
  expect_equal(nrow(as.data.frame(es$data)), nrow(es$data$panel))
  p <- ggplot2::ggplot(fit, ggplot2::aes(event_time, caar)) +
    ggplot2::geom_line()
  expect_s3_class(p, "ggplot")
  expect_equal(nrow(p$data), nrow(es_aar(fit)))
  expect_equal(tidy(es$data), es$data$events)
})

test_that("autoplot leaves the theme to the user", {
  for (p in list(autoplot(fit), autoplot(cs), autoplot(es))) expect_length(p$theme, 0)
})

test_that("method registrations go through generics, ggplot2 and stats", {
  ns <- readLines(system.file("NAMESPACE", package = "eventstudyfin"))
  bare <- grep("^S3method\\((tidy|glance|augment|autoplot|fortify|coef|vcov|nobs)\\b", ns, value = TRUE)
  expect_length(bare, 0)
})

test_that("every object coerces to its natural table", {
  expect_equal(tibble::as_tibble(es$data), tibble::as_tibble(es$data$panel))
  expect_equal(tibble::as_tibble(es), es_ar(es$fit))
  expect_equal(as.data.frame(fit), as.data.frame(es_ar(fit)))
  expect_equal(as.data.frame(es), as.data.frame(es_ar(es$fit)))
  expect_equal(ggplot2::fortify(es), es_aar(es$fit))
  expect_equal(confint(cs, "size"), confint(cs)["size", , drop = FALSE])
})

test_that("glance counts the events and firms of an es_data sample", {
  g <- glance(es$data)
  ev <- es$data$events
  expect_equal(g$nobs, nrow(es$data$panel))
  expect_equal(c(g$n_events, g$n_kept + g$n_dropped), c(nrow(ev), nrow(ev)))
  expect_equal(g$n_firms, length(unique(sim_returns$firm)))
  expect_equal(g$event_window, "(-10,10)")
})
