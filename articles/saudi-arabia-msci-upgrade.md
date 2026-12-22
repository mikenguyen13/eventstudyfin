# Saudi Arabia event study: the MSCI emerging-market upgrade of 2018

**Abstract.** On 20 June 2018, after the New York close, MSCI announced
that Saudi Arabia would join its Emerging Markets Index. Over the next
two Tadawul sessions an index of MSCI’s Saudi constituents gained 2.1%
beyond what world stocks and oil explain (p = 0.08), and within two
weeks the gain was gone. Index demand does not explain it. The 18 large
stocks that MSCI would not add rose 1.4%, and the 31 it would add only
0.8 points more, or 0.6 net of the average gap in 199 earlier windows
(placebo p = 0.47). Among the constituents a larger foreign inclusion
factor, which sets how much an index fund buys per riyal of value, went
with a smaller gain, and the view that their whole gain was index demand
is rejected. The rise was market-wide and did not last, which neither
price pressure nor a lower cost of capital predicts. The case also shows
what the Saudi week does to an event study. Day 0 is Thursday 21 June
and the next session a Sunday, when New York and London are closed.
Yahoo’s history of 49 large Tadawul stocks runs on the wrong weekend
before July 2013 and fills holidays with stale prices, and a global
benchmark has to be mapped onto the Saudi week before it can explain a
Saudi return.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
pct <- function(x, digits = 1) paste0(formatC(100 * x, format = "f", digits = digits), "%")
```

## 1. The event

MSCI’s consultation of February 2018 proposed to move the MSCI Saudi
Arabia Index from standalone to emerging-market status, in two steps at
the index reviews of May and August 2019 (MSCI 2018a). MSCI posted the
results of its 2018 market classification review on 20 June 2018,
shortly after 16:30 New York time (MSCI 2018b). They confirmed the
upgrade, with 32 Saudi stocks worth about 2.6% of the Emerging Markets
Index (MSCI 2018c). FTSE Russell had already announced on 28 March 2018
that Saudi Arabia would join its emerging-market indices from March
2019. Argaam’s preview that day put the FTSE decision after the US
close, at 23:00 Riyadh time.

Both decisions came on a Wednesday evening in Riyadh, so both day 0s are
Thursdays, the last session of the Saudi week. The next Saudi session is
a Sunday, which prices what happened on Thursday and Friday in New York
and London. On Friday 22 June 2018 OPEC and its allies agreed in Vienna
to raise output by about one million barrels a day (Al Jazeera, 22 June
2018), so the Sunday after the MSCI decision also carries oil news.
Tadawul stopped trading after the session of Tuesday 12 June for Eid
al-Fitr and reopened on Wednesday 20 June, the day before day 0 (Tadawul
2018).

Opening a market to foreign investors lowers its cost of capital and
raises prices when the opening is announced (Henry 2000, Bekaert and
Harvey 2000), and an index inclusion raises the price of the included
stocks when index funds must buy them (Shleifer 1986). Both predict a
rise of the market on day 0, larger for stocks that index funds would
buy more of.

## 2. Data

The script `data-raw/case_saudi-arabia-msci-upgrade.R` downloads
everything and saves the file this article reads. Nothing needs an
account:

- Daily adjusted closes of 49 Tadawul stocks from Yahoo Finance, through
  `es_source_yahoo(exchange = "XSAU")`, which adds the suffix `.SR` to
  the Tadawul codes. 31 are constituents of the MSCI Saudi Arabia Index
  in MSCI’s consultation (the 32nd, Samba, merged into National
  Commercial Bank in 2021 and is no longer on Yahoo). The other 18 are
  large Tadawul stocks outside the index.
- Each constituent’s market value and foreign inclusion factor (FIF)
  from the consultation (MSCI 2018a, p. 5), as of 9 February 2018. The
  FIF is the share of a company that MSCI counts as available to foreign
  investors: free float, capped at the 49% foreign ownership limit.
- The S&P 500 from Yahoo and Brent crude (`DCOILBRENTEU`) from FRED.

Yahoo keeps no history for the Tadawul All Share Index (`^TASI.SR`), so
the market below is an index of the 31 constituents weighted by their
free float-adjusted value, a stand-in for the MSCI Saudi Arabia Index.

``` r

# Data for vignettes/articles/saudi-arabia-msci-upgrade.Rmd: Tadawul stocks
# around FTSE Russell's (28 March 2018) and MSCI's (20 June 2018) decisions
# to upgrade Saudi Arabia to emerging-market status. Every source is free
# and needs no account:
#
# * Daily prices of Tadawul stocks and the S&P 500 from Yahoo Finance
#   through es_source_yahoo() (quantmod). Yahoo keeps no history for the
#   Tadawul All Share Index (^TASI.SR), so the article builds its own index.
# * Brent crude (DCOILBRENTEU) from FRED through quantmod.
# * Each stock's foreign inclusion factor and market value from MSCI's
#   consultation on the reclassification (February 2018, p. 5), typed in
#   below: https://www-cdn.msci.com/documents/1296102/1330218/Saudi_Consultation_Feb18.pdf
#
# Run from the package root:
#   Rscript data-raw/case_saudi-arabia-msci-upgrade.R
library(eventstudyfin)
cache <- es_cache_dir()

