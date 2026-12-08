# Data for vignettes/articles/vietnam-dividends.Rmd: cash dividend
# announcements on HOSE. Dividend and share issue notices, annual accounts,
# exchange rates and US prices come from DataCore (https://datacore.vn).
# Daily prices come from Yahoo Finance through es_source_yahoo().
#
# The DataCore tables come from its gateway, the endpoint DataCore's own MCP
# server calls (https://github.com/DataCore-VietNam/datacore-a2a-mcp). Create
# a gateway credential (dck_...) as that README explains, put
# DATACORE_API_KEY=dck_... in ~/.Renviron (usethis::edit_r_environ()) and
# restart R, then run from the package root:
#   Rscript data-raw/case_vn_dividends.R
# The key is read from the environment only, never written in code or printed.
#
# DataCore allows 1,000 requests per account in any 30 days, shared by all of
# its keys and Claude Connect. The notices take two requests, but the
# accounts and price tables serve at most 10 rows a request, so the accounts
# of every listed firm (11,000 rows since 2018) would take more than the
# quota, and daily prices are out of reach. The script therefore takes prices
# from Yahoo, draws a random sample of firms and asks DataCore for the
# accounts of those firms only, one request a firm. It counts its requests,
# stops at a budget and caches every answered request, so a rerun spends
# nothing on what it already has and needs no key once everything is
# cached. A first run takes about 115 requests.
#
# Optional environment variables:
#   DATACORE_A2A_URL       gateway URL (default https://gateway.datacore.vn)
#   DATACORE_MAX_FIRMS     firms in the sample (default 100)
#   DATACORE_MAX_REQUESTS  most requests this run may spend (default 150)
#
# Only what the article needs is saved: the dividend events with each firm's
# market value, each stock's returns over its events' estimation and event
# windows (not full histories), two market returns, the panel of firm-years
# that could raise the dividend, annual VND per USD and the US CPI.
library(eventstudyfin)

first_year <- 2018 # a year of returns and previous dividends before the first events
first_event <- as.Date("2019-01-01")
n_firms <- as.integer(Sys.getenv("DATACORE_MAX_FIRMS", "100"))
seed <- 1
cols <- es_columns()
out <- file.path("vignettes", "articles", "data", "vn_dividends.rds")

# 1. DataCore gateway ---------------------------------------------------------------
gateway <- Sys.getenv("DATACORE_A2A_URL", "https://gateway.datacore.vn")
budget <- as.integer(Sys.getenv("DATACORE_MAX_REQUESTS", "150"))
cache <- file.path(tools::R_user_dir("eventstudyfin", "cache"), "datacore")
dc <- new.env() # gateway state, kept out of the global scope
dc$used <- 0L # every call to the gateway, mandates included
# tables known to serve at most 10 rows a request (asking for more wastes one)
row_cap <- list(
  fundamental_annual = 10, bank_fundamentals_annual = 10,
  gross_domestic_product_dataset_ds = 10, inflation_dataset_ds = 10
)
dc$mandate <- list(token = NULL, expires = Sys.time())

post <- function(path, header, body = NULL) {
  if (dc$used >= budget) {
    stop(sprintf(
      "Spent the budget of %d requests. Answers so far are cached in %s: rerun later, or raise DATACORE_MAX_REQUESTS.",
      budget, cache
    ), call. = FALSE)
  }
  req <- httr2::request(gateway) |>
    httr2::req_url_path_append(path) |>
    httr2::req_method("POST") |>
    httr2::req_headers(!!!header, Accept = "application/json", .redact = names(header)) |>
    httr2::req_timeout(60) |>
    httr2::req_error(is_error = function(r) FALSE)
  if (!is.null(body)) req <- httr2::req_body_json(req, body)
  dc$used <- dc$used + 1L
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
  if (force || is.null(dc$mandate$token) || dc$mandate$expires < Sys.time() + 60) {
    if (!nzchar(Sys.getenv("DATACORE_API_KEY"))) {
      stop("DATACORE_API_KEY is not set. Add it to ~/.Renviron and restart R.", call. = FALSE)
    }
    resp <- post("mandate/issue", c(`X-Datacore-Credential` = Sys.getenv("DATACORE_API_KEY")))
    if (httr2::resp_status(resp) >= 300) fail(resp, "mandate")
    m <- httr2::resp_body_json(resp)
    dc$mandate <- list(token = m$mandate, expires = Sys.time() + (m$expires_in %||% 900))
  }
  dc$mandate$token
}

