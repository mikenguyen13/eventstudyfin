# ASEAN event study: the US Liberation Day tariffs and the 90-day pause

**Abstract.** On 2 April 2025 the United States announced “reciprocal”
tariffs of 46% on Vietnam, 36% on Thailand, 32% on Indonesia, 24% on
Malaysia and 17% on the Philippines, and on 9 April it paused them for
90 days. With ten large caps per market, from the announcement to the
eve of the pause Vietnamese large caps lost 16.9% against their own mean
return, Malaysian 10.6%, Thai 6.3%, Indonesian 6.0% and Philippine 3.9%,
and on the day of the pause they gained between 1.1% (Philippines) and
6.8% (Vietnam). The fall and the rebound followed the tariff rate, and
placebo windows turn that pattern from a description of five countries
into a test. On 3 and 4 April each point of tariff took 0.16 of a
percentage point off a stock’s return, a slope as extreme as in only 2
of 197 earlier two-day windows (p = 0.015), and on the day of the pause
each point added 0.18 (p = 0.010). The largest market fall of the
placebo period shows no such slope. Within a country, where every firm
faced the same rate, prices show no tariff exposure. The firms that fell
most against their own market regained more on the pause, but not
clearly more than large caps reverse any sharp move (p = 0.18), and
their reactions to the US tariff news of early February 2025 do not
predict their April losses. Both announcements came after the close in
Southeast Asia, and each market has its own holidays, so the article
also shows how to set day 0 on five trading calendars: the announcement
is day 0 on 3 April in four markets and on 8 April in Indonesia, where
the exchange was shut from 28 March to 7 April.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
```

## 1. The event

The White House announced the tariffs in the Rose Garden at an event
scheduled for 4 p.m. US Eastern time on Wednesday 2 April 2025, after
the New York close. Annex I of Executive Order 14257 set the country
rates, on top of a 10% tariff on almost all imports. The higher rates
took effect at 12:01 a.m. on 9 April. Just before 1:30 p.m. Eastern time
that day the President announced a 90-day pause on social media (NBC
News, 9 April 2025), and Executive Order 14266 cut the rate for every
listed country except China to 10%. In Southeast Asia, 4 p.m. in
Washington is 3 a.m. the next day in Jakarta, Bangkok and Ho Chi Minh
City and 4 a.m. in Kuala Lumpur and Manila. The pause came at 0:30 and
1:30 a.m. on 10 April. Neither announcement reached any of the five
markets during a session.

Al-Kharusi and Elroukh (2026) study the same announcement with daily
index returns from 77 countries and the historical mean model, which
they prefer to the market model because a world benchmark would include
the markets hit by the news. They find significant losses in most
countries, and no stronger reaction where rates were above the 10%
baseline. Nurhasan and Susilowati (2026) study 62 export-exposed
Indonesian firms with the market-adjusted model. This page follows the
first design with stocks instead of indices, for the five ASEAN
countries in Annex I with large stock exchanges (Singapore was left at
the 10% baseline). It differs from the other case studies. [Vietnam
dividends](https://mikenguyen13.github.io/eventstudyfin/articles/vietnam-dividends.md)
studies firm-specific news on one exchange, and [global
automakers](https://mikenguyen13.github.io/eventstudyfin/articles/global-autos.md)
studies one industry on a day when all its markets were open, so all its
firms share day 0. Here every firm in a country gets the same news, and
day 0 depends on the exchange.

## 2. Data and how to rebuild it

Yahoo Finance serves adjusted closes and volume for stocks in Jakarta
(`.JK`), Bangkok (`.BK`), Kuala Lumpur (`.KL`) and Ho Chi Minh City
(`.VN`). It no longer carries Philippine stocks, so their closes and
traded values come from PSE Edge, the Philippine Stock Exchange’s
disclosure site. These are not adjusted for dividends, which matters
little over a few weeks. Yahoo keeps a history for two indices only, the
Jakarta Composite (`^JKSE`) and the FTSE Bursa Malaysia KLCI (`^KLSE`).
Its pages for the SET Index, the PSEi and the VN-Index quote the latest
level but return no history, so `es_source_yahoo(exchange = "XBKK")`
cannot download its market. For those three markets Section 3.2 builds
an equal-weighted market from the sample. The script
`data-raw/case_asean-liberation-day-tariffs.R` downloads everything and
saves the file this article reads:

``` r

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
```

``` r

x <- readRDS("data/asean-liberation-day-tariffs.rds")
country <- c(XIDX = "Indonesia", XBKK = "Thailand", XKLS = "Malaysia", XPHS = "Philippines", XSTC = "Vietnam")
mics <- names(country)
x$firms$country <- country[x$firms$exchange]
aggregate(firm ~ country, x$firms, paste, collapse = " ")
#>       country                                                firm
#> 1   Indonesia   BBCA BBRI BMRI BBNI TLKM ASII AMRT ICBP UNVR CPIN
#> 2    Malaysia   1155 1295 1023 5347 5225 8869 5183 6947 4677 5819
#> 3 Philippines              SM SMPH BDO ALI BPI ICT JFC AC MBT TEL
#> 4    Thailand PTT PTTEP AOT DELTA ADVANC CPALL KBANK SCB BDMS CPN
#> 5     Vietnam             VCB BID CTG TCB VHM VIC HPG FPT VNM GAS
```

## 3. Five exchanges, five calendars

The exchange profiles hold the conventions that matter here:

``` r

ex <- es_exchanges()
ex[match(mics, ex$mic), c("mic", "acronym", "tz", "open", "close", "settlement", "limit_type", "limit", "index")]
#> # A tibble: 5 × 9
#>   mic   acronym tz                open  close settlement limit_type limit index 
#>   <chr> <chr>   <chr>             <chr> <chr>      <int> <chr>      <dbl> <chr> 
#> 1 XIDX  IDX     Asia/Jakarta      09:00 16:00          2 tiered     NA    IDX C…
#> 2 XBKK  SET     Asia/Bangkok      10:00 16:35          2 flat        0.3  SET I…
#> 3 XKLS  NA      Asia/Kuala_Lumpur 09:00 16:50          2 tiered     NA    FTSE …
#> 4 XPHS  PSE     Asia/Manila       09:30 14:50          2 tiered     NA    PSEi  
#> 5 XSTC  HOSE    Asia/Ho_Chi_Minh  09:15 14:45          2 flat        0.07 VN-In…
```

All five settle on T+2 and close before New York opens. HOSE caps a
day’s move at 7%. The Stock Exchange of Thailand normally allows 30%,
but it halved the ceiling and floor from 8 April until trading resumed
after Songkran on 16 April (The Nation, 10 April 2025), which the
profile records:

``` r

