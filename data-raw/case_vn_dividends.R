# Data for vignettes/articles/vietnam-dividends.Rmd: cash dividend
# announcements on HOSE, from DataCore (https://datacore.vn).
#
# Install the DataCore client with pak::pak("DataCore-VietNam/datacore-r"),
# put DATACORE_API_KEY=... in ~/.Renviron (usethis::edit_r_environ()) and
# restart R, then run from the package root:
#   Rscript data-raw/case_vn_dividends.R
# The key is read from the environment only, never written in code.
#
# Optional environment variables:
#   DATACORE_BASE_URL   API base URL, if not the client's default
#   DATACORE_PAGE_SIZE  rows per request (default 100, the client's default;
#                       raise it only if the API accepts larger pages, since
#                       the client stops at the first short page)
#
# Only what the article needs is saved: the dividend events and each stock's
# returns over its events' estimation and event windows, not full histories.
pkgload::load_all(".", quiet = TRUE)

from <- as.Date("2012-01-01") # one year of returns before the first events
first_event <- as.Date("2013-01-01") # DataCore's HOSE dividend coverage starts in 2013
to <- Sys.Date()
ids <- list(prices = "dataset_historical_price", events = "dataset_stock_events")
cols <- es_columns()
out <- file.path("vignettes", "articles", "data", "vn_dividends.rds")

if (!nzchar(Sys.getenv("DATACORE_API_KEY"))) {
  stop("DATACORE_API_KEY is not set. Add it to ~/.Renviron and restart R.", call. = FALSE)
}
if (!requireNamespace("datacore", quietly = TRUE)) {
  stop("Install the DataCore client: pak::pak(\"DataCore-VietNam/datacore-r\")", call. = FALSE)
}
client <- datacore::datacore_client(
  base_url = Sys.getenv("DATACORE_BASE_URL", "https://api.datacore.vn/v1")
)
page_size <- as.integer(Sys.getenv("DATACORE_PAGE_SIZE", "100"))
collect <- function(id, symbols) {
  datacore::dc_collect(client, id,
    start = from, end = to, symbols = symbols,
    limit = page_size, verbose = TRUE
  )
}

# 1. Events --------------------------------------------------------------------
message("Pulling corporate events ...")
ev <- es_read(es_source_datacore(tables = ids, collect = collect), "events")
ev <- data.frame(
  firm = toupper(trimws(ev[[cols$event_symbol]])),
  event_date = as.Date(as.character(ev[[cols$event_date]]), cols$event_date_format),
  ex_date = as.Date(as.character(ev[[cols$ex_date]]), cols$ex_date_format),
  code = ev[[cols$event_code]], title = ev[[cols$event_title]],
  exchange = toupper(ev[[cols$exchange]])
)
message(sprintf("  %d events", nrow(ev)))

# 2. Cash dividends: amount, kind and change -------------------------------------
div <- ev[ev$code %in% "DIV" & ev$exchange %in% "HOSE" & ev$event_date >= first_event, ]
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

# 3. Prices ---------------------------------------------------------------------
syms <- sort(unique(div$firm))
message(sprintf("Pulling daily prices for %d HOSE stocks and the VN-Index ...", length(syms)))
src <- es_source_datacore(tables = ids, symbols = syms, collect = collect)
px <- es_read(src, "prices")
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

# 4. Keep each stock's returns over its events' windows ---------------------------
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
  "firm", "event_date", "ex_date", "kind", "amount", "prev_amount", "news",
  "close", "yield", "dchange", "stock_same", "stock_between", "title"
)]
rownames(div) <- rownames(rets) <- rownames(market) <- NULL
vn <- list(
  events = tibble::as_tibble(div), returns = tibble::as_tibble(rets),
  market = tibble::as_tibble(market[market$date >= from, ]),
  meta = list(
    source = "DataCore (https://datacore.vn)", datasets = unlist(ids),
    exchange = "HOSE", from = from, to = to, pulled = Sys.Date()
  )
)
dir.create(dirname(out), showWarnings = FALSE, recursive = TRUE)
saveRDS(vn, out, compress = "xz")

message(sprintf(
  "Saved %s (%.0f KB): %d dividend events (%s), %d firms, %d return rows, %d market days.",
  out, file.size(out) / 1024, nrow(div),
  paste(names(table(div$news)), table(div$news), sep = " ", collapse = ", "),
  length(syms), nrow(rets), nrow(vn$market)
))