query_page <- function(args, retried = FALSE) {
  body <- list(skill = "dataset.query", text = as.character(jsonlite::toJSON(args, auto_unbox = TRUE)))
  resp <- post("orchestrate", c(`X-AP2-Mandate` = get_mandate()), body)
  # a mandate can expire between the check and the call
  if (httr2::resp_status(resp) == 401 && !retried) {
    get_mandate(force = TRUE)
    return(query_page(args, retried = TRUE))
  }
  if (httr2::resp_status(resp) >= 300) fail(resp, "query")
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
    limit <- row_cap[[dataset]] %||% 1000
    path <- sprintf("%s_%d_%d.rds", key, limit, i)
    if (file.exists(path)) {
      return(readRDS(path))
    }
    x <- query_page(list(
      dataSetCode = dataset, selectFields = fields, conditions = conditions, limit = limit, page = i
    ))
    saveRDS(x, path)
    x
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
  ex_date = as.Date(as.character(ev[[cols$ex_date]]), cols$ex_date_format),
  code = ev[[cols$event_code]], title = ev[[cols$event_title]],
  exchange = toupper(ev[[cols$exchange]])
)
# the table stops before the end of its last year, which is left out of the panel
last_event <- max(ev$event_date)
last_year <- as.integer(format(last_event + 1, "%Y")) - 1L
message(sprintf("  %d events to %s", nrow(ev), last_event))

# 3. Cash dividends: amount, kind and change -------------------------------------
div <- ev[ev$code %in% "DIV" & ev$exchange %in% "HOSE", ]
div <- div[!duplicated(div[c("firm", "event_date")]), ]
# "at VND500/share", "at VND 1,000/share" or "at 2000VND/share"
amt <- sub("(?i).*?([0-9][0-9.,]*)\\s*VND\\s*/\\s*share.*|.*VND\\s*([0-9][0-9.,]*)\\s*/\\s*share.*", "\\1\\2",
  div$title,
  perl = TRUE
)
# VND has no subunit, so commas and dots in amounts are thousands separators
div$amount <- suppressWarnings(as.numeric(gsub("[.,]", "", ifelse(amt == div$title, NA, amt))))
div <- div[!is.na(div$amount) & div$amount > 0, ]
# Interim dividends are board decisions, the final one is approved at the AGM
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

# Yahoo keeps prices of listed stocks only. Close is adjusted for splits and
# stock dividends, Adjusted for cash dividends as well. The split history
# turns Close back into the price that traded. A 404 means Yahoo does not
# have the stock and is remembered, any other failure stops the run.
px_from <- as.Date(sprintf("%d-01-01", first_year))
px_to <- as.Date(sprintf("%d-12-31", last_year + 1L))
yahoo_cache <- file.path(es_cache_dir(), "yahoo-vn")
yahoo <- function(ticker) {
  path <- file.path(yahoo_cache, paste0(ticker, ".rds"))
  if (file.exists(path)) {
    return(readRDS(path))
  }
  Sys.sleep(1) # gently: Yahoo throttles bursts
  missing <- FALSE
  x <- withCallingHandlers(
    tryCatch(quantmod::getSymbols(ticker, src = "yahoo", from = px_from, to = px_to, auto.assign = FALSE),
      error = function(e) NULL
    ),
    warning = function(w) {
      if (grepl("404", conditionMessage(w))) missing <<- TRUE
      invokeRestart("muffleWarning")
    }
  )
  if (is.null(x) && !missing) stop("Yahoo did not answer for ", ticker, ". Rerun later.", call. = FALSE)
  y <- if (!is.null(x)) {
    Sys.sleep(1)
    sp <- quantmod::getSplits(ticker, from = px_from)
    sp <- if (xts::is.xts(sp)) sp[!is.na(sp)] else xts::xts(numeric(), as.Date(character()))
    list(
      px = data.frame(
        date = as.Date(zoo::index(x)), close = as.numeric(quantmod::Cl(x)),
        adjusted = as.numeric(quantmod::Ad(x)), volume = as.numeric(quantmod::Vo(x))
      ),
      splits = data.frame(date = as.Date(zoo::index(sp)), ratio = as.numeric(sp))
    )
  }
  dir.create(yahoo_cache, showWarnings = FALSE, recursive = TRUE)
  saveRDS(y, path)
  y
}

