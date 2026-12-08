# Data for the article "UK event study: the Brexit referendum and the FTSE".
# Every source is free and needs no account: index members from two
# Wikipedia revisions of June 2016, prices and the members' quote currency
# from Yahoo Finance through quantmod, the dollar price of sterling from
# FRED, and a developed-markets return from Kenneth French's library. Run
# from the package root with Rscript data-raw/case_uk-brexit.R. Saves
# the file the article reads, vignettes/articles/data/uk-brexit.rds.
library(eventstudyfin)
cache <- file.path(es_cache_dir(), "uk-brexit")
dir.create(cache, showWarnings = FALSE, recursive = TRUE)
from <- as.Date("2015-09-01")
to <- as.Date("2016-08-31")

# Members after the FTSE quarterly review effective 20 June 2016, as listed
# on the two index pages two days earlier. The FTSE 250 page still lists two
# firms promoted to the FTSE 100 (DCC, Provident Financial): they count as
# FTSE 100.
wiki <- function(oldid, from, to) {
  url <- sprintf("https://en.wikipedia.org/w/index.php?oldid=%s&action=raw", oldid)
  x <- readLines(url, encoding = "UTF-8", warn = FALSE)
  x <- x[seq(grep(from, x, fixed = TRUE)[1], grep(to, x, fixed = TRUE)[1])]
  x <- x[startsWith(x, "* [[")]
  data.frame(
    page = sub("^\\* \\[\\[([^]|]*).*", "\\1", x),
    name = sub("^\\* \\[\\[(?:[^]|]*\\|)?([^]]*)\\]\\].*", "\\1", x, perl = TRUE)
  )
}
f100 <- wiki(725896003, "==Current constituents==", "==Past constituents==")
f250 <- wiki(725903249, "==Constituents==", "==See also==")
f250 <- f250[!f250$page %in% f100$page, ]

# The FTSE 250 holds investment trusts and other closed-end funds, which are
# portfolios of other assets rather than operating firms. A random draw of 80
# of the other 206 keeps the download small.
funds <- c(
  "3i Infrastructure", "Aberforth Smaller Companies Trust", "Alliance Trust", "BH Macro",
  "Bankers Investment Trust", "British Empire Trust", "Caledonia Investments", "City of London Investment Trust",
  "Edinburgh Investment Trust", "Electra Private Equity", "F&C Commercial Property Trust",
  "Fidelity China Special Situations", "Fidelity European Values", "Finsbury Growth & Income Trust",
  "Foreign & Colonial Investment Trust", "GCP Infrastructure Investments", "Genesis Emerging Markets Fund",
  "HICL Infrastructure Company", "HarbourVest Global Private Equity", "International Public Partnerships",
  "JPMorgan American Investment Trust", "JPMorgan Emerging Markets Investment Trust",
  "John Laing Infrastructure Fund", "Mercantile Investment Trust", "Monks Investment Trust",
  "Murray International Trust", "NB Global", "P2P Global Investments", "Perpetual Income & Growth Investment Trust",
  "Personal Assets Trust", "Polar Capital Technology Trust", "RIT Capital Partners",
  "Renewables Infrastructure Group", "Riverstone Energy", "SVG Capital", "Scottish Investment Trust",
  "Scottish Mortgage Investment Trust", "Temple Bar Investment Trust", "Templeton Emerging Markets Investment Trust",
  "TR Property Investment Trust", "UK Commercial Property Trust", "Witan Investment Trust",
  "Woodford Patient Capital Trust", "Worldwide Healthcare Trust"
)
stopifnot(all(funds %in% f250$name))
set.seed(2016)
drawn <- sort(sample(setdiff(f250$name, funds), 80))

