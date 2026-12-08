#' Factor roles of a model
#'
#' The factor roles a built-in or registered linear model regresses on,
#' ready for the `factors` argument of [es_data()].
#'
#' @param model One or more model names or `es_model` objects.
#' @return A character vector of role names, each once.
#' @family models
#' @export
#' @examples
#' es_factor_roles("q5")
#' es_factor_roles(c("ff3", "dhs3"))
es_factor_roles <- function(model) {
  if (inherits(model, "es_model")) model <- list(model)
  roles <- lapply(model, function(m) {
    m <- resolve_model(m)
    r <- setdiff(m$linear$regressors, "market")
    es_check(length(r) > 0,
      sprintf("Model `%s` has no factor roles.", m$name),
      fix = "Use a factor model such as \"ff3\", \"q5\" or \"sy4\"."
    )
    r
  })
  unique(unlist(roles))
}

#' Factors of the published factor models
#'
#' Downloads the factors a model needs from their authors' own libraries
#' and returns one date-level table in the package's role names, in
#' decimals, ready for [es_data()]:
#'
#' | roles | source |
#' |---|---|
#' | `mktrf`, `smb`, `hml`, `rmw`, `cma`, `umd`, `rf`, `market` | French data library, [es_french_factors()] |
#' | `me`, `ia`, `roe`, `eg` | Hou, Xue and Zhang, <https://global-q.org/factors.html> |
#' | `smb_sy`, `mgmt`, `perf` | Robert Stambaugh's website (to December 2016) |
#' | `pead`, `fin` | Kent Daniel's website (monthly, to December 2018) |
#' | `hml_m` | AQR, "The Devil in HML's Details" data set |
#'
#' Every model takes `mktrf` and `rf` from the French library, so the
#' tables of several models merge and compare on one [es_data()]. When any
#' requested model needs `rmw` or `cma`, all Fama-French roles come from
#' the five-factor file, whose `smb` differs slightly from the three-factor
#' file's (Fama and French 2015). Request `"ff3"` on its own for the
#' three-factor file. Sources are joined by date and keep their own sample periods: a role is `NA`
#' outside its source's coverage, and [es_fit()] drops events whose
#' estimation window lacks it. The q-factors are updated each February
#' under a new file name, read from the global-q.org factor page.
#'
#' @param model One or more names of linear factor models, e.g. `"ff3"`,
#'   `"ff6"`, `"q5"`, `"sy4"`, `"dhs3"`, `"bs6"`. See [es_models].
#' @param frequency `"daily"` or `"monthly"` (dates are month ends).
#' @param region French-library region for the Fama-French roles (see
#'   [es_french_factors()]). The other families cover the US only.
#' @param cache `NULL` (default, nothing is stored) or a folder for cached
#'   downloads, such as [es_cache_dir()].
#' @param refresh Download again even when a cached copy exists?
#' @return A tibble with `date`, `market`, `rf` and the model's factor roles.
#' @references
#' Asness, C., & Frazzini, A. (2013). The devil in HML's details. *Journal
#' of Portfolio Management*, 39(4), 49-68.
#'
#' Daniel, K., Hirshleifer, D., & Sun, L. (2020). Short- and long-horizon
#' behavioral factors. *Review of Financial Studies*, 33(4), 1673-1736.
#'
#' Fama, E. F., & French, K. R. (2015). A five-factor asset pricing model.
#' *Journal of Financial Economics*, 116(1), 1-22.
#'
#' Hou, K., Mo, H., Xue, C., & Zhang, L. (2021). An augmented q-factor model
#' with expected growth. *Review of Finance*, 25(1), 1-41.
#'
#' Stambaugh, R. F., & Yuan, Y. (2017). Mispricing factors. *Review of
#' Financial Studies*, 30(4), 1270-1315.
#' @family data sources
#' @export
#' @examples
#' \dontrun{
#' fac <- es_factors(c("ff5", "q5", "sy4"), cache = es_cache_dir())
#' d <- es_data(my_returns, my_events,
#'   market_data = fac, market = "market", rf = "rf",
#'   factors = es_factor_roles(c("ff5", "q5", "sy4"))
#' )
#' es_compare(d, models = c("market", "ff5", "q5", "sy4"))
#' }
es_factors <- function(model = "ff3", frequency = c("daily", "monthly"), region = "US",
                       cache = NULL, refresh = FALSE) {
  frequency <- match_choice(frequency, c("daily", "monthly"), "frequency")
  roles <- c(es_factor_roles(model), "rf")
  src <- factor_role_source[roles]
  unknown <- roles[is.na(src)]
  es_check(!length(unknown),
    sprintf("No published source for role%s %s.", plural(length(unknown)), fmt_vec(unknown)),
    fix = "Supply these columns yourself through es_data(factors = ...)."
  )
  others <- setdiff(unique(src), "french")
  es_check(region == "US" || !length(others),
    sprintf("Role%s %s %s published for the US only.", plural(sum(src != "french")),
      fmt_vec(roles[src != "french"]), if (sum(src != "french") > 1) "are" else "is"
    ),
    fix = "Use `region = \"US\"`, or a Fama-French model for other regions."
  )
  es_check(frequency == "monthly" || !"dhs" %in% others,
    "The Daniel-Hirshleifer-Sun factors `pead` and `fin` are published monthly only.",
    fix = "Use `frequency = \"monthly\"`."
  )
  # The five-factor file has its own SMB and HML: use it whenever RMW or CMA
  # is needed, so FF5 and FF6 match their definitions.
  ff <- c(if (any(c("rmw", "cma") %in% roles) || region == "Emerging") "ff5" else "ff3", if ("umd" %in% roles) "mom")
  tabs <- c(
    list(es_french_factors(paste0(ff, "_", frequency), region = region, cache = cache, refresh = refresh)),
    lapply(others, function(s) {
      cached(cache, paste0(s, "_", frequency), refresh, function() factor_readers[[s]](frequency))
    })
  )
  out <- Reduce(function(a, b) merge(a, b, by = "date", all = TRUE), tabs)
  keep <- c("date", intersect(c("market", "rf", roles), names(out)))
  out <- out[keep]
  out <- out[rowSums(!is.na(out[-1])) > 0, , drop = FALSE]
  tibble::as_tibble(out[order(out$date), , drop = FALSE])
}

