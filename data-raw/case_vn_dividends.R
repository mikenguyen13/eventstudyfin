# Data for vignettes/articles/vietnam-dividends.Rmd: cash dividend
# announcements on HOSE, from DataCore (https://datacore.vn).
#
# The tables come from the DataCore gateway, the endpoint DataCore's own MCP
# server calls (https://github.com/DataCore-VietNam/datacore-a2a-mcp). Create
# a gateway credential (dck_...) as that README explains, put
# DATACORE_API_KEY=dck_... in ~/.Renviron (usethis::edit_r_environ()) and
# restart R, then run from the package root:
#   Rscript data-raw/case_vn_dividends.R
# The key is read from the environment only, never written in code or printed.
#
# DataCore allows 1,000 requests per account in any 30 days, shared by all of
# its keys and Claude Connect, and a request returns at most 1,000 rows (some
# tables fewer). Daily prices of every HOSE dividend payer would take more
# than that, so the script draws a random sample of firms. It counts its
# requests, stops at a budget and caches every answer, so a rerun spends
# nothing on what it already has and needs no key once everything is cached.
# A first run takes about 340 requests: 3 a stock for daily prices since
# 2018, the rest for events, annual fundamentals, bank capital, exchange
# rates and US prices.
#
# Optional environment variables:
#   DATACORE_A2A_URL       gateway URL (default https://gateway.datacore.vn)
#   DATACORE_MAX_FIRMS     firms in the sample (default 100)
#   DATACORE_MAX_REQUESTS  most requests this run may spend (default 400)
#
# Only what the article needs is saved: the dividend events with each firm's
# market value, each stock's returns over its events' estimation and event
# windows (not full histories), the panel of firm-years that could raise the
# dividend, annual VND per USD and the US CPI.
pkgload::load_all(".", quiet = TRUE)

first_year <- 2018 # a year of returns and previous dividends before the first events
from <- as.Date(sprintf("%d-01-01", first_year))
first_event <- as.Date("2019-01-01")
to <- Sys.Date()
n_firms <- as.integer(Sys.getenv("DATACORE_MAX_FIRMS", "100"))
seed <- 1
cols <- es_columns()
out <- file.path("vignettes", "articles", "data", "vn_dividends.rds")

# 1. DataCore gateway ---------------------------------------------------------------
gateway <- Sys.getenv("DATACORE_A2A_URL", "https://gateway.datacore.vn")
budget <- as.integer(Sys.getenv("DATACORE_MAX_REQUESTS", "400"))
cache <- file.path(tools::R_user_dir("eventstudyfin", "cache"), "datacore")
used <- 0L
row_cap <- list()
mandate <- list(token = NULL, expires = Sys.time())

post <- function(path, header, body = NULL) {
  req <- httr2::request(gateway) |>
    httr2::req_url_path_append(path) |>
    httr2::req_method("POST") |>
    httr2::req_headers(!!!header, Accept = "application/json", .redact = names(header)) |>
    httr2::req_timeout(60) |>
    httr2::req_retry(max_tries = 3, is_transient = function(r) httr2::resp_status(r) %in% 502:504) |>
    httr2::req_error(is_error = function(r) FALSE)
  if (!is.null(body)) req <- httr2::req_body_json(req, body)
  httr2::req_perform(req)
}

fail <- function(resp, what) {
  status <- httr2::resp_status(resp)
  detail <- tryCatch(httr2::resp_body_json(resp)$error, error = function(e) NULL) %||% httr2::resp_status_desc(resp)
  fix <- switch(as.character(status),
    "401" = "DATACORE_API_KEY must be an active gateway credential (dck_...).",
    "403" = "The credential may not call dataset.query.",
    "429" = "The 30-day quota is used up, or mandates were requested too fast. Rerun later: cached answers are kept.",
    ""
  )
  stop(sprintf("DataCore %s failed (HTTP %d): %s %s", what, status, detail, fix), call. = FALSE)
}

# The key travels in X-Datacore-Credential: the gateway sets Authorization
# itself and rejects requests that already carry one
get_mandate <- function(force = FALSE) {
  if (force || is.null(mandate$token) || mandate$expires < Sys.time() + 60) {
    if (!nzchar(Sys.getenv("DATACORE_API_KEY"))) {
      stop("DATACORE_API_KEY is not set. Add it to ~/.Renviron and restart R.", call. = FALSE)
    }
    resp <- post("mandate/issue", c(`X-Datacore-Credential` = Sys.getenv("DATACORE_API_KEY")))
    if (httr2::resp_status(resp) >= 300) fail(resp, "mandate")
    m <- httr2::resp_body_json(resp)
    mandate <<- list(token = m$mandate, expires = Sys.time() + (m$expires_in %||% 900))
  }
  mandate$token
}