# The 32 constituents of the MSCI Saudi Arabia Index, pro forma as of
# 9 February 2018, by Tadawul code: full and free float-adjusted market
# value (USD million) and foreign inclusion factor (FIF). Samba (1090)
# merged into National Commercial Bank in 2021 and is gone from Yahoo.
msci <- read.csv(text = "
firm,name,full_mcap,fif_mcap,fif
2330,Advanced Petrochemical,2231,1093,0.49
1120,Al Rajhi Bank,30761,15073,0.49
1810,Al Tayyar Travel,1495,733,0.49
1150,Alinma Bank,7964,3902,0.49
2280,Almarai,13538,6092,0.45
1080,Arab National Bank,7061,2471,0.35
1140,Bank Albilad,3414,1673,0.49
1050,Banque Saudi Fransi,9639,2892,0.30
8210,Bupa Arabia,1832,458,0.25
8010,Tawuniya,2605,1276,0.49
4300,Dar Al Arkan,2782,1363,0.49
4220,Emaar Economic City,3021,1480,0.49
7020,Etihad Etisalat,3234,1585,0.49
4190,Jarir Marketing,3959,1940,0.49
1180,National Commercial Bank,30910,12364,0.40
2060,National Industrialization,2882,1412,0.49
2380,Rabigh Refining,5085,1271,0.25
1010,Riyad Bank,10831,4333,0.40
6004,Saudi Airlines Catering,1755,790,0.45
2020,Saudi Arabian Fertilizer,7358,3311,0.45
1211,Saudi Arabian Mining,15871,5555,0.35
2010,SABIC,83276,20819,0.25
1060,Saudi British Bank,11599,1740,0.15
3030,Saudi Cement,2046,1003,0.49
5110,Saudi Electricity,22332,4466,0.20
2250,Saudi Industrial Investment,2511,1231,0.49
2350,Saudi Kayan,4800,2352,0.49
7010,Saudi Telecom,38798,7760,0.20
2050,Savola,5372,2632,0.49
3050,Southern Province Cement,1858,836,0.45
2290,Yanbu National Petrochemical,9524,3810,0.40
", colClasses = c(firm = "character"))
# Large and mid-sized Tadawul stocks that are not in the list
others <- data.frame(
  firm = c(
    "1020", "1030", "2310", "4030", "4002", "4004", "4001", "2070", "3020", "3040",
    "3060", "3010", "4250", "4031", "6002", "2270", "4003", "4240"
  ),
  name = c(
    "Bank AlJazira", "Saudi Investment Bank", "Sahara International Petrochemical (SIPCHEM)",
    "National Shipping (Bahri)", "Mouwasat Medical", "Dallah Healthcare", "Abdullah Al Othaim Markets",
    "Saudi Pharmaceutical (SPIMACO)", "Yamama Cement", "Qassim Cement", "Yanbu Cement", "Arabian Cement",
    "Jabal Omar Development", "Saudi Ground Services", "Herfy Food Services", "SADAFCO",
    "United Electronics (eXtra)", "Fawaz Abdulaziz Alhokair"
  )
)
firms <- rbind(
  cbind(msci, msci = TRUE),
  data.frame(others, full_mcap = NA, fif_mcap = NA, fif = 0, msci = FALSE)
)

# Prices of every stock over both events' windows, and the S&P 500 as the
# source's market. The Yahoo suffix .SR comes from the exchange profile.
ev <- data.frame(firm = firms$firm, event_date = as.Date("2018-03-29"))
ev <- rbind(ev, transform(ev, event_date = as.Date("2018-06-21")))
gently <- function(symbol, from, to) {
  Sys.sleep(1) # one request a second keeps Yahoo from throttling
  p <- quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to, auto.assign = FALSE)
  data.frame(date = as.Date(zoo::index(p)), adjusted = as.numeric(quantmod::Ad(p)))
}
got <- es_source_yahoo(market = "^GSPC", exchange = "XSAU", get = gently, cache = cache)$fetch(events = ev)
window <- function(x) x[x$date >= as.Date("2017-01-01") & x$date <= as.Date("2018-08-31"), ]
returns <- window(got$returns)
spx <- window(stats::setNames(got$market_data, c("date", "spx")))
rownames(returns) <- NULL

# Brent: FRED leaves holidays empty, so returns span them
brent <- quantmod::getSymbols("DCOILBRENTEU", src = "FRED", auto.assign = FALSE)
brent <- stats::na.omit(data.frame(date = as.Date(zoo::index(brent)), price = as.numeric(brent)))
brent <- window(data.frame(date = brent$date[-1], brent = diff(brent$price) / brent$price[-nrow(brent)]))

# SABIC's raw Yahoo rows around the 2013 change of the trading week,
# empty rows included, for the calendar check
sabic <- quantmod::getSymbols("2010.SR", src = "yahoo", from = "2011-01-01", to = "2014-12-31", auto.assign = FALSE)
sabic <- data.frame(date = as.Date(zoo::index(sabic)), close = as.numeric(quantmod::Cl(sabic)))

saveRDS(
  list(firms = firms, returns = returns, spx = spx, brent = brent, sabic = sabic),
  "vignettes/articles/data/saudi-arabia-msci-upgrade.rds",
  compress = "xz"
)
```

``` r

x <- readRDS("data/saudi-arabia-msci-upgrade.rds")
head(x$firms[order(-x$firms$fif_mcap), ], 8)
#>    firm                     name full_mcap fif_mcap  fif msci
#> 22 2010                    SABIC     83276    20819 0.25 TRUE
#> 2  1120            Al Rajhi Bank     30761    15073 0.49 TRUE
#> 15 1180 National Commercial Bank     30910    12364 0.40 TRUE
#> 28 7010            Saudi Telecom     38798     7760 0.20 TRUE
#> 5  2280                  Almarai     13538     6092 0.45 TRUE
#> 21 1211     Saudi Arabian Mining     15871     5555 0.35 TRUE
#> 25 5110        Saudi Electricity     22332     4466 0.20 TRUE
#> 18 1010               Riyad Bank     10831     4333 0.40 TRUE
```

## 3. What makes Tadawul different

The exchange profile holds the conventions an event study depends on:

``` r

es_exchange("XSAU")
#> <es_exchange> XSAU (Tadawul): Saudi Stock Exchange (Tadawul)
#>   SA, SAR, Asia/Riyadh, 10:00-15:10 local
#>   Settlement T+2; price limit 10%
#>   Index: Tadawul All Share Index (TASI)
#>   Yahoo: suffix ".SR"
```

The hours are today’s, and
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
says so when it uses them. Both announcements came late in the evening
in Riyadh, after any closing time Tadawul has used. Settlement moved
from T+0 to T+2 in April 2017 (MSCI 2018a, p. 3), and daily price moves
are capped at 10%. The riyal is pegged to the US dollar at 3.75, so a
Saudi return is also, for practical purposes, a dollar return, and the
case needs no currency conversion.

### 3.1 The trading week

Saudi Arabia moved its weekend from Thursday and Friday to Friday and
Saturday on 29 June 2013. Tadawul’s last Saturday to Wednesday week
ended on 26 June, and Sunday to Thursday trading began on 30 June 2013
(Tadawul notice, 25 June 2013). An event clock that counts trading days
has to follow that change. Yahoo’s history of SABIC does not:

``` r