factor_role_source <- c(
  mktrf = "french", smb = "french", hml = "french", rmw = "french", cma = "french",
  umd = "french", rf = "french", me = "q", ia = "q", roe = "q", eg = "q",
  smb_sy = "sy", mgmt = "sy", perf = "sy", pead = "dhs", fin = "dhs", hml_m = "aqr"
)

# One reader per source: download, parse, return date + roles in decimals.
factor_readers <- list(
  q = function(frequency) {
    page <- "https://global-q.org/factors.html"
    html <- readLines(fetch_url(page), warn = FALSE)
    # Link targets only. The file name carries the vintage year.
    re <- sprintf("href=[\"']([^\"']*q5_factors_%s_([0-9]{4})[.]csv)[\"']", frequency)
    links <- unlist(regmatches(html, gregexpr(re, html)))
    m <- do.call(rbind, regmatches(links, regexec(re, links)))
    es_check(!is.null(m), sprintf("No %s q5 factor file is linked on %s.", frequency, page),
      type = "source", fix = "Download the file by hand and pass its columns through es_data(factors = ...)."
    )
    url <- m[which.max(as.integer(m[, 3])), 2]
    if (!startsWith(url, "http")) url <- paste0("https://global-q.org/", sub("^/", "", url))
    x <- utils::read.csv(fetch_url(url), check.names = FALSE)
    names(x) <- tolower(names(x))
    date <- if ("year" %in% names(x)) sprintf("%04d%02d", x$year, x$month) else x$date
    out <- data.frame(date = factor_date(date, frequency))
    out[c("me", "ia", "roe", "eg")] <- lapply(x[c("r_me", "r_ia", "r_roe", "r_eg")], function(v) v / 100)
    out
  },
  sy = function(frequency) {
    url <- sprintf(
      "https://faculty.wharton.upenn.edu/wp-content/uploads/2016/11/%s.csv",
      if (frequency == "daily") "M4d" else "M4"
    )
    x <- utils::read.csv(fetch_url(url))
    data.frame(date = factor_date(x[[1]], frequency), smb_sy = x$SMB, mgmt = x$MGMT, perf = x$PERF)
  },
  dhs = function(frequency) {
    need_pkg("readxl", "es_factors() needs readxl for the DHS factors.")
    x <- as.data.frame(readxl::read_excel(fetch_url("https://www.kentdaniel.net/data/DHS_factors.xlsx", "xlsx"), 1))
    names(x) <- tolower(names(x))
    data.frame(date = factor_date(x$date, frequency), pead = x$pead / 100, fin = x$fin / 100)
  },
  aqr = function(frequency) {
    need_pkg("readxl", "es_factors() needs readxl for the AQR HML-devil factor.")
    url <- sprintf(
      "https://www.aqr.com/-/media/AQR/Documents/Insights/Data-Sets/The-Devil-in-HMLs-Details-Factors-%s.xlsx",
      if (frequency == "daily") "Daily" else "Monthly"
    )
    # 18 rows of notes, then one column per country
    x <- as.data.frame(readxl::read_excel(fetch_url(url, "xlsx"), "HML Devil", skip = 18))
    out <- data.frame(date = factor_date(x$DATE, frequency), hml_m = as.numeric(x$USA))
    out[!is.na(out$hml_m), , drop = FALSE]
  }
)

