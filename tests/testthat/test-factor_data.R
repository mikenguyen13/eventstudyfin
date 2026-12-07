# Offline: small files in each source's published layout stand in for the
# downloads, and fetch_url() is mocked to return them.

fake_french <- function(name) {
  data <- if (grepl("Mom", name)) {
    data.frame(date = c(20240102, 20240103), WML = c(0.5, -99.99))
  } else {
    data.frame(
      date = c(20240102, 20240103), `Mkt-RF` = c(1.2, -0.4), SMB = c(0.1, 0.2),
      HML = c(-0.3, 0.0), RMW = c(0.1, -100), CMA = c(0.2, 0.1), RF = c(0.02, 0.02), check.names = FALSE
    )
  }
  list(subsets = tibble::tibble(name = "main", data = list(data)))
}

test_that("es_french_factors() names regional files and cleans them", {
  expect_equal(french_name("ff3_daily", "US"), "Fama/French 3 Factors [Daily]")
  expect_equal(french_name("ff5_monthly", "US"), "Fama/French 5 Factors (2x3)")
  expect_equal(french_name("ff3_daily", "Europe"), "Fama/French European 3 Factors [Daily]")
  expect_equal(french_name("ff5_monthly", "Emerging"), "Fama/French Emerging 5 Factors")
  expect_equal(french_name("mom_daily", "Developed ex US"), "Developed ex US Momentum Factor (Mom) [Daily]")
  expect_equal(french_name("mom_monthly", "North America"), "North American Momentum Factor (Mom)")
  expect_true(is.na(french_name("ff5_daily", "Emerging")))
  expect_true(is.na(french_name("ff3_monthly", "Emerging")))

  asked <- character()
  fake <- function(name) {
    asked <<- c(asked, name)
    fake_french(name)
  }
  ff <- es_french_factors(c("ff5_daily", "mom_daily"), region = "Japan", download = fake)
  expect_equal(asked, c("Fama/French Japanese 5 Factors [Daily]", "Japanese Momentum Factor (Mom) [Daily]"))
  expect_equal(ff$umd, c(0.005, NA))
  expect_equal(ff$rmw, c(0.001, NA))
  expect_error(es_french_factors("ff3_daily", region = "Emerging", download = fake), "five-factor")
  expect_error(es_french_factors("ff3_daily", region = "Mars"), class = "eventstudyfin_error_input")
})

test_that("factor_date() reads every published date format", {
  expect_equal(
    factor_date(c("20240131", "2024-01-31", "1/31/2024", " 20240131 "), "daily"),
    as.Date(rep("2024-01-31", 4))
  )
  expect_equal(
    factor_date(c(202402, "2024-02-27", "02/29/2024", "2024-02-01"), "monthly"),
    as.Date(rep("2024-02-29", 4))
  )
  expect_equal(month_end(as.Date(c("2023-12-05", NA))), as.Date(c("2023-12-31", NA)))
})

