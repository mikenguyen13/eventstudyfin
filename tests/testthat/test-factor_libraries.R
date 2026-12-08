test_that("es_french_factors reads regional files, WML and missing codes", {
  asked <- character()
  fake <- function(name) {
    asked <<- c(asked, name)
    data <- if (grepl("Mom", name)) {
      data.frame(date = c(199001, 199002), WML = c(5.45, -99.99))
    } else {
      data.frame(
        date = c(199001, 199002), `Mkt-RF` = c(0.6, 1.6), SMB = 0.1, HML = 0.2, RMW = c(-99.99, 0.3),
        CMA = c(-999, 0.1), RF = 0.7, check.names = FALSE
      )
    }
    list(subsets = tibble::tibble(name = "m", data = list(data)))
  }
  em <- es_french_factors(c("ff5_monthly", "mom_monthly"), download = fake, region = "Emerging")
  expect_equal(asked, c("Fama/French Emerging 5 Factors", "Emerging Momentum Factor (Mom)"))
  expect_equal(em$umd, c(0.0545, NA))
  expect_equal(em$rmw, c(NA, 0.003))
  expect_equal(em$cma, c(NA, 0.001))
  expect_equal(em$market, em$mktrf + em$rf)
  asked <- character()
  es_french_factors(c("ff3_daily", "ff5_daily", "mom_daily"), download = fake, region = "Japan")
  expect_equal(asked, c(
    "Fama/French Japanese 3 Factors [Daily]", "Fama/French Japanese 5 Factors [Daily]",
    "Japanese Momentum Factor (Mom) [Daily]"
  ))
  asked <- character()
  es_french_factors("ff5_daily", download = fake)
  expect_equal(asked, "Fama/French 5 Factors (2x3) [Daily]")
  expect_error(es_french_factors("ff3_daily", download = fake, region = "Emerging"), "five-factor")
  expect_error(es_french_factors(download = fake, region = "Mars"), class = "eventstudyfin_error_input")
  dir <- withr::local_tempdir()
  es_french_factors("ff3_monthly", download = fake, cache = dir, region = "Europe")
  es_french_factors("ff3_monthly", download = fake, cache = dir)
  expect_setequal(list.files(dir), c("french_Europe_ff3_monthly.rds", "french_ff3_monthly.rds"))
})

test_that("es_jkp_factors builds the file URLs and a wide table", {
  urls <- character()
  fake <- function(url) {
    urls <<- c(urls, url)
    file <- utils::URLdecode(basename(url))
    parts <- regmatches(file, gregexpr("(?<=\\[)[^]]+", file, perl = TRUE))[[1]]
    names <- if (parts[2] == "all_themes") c("value", "momentum") else parts[2]
    # monthly dates are month ends
    dates <- if (parts[3] == "monthly") c("2024-01-31", "2024-02-29") else c("2024-01-02", "2024-01-03")
    data.frame(
      location = parts[1], name = rep(names, each = 2), freq = parts[3],
      date = rep(dates, length(names)),
      ret = seq_len(2 * length(names)) / 100, direction = "na"
    )
  }
  jp <- es_jkp_factors("JPN", c("mkt", "be_me"), download = fake)
  expect_equal(names(jp), c("date", "mktrf", "be_me"))
  expect_equal(jp$date, as.Date(c("2024-01-02", "2024-01-03")))
  expect_equal(jp$mktrf, c(0.01, 0.02))
  expect_equal(
    urls[1], "https://jkpfactors-data.s3.amazonaws.com/public/%5Bjpn%5D_%5Bmkt%5D_%5Bdaily%5D_%5Bvw_cap%5D.zip"
  )
  urls <- character()
  two <- es_jkp_factors(c("jpn", "deu"), c("mkt", "all_themes"), "monthly", "ew", download = fake)
  expect_equal(
    names(two),
    c("date", "jpn_mktrf", "jpn_value", "jpn_momentum", "deu_mktrf", "deu_value", "deu_momentum")
  )
  expect_match(urls[4], "%5Bdeu%5D_%5Ball_themes%5D_%5Bmonthly%5D_%5Bew%5D.zip", fixed = TRUE)
  expect_equal(two$jpn_momentum, c(0.03, 0.04))
  expect_error(es_jkp_factors(NA_character_, download = fake), class = "eventstudyfin_error_input")
  expect_error(es_jkp_factors(weighting = "cap", download = fake), class = "eventstudyfin_error_input")
  dir <- withr::local_tempdir()
  n <- length(urls)
  a <- es_jkp_factors("usa", "mkt", download = fake, cache = dir)
  b <- es_jkp_factors("usa", "mkt", download = fake, cache = dir)
  expect_identical(a, b)
  expect_equal(length(urls), n + 1)
})

test_that("es_aqr_factors reads sheets, picks countries and adds the market", {
  url <- NULL
  sheet <- function(v) {
    data.frame(DATE = c("01/02/2024", "01/03/2024"), USA = v, JPN = v / 2, `Global Ex USA` = -v, check.names = FALSE)
  }
  fake <- function(u) {
    url <<- u
    list(
      `BAB Factors` = sheet(c(0.01, 0.02)), MKT = sheet(c(0.004, -0.002)), SMB = sheet(0),
      `HML FF` = sheet(0.001), `HML Devil` = sheet(0.002), UMD = sheet(c(NA, 0.003)),
      RF = data.frame(DATE = c("01/02/2024", "01/03/2024"), `Risk Free Rate` = 0.0002, check.names = FALSE)
    )
  }
  us <- es_aqr_factors(download = fake)
  expect_equal(url, "https://www.aqr.com/-/media/AQR/Documents/Insights/Data-Sets/Betting-Against-Beta-Equity-Factors-Daily.xlsx")
  expect_equal(names(us), c("date", "mktrf", "smb", "hml", "umd", "bab", "hml_devil", "rf", "market"))
  expect_equal(us$date, as.Date(c("2024-01-02", "2024-01-03")))
  expect_equal(us$market, c(0.0042, -0.0018))
  expect_equal(us$umd, c(NA, 0.003))
  two <- es_aqr_factors("qmj_monthly", c("jpn", "global ex usa"), download = fake)
  expect_match(url, "Quality-Minus-Junk-Factors-Monthly.xlsx", fixed = TRUE)
  expect_true(all(c("jpn_mktrf", "global_ex_usa_bab", "jpn_market", "rf") %in% names(two)))
  expect_equal(two$jpn_bab, c(0.005, 0.01))
  expect_error(es_aqr_factors(country = "VNM", download = fake), "no column", class = "eventstudyfin_error_source")
  expect_error(es_aqr_factors("smb_daily", download = fake), class = "eventstudyfin_error_input")
})
