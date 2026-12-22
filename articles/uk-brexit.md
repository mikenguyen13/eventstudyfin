# UK event study: the Brexit referendum and the FTSE

**Abstract.** When the United Kingdom voted to leave the European Union,
London-listed firms lost 7.4% against the FTSE 350 over the first two
trading days, and FTSE 250 firms lost about seven points more than FTSE
100 firms, close to the figures of Davies and Studnicka (2018). Which
firms lost, and why? A firm’s sterling beta, estimated on ordinary days
before the vote, does not predict its loss: sterling then moved with
global risk, and the miners that gained most after the vote had positive
sterling betas. A firm’s reaction to earlier Brexit news does predict
it. Of 155 trading days before the vote, the two that best predict the
winners and losers of the result are 22 February 2016, when Boris
Johnson declared for Leave, and 20 June, when polls swung back to
Remain, with the opposite signs that a single Brexit exposure implies.
The February reaction alone explains a third of the variation across
firms, and the FTSE 250 gap survives it. All data are free: index
members from June 2016, prices from Yahoo Finance and exchange rates
from FRED. Along the way the page shows how Yahoo quotes London prices
in pence, and why the currency of the returns changes the level of the
loss but not the ranking of firms.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
```

## 1. The event and the paper

The referendum was held on Thursday 23 June 2016. Polls closed at 22:00
British Summer Time, after the London close, and votes were counted
overnight. The BBC forecast a Leave win shortly before 04:40, and the
Chief Counting Officer declared the national result (51.9% Leave) in
Manchester at 07:20, forty minutes before the London Stock Exchange
opened. Day 0 is therefore Friday 24 June 2016, and day 1 is Monday 27
June.

Davies and Studnicka (2018) study the FTSE 350, the union of the FTSE
100 and the FTSE 250, with adjusted closes from Yahoo Finance. Their
market model uses the FTSE 350 as the market and an estimation window of
150 trading days that ends 10 trading days before the vote (4 November
2015 to 9 June 2016). Across 339 firms the mean abnormal return was
-3.41% on 24 June and -3.80% on 27 June, and sterling fell 7.8% against
the dollar on the first day. Their second stage relates the abnormal
returns to the share of each firm’s affiliates in the UK and the EU,
built from Orbis ownership data. They also tried a FTSE 250 dummy, which
was never significant next to market capitalisation and their other
controls. We repeat their first stage with free data, and use the one
firm characteristic that free data give honestly, index membership.

## 2. Data

### 2.1 Sample

The members are those after the FTSE quarterly review effective 20 June
2016, as listed on the Wikipedia pages of the two indices on 18 June
2016 (the script pins the revisions). The sample is all 100 FTSE 100
members and a random draw of 80 of the 206 FTSE 250 members that are
operating companies rather than investment trusts or other closed-end
funds. Yahoo keeps no history for firms taken over or delisted since
2016 (ARM, Sky, SABMiller, Shire and many FTSE 250 firms), so the sample
is what survives:

``` r

x <- readRDS("data/uk-brexit.rds")
with(x$firms, table(index, on_yahoo))
#>           on_yahoo
#> index      FALSE TRUE
#>   FTSE 100    24   76
#>   FTSE 250    40   40
```

Half of the drawn FTSE 250 firms are gone, against a quarter of the FTSE
100. Firms that were later acquired may have reacted differently, so the
survivors are not a random sample of the 2016 index, and research work
should use a database with delisted firms, such as LSEG Datastream.

### 2.2 Rebuilding the data

The script `data-raw/case_uk-brexit.R` reads the two Wikipedia
revisions, draws the FTSE 250 sample, asks Yahoo for each member’s quote
currency, downloads adjusted closes for the survivors and the FTSE
indices, the dollar price of sterling from FRED (`DEXUSUK`) and the
developed-markets return of Kenneth French’s library. It writes the file
this article reads. Nothing needs an account:

``` r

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
```

## 3. What makes London different

### 3.1 The exchange

``` r

es_exchange("XLON")
#> <es_exchange> XLON (LSE): London Stock Exchange
#>   GB, GBP, Europe/London, 08:00-16:35 local
#>   Settlement T+2; price limit none
#>   Index: FTSE 100
#>   Yahoo: index ^FTSE, suffix ".L"
```

The London Stock Exchange runs an opening auction from 07:50, continuous
trading from 08:00 and a closing auction from 16:30, so the official
close of 16:35 is an auction price. There are no daily price limits:
price monitoring halts continuous trading for an auction call when a
price moves too far, which slows a large move but does not cap the day’s
return, as it would in Shanghai or Ho Chi Minh City. Settlement moved
from T+3 to T+2 in October 2014, so it was T+2 in 2016. Holidays are
missing dates in Yahoo’s index series, not rows filled with the previous
close, so the series passes the calendar checks. The weekdays without a
London session in the sample are Christmas, New Year, Easter and the
bank holidays:

``` r

