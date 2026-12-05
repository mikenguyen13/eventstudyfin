test_that("es_find_dates finds each format with exact matches and positions", {
  x <- c(a = "Announced Friday, March 5, 2021; closed 2021-06-30.",
         b = "Ad-hoc 05.03.2021, AGM 31.02.2021 and 2021-13-01.",
         c = "Filed 04/01/2021 (5th of April, 2021), effective 05-Mar-2021.")
  f <- es_find_dates(x)
  expect_s3_class(f, "tbl_df")
  expect_equal(names(f), c("doc_id", "match", "date", "start", "end", "format"))
  expect_equal(f$doc_id, c("a", "a", "b", "c", "c", "c"))
  expect_equal(f$match, c("Friday, March 5, 2021", "2021-06-30", "05.03.2021", "04/01/2021",
                          "5th of April, 2021", "05-Mar-2021"))
  expect_equal(f$date, as.Date(c("2021-03-05", "2021-06-30", "2021-03-05", "2021-04-01",
                                 "2021-04-05", "2021-03-05")))
  expect_equal(f$format, c("month_day", "iso", "dot", "slash", "day_month", "day_month"))
  expect_equal(f$start, c(11L, 41L, 8L, 7L, 19L, 50L))
  expect_equal(unname(substring(x[f$doc_id], f$start, f$end)), f$match)
})

test_that("es_find_dates handles names, case, ordinals and the slash order", {
  f <- es_find_dates(c("MARCH 5TH, 2021", "Sept. 9 2020", "9 Sep 2020", "Wed 1 July 2020",
                       "dec 31, 1999"))
  expect_equal(f$date, as.Date(c("2021-03-05", "2020-09-09", "2020-09-09", "2020-07-01",
                                 "1999-12-31")))
  expect_equal(f$match[4], "Wed 1 July 2020")
  expect_equal(f$doc_id, 1:5)
  expect_equal(es_find_dates("on 04/01/2021")$date, as.Date("2021-04-01"))
  expect_equal(es_find_dates("on 04/01/2021", order = "dmy")$date, as.Date("2021-01-04"))
  # day 13 cannot be a month, so the date is dropped rather than guessed
  expect_equal(nrow(es_find_dates("on 13/01/2021")), 0)
  expect_equal(es_find_dates("on 13/01/2021", order = "dmy")$date, as.Date("2021-01-13"))
})

test_that("es_find_dates drops invalid dates and partial numbers", {
  expect_equal(nrow(es_find_dates("31.02.2020 2021-02-29 30 February 2021 April 31, 2020")), 0)
  expect_equal(es_find_dates("2020-02-29")$date, as.Date("2020-02-29"))
  none <- es_find_dates(c("12021-03-05", "105.03.2021", "2021-03-051", "1/2/20211", "March 2021",
                          NA, ""))
  expect_equal(nrow(none), 0)
  expect_s3_class(none$date, "Date")
  expect_type(none$doc_id, "integer")
  expect_equal(es_find_dates("x 2021-03-05 5 March 2021", formats = "day_month")$match, "5 March 2021")
  expect_equal(es_find_dates(c("2021-03-05", "x"), doc_id = c("p", "q"))$doc_id, "p")
  expect_error(es_find_dates("x", formats = "ydm"), "must be one or more")
  expect_error(es_find_dates(c("x", "y"), doc_id = 1), "one id per document")
  expect_error(es_find_dates(1), "character vector")
})

test_that("tokenisation and word counts follow the documented rules", {
  out <- es_content_analysis(c("Don’t stop: year-end U.S. results, 3.5%!", "", NA),
                             list(neg = c("don't", "stop")))
  expect_equal(out$n_words, c(8L, 0L, 0L))
  expect_equal(out$neg, c(2L, 0L, 0L))
  expect_equal(out$neg_share, c(2 / 8, NA, NA))
  expect_equal(es_content_analysis("U.S. year-end", list(a = c("u s", "year-end", "year")))$a, 2L)
})

