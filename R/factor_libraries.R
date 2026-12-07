#' Global factors of Jensen, Kelly and Pedersen
#'
#' Downloads factor returns from the JKP Global Factor Data
#' (<https://jkpfactors.com>): the market, 153 factors and the 13 themes
#' that group them, for more than 90 countries and five regions, daily or monthly,
#' built the same way in every country (Jensen, Kelly and Pedersen 2023).
#' The result is a date-level table for [es_data()]'s `market_data`.
#'
#' **Names.** `country` takes lower-case ISO 3166-1 alpha-3 codes (`"usa"`,
#' `"jpn"`, `"vnm"`) or the regions `"world"`, `"world_ex_us"`,
#' `"developed"`, `"emerging"` and `"frontier"`. `factors` takes `"mkt"`
#' (the market), factor names such as `"be_me"` (book-to-market) or
#' `"ret_12_1"` (momentum), theme names such as `"value"` or `"momentum"`,
#' or `"all_factors"` and `"all_themes"`. Each country and name is one file.
#' <https://jkpfactors.com/data> lists them, and a combination that does not
#' exist fails with an error.
#'
#' **Units.** Returns are decimal US-dollar returns. The market column,
#' `mktrf`, is the market's return in excess of the US one-month Treasury
#' bill. Factors are long-short returns, signed so that the leg the
#' original study found to earn more is long. Pair them with stock returns
#' in US dollars ([es_convert_currency()]), and take a risk-free rate from
#' [es_french_factors()] or [es_rf_from_yield()] for models that need `rf`.
#'
#' **Weights.** The default capped value weights suit factors but tilt the
#' market toward smaller stocks. For the market of a market model, ask for
#' `weighting = "vw"`.
#'
#' The data are licensed CC BY-NC 4.0: free for non-commercial use with
#' credit to the authors.
#'
#' @param country One or more country or region codes.
#' @param factors One or more market, factor or theme names.
#' @param frequency `"daily"` (default) or `"monthly"` (month-end dates).
#' @param weighting `"vw_cap"` (value weights capped at the NYSE 80th size
#'   percentile, the JKP default), `"vw"` (value weights) or `"ew"` (equal
#'   weights).
#' @param download Function taking a file URL and returning the file as a
#'   data frame with columns `name`, `date` and `ret`. Replace it in tests.
#' @inheritParams es_french_factors
#' @return A tibble with `date` and one column per factor or theme, with
#'   `mkt` named `mktrf`. With several countries, columns are named
#'   `<country>_<factor>`, such as `jpn_mktrf`.
#' @references
#' Jensen, T. I., Kelly, B., & Pedersen, L. H. (2023). Is there a
#' replication crisis in finance? *Journal of Finance*, 78(5), 2465-2518.
#' \doi{10.1111/jofi.13249}
#' @family data sources
#' @family factor libraries
#' @export
#' @examples
#' \dontrun{
#' # Japanese market, value and momentum, daily
#' jp <- es_jkp_factors("jpn", c("mkt", "be_me", "ret_12_1"), cache = es_cache_dir())
#'
#' # each firm's home market, for es_data(market_by = )
#' home <- es_jkp_factors(c("jpn", "deu", "usa"), weighting = "vw")
#' }
es_jkp_factors <- function(country = "usa", factors = "mkt", frequency = c("daily", "monthly"),
                           weighting = c("vw_cap", "vw", "ew"), download = NULL, cache = NULL,
                           refresh = FALSE) {
  frequency <- match_choice(frequency, c("daily", "monthly"), "frequency")
  weighting <- match_choice(weighting, c("vw_cap", "vw", "ew"), "weighting")
  for (a in c("country", "factors")) {
    v <- list(country = country, factors = factors)[[a]]
    es_check(is.character(v) && length(v) > 0 && !anyNA(v) && all(nzchar(v)),
      sprintf("`%s` must be a character vector of JKP names.", a),
      type = "source", fix = "See <https://jkpfactors.com/data>."
    )
  }
  country <- unique(tolower(country))
  download <- download %||% read_zip_csv
  tabs <- lapply(country, function(cn) {
    merge_by_date(lapply(unique(factors), function(f) {
      file <- paste0("[", c(cn, f, frequency, weighting), "]", collapse = "_")
      x <- cached(cache, paste0("jkp_", file), refresh, function() {
        url <- paste0("https://data.jkpfactors.com/public/", utils::URLencode(file, reserved = TRUE), ".zip")
        as.data.frame(download(url))[c("name", "date", "ret")]
      })
      nm <- ifelse(x$name == "mkt", "mktrf", x$name)
      wide_by_name(as.Date(x$date), if (length(country) > 1) paste0(cn, "_", nm) else nm, x$ret)
    }))
  })
  tibble::as_tibble(merge_by_date(tabs))
}