wday <- function(d) {
  factor(
    c("Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat")[as.POSIXlt(d)$wday + 1],
    c("Sat", "Sun", "Mon", "Tue", "Wed", "Thu", "Fri")
  )
}
s <- x$sabic
table(year = format(s$date, "%Y"), day = wday(s$date), priced = !is.na(s$close))
#> , , priced = FALSE
#> 
#>       day
#> year   Sat Sun Mon Tue Wed Thu Fri
#>   2011   0   2   1   0   0  32   0
#>   2012   0   3   0   0   1  39   0
#>   2013   0   1   0   0   0  15   0
#>   2014   0   0   0   0   0   0   0
#> 
#> , , priced = TRUE
#> 
#>       day
#> year   Sat Sun Mon Tue Wed Thu Fri
#>   2011   0  50  49  50  50  20   0
#>   2012   0  49  51  50  49  13   0
#>   2013   0  50  49  51  50  35   0
#>   2014   0  50  50  49  50  50   0
```

Before July 2013 the file has no Saturday at all, although Tadawul
traded every Saturday, and it has prices on 33 Thursdays of 2011 and
2012, when the exchange was closed. Most of its empty rows fall on
Thursdays too. One session a week is missing or misdated. Saturday 6
August 2011 shows what that does. S&P cut the US credit rating after the
New York close on Friday 5 August. Tadawul traded on the news the next
morning, a Saturday, and its index fell about 5% (TradeArabia, 6 August
2011). Yahoo’s file has no 6 August, and SABIC’s fall appears on Sunday
the 7th:

``` r

s$ret <- c(NA, diff(s$close) / s$close[-nrow(s)])
s[s$date >= as.Date("2011-08-02") & s$date <= as.Date("2011-08-09"), ]
#>           date  close          ret
#> 153 2011-08-02 104.00 -0.011876485
#> 154 2011-08-03 103.75 -0.002403846
#> 155 2011-08-04     NA           NA
#> 156 2011-08-07  97.50           NA
#> 157 2011-08-08  97.50  0.000000000
#> 158 2011-08-09  96.25 -0.012820513
```

[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
looks for patterns that no exchange produces: trading on seven days a
week, many unchanged index closes, long gaps. It never assumes a
weekend, so it works in every country, and for the same reason it cannot
see that this calendar has the wrong one:

``` r

es_check_calendar(s$date[!is.na(s$close)])
#> <es_source_check> 2 passed, 0 failed, 1 skipped
#>   [ok  ] trades on at most six days of the week
#>   [skip] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
```

A table of weekdays by year, checked against the exchange’s rules, is
the test that catches it. Yahoo’s dates from July 2013 on run Sunday to
Thursday as they should, so the study below starts in 2017.

### 3.2 Holidays filled with stale prices

Yahoo also keeps rows for days Tadawul was closed and repeats the last
price on them. The index of constituents then has a return of exactly
zero, which
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
does catch:

``` r

w <- with(x$firms[x$firms$msci, ], setNames(fif_mcap, firm))
saudi_index <- function(r) {
  r <- r[r$firm %in% names(w), ]
  data.frame(
    date = sort(unique(r$date)),
    saudi = as.vector(tapply(w[r$firm] * r$ret, r$date, sum) / tapply(w[r$firm], r$date, sum))
  )
}
raw <- saudi_index(x$returns)
es_check_calendar(raw$date, raw$saudi)
#> <es_source_check> 2 passed, 1 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [FAIL] market return not filled with zeros: The calendar has a market return of exactly 0 on 27 of 410 dates (e.g. `2017-04-04`, `2017-05-02`, `2017-06-25` (+24 more)), the usual sign of holidays filled with the last close.
#>   [ok  ] no gap longer than 20 days
```

A day on which nearly every stock closes unchanged, or on which most
stocks have no row, is not a session in these data. Dropping those days
leaves a calendar that passes:

``` r

n <- tapply(x$returns$ret, x$returns$date, length)
moved <- tapply(x$returns$ret != 0, x$returns$date, mean)
open <- as.Date(names(n))[n >= 25 & moved > 0.1]
dropped <- setdiff(as.Date(names(n)), open)
split(format(as.Date(dropped)), format(as.Date(dropped), "%b %Y"))
#> $`Apr 2017`
#> [1] "2017-04-02" "2017-04-04"
#> 
#> $`Aug 2017`
#> [1] "2017-08-30" "2017-08-31"
#> 
#> $`Aug 2018`
#> [1] "2018-08-19" "2018-08-20" "2018-08-21" "2018-08-22" "2018-08-23"
#> 
#> $`Jun 2017`
#> [1] "2017-06-25" "2017-06-26" "2017-06-27" "2017-06-28" "2017-06-29"
#> 
#> $`Jun 2018`
#> [1] "2018-06-13" "2018-06-14" "2018-06-17" "2018-06-18" "2018-06-19"
#> 
#> $`Mar 2018`
#> [1] "2018-03-21"
#> 
#> $`May 2017`
#> [1] "2017-05-02" "2017-05-09"
#> 
#> $`Oct 2017`
#> [1] "2017-10-03"
#> 
#> $`Sep 2017`
#> [1] "2017-09-03" "2017-09-04" "2017-09-05" "2017-09-06" "2017-09-20"
#> [6] "2017-09-21" "2017-09-24"
```

The dropped days include the Eid al-Fitr closure of 13 to 19 June 2018,
just before day 0, and the Eid holidays of 2017 and August 2018. Four
days of April and May 2017 have rows for only two stocks, and on 21
March 2018 and 3 October 2017 all or all but one of the 49 stocks are
unchanged. Whether Tadawul was open on those days or not, the next
return spans them.

The price limit catches a second kind of error. Two stocks fall 35% and
50% on 14 March 2018 and rise 54% and 96% the next day, moves that a 10%
limit rules out. They are a one-day price error, and the four returns
go:

``` r