es_exchange("XBKK")$limits
#>         from limit board
#> 1       <NA>  0.30  main
#> 2 2020-03-18  0.15  main
#> 3 2020-10-01  0.30  main
#> 4 2025-04-08  0.15  main
#> 5 2025-04-16  0.30  main
#> 6 2025-06-23  0.15  main
#> 7 2025-06-25  0.30  main
```

The Indonesia Stock Exchange reopened on 8 April with the trading-halt
trigger widened from a 5% to an 8% index fall and the lower
auto-rejection limit set at 15% (Bisnis.com, 8 April 2025). Within
minutes the Jakarta Composite was down 9.2%, and trading stopped for 30
minutes (The Jakarta Post, 8 April 2025). No Indonesian stock of the
sample fell 15% that day, and the limits of Bursa Malaysia and the
Philippine exchange did not bind for these large caps either.

### 3.1 Checking the calendars

[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
reads each market’s trading days from the dates with a market return. A
vendor that fills a closed day with the previous close adds a day and a
zero return.
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
looks for this, and it fails for the Thai and Vietnamese markets built
from the raw Yahoo rows:

``` r

check <- function(r) {
  ew <- lapply(split(r, r$exchange), es_market_return, weights = "equal")
  sapply(ew, function(m) es_check_calendar(m$date, m$market)$status)
}
check(x$returns)
#>      XBKK   XIDX   XKLS   XPHS   XSTC  
#> [1,] "pass" "pass" "pass" "pass" "pass"
#> [2,] "fail" "pass" "pass" "pass" "fail"
#> [3,] "pass" "pass" "pass" "pass" "pass"
ew_vn <- es_market_return(x$returns[x$returns$exchange == "XSTC", ], weights = "equal")
ew_vn$date[ew_vn$market == 0 & ew_vn$date >= as.Date("2025-01-01")]
#>  [1] "2025-01-01" "2025-01-16" "2025-01-27" "2025-01-28" "2025-01-29"
#>  [6] "2025-01-30" "2025-01-31" "2025-04-07" "2025-04-30" "2025-05-01"
#> [11] "2025-05-02" "2025-05-20" "2025-05-27"
```

In Vietnam these are mostly holidays (New Year, Tet, Hung Kings day on 7
April, Reunification and Labour Day) on which Yahoo repeats the last
close with zero volume. Three are trading days with a stale close for
all ten stocks. In Thailand, Yahoo repeats the previous close for all
ten stocks on 33 trading days between March and October 2024, almost
always with zero volume, and for some of the ten on 45 more. Dropping
rows with zero volume, and days on which no stock of a market moved,
removes both. The Thai days then leave the calendar although the market
was open, which lengthens the Thai estimation windows but leaves the
event windows of 2025 alone.

``` r

r <- x$returns[x$returns$volume > 0, ]
r <- r[stats::ave(r$ret != 0, r$exchange, r$date, FUN = any), ]
check(r)
#>      XBKK   XIDX   XKLS   XPHS   XSTC  
#> [1,] "pass" "pass" "pass" "pass" "pass"
#> [2,] "pass" "pass" "pass" "pass" "pass"
#> [3,] "pass" "pass" "pass" "pass" "pass"
```

### 3.2 A market for each exchange

[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md)
builds an equal-weighted market from the ten stocks of each exchange.
Where Yahoo has an index, it is the better benchmark, and the sample
market tracks it closely:

``` r

ew <- lapply(split(r, r$exchange), es_market_return, weights = "equal")
mk <- Reduce(
  function(a, b) merge(a, b, by = "date", all = TRUE),
  lapply(mics, function(e) stats::setNames(ew[[e]][c("date", "market")], c("date", e)))
)
both <- merge(mk[c("date", "XIDX", "XKLS")], x$indices, by = "date", suffixes = c("_sample", "_index"))
track <- function(e) cor(both[[paste0(e, "_sample")]], both[[paste0(e, "_index")]], use = "complete.obs")
round(c(Indonesia = track("XIDX"), Malaysia = track("XKLS")), 2)
#> Indonesia  Malaysia 
#>      0.84      0.91
mk[c("XIDX", "XKLS")] <- both[match(mk$date, both$date), c("XIDX_index", "XKLS_index")]
```

Trading days (`x`) around the two announcements:

``` r

days <- mk$date[mk$date >= as.Date("2025-03-27") & mk$date <= as.Date("2025-04-18")]
grid <- sapply(mics, function(e) ifelse(is.na(mk[[e]][match(days, mk$date)]), ".", "x"))
dimnames(grid) <- list(format(days), country)
noquote(grid)
#>            Indonesia Thailand Malaysia Philippines Vietnam
#> 2025-03-27 x         x        x        x           x      
#> 2025-03-28 .         x        x        x           x      
#> 2025-03-31 .         x        .        x           x      
#> 2025-04-01 .         x        .        .           x      
#> 2025-04-02 .         x        x        x           x      
#> 2025-04-03 .         x        x        x           x      
#> 2025-04-04 .         x        x        x           x      
#> 2025-04-07 .         .        x        x           .      
#> 2025-04-08 x         x        x        x           x      
#> 2025-04-09 x         x        x        .           x      
#> 2025-04-10 x         x        x        x           x      
#> 2025-04-11 x         x        x        x           x      
#> 2025-04-14 x         .        x        x           x      
#> 2025-04-15 x         .        x        x           x      
#> 2025-04-16 x         x        x        x           x      
#> 2025-04-17 x         x        x        .           x      
#> 2025-04-18 .         x        x        .           x
```

Jakarta closed from 28 March to 7 April for Nyepi and Eid al-Fitr
(Bisnis.com, 27 March 2025). Kuala Lumpur closed on 31 March and 1 April
for Hari Raya Aidilfitri (The Star, 26 March 2025). Manila closed on 1
April for Eid’l Fitr, on 9 April for the Day of Valor and on 17 and 18
April for Holy Week (PSE circular CN-2025-0010). Bangkok closed on 7
April, the substitute day for Chakri Memorial Day, and on 14 and 15
April for Songkran, and Ho Chi Minh City on 7 April for Hung Kings day.
The data show every one of these closures.

## 4. Day 0 in five time zones

Give the announcements as date-times and name each event’s exchange.
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
then reads each time on the exchange’s clock, moves news after the close
to the next session, and with `market_by` counts each event’s days on
its own market’s calendar. The two times on each local clock:

``` r