mkt_px <- x$indices
mkt <- data.frame(date = mkt_px$date[-1], lapply(mkt_px[-1], function(p) p[-1] / p[-length(p)] - 1))
es_check_calendar(mkt$date, mkt$ftse350)
#> <es_source_check> 3 passed, 0 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [ok  ] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
days <- seq(min(mkt$date), max(mkt$date), by = "day")
days[!format(days, "%u") %in% c("6", "7") & !days %in% mkt$date]
#> [1] "2015-12-25" "2015-12-28" "2016-01-01" "2016-03-25" "2016-03-28"
#> [6] "2016-05-02" "2016-05-30" "2016-08-29"
```

### 3.2 Pence, pounds and dollars

The London Stock Exchange quotes most shares in pence. Yahoo marks this
with the currency code `GBp` (lower-case p), against `GBP` for pounds,
and the data script stores the code it reports for each line:

``` r

table(x$firms$currency[x$firms$on_yahoo])
#> 
#> GBp USD 
#> 114   2
```

Yahoo’s adjusted close for Barclays on 23 June 2016 below is in pence,
not pounds. Returns do not care about the unit, so an event study on
returns needs no conversion, but anything built from price levels does:
a market capitalisation, a penny stock filter, a dividend yield, or a
price compared with one from a source that quotes in pounds. The FTSE
indices are in points.

``` r

p <- x$prices
p[p$firm == "BARC" & p$date %in% as.Date(c("2016-06-23", "2016-06-24")), ]
#>      firm       date adjusted
#> 2492 BARC 2016-06-23 186.4290
#> 2493 BARC 2016-06-24 153.4712
```

A vendor that switches a line between pence and pounds creates a return
of -99% or +9,900%. None of the survivors has a daily price ratio
anywhere near 100 (or 1/100) over the sample:

``` r

gbp <- es_returns_from_prices(p, price = "adjusted")
range(gbp$ret, na.rm = TRUE)
#> [1] -0.3008952  0.2200006
```

Two lines are quoted in dollars today: Compass Group and
InterContinental Hotels Group. Yahoo shows their whole history in
dollars, so it must have converted the old sterling prices. Had it
converted each day at that day’s rate, their returns on 24 June would
include sterling’s fall of almost 8%. They do not: both rose, as did
other London firms with mostly foreign earnings, so the history was
rescaled at one rate and the returns are still sterling returns:

``` r

d0 <- gbp[gbp$date == as.Date("2016-06-24"), ]
d0$name <- x$firms$name[match(d0$firm, x$firms$firm)]
d0[d0$firm %in% c("CPG", "IHG", "DGE", "BATS", "ULVR", "GSK"), c("name", "ret")]
#>                                name        ret
#> 3763       British American Tobacco 0.02561075
#> 5795                  Compass Group 0.02299225
#> 6303                         Diageo 0.02454989
#> 7573                GlaxoSmithKline 0.03708871
#> 9605  InterContinental Hotels Group 0.01248636
#> 18241                      Unilever 0.02479177
```

London tickers trip up the conversion to Yahoo symbols in one more way.
Codes such as `BP.`, `RR.` and `BT.A` end in or contain a dot, which
Yahoo drops or replaces (`BP.L`, `RR.L`, `BT-A.L`).
`es_source_yahoo(exchange = "XLON")` makes this conversion, and the data
script uses the Yahoo symbols directly.

## 4. The event study in sterling

Before any model, the raw prices. Each series below is set to 100 at the
close of 23 June, the last close before the result:

``` r