x$returns[abs(x$returns$ret) > 0.15, ]
#>       firm       date        ret
#> 12875 1020 2018-03-14 -0.3526021
#> 12876 1020 2018-03-15  0.5399068
#> 15315 4001 2018-03-14 -0.4969212
#> 15316 4001 2018-03-15  0.9608322
r <- x$returns[x$returns$date %in% open & abs(x$returns$ret) <= 0.15, ]
mkt <- saudi_index(r)
es_check_calendar(mkt$date, mkt$saudi)
#> <es_source_check> 3 passed, 0 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [ok  ] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
```

## 4. The event study

### 4.1 Day 0

[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
places announcements that come after the close on the next trading day.
Given date-times and `exchange = "XSAU"`, it reads them on the Riyadh
clock, so MSCI’s 16:30 in New York becomes 23:30 on Wednesday and day 0
is Thursday 21 June. Each firm has two events, FTSE’s and MSCI’s:

``` r

format(as.POSIXct("2018-06-20 16:30", tz = "America/New_York"), tz = "Asia/Riyadh", usetz = TRUE)
#> [1] "2018-06-20 23:30:00 +03"
announced <- as.POSIXct(c(FTSE = "2018-03-28 23:00", MSCI = "2018-06-20 23:30"), tz = "Asia/Riyadh")
ev <- merge(x$firms, data.frame(event = names(announced), announced = announced))
```

### 4.2 The market as a whole

The upgrade concerns the whole market, so the first question is whether
the index of constituents rose more than usual. A benchmark from outside
Saudi Arabia is needed, and world stocks and oil are the obvious ones.
Matching them to Saudi returns by calendar date fails in two ways. On
the New York calendar the Saudi Sundays do not exist, and the Saudi
index has no Friday return, so
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
drops 86 returns of Sundays and US holidays, and then every event,
because day +1 is a Friday:

``` r

market <- data.frame(firm = "Saudi index", date = mkt$date, ret = mkt$saudi)
mev <- data.frame(firm = "Saudi index", event = names(announced), announced = announced)
es_data(market, mev, market_data = x$spx, market = "spx", event_date = "announced", exchange = "XSAU")
#> Announcements at or after the close (XSAU 15:10 Asia/Riyadh) move to the next trading day. These are today's hours, so pass `after_close` where your sample had others (half-day sessions, Ramadan hours, a changed close).
#> Warning in es_data(market, mev, market_data = x$spx, market = "spx", event_date = "announced", : 86 firm returns fall on dates missing from the trading calendar (e.g. firm `Saudi index` on 2017-02-05) and are ignored. If the market data lack a day the market was open, that return is lost and later days shift in event time.
#> i Fix: Fill the missing days in the market data, pass `calendar =` with every trading day, or use `market_by =` for firms on other exchanges.
#> Error in `es_data()`:
#> ! No usable events: all 2 were dropped (missing event-window returns: 2).
#> i Fix: Common fixes: longer return histories, a lower `min_estimation`, or matching firm ids and date formats between `returns` and `events`.
```

Merging on the Saudi dates instead keeps the Sundays with no S&P 500
return, and it pairs each Saudi Thursday with a New York Thursday that
starts after Riyadh has closed. The right pairing follows the clocks.
New York and London close after Riyadh on the same calendar day, so a
global return of day s first reaches the Saudi session after s. A Sunday
in Riyadh prices New York’s Thursday and Friday, and a Monday prices no
New York session at all. `on_tadawul()` compounds each global return
into that session:

``` r

on_tadawul <- function(g, col, cal) {
  first_session <- cal[findInterval(g$date, cal) + 1]
  s <- tapply(log1p(g[[col]]), factor(format(first_session), format(cal)), sum)
  expm1(ifelse(is.na(s), 0, s))
}
mkt$spx <- on_tadawul(x$spx, "spx", mkt$date)
mkt$brent <- on_tadawul(x$brent, "brent", mkt$date)
same_day <- merge(mkt[c("date", "saudi")], x$spx, by = "date")
c(same_day = cor(same_day$saudi, same_day$spx), on_tadawul = cor(mkt$saudi, mkt$spx))
#>   same_day on_tadawul 
#> 0.04267563 0.18239597
```

The Saudi index correlates more with world stocks on the Saudi clock
than on the calendar, and on that clock the three series can be drawn on
the same sessions. Each is set to 100 at the close of Wednesday 20 June,
the last session before day 0:

``` r

