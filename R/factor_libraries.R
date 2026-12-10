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
    out[[n]] <- suppressWarnings(as.numeric(value[i]))[match_date(out$date, date[i])]
  }
  out
}

# AQR sheets carry a notes block above the table, whose header row starts
# with DATE. Reading as text stops readxl guessing logical columns from the
# empty early years of most countries.
read_aqr <- function(url) {
  path <- fetch_url(url, "xlsx")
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
