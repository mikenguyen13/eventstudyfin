# Built-in exchange profiles for es_exchange(). Edit the CSV files in
# data-raw/exchanges/, then run from the package root:
#   Rscript data-raw/exchanges.R
# exchanges.csv has one row per exchange; exchange_limits.csv has one row per
# dated daily price limit. Every value cites a source in the src_* columns,
# and values nobody could verify are left blank. `index` names the main
# index; `index_symbols` are the symbols local vendors use for indices in
# price tables, the first being the default market.
read <- function(f) {
  utils::read.csv(file.path("data-raw", "exchanges", f),
    colClasses = "character", na.strings = character(), encoding = "UTF-8"
  )
}
blank_na <- function(d) {
  for (v in names(d)) d[[v]][!nzchar(trimws(d[[v]]))] <- NA
  d
}

ex <- blank_na(read("exchanges.csv"))
# blank is unknown; "none" marks a market whose Yahoo tickers carry no suffix
ex$yahoo_suffix[ex$yahoo_suffix %in% "none"] <- ""
ex$settlement <- as.integer(ex$settlement)
ex$settlement_from <- as.Date(ex$settlement_from)
aliases <- toupper(trimws(c(ex$mic, unlist(strsplit(stats::na.omit(ex$acronym), ";", fixed = TRUE)))))
stopifnot(!anyDuplicated(aliases))

lim <- blank_na(read("exchange_limits.csv"))
lim$from <- as.Date(lim$from)
lim$limit <- as.numeric(lim$limit)
lim$board[is.na(lim$board)] <- "main"
stopifnot(all(lim$mic %in% ex$mic), all(lim$limit > 0 & lim$limit < 1))

exchange_data <- list(exchanges = ex, limits = lim[c("mic", "from", "limit", "board", "source")])
usethis::use_data(exchange_data, internal = TRUE, overwrite = TRUE)

pkgload::load_all(quiet = TRUE)
for (m in ex$mic) es_check_exchange(es_exchange(m), strict = TRUE)
message(nrow(ex), " exchange profiles pass es_check_exchange().")