lv <- mkt[mkt$date >= as.Date("2018-05-15") & mkt$date <= as.Date("2018-07-31"), ]
lvl <- function(v, series) {
  p <- cumprod(1 + lv[[v]])
  data.frame(date = lv$date, series, value = 100 * p / p[lv$date == as.Date("2018-06-20")])
}
lev <- rbind(
  lvl("saudi", "Index of MSCI's Saudi constituents"),
  lvl("spx", "S&P 500"),
  lvl("brent", "Brent crude")
)
ggplot(lev, aes(date, value, colour = series)) +
  geom_hline(yintercept = 100, colour = "grey80") +
  geom_vline(xintercept = as.Date("2018-06-20") + 0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  scale_colour_manual(values = c("#d08c60", "#1d5f99", "grey50")) +
  labs(
    x = NULL, y = "Close of 20 June 2018 = 100", colour = NULL,
    title = "The Saudi index, world stocks and oil on Tadawul's sessions"
  ) +
  theme(legend.position = "bottom")
```

**The Saudi index, world stocks and oil on Tadawul's sessions**  

The index rose 0.4% on Thursday 21 June and 1.9% on Sunday 24 June. On
the Sunday the S&P 500 and Brent, compounded over New York’s Thursday
and Friday, fell 0.4% and 0.8%, so world stocks and oil do not explain
the rise. By the end of July the index stood 1.9% above its close of 20
June.

Two benchmarks follow: the constant mean of the estimation window, and a
regression on the aligned S&P 500 and Brent returns.

``` r

dm <- es_data(market, mev,
  market_data = mkt, factors = c(spx = "spx", brent = "brent"),
  event_date = "announced", exchange = "XSAU", event_window = c(-10, 10), quiet = TRUE
)
global <- es_linear_model("global", regressors = c("spx", "brent"), label = "S&P 500 and Brent")
fits_m <- list("Constant mean" = es_fit(dm, "mean"), "S&P 500 and Brent" = es_fit(dm, global))
car_m <- do.call(rbind, lapply(names(fits_m), function(m) {
  cbind(model = m, es_car(fits_m[[m]], c(0, 1))[c("event", "car", "scar", "p_value")])
}))
car_m
#>               model event         car      scar    p_value
#> 1     Constant mean  FTSE -0.01677053 -1.431510 0.15359037
#> 2     Constant mean  MSCI  0.02092928  1.725144 0.08591868
#> 3 S&P 500 and Brent  FTSE -0.01843707 -1.577618 0.11598717
#> 4 S&P 500 and Brent  MSCI  0.02117551  1.769785 0.07817375
fits_m[[2]]$params[c("event_id", "beta_spx", "beta_brent", "sigma")]
#> # A tibble: 2 × 4
#>   event_id               beta_spx beta_brent   sigma
#>   <chr>                     <dbl>      <dbl>   <dbl>
#> 1 Saudi index_2018-03-29    0.181    -0.0141 0.00821
#> 2 Saudi index_2018-06-21    0.263    -0.0433 0.00841
```

Over days 0 and +1 the index rose 2.1% beyond what world stocks and oil
explain after MSCI’s decision (p = 0.08), and fell 1.8% after FTSE’s (p
= 0.12). The constant mean gives nearly the same numbers: the index’s
loadings on the aligned S&P 500 and Brent are small. Of the MSCI
reaction, 0.2% came on Thursday and 1.9% on Sunday. The paths put these
numbers in context. Before FTSE’s decision the index rose about 4% from
day -7 to day -2 and gave part of it back from day -1. Before MSCI’s it
fell by about as much, and it gave back the gain of days 0 and +1 over
the next two weeks:

``` r

ar_m$event <- ifelse(grepl("03-29", ar_m$event_id), "FTSE Russell, 29 March", "MSCI, 21 June")
ar_m <- ar_m[order(ar_m$event, ar_m$event_time), ]
ar_m$car <- ave(ar_m$ar, ar_m$event, FUN = cumsum)
ggplot(ar_m, aes(event_time, 100 * car, colour = event)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = -0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  geom_point() +
  scale_colour_manual(values = c("#d08c60", "#1d5f99")) +
  labs(
    x = "Tadawul trading day relative to the Thursday after the announcement",
    y = "CAR from day -10 (%)", colour = NULL,
    title = "Index of MSCI's Saudi constituents, 2018"
  )
```

**Index of MSCI's Saudi constituents, 2018**  

### 4.3 Which stocks moved

Within the market, the stocks MSCI would add, and among them the stocks
with a larger FIF, should have gained relative to the rest. For a stock
in the index, an index fund buys a share of its market value
proportional to its FIF, so the FIF measures expected demand per riyal
of value. It ranges from 0.15 (Saudi British Bank) to 0.49, the foreign
ownership limit. The 18 stocks outside the index have none. Each stock’s
abnormal return comes from the market model on the index of
constituents:

``` r

d <- es_data(r, ev,
  market_data = mkt, market = "saudi", event_date = "announced",
  exchange = "XSAU", event_window = c(-10, 10), quiet = TRUE
)
fit <- es_fit(d, "market")
by_event <- es_split(fit, by = "event", test = c("t", "bmp", "kp"), window = list(c(0, 0), c(0, 1)))
es_table(by_event)
#>  Group Window N  CAAR (%) Median (%) % positive t     BMP t KP t 
#>  FTSE  (0,0)  47 -0.306   -0.211     36.2       -1.54 -1.58 -1.17
#>  FTSE  (0,1)  47 -0.322   -0.200     44.7       -1.00 -1.32 -0.97
#>  MSCI  (0,0)  49 0.082    0.011      51.0       0.53  0.69  0.49 
#>  MSCI  (0,1)  49 0.087    0.195      53.1       0.40  0.79  0.56 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Over the whole event window the CAAR after either decision stays within
1.3% of zero:

``` r

autoplot(by_event) +
  scale_y_continuous(labels = scales::label_percent()) +
  scale_colour_manual(values = c("#d08c60", "#1d5f99")) +
  scale_fill_manual(values = c("#d08c60", "#1d5f99")) +
  labs(
    x = "Tadawul trading day relative to the Thursday after the announcement",
    colour = NULL, fill = NULL,
    title = "CAAR of the Tadawul stocks against the index, by decision",
    subtitle = "95% intervals from the cross-section of stocks, which ignore the shared date"
  )
```

**CAAR of the Tadawul stocks against the index, by decision**  
95% intervals from the cross-section of stocks, which ignore the shared
date

Bank AlJazira and Al Othaim drop out of the FTSE event, because the
price errors removed above fall in its window. Neither decision moved
the average stock relative to the index, which is what a market-wide
shock looks like against a market model. The standardized test of
Boehmer, Musumeci and Poulsen (1991) and its correction for
cross-correlation by Kolari and Pynnonen (2010), which matters when
every stock has the same event date, agree with the t test. The
cross-section asks whether expected demand explains who gained:

``` r

car <- es_car(fit, c(0, 1))
cs <- list(
  "MSCI, all stocks" = es_cross_section(car[car$event == "MSCI", ], car ~ msci),
  "MSCI, constituents" = es_cross_section(car[car$event == "MSCI" & car$msci, ], car ~ fif),
  "FTSE, constituents" = es_cross_section(car[car$event == "FTSE" & car$msci, ], car ~ fif)
)
es_table(cs)
#>  Term        MSCI, all stocks MSCI, constituents FTSE, constituents
#>  (Intercept) 0.002            0.012              0.014             
#>              (1.01)           (0.97)             (1.31)            
#>  msciTRUE    -0.002                                                
#>              (-0.52)                                               
#>  fif                          -0.029             -0.051            
#>                               (-0.96)            (-1.54)           
#>  N           49               31                 31                
#>  R-squared   0.004            0.032              0.050             
#> Dependent variable: CAR. Values in parentheses: t statistics. Standard errors: HC3. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

The answer is no. Over days 0 and +1 of MSCI’s decision the constituents
did 0.20% worse than the other 18 stocks (t = -0.52), and a stock with
an FIF of 0.49 did 1.00% worse than one with 0.15 (t = -0.96). The
constituents and their FIFs had been public since February, so by June
the news was the decision, not which stocks index funds would buy.
Section 5 asks what that leaves of the price-pressure story.

``` r

m <- car[car$event == "MSCI", ]
ggplot(m, aes(fif, 100 * car, colour = msci)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_point(size = 2) +
  geom_text(data = m[abs(m$car) > 0.03, ], aes(label = name), size = 3, hjust = 1.1, show.legend = FALSE) +
  scale_colour_manual(
    values = c("TRUE" = "#1d5f99", "FALSE" = "grey50"),
    labels = c("Outside the index", "MSCI constituent")
  ) +
  labs(
    x = "Foreign inclusion factor (MSCI, February 2018)", y = "CAR(0, +1) against the index (%)", colour = NULL,
    title = "Expected index demand and the reaction to MSCI's decision"
  )
```

**Expected index demand and the reaction to MSCI's decision**  

## 5. Index demand or a market-wide move

Section 1 gave two reasons for the index to rise, and they predict
different things. If the rise was price pressure from the funds that
track MSCI’s index (Shleifer 1986), it should be concentrated in the 31
constituents, larger for a larger FIF, and it should last until the
funds buy, at the reviews of May and August 2019, and fade after (Harris
and Gurel 1986). If the decision was news about the market as a whole,
such as a lower cost of capital as foreign investors arrive (Henry
2000), the 18 stocks outside the index should rise too, and the rise
should last. We fixed three tests before running them: the gap between
the constituents and the other stocks and the slope on the FIF among the
constituents, both over days 0 and +1, and whether the index kept its
gain over the next nine sessions, days +2 to +10.

### 5.1 Constituents against the rest

Section 4.3 judged the gap and the slope with standard errors that treat
the stocks as independent. On one date they are not, and a test that
assumes less compares each with the same regression on 199 earlier
windows of the same length (Cohn, Johnson, Liu and Wardlaw 2026). The
regressions use raw returns, since both groups share one market:

``` r

demand <- data.frame(firm = x$firms$firm, msci = as.integer(x$firms$msci), fif = x$firms$fif)
in_msci <- r$firm %in% demand$firm[demand$msci == 1]
pressure <- rbind(
  es_cross_section_days(r, ret ~ msci,
    event_date = "2018-06-21", data = demand[c("firm", "msci")], window = c(0, 1)
  )$coef,
  es_cross_section_days(r[in_msci, ], ret ~ fif,
    event_date = "2018-06-21", data = demand[c("firm", "fif")], window = c(0, 1)
  )$coef,
  es_cross_section_days(r, ret ~ msci,
    event_date = "2018-06-21", data = demand[c("firm", "msci")], window = c(2, 10)
  )$coef
)
pressure$window <- rep(c("0 to +1", "0 to +1", "+2 to +10"), each = 2)
pressure[c("window", "term", "event_coef", "estimate", "conf_low", "conf_high", "p_value")]
#> # A tibble: 6 × 7
#>   window    term        event_coef estimate  conf_low conf_high p_value
#>   <chr>     <chr>            <dbl>    <dbl>     <dbl>     <dbl>   <dbl>
#> 1 0 to +1   (Intercept)   0.0137    0.0135  -0.00577     0.0327   0.17 
#> 2 0 to +1   msci          0.00771   0.00599 -0.0109      0.0229   0.47 
#> 3 0 to +1   (Intercept)   0.0406    0.0383  -0.000377    0.0770   0.06 
#> 4 0 to +1   fif          -0.0470   -0.0462  -0.132       0.0395   0.2  
#> 5 +2 to +10 (Intercept)  -0.0207   -0.0220  -0.0638      0.0198   0.265
#> 6 +2 to +10 msci         -0.000102 -0.00831 -0.0400      0.0234   0.6
```

Over days 0 and +1 the 18 stocks outside the index rose 1.4% on average
and the constituents 0.8 points more. Net of the average gap in the
placebo windows, the constituents’ advantage is 0.6 points (placebo p =
0.47), with a 95% interval from -1.1 to 2.3 points. Among the
constituents the slope on the FIF has the wrong sign: a stock with an
FIF of 0.49 did 1.6 points worse than one with 0.15, net of the placebo
mean (placebo p = 0.20).

The slope also has a predicted value. If the constituents’ whole gain of
2.1% came from index demand, each stock’s gain would be proportional to
its FIF, and the slope would be the mean gain over the mean FIF of 0.41,
or 5.2 points per unit of FIF. The placebo interval of the slope, from
-13.2 to 3.9, excludes it. If only their gain over the other stocks came
from demand, the slope would be 1.9, which the interval includes. Over
days +2 to +10 the two groups fell by about the same amount, the
constituents 0.8 points more net of the placebo mean (p = 0.60).

### 5.2 Did the gain last

The index’s abnormal returns against the S&P 500 and Brent in section
4.2 cover the estimation window as well. Every run of two or nine
sessions in it is a placebo for the event windows, leaving out the runs
that touch FTSE’s event window, which the estimation drops. The rank of
the event among them is the test:

``` r

idx <- es_ar(fits_m[[2]], estimation = TRUE)
idx <- idx[grepl("06-21", idx$event_id), ]
idx <- idx[order(idx$date), ]
base_ar <- idx$ar[idx$window == "estimation"]
after <- idx[idx$window == "event", ]
spans <- list("0 to +1" = 0:1, "+2 to +10" = 2:10, "0 to +10" = 0:10)
lasting <- do.call(rbind, lapply(names(spans), function(s) {
  placebo <- rowSums(stats::embed(base_ar, length(spans[[s]])))
  placebo <- placebo[!is.na(placebo)]
  car_s <- sum(after$ar[after$event_time %in% spans[[s]]])
  as_far <- sum(abs(placebo - mean(placebo)) >= abs(car_s - mean(placebo)))
  data.frame(
    window = s, car = car_s, placebo_runs = length(placebo), as_far,
    p_placebo = (1 + as_far) / (length(placebo) + 1)
  )
}))
lasting
#>      window          car placebo_runs as_far p_placebo
#> 1   0 to +1  0.021175513          217     15 0.0733945
#> 2 +2 to +10 -0.031103209          203     37 0.1862745
#> 3  0 to +10 -0.009927695          199    157 0.7900000
```

The rise of days 0 and +1 is unusual for the index but not rare: 15 of
the 217 two-session runs of the year before were as far from their mean
(placebo p = 0.07). The index then lost 3.1% against its benchmark over
the next nine sessions (p = 0.19). That fall is not unusual on its own,
but by day +10 the index stood 1.0% below where it was before day 0 (p =
0.79). Neither account of section 1 predicts a gain that is gone within
two weeks, nearly a year before the first index fund had to buy. A lower
cost of capital should last, and so should a premium for demand still to
come.

Index demand does not explain the reaction. The stocks the funds would
buy did not gain clearly more than those they would not, their gain did
not rise with how much the funds would buy, and the data reject the view
that the constituents’ whole gain was demand. This null is a finding
about the event: on 21 and 24 June 2018 the market did not price the
inclusion stock by stock. It does not prove that demand played no part,
since the interval for the gap still allows a premium of up to 2.3
points. What remains is a market-wide rise that did not last and is hard
to tell from the index’s ordinary moves. Three kinds of data would
settle it: prices through the inclusion dates of 2019, to see whether
the constituents rose when the funds bought and fell after, foreign
holdings by stock, to see who bought in June 2018, and trading volume,
to scale each stock’s expected demand by how much of it the market could
absorb.

## 6. Robustness

The clean calendar matters most for the days before the event. With
Yahoo’s filled Eid days, day -2 to day -6 are the closed days from 13 to
19 June, so a pre-event window of ten days covers only five sessions,
and the estimation window holds days of zero returns as well:

``` r

filled <- es_data(x$returns[abs(x$returns$ret) <= 0.15, ], ev[ev$event == "MSCI", ],
  market_data = raw, market = "saudi", event_date = "announced",
  exchange = "XSAU", event_window = c(-10, 10), quiet = TRUE
)
#> Warning in es_data(x$returns[abs(x$returns$ret) <= 0.15, ], ev[ev$event == : The trading calendar has a market return of exactly 0 on 27 of 410 dates (e.g. `2017-04-04`, `2017-05-02`, `2017-06-25` (+24 more)), the usual sign of holidays filled with the last close.
#> i Fix: Drop the filled-in rows from the market data, or pass a checked `calendar =`.
clean <- es_data(r, ev[ev$event == "MSCI", ],
  market_data = mkt, market = "saudi", event_date = "announced",
  exchange = "XSAU", event_window = c(-10, 10), quiet = TRUE
)
cmp <- es_compare(list(Filled = es_fit(filled, "market"), Clean = es_fit(clean, "market")),
  test = c("t", "kp"), windows = list(c(-10, -1), c(0, 1), c(2, 10))
)
es_table(cmp)
#>  Model  Window   N  CAAR (%) Median (%) % positive t    KP t
#>  Filled (-10,-1) 49 0.220    0.398      57.1       0.45 0.36
#>  Filled (0,1)    49 0.032    0.039      51.0       0.15 0.36
#>  Filled (2,10)   49 0.325    0.778      63.3       0.45 1.15
#>  Clean  (-10,-1) 49 0.532    0.651      55.1       0.92 0.61
#>  Clean  (0,1)    49 0.093    0.138      55.1       0.43 0.60
#>  Clean  (2,10)   49 0.297    0.580      59.2       0.41 1.10
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
warns about the filled calendar, which puts 11 closed days into Al Rajhi
Bank’s estimation window. The pre-event CAAR halves and the rest moves
by a few hundredths of a percent. None of it is significant either way.
The market-level result depends more on the window than on the calendar:
the reaction of the index is spread over Thursday and Sunday, and a test
of day 0 alone finds little.

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the headline, the index’s CAR over days 0 and +1 of MSCI’s
decision against the aligned S&P 500 and Brent, under the standard
alternatives. The baseline is Patell’s test, which divides the CAR by
the index’s own estimation-window standard deviation, as the p-value of
section 4.2 does. With one series and one event there is no
cross-section of CARs, so the t, BMP, KP and generalized rank tests, the
bootstrap,
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
and the minimum detectable effect have nothing to work on and the
battery leaves them out:

``` r

dm_msci <- es_data(market, mev[mev$event == "MSCI", ],
  market_data = mkt, factors = c(spx = "spx", brent = "brent"),
  event_date = "announced", exchange = "XSAU", event_window = c(-10, 10), quiet = TRUE
)
rob <- es_robustness(dm_msci,
  model = global, models = list("mean", global), test = "patell", window = c(0, 1),
  n_sims = 100, seed = 1, quiet = TRUE
)
rob
#> <es_robustness> baseline CAAR(0,1) = 0.0208 (global, patell test, p = 0.083), 1 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      3     3/3       0/3        
#>  models     2     2/2       0/2        
#>  windows    5     3/5       0/5        
#>  estimation 9     9/9       3/9        
#>  placebo    3     3/3       0/3        
#>   Skipped bootstrap: the bootstrap needs at least 3 events, and the sample has 1.
#>   Skipped diagnose: es_diagnose() needs at least 3 events with a defined CAR; there are 1.
#>   Skipped mde: es_mde() needs at least 3 events with a CAR.
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob) +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(y = "CAR(0, +1) of the index", title = "The index's reaction to MSCI's decision across specifications")
```

**The index's reaction to MSCI's decision across specifications**  
Dashed line: baseline estimate

The size of the rise hardly depends on the benchmark or the estimation
window. The constant mean also gives 2.1%, and the nine estimation
windows give 1.9% to 2.1%. The p-value moves more. It falls below 5%
with every 120-day estimation window and stays above it with 60 or 240
days. The windows repeat what the figure of section 4.2 shows. Day 0
alone and days -1 to +1 are small, and the longer windows are negative
because they take in the fall before day 0 and the give-back after. The
placebo asks how often the index has a standardized two-day CAR at least
this far from zero on dates with no MSCI news. On 100 random dates of
the same series the empirical p-value is 0.06, close to the baseline’s
0.08. The placebo agrees with the normal approximation: the rise is
unusual for the index but falls short of 5%.

## 7. What the evidence says

MSCI’s decision was followed by a small rise that did not last. Over
Thursday and Sunday the index of constituents rose 2.1% beyond what
world stocks and oil explain (p = 0.08), 100 placebo dates give p =
0.06, and only a 120-day estimation window brings the p-value below 5%.
By day +10 the index stood 1.0% below where it was before day 0.

Index demand does not explain the rise. The 18 stocks MSCI would not add
rose 1.4%, the constituents’ advantage net of the placebo mean was 0.6
points (placebo p = 0.47), and a larger FIF went with a smaller gain. A
lower cost of capital fits a market-wide rise but not one that is gone
in two weeks. The verdict on demand is a null, not proof, since the
interval for the gap still allows a premium of up to 2.3 points.

The constituents and their FIFs had been public since February, so by
June the news was the decision, not which stocks the funds would buy.
Most of the reaction came on the Sunday that also priced the OPEC
agreement of 22 June, which the benchmark captures only through Brent.
The index fell about 4% before the decision and gave back its gain
after, so the answer depends on the window. The test rests on one
series, built from Yahoo prices of 31 constituents.

Prices through the inclusion dates of 2019 would show whether the
constituents rose when the funds bought. Foreign holdings by stock would
show who bought in June 2018, and the Tadawul All Share Index from a
data vendor would replace the built index.

## 8. Notes for your own study

- Weekends. Tadawul traded Saturday to Wednesday until 26 June 2013 and
  Sunday to Thursday since 30 June 2013. Other markets changed too (the
  United Arab Emirates in 2022). Tabulate weekdays by year before
  trusting any vendor’s history, and do not use Yahoo’s Tadawul dates
  before July 2013.
- Holidays. Yahoo fills Tadawul’s holidays with the last price. Let
  [`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
  find them, and drop days on which the whole market is unchanged.
- Global benchmarks. A New York or London return reaches Riyadh in the
  next Saudi session: Sunday prices Thursday and Friday, Monday prices
  nothing. Compound global returns onto the Saudi calendar before using
  them as regressors, as `on_tadawul()` does.
  [`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md)
  handles markets that share a weekend but not one that does not.
- Hours and Eid. Session times have changed over the years, and Eid
  closures last a week or more. Pass `after_close` with each event’s own
  close when an announcement falls near it.
- Mechanism. Index demand predicts a gain concentrated in the stocks the
  funds will buy, in proportion to how much they buy, that lasts until
  they buy. Test all three, the cross-section against placebo windows of
  earlier days, before calling a market-wide rise price pressure.
- The index. For published work use the Tadawul All Share Index or the
  MSCI Saudi Arabia Index from a data vendor rather than an index built
  from Yahoo prices.

## References

Al Jazeera (2018, June 22). OPEC reaches deal to raise oil output.

Bekaert, G., & Harvey, C. R. (2000). Foreign speculators and emerging
equity markets. *Journal of Finance*, 55(2), 565-613.
<https://doi.org/10.1111/0022-1082.00220>

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.
<https://doi.org/10.1016/0304-405X(91)90032-F>

Cohn, J. B., Johnson, T. L., Liu, Z., & Wardlaw, M. I. (2026). Past is
prologue: Inference from the cross section of returns around an event.
*Journal of Financial Economics*, 180, 104278.
<https://doi.org/10.1016/j.jfineco.2026.104278>

Harris, L., & Gurel, E. (1986). Price and volume effects associated with
changes in the S&P 500 list: New evidence for the existence of price
pressures. *Journal of Finance*, 41(4), 815-829.
<https://doi.org/10.1111/j.1540-6261.1986.tb04550.x>

Henry, P. B. (2000). Stock market liberalization, economic reform, and
emerging market equity prices. *Journal of Finance*, 55(2), 529-564.
<https://doi.org/10.1111/0022-1082.00219>

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025. <https://doi.org/10.1093/rfs/hhq072>

MSCI (2018a). Consultation on a market reclassification proposal for the
MSCI Saudi Arabia Index. February 2018.
<https://www-cdn.msci.com/documents/1296102/1330218/Saudi_Consultation_Feb18.pdf>

MSCI (2018b). MSCI to announce 2018 market classification review. Press
release, 13 June 2018.

MSCI (2018c). Results of MSCI 2018 market classification review. Press
release, 20 June 2018.

Shleifer, A. (1986). Do demand curves for stocks slope down? *Journal of
Finance*, 41(3), 579-590.
<https://doi.org/10.1111/j.1540-6261.1986.tb04518.x>

Tadawul (2013). The change of Tadawul official trading days. Notice of
25 June 2013, reprinted by Mondo Visione.

Tadawul (2018). Announcement regarding Eid Al-Fiter holiday for the
Saudi Stock Exchange. Notice of 7 June 2018, reprinted by Mondo Visione.

TradeArabia (2011, August 6). Saudi shares fall 5.2pc to 5-month low.
