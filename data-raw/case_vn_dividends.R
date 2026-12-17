# Data for vignettes/articles/vietnam-dividends.Rmd: cash dividend
# announcements on HOSE. Everything comes from DataCore (https://datacore.vn):
# dividend and share issue notices, daily prices and the VN-Index, annual
# accounts, exchange rates and US prices.
#
# The tables come from DataCore's data API. Create a key under API keys on
# datacore.vn with this machine's IP on its whitelist, put
# DATACORE_DATA_KEY=<key> in ~/.Renviron (usethis::edit_r_environ()) and
# restart R, then run from the package root:
#   Rscript data-raw/case_vn_dividends.R
# The key is read from the environment only, never written in code or printed.
#
# The data API serves at most 100 rows a request, so daily prices since 2018
# take about 19 requests a stock. The script draws a random sample of firms,
# counts its requests, stops at a budget and caches every answered request,
# so a rerun spends nothing on what it already has and needs no key once
# everything is cached. A first run takes about 2,100 requests.
#
# Optional environment variables:
#   DATACORE_DATA_URL      data API endpoint (default https://gateway.datacore.vn/data/ds/search)
#   DATACORE_MAX_FIRMS     firms in the sample (default 100)
#   DATACORE_MAX_REQUESTS  most requests this run may spend (default 2500)
#
# Only what the article needs is saved: the dividend events with each firm's
# market value, each stock's returns over its events' estimation and event
# windows (not full histories), the VN-Index and an equal-weighted market of
# the sample, the panel of firm-years that could raise the dividend, annual
# VND per USD and the US CPI.
library(eventstudyfin)

first_year <- 2018 # a year of returns and previous dividends before the first events
first_event <- as.Date("2019-01-01")
n_firms <- as.integer(Sys.getenv("DATACORE_MAX_FIRMS", "100"))
seed <- 1
cols <- es_columns()
out <- file.path("vignettes", "articles", "data", "vn_dividends.rds")

# 1. DataCore data API ------------------------------------------------------------
endpoint <- Sys.getenv("DATACORE_DATA_URL", "https://gateway.datacore.vn/data/ds/search")
budget <- as.integer(Sys.getenv("DATACORE_MAX_REQUESTS", "2500"))
cache <- file.path(tools::R_user_dir("eventstudyfin", "cache"), "datacore")
dc <- new.env() # request count, kept in an environment so query_page() can add to it
dc$used <- 0L
page_rows <- 100 # the most the data API serves a request

query_page <- function(args) {
  if (dc$used >= budget) {
    stop(sprintf(
      "Spent the budget of %d requests. Answers so far are cached in %s: rerun later, or raise DATACORE_MAX_REQUESTS.",
      budget, cache
    ), call. = FALSE)
  }
  if (!nzchar(Sys.getenv("DATACORE_DATA_KEY"))) {
    stop("DATACORE_DATA_KEY is not set. Add it to ~/.Renviron and restart R.", call. = FALSE)
  }
  resp <- httr2::request(endpoint) |>
    httr2::req_method("POST") |>
    httr2::req_headers(
      `x-api-key` = Sys.getenv("DATACORE_DATA_KEY"), Accept = "application/json", .redact = "x-api-key"
    ) |>
    httr2::req_body_json(args) |>
    httr2::req_timeout(60) |>
    httr2::req_retry(max_tries = 3, is_transient = function(r) httr2::resp_status(r) %in% 502:504) |>
    httr2::req_error(is_error = function(r) FALSE) |>
    httr2::req_perform()
  dc$used <- dc$used + 1L
  r <- tryCatch(httr2::resp_body_json(resp), error = function(e) list())
  # a refused key comes back as HTTP 200 with status false, a bad query as HTTP 400
  if (httr2::resp_status(resp) >= 300 || !isTRUE(r$status)) {
    stop(sprintf(
      "DataCore query failed (HTTP %d): %s%s", httr2::resp_status(resp),
      r$message %||% r$detail %||% httr2::resp_status_desc(resp),
      if (httr2::resp_status(resp) == 400) "" else " Check DATACORE_DATA_KEY and the key's IP whitelist on datacore.vn."
    ), call. = FALSE)
  }
  r$data
}