x$firms$tariff <- c(XIDX = 32, XBKK = 36, XKLS = 24, XPHS = 17, XSTC = 46)[x$firms$exchange]
# any time between the Asian close and midnight in New York gives the same day 0
news <- as.POSIXct(c(tariffs = "2025-04-02 16:00", pause = "2025-04-09 13:30"), tz = "America/New_York")
sapply(stats::setNames(mics, country), function(e) format(news, "%Y-%m-%d %H:%M", tz = es_exchange(e)$tz))
#>         Indonesia          Thailand           Malaysia          
#> tariffs "2025-04-03 03:00" "2025-04-03 03:00" "2025-04-03 04:00"
#> pause   "2025-04-10 00:30" "2025-04-10 00:30" "2025-04-10 01:30"
#>         Philippines        Vietnam           
#> tariffs "2025-04-03 04:00" "2025-04-03 03:00"
#> pause   "2025-04-10 01:30" "2025-04-10 00:30"
```

``` r

study <- function(events, event_window = c(-5, 10), ...) {
  es_data(r, events,
    market_data = mk, factors = stats::setNames(mics, mics), market_by = "exchange",
    exchange = "exchange", event_window = event_window, ...
  )
}
d_tariffs <- study(transform(x$firms, event_date = news[["tariffs"]]))
#> Announcements at or after the close (XIDX 16:00 Asia/Jakarta, XBKK 16:35 Asia/Bangkok, XKLS 16:50 Asia/Kuala_Lumpur, XPHS 14:50 Asia/Manila, XSTC 14:45 Asia/Ho_Chi_Minh) move to the next trading day. These are today's hours, so pass `after_close` where your sample had others (half-day sessions, Ramadan hours, a changed close).
d_pause <- study(transform(x$firms, event_date = news[["pause"]]), quiet = TRUE)
day0 <- function(d) d$events$trading_date[match(mics, d$events$exchange)]
data.frame(country, tariffs = day0(d_tariffs), pause = day0(d_pause))
#>          country    tariffs      pause
#> XIDX   Indonesia 2025-04-08 2025-04-10
#> XBKK    Thailand 2025-04-03 2025-04-10
#> XKLS    Malaysia 2025-04-03 2025-04-10
#> XPHS Philippines 2025-04-03 2025-04-10
#> XSTC     Vietnam 2025-04-03 2025-04-10
```

Day 0 of the announcement is 3 April in four markets and 8 April in
Indonesia, the first session after the closure. Two shortcuts get this
wrong. An event date of 2 April without a time puts day 0 on 2 April in
the four open markets, a session that ended hours before the news:

``` r

d_naive <- study(transform(x$firms, event_date = as.Date("2025-04-02")), quiet = TRUE)
day0(d_naive)
#> [1] "2025-04-08" "2025-04-02" "2025-04-02" "2025-04-02" "2025-04-02"
```

And one calendar for all firms, here Vietnam’s, gives Indonesian,
Malaysian, Thai and Philippine stocks missing returns on the days their
markets were shut, so their events fail the rule that the event window
has no missing returns:

``` r

d_one <- es_data(r, transform(x$firms, event_date = news[["tariffs"]]),
  market_data = mk, market = "XSTC", exchange = "exchange", event_window = c(-5, 10), quiet = TRUE
)
#> Warning in es_data(r, transform(x$firms, event_date = news[["tariffs"]]), : 880 firm returns fall on dates missing from the trading calendar (e.g. firm `BBCA` on 2023-06-22) and are ignored. If the market data lack a day the market was open, that return is lost and later days shift in event time.
#> i Fix: Fill the missing days in the market data, pass `calendar =` with every trading day, or use `market_by =` for firms on other exchanges.
table(d_one$events$country, d_one$events$status)
#>              
#>               dropped ok
#>   Indonesia        10  0
#>   Malaysia         10  0
#>   Philippines      10  0
#>   Thailand         10  0
#>   Vietnam           0 10
```

With each market on its own calendar, the pause of 10 April falls on a
different day of the announcement’s event time in each market:

``` r

fit_tariffs <- es_fit(d_tariffs, "mean")
fit_pause <- es_fit(d_pause, "mean")
ar <- es_ar(fit_tariffs) # keeps each event's exchange and country
on_pause <- ar[ar$date == as.Date("2025-04-10"), ]
pause_day <- tapply(on_pause$event_time, on_pause$exchange, max)
pause_day
#> XBKK XIDX XKLS XPHS XSTC 
#>    4    2    5    4    4
```

A window of (0, 2) therefore contains the pause in Indonesia and in no
other market.

## 5. The event study

Every firm in a country received the same news on the same day, and the
country index moved with it. The market model against the home index
would remove most of the effect (Section 8). So the benchmark is each
stock’s mean return over trading days -250 to -11, the constant mean
return model (MacKinlay 1997), as in Al-Kharusi and Elroukh (2026). The
cross-sectional t test treats the ten stocks of a market as independent,
which they are not on a day of country-wide news. The crude dependence
adjustment of Brown and Warner (1985) takes the standard deviation of
the average abnormal return from the estimation window instead:

``` r

fit_tariffs$events$country <- fit_pause$events$country <- country[fit_tariffs$events$exchange]
es_table(es_split(fit_tariffs, by = "country", test = c("t", "crude"), window = list(c(0, 0), c(0, 1))))
#>  Group       Window N  CAAR (%) Median (%) % positive t          Crude t 
#>  Indonesia   (0,0)  10 -6.863   -7.482     0.0        -7.24***   -5.45***
#>  Indonesia   (0,1)  10 -6.033   -6.288     10.0       -5.93***   -3.39***
#>  Malaysia    (0,0)  10 -1.090   -0.884     20.0       -2.90**    -1.42   
#>  Malaysia    (0,1)  10 -2.377   -2.086     10.0       -3.38***   -2.19** 
#>  Philippines (0,0)  10 -1.832   -1.466     0.0        -4.38***   -1.51   
#>  Philippines (0,1)  10 -2.795   -2.487     0.0        -4.86***   -1.63   
#>  Thailand    (0,0)  10 -1.395   -0.245     50.0       -1.34      -1.40   
#>  Thailand    (0,1)  10 -4.354   -2.171     10.0       -2.67**    -3.09***
#>  Vietnam     (0,0)  10 -6.947   -6.980     0.0        -158.07*** -8.80***
#>  Vietnam     (0,1)  10 -7.231   -7.547     0.0        -7.74***   -6.47***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