query_page <- function(args, retried = FALSE) {
  if (used >= budget) {
    stop(sprintf(
      "Spent the budget of %d requests. Answers so far are cached in %s: rerun later, or raise DATACORE_MAX_REQUESTS.",
      budget, cache
    ), call. = FALSE)
  }
  body <- list(skill = "dataset.query", text = as.character(jsonlite::toJSON(args, auto_unbox = TRUE)))
  resp <- post("orchestrate", c(`X-AP2-Mandate` = get_mandate()), body)
  # a mandate can expire between the check and the call
  if (httr2::resp_status(resp) == 401 && !retried) {
    get_mandate(force = TRUE)
    return(query_page(args, retried = TRUE))
  }
  if (httr2::resp_status(resp) >= 300) fail(resp, "query")
  used <<- used + 1L
  p <- httr2::resp_body_json(resp)$payload
  if (is.character(p)) p <- jsonlite::fromJSON(p, simplifyVector = FALSE)
  if (!is.null(p$error)) {
    cap <- regmatches(p$error, regexpr("(?<=limit must be <= )[0-9]+", p$error, perl = TRUE))
    if (length(cap)) rlang::abort(p$error, class = "datacore_limit", cap = as.integer(cap))
    stop("DataCore query failed: ", p$error, call. = FALSE)
  }
  p$data
}

eq <- function(field, value) list(field = field, operator = "EQUAL", conditionValue = value)
# the price table rejects comparisons on its text dates, so slice by year
since <- list(field = "year", operator = "GREATER_THAN_EQUAL", conditionValue = first_year)

# Every page of one query, as text columns; cached by the query
query <- function(dataset, fields, ...) {
  conditions <- list(...)
  path <- file.path(cache, paste0(rlang::hash(list(dataset, fields, conditions)), ".rds"))
  if (file.exists(path)) {
    return(readRDS(path))
  }
  page <- function(i) {
    query_page(list(
      dataSetCode = dataset, selectFields = fields, conditions = conditions,
      limit = row_cap[[dataset]] %||% 1000, page = i
    ))
  }
  # a table that serves fewer rows a request says how many, so remember it
  first <- tryCatch(page(1), datacore_limit = function(e) {
    row_cap[[dataset]] <<- e$cap
    page(1)
  })
  rows <- unlist(lapply(c(list(first), lapply(seq_len(first$totalPage %||% 1)[-1], page)), `[[`, "dataDetail"),
    recursive = FALSE
  )
  text <- function(v) if (is.null(v)) NA_character_ else as.character(v)
  cells <- unlist(lapply(rows, function(r) vapply(r, text, "")))
  out <- as.data.frame(matrix(cells %||% character(), ncol = length(fields), byrow = TRUE,
    dimnames = list(NULL, unlist(first$fields) %||% fields)
  ))
  dir.create(cache, showWarnings = FALSE, recursive = TRUE)
  saveRDS(out, path)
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
  ex_date = as.Date(as.character(ev[[cols$ex_date]]), cols$ex_date_format),
  code = ev[[cols$event_code]], title = ev[[cols$event_title]],
  exchange = toupper(ev[[cols$exchange]])
)
message(sprintf("  %d events", nrow(ev)))

# 3. Cash dividends: amount, kind and change -------------------------------------
div <- ev[ev$code %in% "DIV" & ev$exchange %in% "HOSE", ]
div <- div[!duplicated(div[c("firm", "event_date")]), ]
amt <- sub("(?i).*VND\\s*([0-9][0-9.,]*)\\s*/\\s*share.*", "\\1", div$title, perl = TRUE)
# VND has no subunit, so commas and dots in amounts are thousands separators
div$amount <- suppressWarnings(as.numeric(gsub("[.,]", "", ifelse(amt == div$title, NA, amt))))
div <- div[!is.na(div$amount) & div$amount > 0, ]
# Interim dividends are board decisions; the final one is approved at the AGM
div$kind <- ifelse(grepl("interim", div$title, ignore.case = TRUE), "Interim", "Final")

# Compare each payment with the firm's previous one of the same kind, if it
# was announced within 18 months
div <- div[order(div$firm, div$kind, div$event_date), ]
prev <- stats::ave(seq_len(nrow(div)), div$firm, div$kind, FUN = function(i) c(NA, i[-length(i)]))
ok <- !is.na(prev) & as.numeric(div$event_date - div$event_date[prev]) <= 548
div$prev_date <- div$event_date[ifelse(ok, prev, NA)]
div$prev_amount <- div$amount[ifelse(ok, prev, NA)]
div$news <- factor(sign(div$amount - div$prev_amount), c(1, 0, -1), c("Increase", "No change", "Decrease"))