eq <- function(field, value) list(field = field, operator = "EQUAL", conditionValue = value)
since <- list(field = "year", operator = "GREATER_THAN_EQUAL", conditionValue = first_year)

# Every page of one query, as text columns. Each page is cached as it
# arrives, so a run that stops loses nothing it paid for
query <- function(dataset, fields, ...) {
  conditions <- list(...)
  key <- file.path(cache, rlang::hash(list(dataset, fields, conditions)))
  if (file.exists(paste0(key, ".rds"))) {
    return(readRDS(paste0(key, ".rds")))
  }
  dir.create(cache, showWarnings = FALSE, recursive = TRUE)
  page <- function(i) {
    path <- sprintf("%s_%d_%d.rds", key, page_rows, i)
    if (file.exists(path)) {
      return(readRDS(path))
    }
    x <- query_page(list(
      dataSetCode = dataset, selectFields = fields, conditions = conditions, limit = page_rows, page = i
    ))
    saveRDS(x, path)
    x
  }
  first <- page(1)
  rows <- unlist(lapply(c(list(first), lapply(seq_len(first$totalPage %||% 1)[-1], page)), `[[`, "dataDetail"),
    recursive = FALSE
  )
  text <- function(v) if (is.null(v)) NA_character_ else as.character(v)
  cells <- unlist(lapply(rows, function(r) vapply(r, text, "")))
  out <- as.data.frame(matrix(cells %||% character(), ncol = length(fields), byrow = TRUE,
    dimnames = list(NULL, unlist(first$fields) %||% fields)
  ))
  saveRDS(out, paste0(key, ".rds"))
  out
}

# 2. Events --------------------------------------------------------------------
message("Pulling HOSE cash dividend and share issue events ...")
ev_fields <- c("symbol", "date", "event_code", "event_title", "date_exr", "date_record", "exchange")
ev <- rbind(
  query("dataset_stock_events", ev_fields, eq("exchange", "HOSE"), eq("event_code", "DIV"), since),
  query("dataset_stock_events", ev_fields, eq("exchange", "HOSE"), eq("event_code", "ISS"), since)
)
ev <- data.frame(
  firm = toupper(trimws(ev[[cols$event_symbol]])),
  event_date = as.Date(as.character(ev[[cols$event_date]]), cols$event_date_format),
  # ISO since December 2026, dd/mm/yyyy before
  ex_date = as.Date(as.character(ev[[cols$ex_date]]), tryFormats = c("%Y-%m-%d", cols$ex_date_format)),
  code = ev[[cols$event_code]], title = ev[[cols$event_title]],
  exchange = toupper(ev[[cols$exchange]])
)
# the table stops before the end of its last year, which is left out of the panel
last_event <- max(ev$event_date)
last_year <- as.integer(format(last_event + 1, "%Y")) - 1L
message(sprintf("  %d events to %s", nrow(ev), last_event))