#' Factors of Jensen, Kelly and Pedersen for any country
#'
#' Downloads the global factor returns of Jensen, Kelly and Pedersen (2023)
#' from <https://jkpfactors.com>: the market, 153 long-short factors and the
#' 13 themes that group them, built the same way in more than 90 countries
#' and five regions, daily or monthly. The result is a wide table with one
#' column per factor, for [es_data()]'s `market_data` and [es_model_zoo()].
#'
#' **Names.** `location` takes lower-case ISO 3166-1 alpha-3 codes (`"usa"`,
#' `"jpn"`, `"vnm"`) or the regions `"world"`, `"world_ex_us"`,
#' `"developed"`, `"emerging"` and `"frontier"`. `factors` takes
#' `"all_factors"`, `"all_themes"`, `"mkt"` (the market), factor names such
#' as `"be_me"` (book-to-market) or `"ret_12_1"` (momentum), or theme names
#' such as `"value"`. Each location and name is one file, listed at
#' <https://jkpfactors.com/data>. A combination that does not exist fails
#' with an error. With several locations, columns are named
#' `<location>_<factor>`, such as `jpn_mktrf`, for [es_data()]'s `market_by`.
#'
#' **Units.** Returns are decimal US-dollar returns. `mktrf` is the market's
#' return in excess of the US one-month Treasury bill. Factors are signed so
#' their expected return is positive. Pair them with stock returns in US
#' dollars ([es_convert_currency()]), and take a risk-free rate from
#' [es_french_factors()] or [es_rf_from_yield()] for models that need `rf`.
#'
#' **Weights.** The default capped value weights suit factors but tilt the
#' market toward smaller stocks. For the market of a market model, ask for
#' `weighting = "vw"`.
#'
#' The data are licensed CC BY-NC 4.0: cite the paper and do not use them
#' commercially. Daily files are large (about 50 MB zipped for the US), so
#' pass a `cache`.
#'
#' @param location One or more country or region codes.
#' @param factors `"all_factors"` (default, all 153), `"all_themes"` (the 13
#'   theme portfolios), `"mkt"`, or factor or theme names such as `"be_me"`,
#'   `"ret_12_1"` or `"value"`.
#' @param frequency `"daily"` or `"monthly"` (dates are month ends).
#' @param weighting `"vw_cap"` (default, value weights capped at the 80th
#'   NYSE size percentile), `"vw"` (value weights) or `"ew"` (equal weights).
#' @param market Add JKP's market return in excess of the Treasury bill
#'   rate, with the same `weighting`, as the column `mktrf`? Asking for
#'   `"mkt"` in `factors` adds it as well.
#' @param cache `NULL` (default, nothing is stored) or a folder for cached
#'   downloads, such as [es_cache_dir()].
#' @param refresh Download again even when a cached copy exists?
#' @param download `NULL` (default) or a function taking a file URL and
#'   returning the file as a data frame with columns `name`, `date` and
#'   `ret`. Replace it in tests.
#' @return A tibble with `date` and one column per factor, in decimals.
#' @references
#' Jensen, T. I., Kelly, B., & Pedersen, L. H. (2023). Is there a
#' replication crisis in finance? *Journal of Finance*, 78(5), 2465-2518.
#' \doi{10.1111/jofi.13249}
#' @family data sources
#' @family factor libraries
#' @export
#' @examples
#' \dontrun{
#' zoo <- es_jkp_factors("usa", cache = es_cache_dir())
#' ff <- es_factors("ff3", cache = es_cache_dir())
#' md <- merge(ff, zoo[names(zoo) != "mktrf"], by = "date")
#' d <- es_data(my_returns, my_events,
#'   market_data = md, market = "market", rf = "rf",
#'   factors = setdiff(names(md), c("date", "market", "rf"))
#' )
#' es_fit(d, es_model_zoo(setdiff(names(zoo), c("date", "mktrf")), k = "er"))
#'
#' # each firm's home market, for es_data(market_by = )
#' home <- es_jkp_factors(c("jpn", "deu", "usa"), "mkt", weighting = "vw", cache = es_cache_dir())
#' }
es_jkp_factors <- function(location = "usa", factors = "all_factors", frequency = c("daily", "monthly"),
                           weighting = c("vw_cap", "vw", "ew"), market = TRUE, cache = NULL,
                           refresh = FALSE, download = NULL) {
  es_check(is.character(location) && length(location) >= 1 && !anyNA(location) && all(nzchar(location)),
    "`location` must be country or region codes.",
    fix = "Use e.g. `location = \"usa\"`. <https://jkpfactors.com/data> lists them."
  )
  es_check(is.character(factors) && length(factors) >= 1 && !anyNA(factors),
    "`factors` must be factor or theme names.",
    fix = "Use `factors = \"all_factors\"`."
  )
  frequency <- match_choice(frequency, c("daily", "monthly"), "frequency")
  weighting <- match_choice(weighting, c("vw_cap", "vw", "ew"), "weighting")
  es_check(isTRUE(market) || isFALSE(market), "`market` must be TRUE or FALSE.")
  location <- unique(tolower(location))
  download <- download %||% function(url) {
    zip <- fetch_url(url, "zip")
    utils::read.csv(unz(zip, utils::unzip(zip, list = TRUE)$Name[1]), na.strings = "na")
  }
  read_one <- function(loc, sel) {
    cached(cache, paste("jkp", loc, sel, frequency, weighting, sep = "_"), refresh, function() {
      url <- sprintf(
        "https://jkpfactors-data.s3.amazonaws.com/public/%%5B%s%%5D_%%5B%s%%5D_%%5B%s%%5D_%%5B%s%%5D.zip",
        loc, sel, frequency, weighting
      )
      as.data.frame(download(url))[c("name", "date", "ret")]
    })
  }
  one <- function(loc) {
    long <- do.call(rbind, lapply(unique(factors), read_one, loc = loc))
    wide <- wide_by_name(factor_date(long$date, frequency), ifelse(long$name == "mkt", "mktrf", long$name), long$ret)
    # the market goes on the factors' dates
    if (market && !"mkt" %in% factors) {
      m <- read_one(loc, "mkt")
      mkt <- data.frame(date = factor_date(m$date, frequency), mktrf = suppressWarnings(as.numeric(m$ret)))
      wide <- merge(wide, mkt, by = "date", all.x = TRUE)
    }
    if (length(location) > 1) names(wide)[-1] <- paste0(loc, "_", names(wide)[-1])
    wide
  }
  out <- merge_by_date(lapply(location, one))
  rownames(out) <- NULL
  tibble::as_tibble(out)
}