# A random order of the eligible firms. The sample is the first n_firms of
# them that Yahoo still lists
set.seed(seed)
drawn <- sample(eligible)
syms <- not_listed <- character()
message(sprintf("Drawing %d of %d eligible firms with Yahoo prices ...", n_firms, length(eligible)))
for (s in drawn) {
  if (length(syms) == n_firms) break
  if (is.null(yahoo(paste0(s, ".VN")))) not_listed <- c(not_listed, s) else syms <- c(syms, s)
}
syms <- sort(syms)
div <- div[div$firm %in% syms & div$event_date >= first_event, ]
panel <- panel[panel$firm %in% syms, ]

# 5. Returns and the market ----------------------------------------------------
# Yahoo pads holidays with rows of zero volume at the last close. A trading
# day is one on which at least half of the sample traded.
px <- do.call(rbind, lapply(syms, function(s) yahoo(paste0(s, ".VN"))$px))
calendar <- as.Date(names(which(tapply(px$volume > 0, px$date, sum, na.rm = TRUE) >= length(syms) / 2)))
get <- function(symbol, from, to) {
  p <- yahoo(symbol)$px
  p[p$date %in% calendar, c("date", "adjusted")]
}
# The source wants an index, but Yahoo has no VN-Index and its series of the
# VN30 ETF misses most of 2023 and 2024, so the market is built from the
# sample below and the ETF is not used
src <- es_source_yahoo(exchange = "XSTC", market = "E1VFVN30.VN", get = get)
rets <- src$fetch(events = div[c("firm", "event_date")])$returns
rets <- rets[rets$date >= px_from, ]

# The price that traded: Close divided by the splits after each date
traded <- do.call(rbind, lapply(syms, function(s) {
  y <- yahoo(paste0(s, ".VN"))
  p <- y$px[y$px$date %in% calendar & !is.na(y$px$close), ]
  later <- vapply(p$date, function(d) prod(y$splits$ratio[y$splits$date > d]), 1)
  data.frame(firm = s, date = p$date, close = p$close / later)
}))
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

# Two markets from the sample: equal weights, and value weights capped at
# 10% so that a few large firms do not make the index, as in the VN30. The
# accounts start in 2018, so 2018 uses that year's share count.
traded$mktcap <- traded$close * shares(traded$firm, pmax(as.integer(format(traded$date, "%Y")) - 1L, first_year))
rets <- merge(rets, traded[c("firm", "date", "mktcap")], by = c("firm", "date"), all.x = TRUE)
market <- merge(
  es_market_return(rets, weights = "equal")[c("date", "market")],
  stats::setNames(es_market_return(rets, weights = "capped", cap = 0.1)[c("date", "market")], c("date", "market_vw")),
  by = "date"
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
market[c("market", "market_vw")] <- lapply(market[c("market", "market_vw")], round, 6)

div <- div[order(div$event_date, div$firm), c(
  "firm", "id", "event_date", "ex_date", "kind", "amount", "prev_amount", "news",
  "close", "mcap_vnd", "yield", "dchange", "stock_same", "stock_between", "title"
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
    source = c(events = "DataCore", accounts = "DataCore", prices = "Yahoo Finance", fx = "DataCore"),
    datasets = c(
      events = "dataset_stock_events", accounts = "fundamental_annual",
      bank_capital = "bank_fundamentals_annual", fx = "gross_domestic_product_dataset_ds",
      cpi = "inflation_dataset_ds"
    ),
    exchange = "HOSE", from = first_event, to = last_event, pulled = Sys.Date(),
    firms = length(syms), eligible = length(eligible), not_listed = sort(not_listed),
    banks = banks, seed = seed
  )
)
dir.create(dirname(out), showWarnings = FALSE, recursive = TRUE)
saveRDS(vn, out, compress = "xz")

message(sprintf(
  paste(
    "Saved %s (%.0f KB): %d dividend events (%s, %d with a market value), %d firms (%d not on Yahoo skipped),",
    "%d return rows, %d market days, %d firm-years (%d raises). %d DataCore requests this run."
  ),
  out, file.size(out) / 1024, nrow(div),
  paste(names(table(div$news)), table(div$news), sep = " ", collapse = ", "),
  sum(!is.na(div$mcap_vnd)), length(syms), length(not_listed), nrow(rets), nrow(market), nrow(panel),
  sum(panel$announce), dc$used
))