# 3. Cash dividends: amount, kind and change -------------------------------------
div <- ev[ev$code %in% "DIV" & ev$exchange %in% "HOSE", ]
div <- div[!duplicated(div[c("firm", "event_date", "title")]), ]
# "at VND500/share", "at VND 1,000/share", "at 2000VND/share" or "VND1000/cp"
amt <- sub(
  "(?i).*?([0-9][0-9.,]*)\\s*VND\\s*/\\s*(?:share|cp).*|.*VND\\s*([0-9][0-9.,]*)\\s*/\\s*(?:share|cp).*", "\\1\\2",
  div$title,
  perl = TRUE
)
amt <- gsub(",", "", ifelse(amt == div$title, NA, amt))
# A dot separates thousands in "1.500" but is a decimal point in "558.7",
# amounts the price data confirm
thousands <- grepl("^[0-9]{1,3}(\\.[0-9]{3})+$", amt)
amt[thousands] <- gsub(".", "", amt[thousands], fixed = TRUE)
div$amount <- suppressWarnings(as.numeric(amt))
div <- div[!is.na(div$amount) & div$amount > 0, ]
# Interim dividends are board decisions, the final one ("Year") is approved at
# the AGM. Each notice names its tranche and the fiscal year it pays for, as in
# "Pays Interim 2, 2021 cash dividend" or "Pay cash dividend 2023 - Year".
# Notices that name two tranches or two years stay unclassified
div$kind <- ifelse(grepl("interim", div$title, ignore.case = TRUE), "Interim", "Final")
interim <- regmatches(div$title, gregexpr("(?i)interim\\s*[0-9]", div$title, perl = TRUE))
# the amount ("VND2000/share") can look like a year, so it goes first
no_amount <- gsub("(?i)[0-9.,]*\\s*VND\\s*[0-9.,]*\\s*/\\s*(share|cp)", "", div$title, perl = TRUE)
years <- regmatches(no_amount, gregexpr("20[0-9]{2}", no_amount))
div$tranche <- ifelse(lengths(interim) == 0, "Final", ifelse(
  lengths(interim) == 1, paste("Interim", vapply(interim, function(x) sub("\\D+", "", x[1]), "")), NA
))
div$fy <- vapply(years, function(y) if (length(unique(y)) == 1) as.integer(y[1]) else NA_integer_, 1L)
# a fiscal year after the notice or more than two before it is a typo
yr <- as.integer(format(div$event_date, "%Y"))
div$fy[!is.na(div$fy) & (div$fy > yr | div$fy < yr - 2)] <- NA
# A payment announced again (a new date, a correction) keeps its first notice
div <- div[order(div$firm, div$event_date), ]
div <- div[is.na(div$fy) | is.na(div$tranche) | !duplicated(div[c("firm", "fy", "tranche")]), ]

# Firms split a year's dividend into tranches of any size, so a second interim
# smaller than the first is no cut. Each payment is compared with the same
# tranche of the previous fiscal year: Interim 2 of 2021 with Interim 2 of
# 2020, the 2021 final with the 2020 final
k <- match(paste(div$firm, div$tranche, div$fy - 1L), paste(div$firm, div$tranche, div$fy))
k[is.na(div$fy) | is.na(div$tranche)] <- NA
div$prev_date <- div$event_date[k]
div$prev_amount <- div$amount[k]

# Some firms announce two payments on one day, mostly last year's final and
# this year's first interim. The market sees them together, so they become
# one event of the larger payment's kind, classified by their total against
# the total of their counterparts (unclassified if one has none)
add_up <- function(d, by, f) do.call(rbind, lapply(split(seq_len(nrow(d)), d[by], drop = TRUE), function(i) f(d[i, ])))
div$notices <- 1L
div <- add_up(div, c("firm", "event_date"), function(d) {
  d$kind[1] <- d$kind[which.max(d$amount)]
  d$amount[1] <- sum(d$amount)
  d$prev_amount[1] <- sum(d$prev_amount)
  d$prev_date[1] <- min(d$prev_date)
  d$notices[1] <- nrow(d)
  d$ex_date[1] <- min(d$ex_date)
  d$title[1] <- paste(d$title, collapse = " | ")
  d[1, ]
})
div$news <- factor(sign(div$amount - div$prev_amount), c(1, 0, -1), c("Increase", "No change", "Decrease"))

# Stock dividends and bonus shares change the per-share base and add news of
# their own. Flag those announced with the cash dividend or since the last one
stock <- ev[ev$code %in% "ISS" & grepl("dividend share|bonus share|stock dividend", ev$title, ignore.case = TRUE), ]
has_stock <- function(lo, hi) {
  vapply(seq_len(nrow(div)), function(k) {
    !is.na(lo[k]) && any(stock$firm == div$firm[k] & stock$event_date >= lo[k] & stock$event_date <= hi[k])
  }, logical(1))
}
div$stock_same <- has_stock(div$event_date - 3, div$event_date + 3)
div$stock_between <- has_stock(div$prev_date + 4, div$event_date - 4)

# 4. Firm-years that could raise the dividend, and the sample ------------------------
# A firm can raise its cash dividend in year t if it announced one in t - 1.
# It raises when a notice in t is classified as an increase.
div$year <- as.integer(format(div$event_date, "%Y"))
div$id <- paste(div$firm, div$year)
paid <- stats::aggregate(amount ~ firm + year, div, sum)
panel <- data.frame(firm = paid$firm, year = paid$year + 1L, prev_paid = paid$amount)
panel <- panel[panel$year >= as.integer(format(first_event, "%Y")) & panel$year <= last_year, ]
panel$id <- paste(panel$firm, panel$year)
panel$announce <- panel$id %in% div$id[div$news %in% "Increase"]
eligible <- sort(unique(panel$firm))