#' The open-source predictors of Chen and Zimmermann
#'
#' Downloads the monthly long-short returns of the cross-sectional return
#' predictors of Chen and Zimmermann (2022) from their Open Source Asset
#' Pricing release (212 predictors in release 2026.10), as replicated
#' following each original paper. Each column is one predictor, in
#' decimals, dated at month ends. Use it with [es_model_zoo()] for monthly
#' long-horizon studies. For daily data, use [es_jkp_factors()].
#'
#' The data are licensed CC BY 4.0. Reading them needs \pkg{nanoparquet}.
#'
#' @param release `"main"` (default, the latest) or a release branch such as
#'   `"Data-Release-2026.10"`, to pin the data for replication.
#' @inheritParams es_jkp_factors
#' @return A tibble with `date` and one column per predictor.
#' @references
#' Chen, A. Y., & Zimmermann, T. (2022). Open source cross-sectional asset
#' pricing. *Critical Finance Review*, 11(2), 207-264.
#' @family data sources
#' @export
#' @examples
#' \dontrun{
#' cz <- es_cz_factors(cache = es_cache_dir())
#' }
es_cz_factors <- function(release = "main", cache = NULL, refresh = FALSE) {
  check_string(release, "release")
  need_pkg("nanoparquet", "es_cz_factors() needs nanoparquet to read the parquet release.")
  x <- cached(cache, paste0("cz_", release), refresh, function() {
    url <- paste0(
      "https://huggingface.co/datasets/OpenSourceAP/CrossSection/resolve/", release,
      "/Portfolios/Full%20Sets%20OP/PredictorLSretWide.parquet"
    )
    as.data.frame(nanoparquet::read_parquet(fetch_url(url, "parquet")))
  })
  out <- data.frame(date = month_end(as.Date(x$date)))
  out[setdiff(names(x), "date")] <- lapply(x[setdiff(names(x), "date")], function(v) v / 100)
  tibble::as_tibble(out[order(out$date), , drop = FALSE])
}