lvl <- function(d, v, series) {
  d <- d[d$date >= as.Date("2016-06-01") & d$date <= as.Date("2016-07-29") & !is.na(d[[v]]), ]
  data.frame(date = d$date, series, value = 100 * d[[v]] / d[[v]][d$date == as.Date("2016-06-23")])
}
lev <- rbind(
  lvl(x$indices, "ftse100", "FTSE 100"),
  lvl(x$indices, "ftse250", "FTSE 250"),
  lvl(x$fx, "rate", "Sterling in dollars")
)
ggplot(lev, aes(date, value, colour = series)) +
  geom_hline(yintercept = 100, colour = "grey80") +
  geom_vline(xintercept = as.Date("2016-06-23") + 0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  scale_colour_manual(values = c("#1d5f99", "#9e2a2b", "#d08c2d")) +
  labs(
    x = NULL, y = "Close of 23 June 2016 = 100", colour = NULL,
    title = "The FTSE indices and sterling around the referendum"
  ) +
  theme(legend.position = "bottom")
```

**The FTSE indices and sterling around the referendum**  

On 24 June the FTSE 100 fell 3.1%, the FTSE 250 7.2% and sterling 7.8%.
The FTSE 100 was back above its level of 23 June by the end of the
month, the FTSE 250 had nearly recovered by the end of July, and
sterling was still 10.3% lower then. A falling pound raises the sterling
value of foreign earnings, which the FTSE 100 has more of, so the raw
prices already hint at the cross-sectional result of Section 6.

The first design follows the paper: sterling returns, the FTSE 350 as
the market, the estimation window (-160, -11) and an event window from
day -5 to day +20.

``` r

ev <- x$firms[x$firms$on_yahoo, c("firm", "name", "index")]
ev$event_date <- as.Date("2016-06-24")
ev$ftse250 <- as.integer(ev$index == "FTSE 250")
design <- list(events = ev, estimation_window = c(-160, -11), event_window = c(-5, 20), quiet = TRUE)
d_gbp <- do.call(es_data, c(list(gbp, market_data = mkt, market = "ftse350"), design))
fit_gbp <- es_fit(d_gbp, "market")
fit_gbp
#> <es_fit> Market model, 115 events
#>   Estimation window: (-160,-11); event window: (-5,20)
#>   Median estimation obs: 150; median sigma: 0.0140
#>   AAR(0) = -0.03851 (t = -5.08); CAAR(-5,20) = -0.04473
#>   Dropped events: 1 (see `$events`)
#>   Next: es_test(fit, window = c(-1, 1)), es_car(), es_aar(), autoplot()
```

Metro Bank, listed in March 2016, has too short a history and is
dropped. Every firm has its news on the same day, so the abnormal
returns share that day’s shocks and a test that treats them as
independent overstates the evidence (Brown and Warner 1985). The crude
dependence adjustment takes the standard deviation from the time series
of average abnormal returns in the estimation window. The test of Kolari
and Pynnonen (2010) deflates the standardized test of Boehmer, Musumeci
and Poulsen (1991) by the average correlation of the estimation-window
residuals:

``` r

residual_correlation(fit_gbp)
#> [1] 0.02438823
tests <- c("t", "crude", "bmp", "kp")
es_table(es_test(fit_gbp, test = tests, window = list(c(0, 0), c(1, 1), c(0, 1), c(-1, 4), c(-1, 19))))
#>  Window  N   CAAR (%) Median (%) % positive t        Crude t   BMP t   
#>  (0,0)   115 -3.851   -3.245     38.3       -5.08*** -16.17*** -4.94***
#>  (1,1)   115 -3.581   -3.113     30.4       -6.41*** -15.04*** -6.27***
#>  (0,1)   115 -7.432   -6.600     33.9       -5.99*** -22.07*** -5.80***
#>  (-1,4)  115 -6.542   -5.386     33.9       -5.62*** -11.22*** -4.86***
#>  (-1,19) 115 -5.492   -4.467     39.1       -4.93*** -5.03***  -4.63***
#>  KP t    
#>  -2.51** 
#>  -3.19***
#>  -2.95***
#>  -2.47** 
#>  -2.35** 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

The average abnormal return was -3.85% on 24 June and -3.58% on 27 June,
against -3.41% and -3.80% in the paper’s larger sample. Both days are
significant under every test. The crude statistic is the largest (-22.1
over the two days) because its standard deviation comes from the
estimation window, when the average abnormal return of 115 firms barely
moved, and it ignores the jump in variance on the event days. The
Kolari-Pynnonen statistic, -2.95, is the most cautious: with 115 firms,
even a small average residual correlation shrinks the standardized test
by half.

The days before the vote are not quiet:

``` r

autoplot(fit_gbp, type = "aar") +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(
    x = "Trading day relative to 24 June 2016",
    title = "Average abnormal return, sterling, FTSE 350 market model",
    subtitle = "95% intervals from the cross-section of firms, which ignore the shared date"
  )
```

**Average abnormal return, sterling, FTSE 350 market model**  
95% intervals from the cross-section of firms, which ignore the shared
date

Abnormal returns were positive on 17 and 20 June (days -5 and -4), as in
the paper’s Table 1. A referendum is a probabilistic event: if investors
raised the probability of Remain before the vote, the reaction on 24
June measures the surprise relative to that probability and understates
the value effect of leaving.

## 5. The currency of the returns

Sterling fell from 1.48 to 1.36 dollars between the noon rates of 23 and
24 June, and to 1.32 dollars by 27 June. FRED publishes noon buying
rates in New York, which is 17:00 in London, 25 minutes after the close,
so the currency return of each day covers nearly the same hours as the
stock return.
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)
turns a sterling return into a dollar return, (1 + R) times the ratio of
today’s to yesterday’s dollar price of sterling, for firms and indices
alike:

``` r

usd <- es_convert_currency(gbp, x$fx, currency = "GBP", firm = "firm")
mkt_usd <- es_convert_currency(mkt, x$fx, ret = names(mkt)[-1], currency = "GBP")
fx_ret <- es_convert_currency(data.frame(date = mkt$date, sterling = 0), x$fx, ret = "sterling", currency = "GBP")
fx_ret[fx_ret$date >= as.Date("2016-06-23") & fx_ret$date <= as.Date("2016-06-28"), ]
#>           date     sterling
#> 205 2016-06-23  0.008037052
#> 206 2016-06-24 -0.078445946
#> 207 2016-06-27 -0.030940685
#> 208 2016-06-28  0.005825830
```

In raw returns the difference is the currency move. Over the first two
trading days, in percent:

``` r

two_days <- function(r) {
  r <- r[r$date %in% as.Date(c("2016-06-24", "2016-06-27")) & r$firm %in% ev$firm, ]
  car <- tapply(r$ret, r$firm, function(v) prod(1 + v) - 1)
  100 * tapply(car, ev$index[match(names(car), ev$firm)], mean)
}
round(rbind(sterling = two_days(gbp), dollars = two_days(usd)), 1)
#>          FTSE 100 FTSE 250
#> sterling    -11.6    -17.4
#> dollars     -21.1    -26.3
```

Abnormal returns depend on what the benchmark does with that move. Two
dollar designs bracket the question:

- Dollars against the FTSE 350 in dollars. Firm and market gain the same
  currency return s, so with a market model the dollar abnormal return
  is about the sterling one plus (1 - beta) times s: the currency moves
  the abnormal return only through the part of the firm not explained by
  the market. Low-beta firms look worse in dollars, high-beta firms
  better.
