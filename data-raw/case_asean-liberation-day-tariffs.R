# Data for the article "ASEAN event study: the US Liberation Day tariffs and
# the 90-day pause". Ten large caps from each of Indonesia (IDX),
# Thailand (SET), Malaysia (Bursa), the Philippines (PSE) and Vietnam (HOSE),
# plus the two country indices Yahoo still serves with a history. Prices come
# from Yahoo Finance through quantmod, except Philippine prices, which Yahoo
# no longer carries and which come from the exchange's own PSE Edge site.
# Nothing needs an account. Saves
# the file the article reads, vignettes/articles/data/asean-liberation-day-tariffs.rds.
library(eventstudyfin)
cache <- es_cache_dir()
dir.create(cache, showWarnings = FALSE, recursive = TRUE)
from <- as.Date("2023-06-01")
to <- as.Date("2025-05-31")

# Local codes; the Yahoo suffix comes from the exchange profile
firms <- data.frame(
  firm = c(
    "BBCA", "BBRI", "BMRI", "BBNI", "TLKM", "ASII", "AMRT", "ICBP", "UNVR", "CPIN",
    "PTT", "PTTEP", "AOT", "DELTA", "ADVANC", "CPALL", "KBANK", "SCB", "BDMS", "CPN",
    "1155", "1295", "1023", "5347", "5225", "8869", "5183", "6947", "4677", "5819",
    "SM", "SMPH", "BDO", "ALI", "BPI", "ICT", "JFC", "AC", "MBT", "TEL",
    "VCB", "BID", "CTG", "TCB", "VHM", "VIC", "HPG", "FPT", "VNM", "GAS"
  ),
  name = c(
    "Bank Central Asia", "Bank Rakyat Indonesia", "Bank Mandiri", "Bank Negara Indonesia",
    "Telkom Indonesia", "Astra International", "Sumber Alfaria Trijaya", "Indofood CBP",
    "Unilever Indonesia", "Charoen Pokphand Indonesia",
    "PTT", "PTT Exploration and Production", "Airports of Thailand", "Delta Electronics (Thailand)",
    "Advanced Info Service", "CP All", "Kasikornbank", "SCB X", "Bangkok Dusit Medical Services",
    "Central Pattana",
    "Maybank", "Public Bank", "CIMB Group", "Tenaga Nasional", "IHH Healthcare", "Press Metal",
    "Petronas Chemicals", "CelcomDigi", "YTL Corporation", "Hong Leong Bank",
    "SM Investments", "SM Prime", "BDO Unibank", "Ayala Land", "Bank of the Philippine Islands",
    "International Container Terminal Services", "Jollibee Foods", "Ayala Corporation",
    "Metropolitan Bank", "PLDT",
    "Vietcombank", "BIDV", "VietinBank", "Techcombank", "Vinhomes", "Vingroup", "Hoa Phat Group",
    "FPT", "Vinamilk", "PV Gas"
  ),
  exchange = rep(c("XIDX", "XBKK", "XKLS", "XPHS", "XSTC"), each = 10)
)

# Yahoo adjusted closes (dividends and splits) and share volume
yahoo <- function(symbol) {
  p <- quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to + 1, auto.assign = FALSE)
  Sys.sleep(1)
  data.frame(date = as.Date(zoo::index(p)), price = as.numeric(quantmod::Ad(p)), volume = as.numeric(quantmod::Vo(p)))
}

# PSE Edge serves daily closes and traded value by company and security id.
# The closes are not adjusted for dividends, and the site repeats a few dates.
pse <- function(symbol) {
  edge <- "https://edge.pse.com.ph"
  ids <- jsonlite::fromJSON(sprintf("%s/autoComplete/searchCompanyNameSymbol.ax?term=%s", edge, symbol))
  cmpy <- ids$cmpyId[ids$symbol == symbol]
  page <- readLines(sprintf("%s/companyPage/stockData.do?cmpy_id=%s", edge, cmpy), warn = FALSE)
  sec <- sub(".*value=\"([0-9]+)\".*", "\\1", grep(sprintf(">%s</option>", symbol), page, value = TRUE)[1])
  resp <- httr2::request(edge) |>
    httr2::req_url_path_append("common", "DisclosureCht.ax") |>
    httr2::req_body_json(list(
      cmpy_id = cmpy, security_id = sec,
      startDate = format(from, "%m-%d-%Y"), endDate = format(to, "%m-%d-%Y")
    )) |>
    httr2::req_perform()
  # the site labels its JSON as text/plain
  p <- httr2::resp_body_json(resp, check_type = FALSE, simplifyVector = TRUE)$chartData
  Sys.sleep(1)
  # month.abb, not %b, so the parse does not depend on the locale
  d <- as.Date(sprintf(
    "%s-%02d-%s", substr(p$CHART_DATE, 9, 12), match(substr(p$CHART_DATE, 1, 3), month.abb),
    substr(p$CHART_DATE, 5, 6)
  ))
  unique(data.frame(date = d, price = p$CLOSE, volume = p$VALUE))
}

fetch <- function(symbol, get) {
  path <- file.path(cache, paste0("asean_", gsub("[^A-Za-z0-9]", "_", symbol), "_", from, "_", to, ".rds"))
  if (!file.exists(path)) saveRDS(get(symbol), path)
  p <- readRDS(path)
  p[!is.na(p$price), ]
}

# Returns from each stock's consecutive closes, so a closure is spanned by
# the first return after it. Yahoo pads empty rows on some holidays (dropped
# in fetch()) and, on others, repeats the last close with zero volume. Those
# rows stay in: the article finds and removes them.
returns <- do.call(rbind, lapply(seq_len(nrow(firms)), function(i) {
  ex <- es_exchange(firms$exchange[i])
  p <- if (ex$mic == "XPHS") fetch(firms$firm[i], pse) else fetch(paste0(firms$firm[i], ex$yahoo_suffix), yahoo)
  p <- p[order(p$date), ]
  data.frame(
    firm = firms$firm[i], exchange = ex$mic, date = p$date[-1],
    ret = round(p$price[-1] / p$price[-nrow(p)] - 1, 6), volume = p$volume[-1]
  )
}))
# HOSE caps a day's move at 7%, so a larger return is a share issue Yahoo
# did not adjust for (Vietcombank's 49.5% stock dividend of March 2025)
returns$ret[returns$exchange == "XSTC" & abs(returns$ret) > 0.075] <- NA
returns <- returns[!is.na(returns$ret), ]

# Yahoo keeps a history for the Jakarta and Kuala Lumpur indices only. Its
# SET Index, PSEi and VN-Index pages quote the latest level with no history.
index <- function(symbol) {
  p <- fetch(symbol, yahoo)
  data.frame(date = p$date[-1], ret = round(p$price[-1] / p$price[-nrow(p)] - 1, 6))
}
indices <- merge(
  stats::setNames(index("^JKSE"), c("date", "XIDX")),
  stats::setNames(index("^KLSE"), c("date", "XKLS")),
  by = "date", all = TRUE
)

rownames(returns) <- rownames(indices) <- NULL
saveRDS(
  list(firms = firms, returns = returns, indices = indices, pulled = Sys.Date()),
  "vignettes/articles/data/asean-liberation-day-tariffs.rds",
  compress = "xz"
)