# Yahoo symbol of each firm's London line today: renamed firms keep their
# price history under the new symbol (Royal Dutch Shell under SHEL, RBS under
# NWG), and firms taken over or delisted since 2016 have none.
symbol <- c(
  "3i" = "III", "Admiral Group" = "ADM", "Anglo American" = "AAL", "Antofagasta" = "ANTO", "ARM Holdings" = "ARM",
  "Ashtead Group" = "AHT", "Associated British Foods" = "ABF", "AstraZeneca" = "AZN", "Aviva" = "AV",
  "Babcock International" = "BAB", "BAE Systems" = "BA", "Barclays" = "BARC", "Barratt Developments" = "BTRW",
  "Berkeley Group Holdings" = "BKG", "BHP Billiton" = "BHP", "BP" = "BP", "British American Tobacco" = "BATS",
  "British Land Company" = "BLND", "BT Group" = "BT-A", "Bunzl" = "BNZL", "Burberry" = "BRBY", "Capita" = "CPI",
  "Carnival" = "CCL", "Centrica" = "CNA", "Coca-Cola HBC" = "CCH", "Compass Group" = "CPG", "CRH" = "CRH",
  "DCC" = "DCC", "Diageo" = "DGE", "Direct Line" = "DLG", "Dixons Carphone" = "CURY", "easyJet" = "EZJ",
  "Experian" = "EXPN", "Fresnillo" = "FRES", "GKN" = "GKN", "GlaxoSmithKline" = "GSK", "Glencore" = "GLEN",
  "Hammerson" = "HMSO", "Hargreaves Lansdown" = "HL", "Hikma Pharmaceuticals" = "HIK", "HSBC" = "HSBA",
  "Imperial Brands" = "IMB", "Informa" = "INF", "International Airlines Group" = "IAG",
  "InterContinental Hotels Group" = "IHG", "Intertek" = "ITRK", "Intu Properties" = "INTU", "ITV" = "ITV",
  "Johnson Matthey" = "JMAT", "Kingfisher" = "KGF", "Land Securities Group" = "LAND", "Legal & General" = "LGEN",
  "Lloyds Banking Group" = "LLOY", "London Stock Exchange Group" = "LSEG", "Marks & Spencer" = "MKS",
  "Mediclinic International" = "MDC", "Merlin Entertainments" = "MERL", "Mondi" = "MNDI", "Morrisons" = "MRW",
  "National Grid" = "NG", "Next" = "NXT", "Old Mutual" = "OML", "Paddy Power Betfair" = "FLTR", "Pearson" = "PSON",
  "Persimmon" = "PSN", "Provident" = "VANQ", "Prudential" = "PRU", "Randgold Resources" = "RRS",
  "Reckitt Benckiser" = "RKT", "RELX Group" = "REL", "Rexam" = "REX", "Rio Tinto Group" = "RIO",
  "Rolls-Royce" = "RR", "Royal Bank of Scotland Group" = "NWG", "Royal Dutch Shell" = "SHEL",
  "Royal Mail" = "IDS", "RSA Insurance Group" = "RSA", "SABMiller" = "SAB", "Sage Group" = "SGE",
  "J Sainsbury" = "SBRY", "Schroders" = "SDR", "SSE" = "SSE", "Severn Trent" = "SVT", "Shire" = "SHP", "Sky" = "SKY",
  "Smith & Nephew" = "SN", "Standard Chartered" = "STAN", "Standard Life" = "ABDN", "St. James's Place" = "STJ",
  "Taylor Wimpey" = "TW", "Tesco" = "TSCO", "Travis Perkins" = "TPK", "TUI" = "TUI", "Unilever" = "ULVR",
  "United Utilities" = "UU", "Vodafone" = "VOD", "Whitbread" = "WTB", "Wolseley" = "FERG", "Worldpay" = "WPG",
  "WPP" = "WPP",
  "Aberdeen Asset Management" = "ADN", "Acacia Mining" = "ACA", "Allied Minds" = "ALM", "AO World" = "AO",
  "Ascential" = "ASCL", "Assura" = "AGR", "B & M European Retail Value" = "BME", "Beazley Group" = "BEZ",
  "Bellway" = "BWY", "Booker Group" = "BOK", "Capital & Counties Properties" = "SHC", "Clarkson" = "CKN",
  "CLS Holdings" = "CLI", "Cobham" = "COB", "Computacenter" = "CCC", "Daejan Holdings" = "DJAN", "Debenhams" = "DEB",
  "Derwent London" = "DLN", "Domino's Pizza" = "DOM", "Drax Group" = "DRX", "Dunelm Group" = "DNLM",
  "Electrocomponents" = "RS1", "Elementis" = "ELM", "Entertainment One" = "ETO", "Esure" = "ESUR",
  "Fidessa Group" = "FDSA", "FirstGroup" = "FGP", "Genus" = "GNS", "Greencore" = "GNC", "Halfords Group" = "HFD",
  "Halma" = "HLMA", "Hastings Group" = "HSTG", "Howden Joinery" = "HWDN", "ICAP" = "IAP", "IMI" = "IMI",
  "Inmarsat" = "ISAT", "Intermediate Capital Group" = "ICG", "International Personal Finance" = "IPF",
  "Investec" = "INVP", "Jardine Lloyd Thompson" = "JLT", "John Laing Group" = "JLG", "JRP Group" = "JUST",
  "Jupiter Fund Management" = "JUP", "Just Eat" = "JE", "Keller" = "KLR", "Kier Group" = "KIE", "Laird" = "LRD",
  "Lancashire Holdings" = "LRE", "McCarthy & Stone" = "MCS", "Metro Bank" = "MTRO",
  "Michael Page International" = "PAGE", "Millennium & Copthorne Hotels" = "MLC", "National Express Group" = "MCG",
  "NCC Group" = "NCC", "Ocado Group" = "OCDO", "PZ Cussons" = "PZC", "Rathbone Brothers" = "RAT",
  "Redefine International" = "RDI", "Redrow" = "RDW", "Regus" = "IWG", "Shawbrook Bank" = "SHAW", "SIG plc" = "SHI",
  "Smurfit Kappa Group" = "SKG", "Sophos" = "SOPH", "Spectris" = "SXS", "Spire Healthcare" = "SPI",
  "Sports Direct" = "FRAS", "St. Modwen Properties" = "SMP", "Stagecoach Group" = "SGC", "Tate & Lyle" = "TATE",
  "Thomas Cook Group" = "TCG", "Tullow Oil" = "TLW", "UBM" = "UBM", "Unite Group" = "UTG",
  "Vedanta Resources" = "VED", "Virgin Money" = "VM", "William Hill" = "WMH", "Wood Group" = "WG", "WS Atkins" = "ATK",
  "Zoopla" = "ZPLA"
)
firms <- data.frame(
  name = c(f100$name, drawn),
  index = rep(c("FTSE 100", "FTSE 250"), c(nrow(f100), length(drawn)))
)
stopifnot(all(firms$name %in% names(symbol)))
firms$firm <- unname(symbol[firms$name])