- Dollars against the developed-markets return. This is the view of an
  investor who holds the world market and asks how UK stocks did
  relative to it. The French library’s daily developed-markets return is
  in dollars and includes the UK. Its dates include UK holidays, so
  returns are compounded over each London trading day.

``` r

w <- x$world
w$date <- mkt$date[findInterval(w$date, mkt$date, left.open = TRUE) + 1]
w <- aggregate(market ~ date, w, function(r) prod(1 + r) - 1)
fits <- list(
  "Sterling, FTSE 350" = fit_gbp,
  "Dollars, FTSE 350" = es_fit(do.call(es_data, c(list(usd, market_data = mkt_usd, market = "ftse350"), design))),
  "Dollars, developed markets" = es_fit(do.call(es_data, c(list(usd, market_data = w, market = "market"), design)))
)
cmp <- es_compare(fits, test = c("t", "kp"), windows = list(c(0, 0), c(0, 1), c(-1, 19)))
es_table(cmp)
#>  Model                      Window  N   CAAR (%) Median (%) % positive
#>  Sterling, FTSE 350         (0,0)   115 -3.851   -3.245     38.3      
#>  Sterling, FTSE 350         (0,1)   115 -7.432   -6.600     33.9      
#>  Sterling, FTSE 350         (-1,19) 115 -5.492   -4.467     39.1      
#>  Dollars, FTSE 350          (0,0)   115 -3.338   -3.996     34.8      
#>  Dollars, FTSE 350          (0,1)   115 -6.670   -7.276     33.0      
#>  Dollars, FTSE 350          (-1,19) 115 -5.087   -3.629     39.1      
#>  Dollars, developed markets (0,0)   115 -8.342   -8.071     14.8      
#>  Dollars, developed markets (0,1)   115 -15.106  -14.992    12.2      
#>  Dollars, developed markets (-1,19) 115 -10.420  -9.270     17.4      
#>  t         KP t    
#>  -5.08***  -2.51** 
#>  -5.99***  -2.95***
#>  -4.93***  -2.35** 
#>  -4.16***  -2.68***
#>  -5.05***  -3.06***
#>  -4.79***  -2.66***
#>  -11.39*** -1.96*  
#>  -12.56*** -2.11** 
#>  -10.00*** -1.72*  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Against the FTSE 350, the currency hardly matters: the two-day CAAR is
-7.4% in sterling and -6.7% in dollars. Against the developed markets it
is -15.1%, twice as large, and only 12% of firms beat the benchmark. Yet
the evidence is weaker: the Kolari-Pynnonen statistic falls to -2.11.
With a world benchmark, every UK firm’s abnormal return contains the
fall of the UK market and of sterling, a shock common to all of them,
and the average residual correlation rises from 0.02 in sterling against
the FTSE 350 to 0.24. One date and one country make 115 firms worth far
fewer independent observations. The choice of currency and benchmark is
a choice of question (Campbell, Cowan and Salotti 2010). Against the
local index in sterling, it is how a firm did relative to the UK market.
In dollars against the world, it is what a dollar investor lost by
holding UK stocks rather than the world.

``` r