# Daily prices. close_price is in thousands of VND (unit) and adj_ratio
# adjusts it for splits, stock dividends and cash dividends, so returns on
# the adjusted close are total returns. DataCore keeps the prices of firms
# that have since delisted.
px_from <- as.Date(sprintf("%d-01-01", first_year))
px_fields <- c("symbol", "date", "close_price", "adj_ratio", "unit")
prices_of <- function(symbol) query("dataset_historical_price", px_fields, eq("symbol", symbol), since)

# A random order of the eligible firms. The sample is the first n_firms of
# them with prices
set.seed(seed)
drawn <- sample(eligible)
syms <- no_prices <- character()
message(sprintf("Pulling daily prices for %d of %d eligible firms and the VN-Index ...", n_firms, length(eligible)))
for (s in drawn) {
  if (length(syms) == n_firms) break
  if (nrow(prices_of(s))) syms <- c(syms, s) else no_prices <- c(no_prices, s)
}
syms <- sort(syms)
div <- div[div$firm %in% syms & div$event_date >= first_event, ]
panel <- panel[panel$firm %in% syms, ]

# The exchange column of the event table is the current listing, so a firm
# that moved to HOSE carries its UPCoM or HNX notices as HOSE ones, and those
# markets allow 15% and 10% daily moves. MOVE notices say where the shares
# went, and SUSP notices when trading stopped on the old market. A firm's
# status before its first such notice is the opposite of what that notice
# says, and a firm without any has been on HOSE throughout
moves <- rbind(
  query("dataset_stock_events", ev_fields, eq("event_code", "MOVE"), since),
  query("dataset_stock_events", ev_fields, eq("event_code", "SUSP"), since)
)
moves <- data.frame(
  firm = toupper(trimws(moves$symbol)), date = as.Date(moves$date), code = moves$event_code, title = moves$event_title
)
arrive <- grepl("(to|on) ?(the )?HOSE", moves$title, ignore.case = TRUE) |
  (moves$code == "SUSP" & grepl("(cancel|delist).*(UPCoM|HNX)", moves$title, ignore.case = TRUE)) |
  grepl("last trading date on HNX", moves$title, ignore.case = TRUE)
leave <- (moves$code == "MOVE" & !arrive) |
  (moves$code == "SUSP" & grepl("delist.*HOSE|last trading date on HOSE", moves$title, ignore.case = TRUE))
moves$hose <- arrive # on HOSE after the notice
moves <- moves[moves$firm %in% syms & (arrive | leave), ]
moves <- moves[order(moves$firm, moves$date), ]
on_hose <- function(firm, from, to) {
  vapply(seq_along(firm), function(i) {
    m <- moves[moves$firm == firm[i], ]
    if (!nrow(m)) return(TRUE)
    at_from <- if (any(m$date <= from[i])) m$hose[max(which(m$date <= from[i]))] else !m$hose[1]
    at_from && !any(m$date > from[i] & m$date <= to[i])
  }, logical(1))
}
# On HOSE from the start of the estimation window (about 200 calendar days
# before the notice) to 30 days past the ex-date, and through each panel year
hose <- on_hose(div$firm, div$event_date - 200, pmax(div$event_date, div$ex_date, na.rm = TRUE) + 30)
message(sprintf("  %d of %d notices fall while the firm traded on HOSE", sum(hose), nrow(div)))
div <- div[hose, ]
year_start <- as.Date(sprintf("%d-01-01", panel$year))
panel <- panel[on_hose(panel$firm, year_start, as.Date(sprintf("%d-12-31", panel$year))), ]