test_that("wildcards match within words", {
  txt <- "Profit, profits and profitability rose; the nonprofit unit lost profit."
  n <- function(term) es_content_analysis(txt, list(x = term))$x
  expect_equal(n("profit"), 2L)
  expect_equal(n("profit*"), 4L)
  expect_equal(n("*profit"), 3L)
  expect_equal(n("pro*ity"), 1L)
  expect_equal(n("*"), 10L)
  expect_equal(n("profit* rose"), 1L)
})

test_that("case handling", {
  txt <- "Profit and PROFIT and profit"
  expect_equal(es_content_analysis(txt, list(x = "profit"))$x, 3L)
  expect_equal(es_content_analysis(txt, list(x = "Profit"))$x, 3L)
  expect_equal(es_content_analysis(txt, list(x = "profit"), ignore_case = FALSE)$x, 1L)
  expect_equal(es_content_analysis(txt, list(x = "PROF*"), ignore_case = FALSE)$x, 1L)
})

test_that("proximity terms count pairs within the distance bounds", {
  # income(1) rose(2) sharply(3) and(4) increased(5): distance 4
  txt <- "Income rose sharply and increased."
  n <- function(term, ...) es_content_analysis(txt, list(x = term), ...)$x
  expect_equal(n("income{1,3}increase*"), 0L)
  expect_equal(n("income{1,4}increase*"), 1L)
  expect_equal(n("income{4,4}increase*"), 1L)
  expect_equal(n("income{5,9}increase*"), 0L)
  expect_equal(n("income { 1 , 4 } increase*"), 1L)
  # either order unless ordered = TRUE
  expect_equal(n("increase*{1,4}income"), 1L)
  expect_equal(n("increase*{1,4}income", ordered = TRUE), 0L)
  expect_equal(n("income{1,4}increase*", ordered = TRUE), 1L)
  # adjacent words are 1 apart, so {1,1} is a phrase
  expect_equal(n("income{1,1}rose"), n("income rose"))
  # every pair of positions counts once
  pp <- function(t, term) es_content_analysis(t, list(x = term))$x
  expect_equal(pp("profit profit increase", "profit{1,2}increase"), 2L)
  expect_equal(pp("profit increase profit", "profit{1,2}increase"), 2L)
  expect_equal(pp("up down up", "up{1,2}up"), 1L)
  # phrase parts: distance from the end of one part to the start of the other
  expect_equal(pp("net income sharply rose", "net income{2,2}rose"), 1L)
  expect_equal(pp("rose sharply net income", "net income{2,2}rose"), 1L)
  # pairs do not cross documents
  expect_equal(pp(c("profit", "increase"), "profit{1,5}increase"), c(0L, 0L))
})

test_that("es_content_analysis output: categories, shares and dictionary forms", {
  news <- c(n1 = "Net income increased 12%; the profit outlook improved.",
            n2 = "Income fell. Analysts expect the decline in profitability to continue.",
            n3 = "The company did not increase its net income.")
  dict <- list(positive = c("increase*", "improv*", "profit*", "profit*"),
               negative = c("fell", "declin*"),
               income_up = "income{1,3}increase*")
  out <- es_content_analysis(news, dict, doc_id = 3:1)
  expect_equal(names(out), c("doc_id", "n_words", "positive", "negative", "income_up",
                             "positive_share", "negative_share", "income_up_share"))
  expect_equal(out$doc_id, 3:1)
  expect_equal(out$n_words, c(8L, 10L, 8L))
  expect_equal(out$positive, c(3L, 1L, 1L))
  expect_equal(out$negative, c(0L, 2L, 0L))
  expect_equal(out$income_up, c(1L, 0L, 1L))
  expect_equal(out$positive_share, c(3 / 8, 1 / 10, 1 / 8))
  vec <- es_content_analysis(news, c(neg = "fell", neg = "declin*", pos = "improv*"))
  expect_equal(vec$neg, c(0L, 2L, 0L))
  expect_equal(vec$pos, c(1L, 0L, 0L))
})