#' AQR factors by country
#'
#' Downloads factor returns from the AQR data library: betting against beta
#' (BAB, Frazzini and Pedersen 2014), quality minus junk (QMJ, Asness,
#' Frazzini and Pedersen 2019) and value measured with the current price
#' (HML Devil, Asness and Frazzini 2013), each with the market, size,
#' value, momentum and risk-free series that come in the same file. They
#' cover the US and 23 other developed countries (from 1926 for the US
#' market) and five aggregates, daily or monthly, built the same way in every
#' country. The result is a date-level table for [es_data()]'s
#' `market_data`.
#'
#' **Units.** Returns are decimal US-dollar excess returns of long-short
#' portfolios. `mktrf` is the market in excess of the US Treasury bill
#' `rf`, and `market` is `mktrf + rf`. Pair them with stock returns in US
#' dollars ([es_convert_currency()]). Files are about 30 MB (daily) and
#' are rebuilt in full at each monthly update, so use `cache`.
#'
#' @param dataset `"bab_daily"` (default), `"bab_monthly"`, `"qmj_daily"`,
#'   `"qmj_monthly"`, `"hml_devil_daily"` or `"hml_devil_monthly"`.
#'   Monthly dates are month ends.
#' @param country One or more AQR columns: ISO 3166-1 alpha-3 codes (`"USA"`,
#'   `"JPN"`, `"DEU"`), or `"Global"`, `"Global Ex USA"`, `"Europe"`,
#'   `"North America"` or `"Pacific"`. Case is ignored.
#' @param download Function taking a file URL and returning a named list of
#'   the file's sheets as data frames, each with `DATE` (`mm/dd/yyyy`) and
#'   one column per country (`RF`: one rate column). Replace it in tests.
#' @inheritParams es_french_factors
#' @return A tibble with `date`, `mktrf`, `smb`, `hml`, `umd`, `bab`, `qmj`
#'   or `hml_devil` (those in the file), `rf` and `market`. With several
#'   countries, columns other than `date` and `rf` are named
#'   `<country>_<role>`, with the country in lower case and spaces turned
#'   into underscores (`global_ex_usa_mktrf`).
#' @references
#' AQR Capital Management. Data Sets.
#' <https://www.aqr.com/Insights/Datasets>
#'
#' Asness, C., & Frazzini, A. (2013). The devil in HML's details. *Journal
#' of Portfolio Management*, 39(4), 49-68.
#'
#' Asness, C. S., Frazzini, A., & Pedersen, L. H. (2019). Quality minus
#' junk. *Review of Accounting Studies*, 24(1), 34-112.
#'
#' Frazzini, A., & Pedersen, L. H. (2014). Betting against beta. *Journal
#' of Financial Economics*, 111(1), 1-25.
#' @family data sources
#' @family factor libraries
#' @export
#' @examples
#' \dontrun{
#' aqr <- es_aqr_factors("qmj_daily", country = c("JPN", "Global"), cache = es_cache_dir())
#' }
es_aqr_factors <- function(dataset = "bab_daily", country = "USA", download = NULL, cache = NULL,
                           refresh = FALSE) {
  files <- c(
    bab = "Betting-Against-Beta-Equity-Factors", qmj = "Quality-Minus-Junk-Factors",
    hml_devil = "The-Devil-in-HMLs-Details-Factors"
  )
  check_string(dataset, "dataset")
  match_choice(dataset, paste0(rep(names(files), each = 2), c("_daily", "_monthly")), "dataset")
  es_check(is.character(country) && length(country) > 0 && !anyNA(country),
    "`country` must be a character vector of AQR country codes.",
    type = "source", fix = "Use e.g. `country = c(\"USA\", \"JPN\", \"Global\")`."
  )
  if (is.null(download)) {
    es_check(requireNamespace("readxl", quietly = TRUE), "es_aqr_factors() needs the readxl package.",
      type = "source", fix = "install.packages(\"readxl\")"
    )
    download <- read_aqr
  }
  kind <- sub("_(daily|monthly)$", "", dataset)
  url <- sprintf(
    "https://www.aqr.com/-/media/AQR/Documents/Insights/Data-Sets/%s-%s.xlsx", files[[kind]],
    if (endsWith(dataset, "_daily")) "Daily" else "Monthly"
  )
  sheets <- cached(cache, paste0("aqr_", dataset), refresh, function() download(url))
  roles <- c(
    MKT = "mktrf", SMB = "smb", "HML FF" = "hml", UMD = "umd", "BAB Factors" = "bab",
    "QMJ Factors" = "qmj", "HML Devil" = "hml_devil"
  )
  sheets <- lapply(sheets, function(s) {
    s$DATE <- as.Date(s$DATE, format = "%m/%d/%Y")
    s[!is.na(s$DATE), , drop = FALSE]
  })
  cols <- names(sheets$MKT)[-1]
  pick <- cols[match(toupper(country), toupper(cols))]
  es_check(!anyNA(pick), sprintf("AQR has no column for %s.", fmt_vec(country[is.na(pick)])),
    type = "source", fix = sprintf("Use any of %s.", fmt_vec(cols, 40))
  )
  tabs <- unlist(lapply(pick, function(cn) {
    pre <- if (length(pick) > 1) paste0(gsub("[^a-z]+", "_", tolower(cn)), "_") else ""
    lapply(intersect(names(roles), names(sheets)), function(s) {
      stats::setNames(sheets[[s]][c("DATE", cn)], c("date", paste0(pre, roles[[s]])))
    })
  }), recursive = FALSE)
  # the rate is updated more often than the factors: keep factor dates only
  out <- merge(merge_by_date(tabs), data.frame(date = sheets$RF$DATE, rf = sheets$RF[[2]]), by = "date", all.x = TRUE)
  for (m in grep("mktrf$", names(out), value = TRUE)) out[[sub("mktrf$", "market", m)]] <- out[[m]] + out$rf
  tibble::as_tibble(out)
}