# Yahoo's quote currency of each line: "GBp" is pence
q <- quantmod::getQuote(paste0(firms$firm, ".L"), what = quantmod::yahooQF(c("Name", "Currency")))
firms$yahoo_name <- q$Name
firms$currency <- q$Currency

# Adjusted closes, one symbol at a time with a pause, cached
get <- function(s) {
  f <- file.path(cache, paste0(s, ".rds"))
  if (file.exists(f)) {
    return(readRDS(f))
  }
  Sys.sleep(1)
  x <- tryCatch(quantmod::getSymbols(s, from = from, to = to + 1, auto.assign = FALSE), error = function(e) NULL)
  if (is.null(x)) {
    return(NULL)
  }
  p <- data.frame(date = as.Date(zoo::index(x)), adjusted = as.numeric(quantmod::Ad(x)))
  saveRDS(p, f)
  p
}
listed <- firms$firm[!is.na(firms$currency)]
prices <- do.call(rbind, lapply(listed, function(s) {
  p <- get(paste0(s, ".L"))
  if (!is.null(p)) data.frame(firm = s, p)
}))
prices <- prices[!is.na(prices$adjusted), ]
firms$on_yahoo <- firms$firm %in% prices$firm

# FTSE indices in points
idx <- c(ftse350 = "^FTLC", ftse100 = "^FTSE", ftse250 = "^FTMC", allshare = "^FTAS")
indices <- Reduce(function(a, b) merge(a, b, by = "date", all = TRUE), lapply(names(idx), function(i) {
  stats::setNames(get(idx[[i]]), c("date", i))
}))

# FRED: US dollars per pound, noon buying rates in New York
x <- quantmod::getSymbols("DEXUSUK", src = "FRED", auto.assign = FALSE)
fx <- data.frame(date = as.Date(zoo::index(x)), currency = "GBP", rate = as.numeric(x))
fx <- fx[fx$date >= from & fx$date <= to & !is.na(fx$rate), ]

# A dollar benchmark: the developed-markets market return of the French
# library (US dollars, the UK included)
world <- es_french_factors("ff3_daily", region = "Developed", cache = es_cache_dir())
world <- world[world$date >= from & world$date <= to, c("date", "market")]

saveRDS(
  list(firms = firms, prices = prices, indices = indices, fx = fx, world = world),
  "vignettes/articles/data/uk-brexit.rds",
  compress = "xz"
)