On day 0 the Vietnamese and Indonesian large caps lost 6.9% and 6.9%.
The other three markets lost between 1.1% and 1.8%. The two groups are
not comparable. Indonesia’s day 0 came after three sessions of the
global sell-off that the other markets traded through one by one, while
every Vietnamese stock closed at its 7% floor. Ten nearly identical
returns have almost no cross-sectional variance, which is why the
Vietnamese day-0 t statistic is in the hundreds.

### 5.1 From the announcement to the eve of the pause

A comparable measure runs from each market’s day 0 to its last session
before the pause, 9 April everywhere except Manila, closed that day. The
window ends on day 1 in Indonesia, day 4 in Malaysia and day 3
elsewhere.
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
takes per-event windows from columns of the event table:

``` r

episode <- transform(x$firms,
  event_date = news[["tariffs"]], from = 0L, to = unname(pause_day[x$firms$exchange]) - 1L
)
d_episode <- study(episode, event_window = c("from", "to"), quiet = TRUE)
fit_episode <- es_fit(d_episode, "mean")
fit_episode$events$country <- country[fit_episode$events$exchange]
w <- d_episode$spec$event_window
es_table(es_split(fit_episode, by = "country", test = c("t", "crude"), window = w))
#>  Group       Window N  CAAR (%) Median (%) % positive t        Crude t 
#>  Indonesia   (0,4)  10 -6.033   -6.288     10.0       -5.93*** -2.14** 
#>  Malaysia    (0,4)  10 -10.574  -9.070     0.0        -5.93*** -6.16***
#>  Philippines (0,4)  10 -3.868   -5.019     20.0       -4.65*** -1.42   
#>  Thailand    (0,4)  10 -6.329   -5.371     10.0       -3.66*** -2.84***
#>  Vietnam     (0,4)  10 -16.876  -16.734    0.0        -8.11*** -9.56***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

The window label shows the longest window, (0, 4). Each event’s CAR sums
its own window only. The crude test rejects in Vietnam, Malaysia and
Thailand at the 1% level and in Indonesia at 5%, and not in the
Philippines.

Each firm’s CAR over the same window, with the country mean as a black
bar and the countries in the order of their tariff rate:

``` r

rates <- sort(c(Indonesia = 32, Thailand = 36, Malaysia = 24, Philippines = 17, Vietnam = 46))
firm_car <- es_car(fit_episode, w)[c("name", "country", "car")]
firm_car <- firm_car[order(firm_car$car), ]
firm_car$row <- match(firm_car$country, names(rates))
set.seed(1)
firm_car$y <- firm_car$row + runif(nrow(firm_car), -0.2, 0.2)
ends <- data.frame(
  car = firm_car$car[c(1, nrow(firm_car))], y = firm_car$row[c(1, nrow(firm_car))] - 0.38,
  label = firm_car$name[c(1, nrow(firm_car))], hjust = c(0, 1)
)
ggplot(firm_car, aes(100 * car, y)) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_point(aes(colour = country), alpha = 0.7, size = 1.8) +
  geom_segment(
    data = aggregate(car ~ row, firm_car, mean),
    aes(xend = 100 * car, y = row - 0.3, yend = row + 0.3), linewidth = 1.2
  ) +
  geom_text(data = ends, aes(label = label, hjust = hjust), size = 3, colour = "grey30") +
  scale_y_continuous(
    breaks = seq_along(rates), labels = sprintf("%s (%d%%)", names(rates), rates),
    expand = expansion(add = 0.5)
  ) +
  scale_colour_brewer(palette = "Dark2", guide = "none") +
  labs(
    x = "CAR from day 0 to the eve of the pause (%)", y = NULL,
    title = "Abnormal returns of each firm to the eve of the pause"
  )
```

**Abnormal returns of each firm to the eve of the pause**  

Only 4 of the 50 firms gained, none of them in Vietnam or Malaysia. The
largest loss is 26.8% for PV Gas. The CARs of a single country span
between 8 and 21 percentage points, so the country means of Section 6
hide much of the variation.

### 5.2 The pause

The pause reached every market on 10 April, the same day 0 everywhere:

``` r

es_table(es_split(fit_pause, by = "country", test = c("t", "crude"), window = list(c(0, 0), c(0, 1))))
#>  Group       Window N  CAAR (%) Median (%) % positive t         Crude t 
#>  Indonesia   (0,0)  10 5.423    4.625      100.0      5.08***   4.30*** 
#>  Indonesia   (0,1)  10 5.673    5.273      100.0      4.52***   3.18*** 
#>  Malaysia    (0,0)  10 4.134    3.971      100.0      6.10***   5.36*** 
#>  Malaysia    (0,1)  10 3.758    3.472      100.0      4.39***   3.44*** 
#>  Philippines (0,0)  10 1.052    0.600      60.0       1.13      0.86    
#>  Philippines (0,1)  10 1.139    0.781      60.0       1.28      0.66    
#>  Thailand    (0,0)  10 4.256    3.078      100.0      2.99**    4.28*** 
#>  Thailand    (0,1)  10 4.162    3.534      100.0      3.34***   2.96*** 
#>  Vietnam     (0,0)  10 6.848    6.841      100.0      276.29*** 8.66*** 
#>  Vietnam     (0,1)  10 12.475   12.924     100.0      28.38***  11.15***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Every Vietnamese stock closed at its 7% ceiling on 10 April, and Delta
Electronics at the Thai ceiling, then 15% (Section 8.2), so day 0
understates the rebound in both markets. In Vietnam it continued on 11
April. The paths in calendar time show the whole episode:

``` r

path <- aggregate(ar ~ country + date, ar[ar$date >= as.Date("2025-03-28") & ar$date <= as.Date("2025-04-17"), ], mean)
path <- path[order(path$country, path$date), ]
path$caar <- ave(path$ar, path$country, FUN = cumsum)
ggplot(path, aes(date, 100 * caar, colour = country)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = as.Date(c("2025-04-02", "2025-04-09")) + 0.5, linetype = "dashed", colour = "grey50") +
  geom_line(linewidth = 0.8) +
  geom_point() +
  annotate("text",
    x = as.Date(c("2025-04-02", "2025-04-09")) + 0.6, y = 6,
    label = c("Tariffs", "Pause"), hjust = 0, size = 3.2
  ) +
  scale_colour_brewer(palette = "Dark2") +
  labs(x = NULL, y = "CAAR from 28 March (%)", colour = NULL)
```