path <- do.call(rbind, lapply(names(fits), function(m) {
  ar <- es_ar(fits[[m]])
  ar <- ar[ar$window == "event" & ar$event_time >= -1, ]
  ar$index <- ev$index[match(ar$firm, ev$firm)]
  p <- aggregate(ar ~ index + event_time, ar, mean)
  p <- p[order(p$index, p$event_time), ]
  p$caar <- ave(p$ar, p$index, FUN = cumsum)
  data.frame(design = factor(m, names(fits)), p)
}))
ggplot(path, aes(event_time, 100 * caar, colour = design)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = -0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  facet_wrap(~index) +
  scale_colour_manual(values = c("#1d5f99", "#5b8fc7", "#9e2a2b")) +
  labs(
    x = "Trading day relative to 24 June 2016", y = "CAAR from day -1 (%)", colour = NULL,
    title = "London-listed firms after the Brexit referendum"
  ) +
  theme(legend.position = "bottom")
```

**London-listed firms after the Brexit referendum**  

## 6. Which firms fell most

The FTSE 100 holds more multinationals with foreign earnings, whose
sterling value rises when the pound falls. The FTSE 250 is more
domestic.
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
regresses the two-day CAR on a FTSE 250 dummy. With one event date, the
usual heteroskedasticity-robust (HC3) errors ignore the common shock.
The portfolio approach of Sefcik and Thompson (1986) captures it, by
reading each coefficient as the CAR of a portfolio and taking its
variance from the estimation window:

``` r

cs <- es_cross_section(fit_gbp, car ~ ftse250, window = c(0, 1))
cs_pf <- es_cross_section(fit_gbp, car ~ ftse250, window = c(0, 1), portfolio = TRUE)
t(sapply(list(HC3 = cs, portfolio = cs_pf), function(m) unlist(m$coef[2, c("estimate", "std_error", "statistic")])))
#>              estimate   std_error  statistic
#> HC3       -0.07368543 0.023031173  -3.199378
#> portfolio -0.07368543 0.006687603 -11.018213
```

FTSE 250 firms lost 7.4% more than FTSE 100 firms over the two days. The
portfolio standard error is less than a third of the HC3 one, and here
it is the wrong one to trust. It comes from the estimation window, where
the median residual standard deviation was 1.40% a day. On 24 June the
cross-sectional standard deviation of abnormal returns was 8.1%. The
portfolio test misses this event-induced variance and overstates the
evidence, as
[`?es_cross_section`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
warns. HC3 uses the event-window dispersion, and for a slope that
compares two groups on the same day, a common shock that hits both
groups alike cancels. Its t statistic of -3.2 is the one to report.

The gap barely depends on the currency, while the level does:

``` r

gap <- t(sapply(fits, function(f) {
  coef(es_cross_section(f, car ~ ftse250, window = c(0, 1)))
}))
round(100 * gap, 2)
#>                            (Intercept) ftse250
#> Sterling, FTSE 350               -4.93   -7.37
#> Dollars, FTSE 350                -3.87   -8.25
#> Dollars, developed markets      -12.64   -7.26
```

Converting to dollars adds nearly the same currency return to every
firm, which moves the intercept and leaves the difference between groups
almost unchanged. A cross-sectional question is in this sense robust to
the currency choice, a time-series question about the level of the loss
is not.

Index membership is a crude proxy. In Davies and Studnicka’s
regressions, which also hold market capitalisation and the location of
affiliates, the FTSE 250 dummy was never significant. The firms that
fell most in our sample were housebuilders, airlines and London property
companies, and the firms that rose most were miners, oil majors and
AstraZeneca, which earn mostly in dollars:

``` r

car <- es_car(fit_gbp, c(0, 1))
car <- car[order(car$car), c("name", "index", "car")]
rbind(head(car, 6), tail(car, 6))
#> # A tibble: 12 × 3
#>    name                 index       car
#>    <chr>                <chr>     <dbl>
#>  1 Taylor Wimpey        FTSE 100 -0.377
#>  2 Barratt Developments FTSE 100 -0.370
#>  3 Persimmon            FTSE 100 -0.358
#>  4 Bellway              FTSE 250 -0.357
#>  5 Howden Joinery       FTSE 250 -0.321
#>  6 easyJet              FTSE 100 -0.321
#>  7 Rio Tinto Group      FTSE 100  0.122
#>  8 AstraZeneca          FTSE 100  0.123
#>  9 BP                   FTSE 100  0.123
#> 10 BHP Billiton         FTSE 100  0.124
#> 11 Royal Dutch Shell    FTSE 100  0.133
#> 12 Fresnillo            FTSE 100  0.218
```

Every firm’s two-day CAR, with the mean of each index as a black bar,
shows both the gap and how small it is next to the dispersion within
each index:

``` r

set.seed(1)
car$row <- as.integer(factor(car$index))
car$y <- car$row + runif(nrow(car), -0.2, 0.2)
means <- aggregate(car ~ row, car, mean)
ends <- data.frame(
  car = c(car$car[1], car$car[nrow(car)]),
  y = c(car$row[1], car$row[nrow(car)]) - 0.38,
  label = c(paste(car$name[1:3], collapse = ", "), paste(rev(tail(car$name, 3)), collapse = ", ")),
  hjust = c(0, 1)
)
ggplot(car, aes(100 * car, y)) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_point(aes(colour = index), alpha = 0.6, size = 1.8) +
  geom_segment(data = means, aes(xend = 100 * car, y = row - 0.3, yend = row + 0.3), linewidth = 1.2) +
  geom_text(data = ends, aes(label = label, hjust = hjust), size = 3, colour = "grey30") +
  scale_y_continuous(breaks = 1:2, labels = levels(factor(car$index)), expand = expansion(add = 0.5)) +
  scale_colour_manual(values = c("#1d5f99", "#9e2a2b"), guide = "none") +
  labs(
    x = "Two-day CAR, 24 and 27 June 2016 (%)", y = NULL,
    title = "Two-day abnormal returns of each firm, by index"
  )
```

**Two-day abnormal returns of each firm, by index**  

## 7. What the losers had in common

The list of winners and losers suggests a mechanism. A weaker pound
raises the sterling value of foreign earnings, and a vote to leave hurts
firms that sell in Britain. Both are claims about exposure, and the
exposure can be measured before the vote. Section 6 used a label. This
section asks two questions of each firm’s own returns before 23 June:
how much it moved with sterling, and how it moved on earlier days of
Brexit news.

### 7.1 Sterling exposure on ordinary days

The exposure model of Jorion (1990) adds the currency’s return to the
market model. Its coefficient says how much better a stock did than its
market beta predicts on days sterling fell. If the referendum worked
only through the currency, each firm’s two-day CAR would be its sterling
beta times sterling’s two-day move, and the slope of CAR on the beta
would equal that move:

``` r

mkt_fx <- merge(mkt, fx_ret)
d_fx <- do.call(es_data, c(
  list(gbp, market_data = mkt_fx, market = "ftse350", factors = c(sterling = "sterling")),
  design
))
fx_model <- es_linear_model("exposure", regressors = c("market", "sterling"), label = "FTSE 350 and sterling")
fit_fx <- es_fit(d_fx, fx_model)
k01 <- es_car(fit_gbp, c(0, 1))
k01$beta_sterling <- fit_fx$params$beta_sterling[match(k01$event_id, fit_fx$params$event_id)]
s01 <- prod(1 + fx_ret$sterling[fx_ret$date %in% as.Date(c("2016-06-24", "2016-06-27"))]) - 1
s01
#> [1] -0.1069595
es_cross_section(k01, car ~ beta_sterling)$coef
#> # A tibble: 2 × 7
#>   term          estimate std_error statistic    df      p_value stars
#>   <chr>            <dbl>     <dbl>     <dbl> <int>        <dbl> <chr>
#> 1 (Intercept)    -0.0775    0.0127    -6.08    113 0.0000000169 "***"
#> 2 beta_sterling   0.0286    0.0292     0.977   113 0.331        ""
```

The prediction fails. The slope should be about -0.11. It is 0.03, with
a standard error of 0.03, the wrong sign and nowhere near the
prediction. The miners show why. They rose most after the vote, as
dollar earners should, yet their sterling betas are positive (a mean of
1.38): before the vote they rose on days sterling rose. Over the
estimation window sterling moved mostly with global risk appetite, which
also lifts commodity prices. A beta from ordinary days measures exposure
to the shocks of ordinary days. The referendum was a shock of another
kind, specific to the UK, and the currency betas of firms are
notoriously hard to estimate from co-movement for this reason (Dominguez
and Tesar 2006).

### 7.2 Brexit news before the vote

A better measure of exposure to a Brexit shock is a firm’s reaction to
an earlier Brexit shock. Two days before the vote stand out in the news.
On Sunday 21 February 2016 Boris Johnson, then Mayor of London, declared
for Leave, and on Monday 22 February sterling fell 1.3% at the New York
noon rate. On Monday 20 June, after polls over the weekend showed Remain
recovering, it rose 2.8%, its largest daily gain in the sample. If the
market priced one Brexit exposure, firms that fell on 22 February should
fall again after the result, and firms that fell on 20 June should rise.

`es_ar(estimation = TRUE)` returns every firm’s abnormal return on every
day before the event, from the same market model. For each of these days
we regress the two-day CAR of the referendum on that day’s abnormal
returns. The t statistic of the slope ranks the days by how well they
predict the result:

``` r

pre_ar <- es_ar(fit_gbp, estimation = TRUE)
pre_ar <- pre_ar[pre_ar$event_time < 0, ]
rehearsal <- do.call(rbind, lapply(split(pre_ar, pre_ar$date), function(g) {
  ar <- g$ar[match(k01$event_id, g$event_id)]
  s <- summary(lm(k01$car ~ ar))$coefficients
  data.frame(date = g$date[1], slope = s[2, 1], t = s[2, 3])
}))
rehearsal$rank <- rank(-abs(rehearsal$t))
rehearsal$sterling <- fx_ret$sterling[match(rehearsal$date, fx_ret$date)]
news <- as.Date(c("2016-02-22", "2016-02-23", "2016-06-20"))
rehearsal[rehearsal$date %in% news, ]
#>                  date      slope          t rank     sterling
#> 2016-02-22 2016-02-22  3.1913557   7.616259    2 -0.012967998
#> 2016-02-23 2016-02-23 -0.7865579  -1.372132  110 -0.008264463
#> 2016-06-20 2016-06-20 -4.4534365 -10.464995    1  0.028211411
```

Of the 155 trading days before the vote with abnormal returns, 20 June
predicts the result best (rank 1, t = -10.5) and 22 February second best
(rank 2, t = 7.6). The signs are the ones the mechanism predicts:
positive for the day Leave gained, negative for the day Remain gained.
Tuesday 23 February, the session after Johnson’s announcement with no
news of the same kind, ranks 110 of 155.

The t statistics themselves should not be read as tests. Abnormal
returns on any two days share industry and style shocks, so many
ordinary days also have large t statistics, as the figure shows. The
rank is the test, in the spirit of Cohn, Johnson, Liu and Wardlaw
(2026): treating every pre-event day as a placebo, a day chosen in
advance from the news that ranks second of 155 has a p-value of about
0.013, and one that ranks first about 0.006.

``` r

ggplot(rehearsal, aes(date, t)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_point(colour = "grey55", size = 1.2) +
  geom_point(data = rehearsal[rehearsal$date %in% news[-2], ], colour = "#9e2a2b", size = 2.5) +
  geom_text(
    data = rehearsal[rehearsal$date %in% news[-2], ],
    aes(label = format(date, "%e %b")), hjust = -0.2, size = 3.2, colour = "#9e2a2b"
  ) +
  labs(
    x = NULL, y = "t of the slope",
    title = "Which pre-vote day best predicts the referendum's winners and losers?",
    subtitle = "Slope of the two-day CAR on each day's abnormal returns, same firms"
  )
```

**Which pre-vote day best predicts the referendum's winners and
losers?**  
Slope of the two-day CAR on each day's abnormal returns, same firms

As a regressor, the abnormal return of 22 February, four months before
the vote, explains the cross-section of the result (HC3 t = 8.3,
R-squared 0.34), and the FTSE 250 gap survives it:

``` r

es_cross_section(k01, car ~ ftse250 + ar_0222)
#> <es_cross_section> CAR on 115 events: OLS, HC3 standard errors
#>  term        estimate std_error t     p_value sig
#>  (Intercept) -0.03478 0.01237   -2.81 0.006   ***
#>  ftse250     -0.06665 0.02032   -3.28 0.001   ***
#>  ar_0222     3.13403  0.40054   7.82  <0.001  ***
#>   R-squared 0.396, adjusted 0.385; largest VIF 1.0 (ftse250)
```

A firm that lost one percent more than its beta predicted on 22 February
lost about 3.1 percent more over the two days after the vote. Sterling
fell 1.3% on 22 February and 10.7% over the two days after the vote, a
ratio of about 8. The slope is smaller, as it should be when one day’s
abnormal return measures a firm’s exposure with noise. The FTSE 250
firms still lost 6.7% more than this exposure predicts, against 7.4%
without it, so index membership carries something the February reaction
does not, perhaps the firms’ dependence on the UK economy beyond the
currency.

The mechanism is therefore exposure to UK-specific news, which the
market priced the same way in February, in June and on the day of the
result. The ten firms that lost most after the vote, housebuilders and
property companies among them, had already lost 3.3 percent against
their beta on 22 February, and the ten that gained most, the miners
among them, had gained 2.3 percent. The sterling beta from ordinary days
misses it because ordinary days move sterling for other reasons. A study
with firm data should use the revenue or affiliate shares of Davies and
Studnicka (2018). Without them, a firm’s reaction to an earlier, smaller
shock of the same kind is a free and pre-event measure.

## 8. Robustness

The two-day CAAR in sterling with other choices of benchmark, model and
estimation window, tested with the Kolari-Pynnonen statistic and the
generalized rank test of Kolari and Pynnonen (2011), which is robust to
event-induced variance and to non-normal returns:

``` r

robust <- list(
  "FTSE 350, (-160, -11)" = fit_gbp,
  "FTSE All-Share" = es_fit(do.call(es_data, c(list(gbp, market_data = mkt, market = "allshare"), design))),
  "Estimation window (-200, -11)" = es_fit(do.call(es_data, c(
    list(gbp, market_data = mkt, market = "ftse350"),
    utils::modifyList(design, list(estimation_window = c(-200, -11)))
  ))),
  "Market-adjusted" = es_fit(d_gbp, "market_adjusted")
)
rcmp <- es_compare(robust, test = c("kp", "grank"), windows = list(c(0, 1)))
rb <- rcmp$results
es_table(rcmp)
#>  Model                         Window N   CAAR (%) Median (%) % positive
#>  FTSE 350, (-160, -11)         (0,1)  115 -7.432   -6.600     33.9      
#>  FTSE All-Share                (0,1)  115 -7.291   -6.480     33.9      
#>  Estimation window (-200, -11) (0,1)  115 -7.557   -7.086     33.9      
#>  Market-adjusted               (0,1)  115 -7.284   -5.854     30.4      
#>  KP t     GRANK t
#>  -2.95*** -2.42**
#>  -2.91*** -2.37**
#>  -2.94*** -2.43**
#>  -2.58**  -2.15**
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

The two-day CAAR stays between -7.6% and -7.3%, and both tests reject at
the 5% level in every row. The FTSE All-Share adds the small caps to the
FTSE 350, which weigh little in a value-weighted index, so it barely
changes the benchmark. The market-adjusted model, a beta of one for
every firm, gives the weakest statistics, since it leaves in each firm’s
abnormal return the part of the market’s fall that a beta below or above
one would have explained.

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the headline, the two-day CAAR in sterling of all firms from the
market model against the FTSE 350, tested with the Kolari-Pynnonen
statistic, under every standard alternative at once: other tests,
models, event windows and estimation windows, a bootstrap, placebo
dates, the diagnostics and the minimum detectable effect.

``` r

rob <- es_robustness(d_gbp,
  model = "market", test = "kp", window = c(0, 1),
  n_sims = 100, seed = 1, quiet = TRUE
)
rob
#> <es_robustness> baseline CAAR(0,1) = -0.0743 (market, kp test, p = 0.004), 115 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       7/7        
#>  models     4     4/4       3/4        
#>  windows    4     4/4       4/4        
#>  estimation 9     9/9       9/9        
#>  bootstrap  1     1/1       1/1        
#>  placebo    7     7/7       6/7        
#>   Diagnostics flag `correlation`, `event_variance`, `event_dates`. Tests robust to them: `kp`, `grank`, `dutta`, `kp_overlap`, `grank_z`, `pooled`, `fama_macbeth`
#>   Minimum detectable CAR(0,1): 0.0351 (power 80%, alpha 0.05)
#>   Skipped bootstrap: the wild bootstrap by date needs at least 5 event dates, and the sample has 1.
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob)
```

**Specification curve**  
Dashed line: baseline estimate

All 32 specifications keep the negative sign, and 30 are significant at
5%. One of the 2 that are not is the constant-mean model. With no market
term, each firm’s abnormal return keeps the market’s own fall, so the
two-day CAAR nearly doubles to -14.4%, but that fall is common to every
firm and the Kolari-Pynnonen test discounts it (p = 0.15). This is the
lesson of Section 5 again: a benchmark that leaves the UK market in the
abnormal return makes the loss larger and the evidence weaker.

Two checks adapt to the single date. The placebo moves all 115 firms
together to one random pseudo-date, so each placebo sample keeps the
common shock, and none of the 100 pseudo-dates gave a Kolari-Pynnonen
statistic as large as 24 June did (empirical p = 0.0099, the smallest
that 100 samples allow). The generalized sign test is the other
specification that falls short (empirical p = 0.089). Its statistic
counts firms as if they moved independently, but abnormal returns on one
date are correlated, and on 8 of the pseudo-dates the split between
winners and losers was at least as lopsided as on 24 June. The wild
bootstrap clustered by date is skipped, since one date is one cluster.
The bootstrap-t that remains resamples firms as if they were
independent, like the t, Patell and BMP tests. The diagnostics flag the
cross-sectional correlation, the event-induced variance and the shared
date, and of the tests in the battery they leave only the
Kolari-Pynnonen and generalized rank tests to trust. Both reject. The
minimum detectable two-day CAR, 3.5%, is less than half the loss we
measure.

## 9. What the evidence says

London-listed firms lost against their own market. The two-day CAAR in
sterling is -7.4%, with -3.85% on 24 June and -3.58% on 27 June. All 32
specifications of the robustness battery keep the sign. The two tests
the diagnostics leave, Kolari-Pynnonen and the generalized rank test,
both reject, and no placebo date matched the Kolari-Pynnonen statistic
of -2.95. FTSE 250 firms lost 7.4% more than FTSE 100 firms, and the gap
barely depends on the currency.

The losers were the firms exposed to UK-specific news, not the firms
that moved with sterling on ordinary days. Sterling betas give a slope
of 0.03 where the currency account predicts -0.11. Reactions to earlier
Brexit news predict well instead. Of 155 pre-vote days, 20 June and 22
February rank 1 and 2, with the predicted signs and placebo p-values of
about 0.006 and 0.013. That is strong evidence for two days named from
the news, but it comes from one cross-section of 115 firms.

The loss is the surprise, not the value of leaving. Prices already
carried some chance of Leave, and abnormal returns were positive on 17
and 20 June as polls moved to Remain. Its size also depends on the
benchmark, -15.1% against developed markets in dollars. One shared date
makes 115 firms worth far fewer independent observations and leaves no
dates to bootstrap. The sample is the survivors, with half of the drawn
FTSE 250 firms missing from Yahoo. One day’s reaction measures exposure
with noise, and the FTSE 250 still lost 6.7% more than that exposure
predicts, for reasons these data cannot name.

A database with delisted firms, such as LSEG Datastream, would restore
the firms taken over since. The revenue or affiliate shares of Davies
and Studnicka (2018), with market capitalisation, would measure exposure
directly and show whether the FTSE 250 gap is dependence on the UK
economy or size. Polls or betting odds on the eve of the vote would show
how much of the result prices already held.

## 10. Notes for your own study

- Units. Check the currency code of every London line before using price
  levels: `GBp` is pence, `GBP` pounds, and some lines trade in dollars
  or euros. Returns are unit-free, but market values and dividend yields
  are not.
- Tickers. London codes ending in a dot (`BP.`, `RR.`, `AV.`) lose the
  dot on Yahoo, and `BT.A` becomes `BT-A.L`. Firms renamed since the
  event appear under their new code (Royal Dutch Shell as `SHEL`, RBS as
  `NWG`), and firms acquired since are missing.
- Currency. Measure returns in the currency of the question. Convert
  firm and benchmark together with
  [`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md),
  never one of them alone, and expect much more cross-sectional
  correlation when the benchmark is foreign.
- One date for every firm. Use the crude adjustment or the
  Kolari-Pynnonen test for the mean, and check whether the
  Sefcik-Thompson standard errors of a cross-section are too small
  because of event-induced variance.
- Expected events. Polls and betting markets priced the result before
  the vote. The day-0 reaction is the surprise, not the full effect.
- Mechanism. Measure exposure before the event, and from shocks of the
  same kind. Earlier news days that the timeline names in advance give a
  free measure, and ranking them among all pre-event days gives the
  test.

## References

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.
<https://doi.org/10.1016/0304-405X(91)90032-F>

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.
<https://doi.org/10.1016/0304-405X(85)90042-X>

Campbell, C. J., Cowan, A. R., & Salotti, V. (2010). Multi-country
event-study methods. *Journal of Banking and Finance*, 34(12),
3078-3090. <https://doi.org/10.1016/j.jbankfin.2010.07.016>

Cohn, J. B., Johnson, T. L., Liu, Z., & Wardlaw, M. I. (2026). Past is
prologue: Inference from the cross section of returns around an event.
*Journal of Financial Economics*, 180, 104278.
<https://doi.org/10.1016/j.jfineco.2026.104278>

Davies, R. B., & Studnicka, Z. (2018). The heterogeneous impact of
Brexit: Early indications from the FTSE. *European Economic Review*,
110, 1-17. <https://doi.org/10.1016/j.euroecorev.2018.08.003>

Dominguez, K. M. E., & Tesar, L. L. (2006). Exchange rate exposure.
*Journal of International Economics*, 68(1), 188-218.
<https://doi.org/10.1016/j.jinteco.2005.01.002>

Jorion, P. (1990). The exchange-rate exposure of U.S. multinationals.
*Journal of Business*, 63(3), 331-345. <https://doi.org/10.1086/296510>

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025. <https://doi.org/10.1093/rfs/hhq072>

Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event
studies. *Journal of Empirical Finance*, 18(5), 953-971.
<https://doi.org/10.1016/j.jempfin.2011.08.003>

Sefcik, S. E., & Thompson, R. (1986). An approach to statistical
inference in cross-sectional models with security abnormal returns as
dependent variable. *Journal of Accounting Research*, 24(2), 316-334.
<https://doi.org/10.2307/2491136>