test_that("es_content_analysis rejects malformed dictionaries", {
  err <- function(d) expect_error(es_content_analysis("a b", d), class = "eventstudyfin_error_dictionary")
  err(list("a"))
  err(list(a = character()))
  err(list(a = "x", a = "y"))
  err(list(n_words = "x"))
  err(list(a = "x{2}y"))
  err(list(a = "x{0,2}y"))
  err(list(a = "x{3,2}y"))
  err(list(a = "x{1,2}y{1,2}z"))
  err(list(a = "{1,2}y"))
  err(list(a = "..."))
  expect_error(es_content_analysis("a", list(a = "a"), ordered = NA), "TRUE or FALSE")
})

test_that("es_surprise arithmetic", {
  a <- c(1.1, 0.9, 2, 0.5)
  e <- c(1, 1, 1.9, 0.55)
  expect_equal(es_surprise(a, e)$surprise, a - e)
  expect_equal(es_surprise(a, e, scale = c(40, 20, 80, 10), method = "scaled")$surprise,
               (a - e) / c(40, 20, 80, 10))
  expect_equal(es_surprise(a, e, scale = abs(e), method = "scaled")$surprise, (a - e) / abs(e))
  expect_equal(es_surprise(a, e, method = "standardized")$surprise, (a - e) / sd(a - e))
  expect_equal(es_surprise(a, e, scale = 0.2, method = "standardized")$surprise, (a - e) / 0.2)
  by <- c("q1", "q1", "q2", "q2")
  s <- a - e
  expect_equal(es_surprise(a, e, method = "standardized", by = by)$surprise,
               c(s[1:2] / sd(s[1:2]), s[3:4] / sd(s[3:4])))
  expect_warning(z <- es_surprise(a, e, scale = c(1, 0, NA, 1), method = "scaled"),
                 "2 surprises set to NA", class = "eventstudyfin_warning")
  expect_equal(is.na(z$surprise), c(FALSE, TRUE, TRUE, FALSE))
  expect_named(es_surprise(a, e), "surprise")
  expect_error(es_surprise(a, e, scale = 1), "not used")
  expect_error(es_surprise(a, e, method = "scaled"), "needs `scale`")
  expect_error(es_surprise(a, e, scale = -1, method = "scaled"), "negative")
  expect_error(es_surprise(a, e[1:2]), "one per")
  expect_error(es_surprise(a, e, by = c(1, NA, 2, 2)), "non-missing")
})

test_that("es_surprise binning: quantiles within `by` and sign with a dead band", {
  s <- c(-3, -1, 0, 1, 2, 5)
  g <- es_surprise(s, 0, groups = 3)$group
  expect_s3_class(g, "factor")
  expect_equal(levels(g), c("Q1", "Q2", "Q3"))
  expect_equal(as.character(g), c("Q1", "Q1", "Q2", "Q2", "Q3", "Q3"))
  # ties at a breakpoint go to the lower group
  expect_equal(as.character(es_surprise(c(1, 1, 1, 2), 0, groups = 2)$group), c("Q1", "Q1", "Q1", "Q2"))
  q <- rep(c("a", "b"), each = 3)
  expect_equal(as.character(es_surprise(s, 0, groups = 3, by = q)$group),
               c("Q1", "Q2", "Q3", "Q1", "Q2", "Q3"))
  expect_true(is.na(es_surprise(c(1, NA, 3), 0, groups = 2)$group[2]))
  sg <- es_surprise(c(-0.5, -0.1, 0, 0.1, 0.5), 0, groups = "sign", band = 0.1)$group
  expect_equal(as.character(sg), c("negative", "neutral", "neutral", "neutral", "positive"))
  expect_equal(levels(sg), c("negative", "neutral", "positive"))
  expect_equal(as.character(es_surprise(c(-1, 0, 1), 0, groups = "sign")$group),
               c("negative", "neutral", "positive"))
  expect_error(es_surprise(s, 0, groups = 1), "whole number >= 2")
  expect_error(es_surprise(s, 0, groups = "deciles"), "quantile groups")
  expect_error(es_surprise(s, 0, groups = "sign", band = -1), "non-negative")
})