# Stock dividends and bonus shares change the per-share base and add news of
# their own; flag those announced with the cash dividend or since the last one
stock <- ev[ev$code %in% "ISS" & grepl("dividend share|bonus share|stock dividend", ev$title, ignore.case = TRUE), ]
has_stock <- function(lo, hi) {
  vapply(seq_len(nrow(div)), function(k) {
    !is.na(lo[k]) && any(stock$firm == div$firm[k] & stock$event_date >= lo[k] & stock$event_date <= hi[k])
  }, logical(1))
}
div$stock_same <- has_stock(div$event_date - 3, div$event_date + 3)
div$stock_between <- has_stock(div$prev_date + 4, div$event_date - 4)

# 4. Firm-years that could raise the dividend ----------------------------------------
# A firm can raise its cash dividend in year t if it announced one in t - 1.
# It raises when a notice in t is classified as an increase. The panel holds
# every such HOSE firm-year, raisers and the rest, for the selection model.
div$year <- as.integer(format(div$event_date, "%Y"))
div$id <- paste(div$firm, div$year)
paid <- stats::aggregate(amount ~ firm + year, div, sum)
panel <- data.frame(firm = paid$firm, year = paid$year + 1L, prev_paid = paid$amount)
panel <- panel[panel$year >= as.integer(format(first_event, "%Y")) & panel$year <= as.integer(format(to, "%Y")), ]
panel$id <- paste(panel$firm, panel$year)
panel$announce <- panel$id %in% div$id[div$news %in% "Increase"]

# Accounts at the end of fiscal year t - 1, the year whose profit the final
# dividend announced in t distributes
message("Pulling annual fundamentals ...")
fund_fields <- c(
  "symbol", "year", "icb_code", "total_asset", "total_cfo", "capex",
  "is_shareholders_eat", "e_undistribued_profit", "e_owner_cap"
)
fund <- query("fundamental_annual", fund_fields, since)
fund[fund_fields[-1]] <- lapply(fund[fund_fields[-1]], as.numeric)
fund <- fund[!duplicated(fund[c("symbol", "year")]), ]
k <- match(paste(panel$firm, panel$year - 1), paste(toupper(trimws(fund$symbol)), fund$year))
# ICB industry 30 is Financials: banks need the State Bank's approval to pay cash
panel$financial <- fund$icb_code[k] %/% 1e6 == 30
panel$assets <- fund$total_asset[k]
panel$fcf <- (fund$total_cfo[k] - fund$capex[k]) / panel$assets
panel$roa <- fund$is_shareholders_eat[k] / panel$assets
# Undistributed after-tax profit, the legal source of dividends, over charter
# capital: the largest cash dividend the books allow, as a fraction of par
panel$headroom <- fund$e_undistribued_profit[k] / fund$e_owner_cap[k]

# A random sample of the firms in the panel keeps the price pull within the
# request quota. Sampling firms rather than announcements leaves the firm-years
# without a raise in the sample with the ones that have one.
div <- div[div$event_date >= first_event, ]
eligible <- sort(unique(panel$firm))
set.seed(seed)
syms <- sort(if (length(eligible) > n_firms) sample(eligible, n_firms) else eligible)
div <- div[div$firm %in% syms, ]
panel$sampled <- panel$firm %in% syms

# 5. Prices ---------------------------------------------------------------------
message(sprintf(
  "Pulling daily prices for %d of %d eligible HOSE stocks and the VN-Index (%d requests so far) ...",
  length(syms), length(eligible), used
))
px <- do.call(rbind, lapply(c(syms, "VNINDEX"), function(s) {
  query("dataset_historical_price", c("symbol", "date", "close_price", "adj_ratio", "unit"), eq("symbol", s), since)
}))
px[c("close_price", "adj_ratio", "unit")] <- lapply(px[c("close_price", "adj_ratio", "unit")], as.numeric)
prices <- es_prices(es_source_tables(function(table) px, exchange = "HOSE"), indices = TRUE)

# Dividend yield on the last close before the notice; stock quotes are in
# thousand VND unless the table says otherwise
raw <- data.frame(
  firm = toupper(trimws(px[[cols$symbol]])),
  date = as.Date(as.character(px[[cols$date]]), cols$date_format),
  close = as.numeric(px[[cols$close]]) * if ("unit" %in% names(px)) as.numeric(px$unit) else 1000
)
raw <- raw[is.finite(raw$close) & raw$close > 0, ]
raw <- split(raw[order(raw$date), ], raw$firm[order(raw$date)])
div$close <- vapply(seq_len(nrow(div)), function(k) {
  r <- raw[[div$firm[k]]]
  j <- if (is.null(r)) 0 else findInterval(div$event_date[k] - 1, r$date)
  if (j > 0) r$close[j] else NA_real_
}, numeric(1))
div$yield <- div$amount / div$close
div$dchange <- (div$amount - div$prev_amount) / div$close