The event window of the pause runs ten trading days past it, far enough
to see whether the rebound held:

``` r

sp_pause <- es_split(fit_pause, by = "country", test = "t", window = c(0, 10))
autoplot(sp_pause, window = c(0, 10)) +
  scale_colour_brewer(palette = "Dark2") +
  scale_fill_brewer(palette = "Dark2") +
  scale_x_continuous(breaks = seq(0, 10, 2)) +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(
    x = "Trading day relative to 10 April 2025", colour = NULL, fill = NULL,
    title = "CAAR from the day of the pause, by country",
    subtitle = "95% intervals from the cross-section of ten firms, which ignore the shared date"
  )
```

**CAAR from the day of the pause, by country**  
95% intervals from the cross-section of ten firms, which ignore the
shared date

All five CAARs were still positive ten trading days after the pause,
when the Indonesian large caps were 14.0% above their mean return, more
than the 6.0% they had lost, and the Vietnamese 11.7%, against a loss of
16.9%. Ten days of event time end on different calendar dates in each
market, after Songkran in Bangkok and Holy Week in Manila.

## 6. Tariff rates and the size of the fall

Did markets facing higher rates fall more? The rate varies by country,
so the regression of the 50 CARs on it has five distinct regressor
values, and its errors share each country’s shocks.
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
gives HC3 errors, which treat the 50 stocks as independent, errors
clustered by country (five clusters), and the portfolio errors of Sefcik
and Thompson (1986), which take each coefficient’s variance from the
estimation window and so allow for correlation across stocks:

``` r

cs <- function(fit, window, label) {
  stats::setNames(list(
    es_cross_section(fit, car ~ tariff, window = window),
    es_cross_section(fit, car ~ tariff, window = window, se = "cluster", cluster = "exchange"),
    es_cross_section(fit, car ~ tariff, window = window, portfolio = TRUE)
  ), paste(label, c("HC3", "country", "portfolio")))
}
tab <- c(cs(fit_episode, w, "Fall"), cs(fit_pause, c(0, 0), "Pause"))
es_table(tab, stat = "std_error", digits = 4)
#>  Term        Fall HC3   Fall country Fall portfolio Pause HC3 Pause country
#>  (Intercept) 0.0143     0.0143       0.0143         -0.0102   -0.0102      
#>              (0.0244)   (0.0408)     (0.0321)       (0.0118)  (0.0129)     
#>  tariff      -0.0033*** -0.0033*     -0.0033***     0.0017*** 0.0017***    
#>              (0.0008)   (0.0014)     (0.0009)       (0.0003)  (0.0003)     
#>  N           50         50           50             50        50           
#>  R-squared   0.246      0.246        0.246          0.252     0.252        
#>  Pause portfolio
#>  -0.0102        
#>  (0.0146)       
#>  0.0017***      
#>  (0.0004)       
#>  50             
#>  0.252          
#> Dependent variable: CAR. Values in parentheses: standard errors. Standard errors: HC3, cluster, portfolio. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

The first three columns are the episode to the eve of the pause, the
last three day 0 of the pause. Per point of tariff, the episode CAR is
lower by 0.33 of a point and the pause CAR higher by 0.17. Only the
errors clustered by country leave the fall short of the 5% level. No
standard error fixes the real limit: five countries differ in much
besides their tariff, from trade with the United States to what their
markets had already priced. The country means make the point:

``` r

cars <- rbind(
  transform(es_car(fit_episode, w)[c("country", "tariff", "car")], event = "Announcement to eve of pause"),
  transform(es_car(fit_pause, c(0, 0))[c("country", "tariff", "car")], event = "Pause, day 0")
)
means <- aggregate(car ~ event + country + tariff, cars, mean)
means[order(means$event, means$tariff), ]
#>                           event     country tariff         car
#> 1  Announcement to eve of pause Philippines     17 -0.03867690
#> 3  Announcement to eve of pause    Malaysia     24 -0.10574025
#> 5  Announcement to eve of pause   Indonesia     32 -0.06032593
#> 7  Announcement to eve of pause    Thailand     36 -0.06329216
#> 9  Announcement to eve of pause     Vietnam     46 -0.16875748
#> 2                  Pause, day 0 Philippines     17  0.01052152
#> 4                  Pause, day 0    Malaysia     24  0.04134348
#> 6                  Pause, day 0   Indonesia     32  0.05423186
#> 8                  Pause, day 0    Thailand     36  0.04256058
#> 10                 Pause, day 0     Vietnam     46  0.06848015
five <- summary(stats::lm(car ~ tariff, means[means$event == "Announcement to eve of pause", ]))
round(five$coefficients, 4)
#>             Estimate Std. Error t value Pr(>|t|)
#> (Intercept)   0.0143     0.0615  0.2324   0.8312
#> tariff       -0.0033     0.0019 -1.7359   0.1810
```

Across the five countries the correlation between the tariff rate and
the mean CAR is -0.71 for the fall and 0.90 for the rebound. A
regression on the five means has three degrees of freedom and a slope
p-value of 0.18. Malaysia, with the second-lowest rate and the
second-largest fall, is the main exception. Read the pattern as a
description of five markets, not as evidence that the rate caused the
difference. Across 77 countries, Al-Kharusi and Elroukh (2026) find no
stronger reaction where rates were higher.

``` r