# One column per name from a long table of dates, names and values.
wide_by_name <- function(date, name, value) {
  out <- data.frame(date = sort(unique(date)))
  for (n in unique(name)) {
    i <- name == n
    out[[n]] <- suppressWarnings(as.numeric(value[i]))[match(out$date, date[i])]
  }
  out
}

# Download to a temporary file; large factor files need more than R's
# default 60-second timeout.
download_file <- function(url, ext) {
  op <- options(timeout = max(900, getOption("timeout")))
  on.exit(options(op))
  path <- tempfile(fileext = ext)
  ok <- tryCatch(utils::download.file(url, path, mode = "wb", quiet = TRUE) == 0,
    error = function(e) FALSE, warning = function(w) FALSE
  )
  es_check(ok, sprintf("Could not download %s.", url),
    type = "source", fix = "Check the names asked for and the internet connection."
  )
  path
}

read_zip_csv <- function(url) {
  zip <- download_file(url, ".zip")
  dir <- tempfile()
  on.exit(unlink(c(zip, dir), recursive = TRUE))
  utils::read.csv(utils::unzip(zip, exdir = dir)[1], stringsAsFactors = FALSE)
}

# AQR sheets carry a notes block above the table, whose header row starts
# with DATE. Reading as text stops readxl guessing logical columns from the
# empty early years of most countries.
read_aqr <- function(url) {
  path <- download_file(url, ".xlsx")
  on.exit(unlink(path))
  keep <- intersect(
    readxl::excel_sheets(path),
    c("MKT", "SMB", "HML FF", "UMD", "BAB Factors", "QMJ Factors", "HML Devil", "RF")
  )
  stats::setNames(lapply(keep, function(s) {
    x <- as.data.frame(suppressMessages(readxl::read_excel(path, sheet = s, col_names = FALSE, col_types = "text")))
    h <- which(x[[1]] == "DATE")[1]
    x <- stats::setNames(x[-seq_len(h), !is.na(unlist(x[h, ])), drop = FALSE], stats::na.omit(unlist(x[h, ])))
    x[-1] <- lapply(x[-1], function(v) suppressWarnings(as.numeric(v)))
    x
  }), keep)
}