# 6. Market value, VND per USD and US prices ---------------------------------------
# Shares in issue at the previous fiscal year end are charter capital over the
# VND 10,000 par value. Banks are missing from the annual accounts and report
# in a table of their own
message(sprintf("Pulling bank capital, VND per USD and US CPI (%d requests so far) ...", used))
banks <- setdiff(syms, toupper(trimws(fund$symbol)))
capital <- rbind(fund[c("symbol", "year", "e_owner_cap")], do.call(rbind, lapply(banks, function(s) {
  query("bank_fundamentals_annual", c("symbol", "year", "e_owner_cap"), eq("symbol", s), since)
})))
k <- match(
  paste(div$firm, as.integer(format(div$event_date, "%Y")) - 1L),
  paste(toupper(capital$symbol), as.integer(capital$year))
)
div$mcap_vnd <- div$close * as.numeric(capital$e_owner_cap)[k] / 1e4

# DataCore has no daily exchange rates. GDP in dong over GDP in dollars (IMF
# data) is the annual average VND per USD. Dated 1 January, it converts each
# year's events at that year's rate. The tables repeat rows, and values from
# the current year on are projections, so both are dropped
macro <- function(dataset, iso, fields) {
  x <- query(dataset, c("country_iso", "year", fields), eq("country_iso", iso), since)
  x <- x[!duplicated(x$year) & as.integer(x$year) < as.integer(format(to, "%Y")), ]
  x[fields] <- lapply(x[fields], as.numeric)
  x$date <- as.Date(paste0(x$year, "-01-01"))
  x[order(x$date), ]
}
gdp <- macro("gross_domestic_product_dataset_ds", "VNM", c("gdp_current_lcu", "gdp_current_usd"))
fx <- data.frame(date = gdp$date, currency = "VND", rate = gdp$gdp_current_lcu / gdp$gdp_current_usd)
cpi <- macro("inflation_dataset_ds", "USA", "cpi_avg_index")
cpi <- data.frame(date = cpi$date, index = cpi$cpi_avg_index)

# 7. Keep each stock's returns over its events' windows ---------------------------
market <- prices[prices$firm == "VNINDEX", c("date", "ret")]
names(market)[2] <- "market"
rets <- prices[prices$firm %in% syms, c("firm", "date", "ret")]
lo <- div$event_date - 220 # about 150 trading days before the notice
hi <- pmax(div$event_date, div$ex_date, na.rm = TRUE) + 30 # past the ex-date
keep <- logical(nrow(rets))
for (i in split(seq_len(nrow(rets)), rets$firm)) {
  e <- which(div$firm == rets$firm[i[1]])
  keep[i] <- vapply(rets$date[i], function(d) any(d >= lo[e] & d <= hi[e]), logical(1))
}
rets <- rets[keep, ]
rets$ret <- round(rets$ret, 6)

div <- div[order(div$event_date, div$firm), c(
  "firm", "id", "event_date", "ex_date", "kind", "amount", "prev_amount", "news",
  "close", "mcap_vnd", "yield", "dchange", "stock_same", "stock_between", "title"
)]
panel <- panel[order(panel$firm, panel$year), c(
  "firm", "year", "id", "announce", "sampled", "financial", "prev_paid",
  "assets", "fcf", "roa", "headroom"
)]
rownames(div) <- rownames(rets) <- rownames(market) <- rownames(panel) <- NULL
vn <- list(
  events = tibble::as_tibble(div), returns = tibble::as_tibble(rets),
  panel = tibble::as_tibble(panel),
  market = tibble::as_tibble(market[market$date >= from, ]),
  fx = tibble::as_tibble(fx), cpi = tibble::as_tibble(cpi),
  meta = list(
    source = "DataCore (https://datacore.vn)",
    datasets = c(
      prices = "dataset_historical_price", events = "dataset_stock_events",
      fundamentals = "fundamental_annual", bank_capital = "bank_fundamentals_annual",
      fx = "gross_domestic_product_dataset_ds", cpi = "inflation_dataset_ds"
    ),
    exchange = "HOSE", from = first_event, to = to, pulled = Sys.Date(),
    firms = length(syms), eligible = length(eligible), seed = seed
  )
)
dir.create(dirname(out), showWarnings = FALSE, recursive = TRUE)
saveRDS(vn, out, compress = "xz")

message(sprintf(
  paste(
    "Saved %s (%.0f KB): %d dividend events (%s, %d with a market value), %d firms, %d return rows,",
    "%d market days, %d firm-years (%d raises). %d requests this run."
  ),
  out, file.size(out) / 1024, nrow(div),
  paste(names(table(div$news)), table(div$news), sep = " ", collapse = ", "),
  sum(!is.na(div$mcap_vnd)), length(syms), nrow(rets), nrow(vn$market), nrow(panel), sum(panel$announce), used
))