# Write the source files and return a fetch_url() replacement serving them.
local_factor_files <- function(env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  path <- function(f) file.path(dir, f)
  writeLines(c(
    "<a href='/uploads/1/q5_factors_daily_2024.csv'>q5_factors_daily_2024.csv</a>",
    "<p><a href=\"uploads/1/q5_factors_daily_2025.csv\">q5_factors_daily_2025.csv</a></p>",
    "<a href=\"https://global-q.org/uploads/1/q5_factors_monthly_2025.csv\">monthly</a>"
  ), path("q.html"))
  writeLines(c("date,R_F,R_MKT,R_ME,R_IA,R_ROE,R_EG", "2024-01-02,0.02,1.1,0.5,0.1,-0.2,0.3",
    "2024-01-03,0.02,-0.4,0.1,0.2,0.3,0.4"), path("qd.csv"))
  writeLines(c("year,month,R_F,R_MKT,R_ME,R_IA,R_ROE,R_EG", "2024,1,0.4,2,1,2,3,4"), path("qm.csv"))
  writeLines(c("DATE,MKTRF,SMB,MGMT,PERF,RF", "20240102,0.011,0.001,0.002,0.003,0.0002",
    "20240103,-0.004,0.004,0.005,0.006,0.0002"), path("sy.csv"))
  writeLines(c("YYYYMM,MKTRF,SMB,MGMT,PERF,RF", "202401,0.02,0.01,0.02,0.03,0.004"), path("sym.csv"))
  function(url, ext = "tmp") {
    f <- switch(sub(".*/", "", url),
      "factors.html" = "q.html", "q5_factors_daily_2025.csv" = "qd.csv",
      "q5_factors_monthly_2025.csv" = "qm.csv", "M4d.csv" = "sy.csv", "M4.csv" = "sym.csv",
      "DHS_factors.xlsx" = "dhs.xlsx", "The-Devil-in-HMLs-Details-Factors-Monthly.xlsx" = "aqr.xlsx",
      stop("unexpected url ", url)
    )
    path(f)
  }
}

test_that("es_factors() merges the sources a model needs, in decimals", {
  fetch <- local_factor_files()
  real <- es_french_factors
  french <- function(dataset, region, cache, refresh) real(dataset, region = region, download = fake_french)
  urls <- character()
  local_mocked_bindings(fetch_url = function(url, ext = "tmp") {
    urls <<- c(urls, url)
    fetch(url, ext)
  }, es_french_factors = french)
  f <- es_factors(c("q5", "sy4"))
  expect_true("https://global-q.org/uploads/1/q5_factors_daily_2025.csv" %in% urls)
  expect_named(f, c("date", "market", "rf", "mktrf", "me", "ia", "roe", "eg", "smb_sy", "mgmt", "perf"))
  expect_equal(f$me, c(0.005, 0.001))
  expect_equal(f$eg, c(0.003, 0.004))
  expect_equal(f$perf, c(0.003, 0.006))
  expect_equal(f$mktrf, c(0.012, -0.004))
  m <- es_factors("q4", frequency = "monthly")
  expect_equal(m$roe[m$date == as.Date("2024-01-31")], 0.03)
  # FF6 takes SMB and HML from the five-factor file
  expect_named(es_factors("ff6"), c("date", "market", "rf", "mktrf", "smb", "hml", "rmw", "cma", "umd"))
})

test_that("es_factors() reads the DHS and AQR spreadsheets", {
  skip_if_not_installed("readxl")
  skip_if_not_installed("writexl")
  fetch <- local_factor_files()
  dir <- dirname(fetch("x/M4.csv"))
  writexl::write_xlsx(list(`DHS factors` = data.frame(date = c(202401, 202402), PEAD = c(1, 2), FIN = c(-1, 0.5))),
    file.path(dir, "dhs.xlsx")
  )
  notes <- as.data.frame(matrix("note", 17, 3))
  head_rows <- data.frame(V1 = c("", "DATE", "01/31/2024", "02/29/2024"), V2 = c("", "AUS", "0.1", "0.2"),
    V3 = c("Country", "USA", "0.011", "")
  )
  sheet <- rbind(notes, head_rows)
  writexl::write_xlsx(list(`HML Devil` = sheet), file.path(dir, "aqr.xlsx"), col_names = FALSE)
  french <- function(dataset, region, cache, refresh) {
    tibble::tibble(date = as.Date(c("2024-01-31", "2024-02-29")), mktrf = 0.01, smb = 0, umd = 0, rf = 0, market = 0.01)
  }
  local_mocked_bindings(fetch_url = fetch, es_french_factors = french)
  d <- es_factors("dhs3", frequency = "monthly")
  expect_equal(d$pead, c(0.01, 0.02))
  expect_equal(d$fin, c(-0.01, 0.005))
  b <- es_factors("bs6", frequency = "monthly")
  expect_equal(b$hml_m, c(0.011, NA))
  expect_equal(b$ia, c(0.02, NA))
})