# Download to a temporary file. Tests replace this binding. Large factor
# files need more than R's default 60-second timeout.
fetch_url <- function(url, ext = "tmp") {
  op <- options(timeout = max(900, getOption("timeout")))
  on.exit(options(op))
  path <- tempfile(fileext = paste0(".", ext))
  ok <- tryCatch(utils::download.file(url, path, mode = "wb", quiet = TRUE) == 0,
    error = function(e) FALSE, warning = function(w) FALSE
  )
  es_check(ok, sprintf("Could not download %s.", url),
    type = "source", fix = "Check the internet connection. The provider may have moved the file."
  )
  path
}

need_pkg <- function(pkg, msg) {
  es_check(requireNamespace(pkg, quietly = TRUE), msg, type = "source", fix = sprintf("install.packages(\"%s\")", pkg))
}

# Dates as published: yyyymmdd, yyyymm, yyyy-mm-dd or mm/dd/yyyy. Monthly
# dates go to the month end so every source lines up.
factor_date <- function(x, frequency) {
  x <- trimws(as.character(x))
  d <- as.Date(rep(NA_character_, length(x)))
  fmt <- list(
    "^[0-9]{8}$" = "%Y%m%d", "^[0-9]{6}$" = "%Y%m", "^[0-9]{4}-[0-9]{2}-[0-9]{2}$" = "%Y-%m-%d",
    "^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$" = "%m/%d/%Y"
  )
  for (re in names(fmt)) {
    i <- grepl(re, x)
    d[i] <- if (fmt[[re]] == "%Y%m") as.Date(paste0(x[i], "01"), "%Y%m%d") else as.Date(x[i], fmt[[re]])
  }
  if (frequency == "monthly") month_end(d) else d
}

month_end <- function(d) {
  first <- as.Date(format(d, "%Y-%m-01"))
  out <- seq_month_end(first[!is.na(first)])
  d[!is.na(first)] <- out
  d
}