# 5. Returns and the market ----------------------------------------------------
px <- do.call(rbind, lapply(c(syms, "VNINDEX"), prices_of))
px[c("close_price", "adj_ratio", "unit")] <- lapply(px[c("close_price", "adj_ratio", "unit")], as.numeric)
prices <- es_prices(es_source_tables(function(table) px, exchange = "HOSE"), indices = TRUE)
prices <- prices[prices$date >= px_from, ]
rets <- as.data.frame(prices[prices$firm %in% syms, c("firm", "date", "ret")])
vnindex <- stats::setNames(as.data.frame(prices[prices$firm == "VNINDEX", c("date", "ret")]), c("date", "market"))

# The price table can end before the event table. Keep the events whose
# windows (to 30 days past the ex-date, as in section 8) it covers, and the
# years it covers in full
px_end <- max(vnindex$date)
covered <- pmax(div$event_date, div$ex_date, na.rm = TRUE) + 30 <= px_end
message(sprintf("  prices to %s cover the windows of %d of %d events", px_end, sum(covered), nrow(div)))
div <- div[covered, ]
panel <- panel[panel$year <= as.integer(format(px_end + 1, "%Y")) - 1L, ]

# The price that traded, in VND
traded <- data.frame(firm = toupper(trimws(px$symbol)), date = as.Date(px$date), close = px$close_price * px$unit)
traded <- traded[traded$firm %in% syms & is.finite(traded$close) & traded$close > 0, ]
traded <- traded[order(traded$firm, traded$date), ]
# Dividend yield on the last traded price before the notice
k <- vapply(seq_len(nrow(div)), function(i) {
  j <- which(traded$firm == div$firm[i] & traded$date < div$event_date[i])
  if (length(j)) max(j) else NA_integer_
}, 1L)
div$close <- traded$close[k]
div$yield <- div$amount / div$close
div$dchange <- (div$amount - div$prev_amount) / div$close

# 6. Annual accounts of the sample ------------------------------------------------
# Accounts at the end of fiscal year t - 1, the year whose profit the final
# dividend announced in t distributes. Banks are missing from the annual
# accounts and report their capital in a table of their own.
message(sprintf("Pulling the annual accounts of %d firms (%d DataCore requests so far) ...", length(syms), dc$used))
fund_fields <- c(
  "symbol", "year", "icb_code", "total_asset", "total_cfo", "capex",
  "is_shareholders_eat", "e_undistribued_profit", "e_owner_cap"
)
fund <- do.call(rbind, lapply(syms, function(s) query("fundamental_annual", fund_fields, eq("symbol", s), since)))
fund$symbol <- toupper(trimws(fund$symbol))
fund[fund_fields[-1]] <- lapply(fund[fund_fields[-1]], as.numeric)
fund <- fund[!duplicated(fund[c("symbol", "year")]), ]
banks <- setdiff(syms, fund$symbol)
capital <- rbind(fund[c("symbol", "year", "e_owner_cap")], do.call(rbind, lapply(banks, function(s) {
  query("bank_fundamentals_annual", c("symbol", "year", "e_owner_cap"), eq("symbol", s), since)
})))

k <- match(paste(panel$firm, panel$year - 1), paste(fund$symbol, fund$year))
# ICB industry 30 is Financials: banks need the State Bank's approval to pay cash
panel$financial <- panel$firm %in% banks | fund$icb_code[k] %/% 1e6 == 30
panel$assets <- fund$total_asset[k]
panel$fcf <- (fund$total_cfo[k] - fund$capex[k]) / panel$assets
panel$roa <- fund$is_shareholders_eat[k] / panel$assets
# Undistributed after-tax profit, the legal source of dividends, over charter
# capital: the largest cash dividend the books allow, as a fraction of par
panel$headroom <- fund$e_undistribued_profit[k] / fund$e_owner_cap[k]

# 7. Market value, VND per USD and US prices ---------------------------------------
# Shares in issue at the previous fiscal year end are charter capital over the
# VND 10,000 par value
shares <- function(firm, year) {
  at <- match(paste(firm, year), paste(toupper(trimws(capital$symbol)), as.integer(capital$year)))
  as.numeric(capital$e_owner_cap)[at] / 1e4
}
div$mcap_vnd <- div$close * shares(div$firm, div$year - 1L)

# The VN-Index is the market. An equal-weighted market of the sample stocks,
# in which large firms weigh no more than small ones, is the check
market <- merge(
  vnindex,
  stats::setNames(es_market_return(rets, weights = "equal")[c("date", "market")], c("date", "market_ew")),
  by = "date", all.x = TRUE
)