test_that("es_factors() explains what cannot be downloaded", {
  expect_error(es_factors("dhs3"), "monthly only")
  expect_error(es_factors("q5", region = "Europe"), "US only")
  expect_error(es_factors(es_linear_model("mine", "industry")), "No published source")
  expect_error(es_factors("market"), "no factor roles")
  expect_error(es_factors("ff3", frequency = "weekly"), class = "eventstudyfin_error_input")
})

test_that("es_jkp_factors() pivots the long files to one column per factor", {
  skip_if(!nzchar(Sys.which("zip")) && !nzchar(Sys.getenv("R_ZIPCMD")), "no zip program")
  dir <- withr::local_tempdir()
  zip_csv <- function(x, name) {
    csv <- file.path(dir, paste0(name, ".csv"))
    utils::write.csv(x, csv, row.names = FALSE, quote = FALSE)
    withr::with_dir(dir, utils::zip(paste0(name, ".zip"), basename(csv), flags = "-q"))
    file.path(dir, paste0(name, ".zip"))
  }
  long <- data.frame(
    location = "usa", name = rep(c("be_me", "ret_12_1"), each = 2), freq = "daily",
    weighting = "vw_cap", direction = 1, n_stocks = 10, n_stocks_min = 5,
    date = rep(c("2024-01-03", "2024-01-02"), 2), ret = c("0.01", "na", "0.03", "0.04")
  )
  files <- c(all = zip_csv(long, "all"), mkt = zip_csv(transform(long[1:2, ], name = "mkt"), "mkt"))
  urls <- character()
  local_mocked_bindings(fetch_url = function(url, ext) {
    urls <<- c(urls, url)
    if (grepl("mkt", url)) files[["mkt"]] else files[["all"]]
  })
  z <- es_jkp_factors("USA")
  expect_named(z, c("date", "be_me", "ret_12_1", "mktrf"))
  expect_equal(z$date, as.Date(c("2024-01-02", "2024-01-03")))
  expect_equal(z$be_me, c(NA, 0.01))
  expect_equal(z$ret_12_1, c(0.04, 0.03))
  expect_equal(
    urls[1],
    "https://jkpfactors-data.s3.amazonaws.com/public/%5Busa%5D_%5Ball_factors%5D_%5Bdaily%5D_%5Bvw_cap%5D.zip"
  )
  expect_named(es_jkp_factors(market = FALSE, frequency = "monthly"), c("date", "be_me", "ret_12_1"))
  expect_error(es_jkp_factors(weighting = "cap"), class = "eventstudyfin_error_input")
  expect_error(es_jkp_factors(market = NA), "TRUE or FALSE")
})

test_that("es_cz_factors() reads the wide parquet release", {
  skip_if_not_installed("nanoparquet")
  pq <- withr::local_tempfile(fileext = ".parquet")
  nanoparquet::write_parquet(
    data.frame(date = as.Date(c("2025-11-28", "2025-12-31")), AM = c(3.76, 0.38), Accruals = c(NA, -1)), pq
  )
  local_mocked_bindings(fetch_url = function(url, ext) {
    expect_match(url, "resolve/Data-Release-2026.10/Portfolios/Full%20Sets%20OP/PredictorLSretWide.parquet", fixed = TRUE)
    pq
  })
  cz <- es_cz_factors(release = "Data-Release-2026.10")
  expect_equal(cz$date, as.Date(c("2025-11-30", "2025-12-31")))
  expect_equal(cz$AM, c(0.0376, 0.0038))
  expect_equal(cz$Accruals, c(NA, -0.01))
})

test_that("fetch_url() turns a failed download into a source error", {
  missing <- file.path(withr::local_tempdir(), "none.csv")
  expect_error(suppressWarnings(fetch_url(paste0("file:///", missing))), class = "eventstudyfin_error_source")
})