ggplot(means, aes(tariff, 100 * car, label = country)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_point(size = 2.5, colour = "#1d5f99") +
  geom_text(aes(vjust = ifelse(country == "Thailand", 1.9, -0.9)), size = 3.2) +
  facet_wrap(~event) +
  scale_x_continuous(expand = expansion(mult = 0.15)) +
  scale_y_continuous(expand = expansion(mult = 0.15)) +
  labs(x = "Announced US tariff rate (%)", y = "Mean CAR of ten large caps (%)")
```

## 7. The tariff rate and the firm

If the announcement worked through the tariff on each country’s goods,
two predictions follow. Across countries, the fall and the rebound
should line up with the rate more closely than country returns line up
with these rates on ordinary days. Within a country every firm faced the
same rate, so differences between firms can only come from how much each
one sells to the United States, directly or through its customers. A
firm exposed in that way should have fallen relative to its market on
earlier tariff news too, and should have regained more when the rates
were paused.

### 7.1 Country rates against placebo days

Section 6 described the pattern. A placebo test asks a question that
five countries can answer: how unusual is it?
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md)
runs the same regression of firm returns on the tariff rate in each of
199 earlier windows of the same length, and asks how often a slope as
far from their mean as the event’s turns up (Cohn, Johnson, Liu and
Wardlaw 2026). Every placebo window has the same firms in the same five
countries, each with its own shocks, so the placebo slopes show how
closely country returns line up with these rates by chance. Two windows
were chosen before the test was run: 3 and 4 April, days 0 and 1 of the
announcement in the four markets open on both days (Jakarta was closed),
and 10 April, day 0 of the pause in all five. The returns are raw, since
the question is how far each market moved:

``` r

rate_firm <- x$firms[c("firm", "tariff")]
rate_fall <- es_cross_section_days(r, ret ~ tariff, event_date = "2025-04-03", data = rate_firm, window = c(0, 1))
#> Warning in es_cross_section_days(r, ret ~ tariff, event_date = "2025-04-03", :
#> 2 of 199 placebo windows could not be estimated and are left out.
rate_pause <- es_cross_section_days(r, ret ~ tariff, event_date = "2025-04-10", data = rate_firm, window = c(0, 0))
#> Warning in es_cross_section_days(r, ret ~ tariff, event_date = "2025-04-10", :
#> 1 of 199 placebo windows could not be estimated and are left out.
rate_tab <- rbind(rate_fall$coef, rate_pause$coef)
rate_tab <- rate_tab[rate_tab$term == "tariff", ]
data.frame(
  window = c("3 and 4 April", "10 April"), firms = c(rate_fall$n, rate_pause$n),
  per_point = round(100 * rate_tab$estimate, 3), placebo_mean = round(100 * rate_tab$placebo_mean, 3),
  placebo_windows = rate_tab$n_placebo, p_placebo = rate_tab$p_value
)
#>          window firms per_point placebo_mean placebo_windows  p_placebo
#> 1 3 and 4 April    40    -0.160        0.003             197 0.01515152
#> 2      10 April    50     0.175        0.000             198 0.01005025
```

The warnings come from placebo windows that include 29 January 2025,
when only one of the five markets traded, so every firm in the
regression faced the same rate. On 3 and 4 April each point of tariff
took 0.16 of a percentage point off a stock’s return, so Vietnam’s rate
of 46 percent meant a loss about 4.7 points larger than the Philippines’
17 percent. A slope that far from the placebo mean turned up in 2 of 197
earlier windows (p = 0.015). On the day of the pause each point added
0.18 of a point (p = 0.010), and the only placebo day with a slope as
large, 8 April 2025, fell inside the tariff episode itself.

A large fall is not enough to produce the pattern. In the two-day
placebo window in which the sample fell most, 2 August 2024 and 5 August
2024, the average stock lost 3.9% and the slope was +0.05 of a point per
point of tariff.

The test shows that country returns lined up with the rates far more
closely than they do by chance. It cannot show that the rate, rather
than something that rises with it, set the size of the fall. The rates
were computed from each country’s goods trade surplus with the United
States relative to its exports there, so a high rate also marks a
country that sells much to the United States, and across 77 countries
Al-Kharusi and Elroukh (2026) find no stronger reaction where rates were
higher.

### 7.2 Within countries

Inside a country the rate is the same for every firm, so the test needs
the market model, which measures each stock against its home market as
in Section 8.1. For each firm we sum its abnormal returns over its
market’s sessions from day 0 to the eve of the pause, two in Jakarta,
five in Kuala Lumpur and four elsewhere, and ask whether that sum
predicts the abnormal return over the two days of the pause, after
taking out each country’s mean from both. In the placebo windows the
regressor is the sum over the same number of previous sessions, so the
test compares the pause with the reversal that follows any few days of
large moves. An event window that starts on day -10 joins the estimation
window, which ends on day -11, so every day has an abnormal return:

``` r

d_mirror <- study(transform(x$firms, event_date = news[["pause"]]), event_window = c(-10, 10), quiet = TRUE)
mirror <- as.data.frame(es_ar(es_fit(d_mirror, "market"), estimation = TRUE)[c("firm", "exchange", "date", "ar")])
mirror <- mirror[order(mirror$firm, mirror$date), ]
mirror$fall <- stats::ave(seq_along(mirror$ar), mirror$firm, FUN = function(i) {
  as.numeric(stats::filter(mirror$ar[i], rep(1, pause_day[[mirror$exchange[i[1]]]]), sides = 1))
})
mirror$ar_within <- mirror$ar - stats::ave(mirror$ar, mirror$exchange, mirror$date)
mirror$fall_within <- mirror$fall -
  stats::ave(mirror$fall, mirror$exchange, mirror$date, FUN = function(v) mean(v, na.rm = TRUE))
mirror_days <- es_cross_section_days(mirror, ar_within ~ fall_within, event_date = "2025-04-10", window = c(0, 1))
mirror_days$coef[mirror_days$coef$term == "fall_within", c("event_coef", "placebo_mean", "estimate", "p_value")]
#> # A tibble: 1 × 4
#>   event_coef placebo_mean estimate p_value
#>        <dbl>        <dbl>    <dbl>   <dbl>
#> 1     -0.303      -0.0518   -0.251   0.185
```

Within countries, a firm that lost one point more than its market by the
eve of the pause regained 0.30 of a point more over the two days of the
pause. That is the mirror the tariff channel predicts, but it is not
clearly more than chance. On the average placebo window the slope is
-0.05, the reversal of large caps after a few days of moves, and slopes
as far from that mean as the pause’s turn up often enough to give a
placebo p-value of 0.18.

Earlier tariff news gives a second test. On Saturday 1 February 2025 the
US president ordered tariffs on goods from Canada, Mexico and China, and
Asian markets first traded on it on Monday 3 February. On that Monday in
Washington the tariffs on Mexico and Canada were put off for 30 days,
news that reached Asian markets on Tuesday 4 February. If firms within a
country differ in their exposure to US tariffs, the firms that fell
relative to their market on 3 February should have fallen again in
April, with the opposite sign for 4 February. We also look at 6 November
2024, the first Asian session after the US presidential election, and at
5 February 2025 as a quiet session after. For each earlier day on which
at least three of the markets traded, we regress the market-model CAR
from day 0 to the eve of the pause on that day’s abnormal returns, with
a dummy for each country, and rank the days by the absolute t statistic:

``` r

fit_episode_mm <- es_fit(d_episode, "market")
fall_mm <- es_car(fit_episode_mm, w)
pre_mm <- es_ar(fit_episode_mm, estimation = TRUE)
pre_mm <- pre_mm[pre_mm$window == "estimation", ]
earlier <- do.call(rbind, lapply(split(pre_mm, pre_mm$date), function(g) {
  a <- g$ar[match(fall_mm$event_id, g$event_id)]
  if (sum(!is.na(a)) < 30) {
    return(NULL)
  }
  s <- summary(stats::lm(fall_mm$car ~ fall_mm$country + a))$coefficients
  data.frame(date = g$date[1], slope = s["a", 1], t = s["a", 3])
}))
earlier$rank <- rank(-abs(earlier$t))
earlier[earlier$date %in% as.Date(c("2024-11-06", "2025-02-03", "2025-02-04", "2025-02-05")), ]
#>                  date        slope            t rank
#> 2024-11-06 2024-11-06  0.002332408  0.005270936  246
#> 2025-02-03 2025-02-03  0.430761534  1.030790203   84
#> 2025-02-04 2025-02-04  0.015932050  0.027755444  242
#> 2025-02-05 2025-02-05 -0.326101737 -0.598787936  134
```

None of the chosen days predicts the April losses within countries. Of
246 earlier days, 3 February ranks 84, 4 February 242 and 6 November
246. The firms that lost relative to their market on earlier US tariff
news were not the ones that lost in April.

The within-country losers point to another channel. In three of the five
markets the firm that lost most against its own market was PTT
Exploration and Production in Thailand, Petronas Chemicals in Malaysia
and PV Gas in Vietnam, producers of oil, gas and petrochemicals whose
product prices follow world demand. That is a channel through global
growth rather than through the tariff on a country’s own goods. Testing
it needs commodity prices, which the file does not hold, and the
firm-level tariff channel needs each firm’s sales to the United States.
With prices alone, the tariff lines up with the gaps between countries
and with nothing we can measure within them.

## 8. Robustness

### 8.1 The market model

Against the home market the episode CARs shrink, because the market
carries the news:

``` r

fit_mm <- es_fit(d_episode, "market")
fit_mm$events$country <- country[fit_mm$events$exchange]
mm <- es_split(fit_mm, by = "country", test = "t", window = w)$results
stats::setNames(round(100 * mm$estimate, 2), mm$group)
#>   Indonesia    Malaysia Philippines    Thailand     Vietnam 
#>        2.73       -1.54        0.00       -0.11        0.00
```

In Thailand, the Philippines and Vietnam the market is the
equal-weighted average of the same ten stocks, so their average
market-model abnormal return is zero by construction, up to the days
some stocks lack. In Indonesia and Malaysia it measures how the ten
large caps did against the official index, a question about firms within
a country.

### 8.2 Price limits

[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
flags returns at the limit in force on each date, so it reads the Thai
15% band of 8 to 15 April from the profile:

``` r

hits <- es_limit_hits(r[r$exchange %in% c("XBKK", "XSTC"), ], stats::setNames(x$firms$exchange, x$firms$firm))
hits <- hits[hits$date >= as.Date("2025-04-03") & hits$date <= as.Date("2025-04-11"), ]
aggregate(cbind(limit_up, limit_down) ~ country + date, merge(hits, x$firms[c("firm", "country")]), sum)
#>     country       date limit_up limit_down
#> 1  Thailand 2025-04-03        0          0
#> 2   Vietnam 2025-04-03        0         10
#> 3  Thailand 2025-04-04        0          0
#> 4   Vietnam 2025-04-04        0          0
#> 5  Thailand 2025-04-08        0          0
#> 6   Vietnam 2025-04-08        0          9
#> 7  Thailand 2025-04-09        0          0
#> 8   Vietnam 2025-04-09        0          2
#> 9  Thailand 2025-04-10        1          0
#> 10  Vietnam 2025-04-10       10          0
#> 11 Thailand 2025-04-11        0          0
#> 12  Vietnam 2025-04-11        4          0
```

Every Vietnamese stock hit its floor on 3 April and nine of ten on 8
April. A return at the limit understates the size of the reaction, so
the Vietnamese CARs of Sections 5 and 6 understate both the fall and the
rebound, and only a multi-day window lets the price catch up.

### 8.3 Every check at once

The battery takes one country at a time, since the five share neither
day 0 nor the window to the eve of the pause. Vietnam has the abstract’s
largest loss, its ten stocks share day 0 and the window (0, 3), and its
7% limit makes that loss the hardest to measure.
[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the Vietnamese episode CAR, in the constant mean return model
with the crude dependence test, under every standard alternative. An
event window ending on day 3 keeps the pause out of every window the
battery tries:

``` r

d_vn <- study(transform(x$firms[x$firms$exchange == "XSTC", ], event_date = news[["tariffs"]]),
  event_window = c(-5, 3), quiet = TRUE
)
rob <- es_robustness(d_vn,
  model = "mean", test = "crude", window = c(0, 3), n_sims = 100, seed = 1, quiet = TRUE
)
rob
#> <es_robustness> baseline CAAR(0,3) = -0.1688 (mean, crude test, p = <0.001), 10 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      8     8/8       8/8        
#>  models     3     2/3       1/3        
#>  windows    3     3/3       3/3        
#>  estimation 9     9/9       9/9        
#>  bootstrap  1     1/1       1/1        
#>  placebo    8     8/8       7/8        
#>   Diagnostics flag `correlation`, `event_variance`, `sample_size`, `event_dates`. Tests robust to them: `kp`, `grank`, `dutta`, `kp_overlap`, `pooled`, `fama_macbeth`
#>   Minimum detectable CAR(0,3): 0.0656 (power 80%, alpha 0.05)
#>   Skipped bootstrap: the wild bootstrap by date needs at least 5 event dates, and the sample has 1.
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

The chart leaves out the market-adjusted model, which has no p-value, as
the tally above does. The two points at zero are the market model and
the Scholes-Williams model. The second has p \< 0.05, but its CAAR is
just above zero, the wrong sign, so neither counts as significant:

``` r

autoplot(rob) +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(y = "CAAR(0, 3), Vietnam", title = "The Vietnamese loss across specifications")
```

**The Vietnamese loss across specifications**  
Dashed line: baseline estimate

Of the 32 specifications with a p-value, 29 keep the loss significant at
5%. Two of the others are models with a market term. The Vietnamese
market is the average of the same ten stocks, so such a model removes
the effect by construction (Section 8.1). The market model and the
Scholes-Williams model leave CAARs within 0.01% of zero, and the
market-adjusted CAAR is exactly zero, so the crude test returns no
statistic for it and the tally leaves it out. The last is the
generalized sign test against the placebo (p = 0.06): ten stocks that
move together often all fall on the same ordinary day. The crude test’s
own p-value is far too small. The diagnostics find that the ten CARs
vary 14.7 times as much as the estimation window predicts, which the
crude test assumes away, and they flag the correlation of the ten
stocks, the small sample and the single date. The two tests of the
battery robust to all four, Kolari-Pynnonen and the generalized rank
test, still reject (p = 0.033 and 0.011). Against the placebo, which
moves the ten stocks together to each pseudo-date, they give 0.020 and
0.010, the second the smallest p-value 100 pseudo-dates allow.

The price limit works against the result, not for it. A close at the
floor understates the fall, and the minimum detectable CAR of 6.6% is
far below the 16.9% measured. The wild bootstrap by date was skipped
because all ten events fall on 3 April.

## 9. What the evidence says

Large caps fell in all five markets and rose in all five on the pause.
To the eve of the pause the Vietnamese lost 16.9% against their mean
return and the Philippine 3.9%, the one loss the crude test does not
find. For Vietnam the Kolari-Pynnonen and generalized rank tests, robust
to the problems the diagnostics flag, still reject (p = 0.033 and
0.011).

Across countries the moves followed the tariff rate more closely than
chance allows. Each point of tariff took 0.16 of a point off a stock’s
return on 3 and 4 April (placebo p = 0.015), and the largest placebo
fall shows no such slope. Within countries nothing supports the tariff
channel. The mirror on the pause is not clearly larger than the usual
reversal (p = 0.18), and reactions to the February tariff news do not
predict the April losses. Prices alone cannot measure a firm’s exposure,
so this null is weak.

Five countries cannot separate the rate from what rises with it. A high
rate also marks a country that sells much to the United States, and
across 77 countries Al-Kharusi and Elroukh (2026) find no stronger
reaction where rates were higher. The mean model cannot tell the tariff
on a country’s own goods from the global sell-off. In three markets the
firm that lost most against its market produces oil, gas or
petrochemicals, which points to world demand. Dollar returns would show
a larger Indonesian loss, and Vietnam’s 7% limit understates both moves.

Each firm’s sales to the United States would test the tariff channel
within countries, and commodity prices the channel through world demand.
More countries, and a benchmark outside the affected markets such as
Singapore, would sharpen the comparison across countries.

## 10. Notes for your own study

- Give announcements as date-times with a time zone, and the exchange of
  each event. Foreign policy news usually arrives outside local hours.
- Use `market_by` so each event counts its own exchange’s trading days,
  and check windows set in event days against calendar dates.
- Run
  [`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
  on every market. Yahoo fills some closed days with the last close, and
  zero volume gives most of them away.
- When every firm in a market gets the same news, a benchmark built from
  that market removes the effect. Use the mean model or a benchmark
  outside the affected markets (Singapore, at the 10% baseline, is one
  candidate), and allow for cross-sectional dependence in the tests.
- A regressor that varies by country has as many independent values as
  there are countries. With five, a regression on one date only
  describes the pattern.
  [`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md)
  tests it against the same regression on earlier windows, which share
  the countries and their shocks.
- Mechanism. A rate set by country tests only the country channel. To
  test it within a country, look for firms that moved on earlier news of
  the same kind, or a mirror on the reversal, and judge either against
  placebo days, since large caps reverse part of any sharp move. A null
  there calls for firm data, such as each firm’s sales to the United
  States.
- Returns here are in local currency. The rupiah fell to a record low on
  8 April (The Star, 8 April 2025), so dollar returns would show a
  larger Indonesian loss
  ([`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)).

## References

Al-Kharusi, S., & Elroukh, A. W. (2026). Trump Liberation Day tariffs
and stock market reactions: New insights from global analysis. *Studies
in Economics and Finance*, 43(2), 415-435.
<https://doi.org/10.1108/SEF-08-2025-0536>

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.
<https://doi.org/10.1016/0304-405X(85)90042-X>

Cohn, J. B., Johnson, T. L., Liu, Z., & Wardlaw, M. I. (2026). Past is
prologue: Inference from the cross section of returns around an event.
*Journal of Financial Economics*, 180, 104278.
<https://doi.org/10.1016/j.jfineco.2026.104278>

Executive Order 14257 of April 2, 2025. Regulating imports with a
reciprocal tariff to rectify trade practices that contribute to large
and persistent annual United States goods trade deficits. *Federal
Register*, 90(65), 15041-15109, 7 April 2025.

Executive Order 14266 of April 9, 2025. Modifying reciprocal tariff
rates to reflect trading partner retaliation and alignment. *Federal
Register*, 90(71), 15625-15628, 15 April 2025.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

Nurhasan, A., & Susilowati, R. Y. N. (2026). Indonesian stock market
reaction to U.S. Liberation Day tariff on export firms. *Studi Akuntansi
dan Bisnis Indonesia*, 2(2), 107-119.
<https://doi.org/10.61401/sabi.v2i2.495>

Sefcik, S. E., & Thompson, R. (1986). An approach to statistical
inference in cross-sectional models with security abnormal returns as
dependent variable. *Journal of Accounting Research*, 24(2), 316-334.
<https://doi.org/10.2307/2491136>

News and exchange notices: Bisnis.com, “Jadwal libur bursa selama
Idulfitri 1446 Hijriah Lebaran 2025”, 27 March 2025, and “Perdagangan
perdana hari ini, BEI ubah ketentuan auto-reject bawah & trading halt”,
8 April 2025. The Jakarta Post, “Jakarta stocks dive after holiday
break, triggering trading pause”, 8 April 2025. NBC News, “Trump
suddenly backs off major tariff plan after days of economic and market
turmoil”, 9 April 2025. Philippine Stock Exchange, memorandum
CN-2025-0010, “Non-trading days”, 21 March 2025. The Nation (Thailand),
“Thailand to ease stock market restrictions following Songkran break”,
10 April 2025. The Star, “Bursa Malaysia, subsidiaries to close for Hari
Raya Aidilfitri”, 26 March 2025, and “Indonesia stock market falls 9%,
rupiah drops to record low”, 8 April 2025.