# DataCore has no daily exchange rates. GDP in dong over GDP in dollars (IMF
# data) is the annual average VND per USD. Dated 1 January, it converts each
# year's events at that year's rate. The tables repeat rows, and values from
# the current year on are projections, so both are dropped
message(sprintf("Pulling VND per USD and US CPI (%d DataCore requests so far) ...", dc$used))
macro <- function(dataset, iso, fields) {
  x <- query(dataset, c("country_iso", "year", fields), eq("country_iso", iso), since)
  x <- x[!duplicated(x$year) & as.integer(x$year) < as.integer(format(Sys.Date(), "%Y")), ]
  x[fields] <- lapply(x[fields], as.numeric)
  x$date <- as.Date(paste0(x$year, "-01-01"))
  x[order(x$date), ]
}
gdp <- macro("gross_domestic_product_dataset_ds", "VNM", c("gdp_current_lcu", "gdp_current_usd"))
fx <- data.frame(date = gdp$date, currency = "VND", rate = gdp$gdp_current_lcu / gdp$gdp_current_usd)
cpi <- macro("inflation_dataset_ds", "USA", "cpi_avg_index")
cpi <- data.frame(date = cpi$date, index = cpi$cpi_avg_index)

# 8. Keep each stock's returns over its events' windows ---------------------------
lo <- div$event_date - 220 # about 150 trading days before the notice
hi <- pmax(div$event_date, div$ex_date, na.rm = TRUE) + 30 # past the ex-date
keep <- logical(nrow(rets))
for (i in split(seq_len(nrow(rets)), rets$firm)) {
  e <- which(div$firm == rets$firm[i[1]])
  keep[i] <- vapply(rets$date[i], function(d) any(d >= lo[e] & d <= hi[e]), logical(1))
}
rets <- rets[keep, c("firm", "date", "ret")]
rets$ret <- round(rets$ret, 6)
market[c("market", "market_ew")] <- lapply(market[c("market", "market_ew")], round, 6)

div <- div[order(div$event_date, div$firm), c(
  "firm", "id", "event_date", "ex_date", "kind", "amount", "prev_amount", "news",
  "close", "mcap_vnd", "yield", "dchange", "stock_same", "stock_between", "notices", "title"
)]
panel <- panel[order(panel$firm, panel$year), c(
  "firm", "year", "id", "announce", "financial", "prev_paid", "assets", "fcf", "roa", "headroom"
)]
rownames(div) <- rownames(rets) <- rownames(market) <- rownames(panel) <- NULL
vn <- list(
  events = tibble::as_tibble(div), returns = tibble::as_tibble(rets),
  panel = tibble::as_tibble(panel), market = tibble::as_tibble(market),
  fx = tibble::as_tibble(fx), cpi = tibble::as_tibble(cpi),
  meta = list(
    source = "DataCore",
    datasets = c(
      events = "dataset_stock_events", prices = "dataset_historical_price", accounts = "fundamental_annual",
      bank_capital = "bank_fundamentals_annual", fx = "gross_domestic_product_dataset_ds",
      cpi = "inflation_dataset_ds"
    ),
    market = "VNINDEX", exchange = "HOSE", from = first_event, to = max(div$event_date),
    events_to = last_event, prices_to = px_end, pulled = Sys.Date(),
    firms = length(syms), eligible = length(eligible), no_prices = sort(no_prices),
    banks = banks, seed = seed
  )
)
dir.create(dirname(out), showWarnings = FALSE, recursive = TRUE)
saveRDS(vn, out, compress = "xz")

message(sprintf(
  paste(
    "Saved %s (%.0f KB): %d dividend events (%s, %d with a market value), %d firms (%d without prices skipped),",
    "%d return rows, %d market days, %d firm-years (%d raises). %d DataCore requests this run."
  ),
  out, file.size(out) / 1024, nrow(div),
  paste(names(table(div$news)), table(div$news), sep = " ", collapse = ", "),
  sum(!is.na(div$mcap_vnd)), length(syms), length(no_prices), nrow(rets), nrow(market), nrow(panel),
  sum(panel$announce), dc$used
))
