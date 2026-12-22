# Turkey event study: the lira crash and US steel tariffs of 10 August 2018

**Abstract.** On Friday 10 August 2018, while Borsa Istanbul was open,
President Trump announced a doubling of US tariffs on Turkish steel and
aluminium, and the lira had its worst two days of the year. With free
Yahoo Finance prices for 25 large Turkish stocks and the daily dollar
rates of the Central Bank of the Republic of Turkey (CBRT), the stocks
reacted in three ways for three reasons. Against a BIST 100 market model
in lira, banks lost 10.3% over Friday and Monday (Kolari-Pynnonen t =
-4.6), domestic firms lost 4.1% and exporters gained 3.4%. Each stock’s
lira exposure, estimated before the event, accounts for all of the
domestic firms’ loss and half of the exporters’ gain, but none of the
banks’ loss. On the eight earlier days the lira fell by more than 2%,
the banks’ abnormal returns averaged about zero, and their largest loss
came on the day the new finance minister was named. The banks’ loss
looks like a sovereign and funding shock rather than a currency one, and
none of 199 earlier pairs of days shows a bank gap as large. In dollars
the lira’s 21.5% fall moves the level of every abnormal return but
hardly the gaps between groups. The page also shows that Yahoo’s daily
`TRY=X` rate has no move on summer Fridays and runs a day late in
winter, which decides any day 0 test in dollars.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
pct <- function(x, digits = 1) paste0(formatC(100 * x, format = "f", digits = digits), "%")
```

## 1. The event

In the summer of 2018 Turkey and the United States were in a dispute
over Andrew Brunson, an American pastor held in Turkey on terrorism
charges, and each side had sanctioned officials of the other (Al Jazeera
2018a). The lira had been falling all year. On Friday 10 August, at
15:22 Istanbul time, the finance minister Berat Albayrak began to
present a “New Economic Model” at Dolmabahçe in Istanbul. The dollar
cost 6.13 lira when he began and 6.59 when he finished, around 16:30
(Bianet 2018). During his speech President Trump posted that he had
authorized a doubling of tariffs on Turkish steel and aluminium, to 50%
and 20%. The American Presidency Project (2018) lists the post at 12:47
without a time zone. News reports called it an early morning post in
Washington (VOA News 2018), which fits 12:47 UTC, or 15:47 in Istanbul.
A proclamation signed the same day set a 50% duty on Turkish steel from
13 August (Proclamation 9772, 2018).

Continuous trading on Borsa Istanbul ran until 18:00, so the post came
more than two hours before the close and Friday is day 0. Monday 13
August is day +1. Early that Monday the lira touched 7.24 per dollar in
Asian trading, and the central bank promised banks “all the liquidity”
they needed (Al Jazeera 2018b). A week later the Borsa closed for Kurban
Bayrami. It traded only a half day on Monday 20 August, until 12:40, the
only session of that week (Dunya 2018).

A falling currency raises the home-currency value of foreign revenue and
the home-currency cost of foreign debt. The exposure literature measures
the net effect as the slope of a firm’s return on the currency’s return
(Adler and Dumas 1984, Jorion 1990, Dominguez and Tesar 2006). Arbaa and
Varon (2019) study the same Friday from outside Turkey: the largest
listed banks of nine European countries lost 2.0% over two days. This
case asks which Turkish firms the news hurt, and shows that the answer
depends on the currency an investor counts in.

## 2. Data and how to rebuild it

The script `data-raw/case_turkey-lira-crisis-2018.R` downloads
everything and saves the file this article reads. No source needs an
account:

- Daily adjusted closes of 25 large Borsa Istanbul stocks and the BIST
  100 from Yahoo Finance, through `es_source_yahoo(exchange = "XIST")`,
  which adds the suffix `.IS` and fetches the profile’s index.
- The dollar-lira rate from two sources, because FRED has no daily lira
  series. One is Yahoo’s `TRY=X` through quantmod. The other is the
  indicative rates of the Central Bank of the Republic of Turkey (CBRT),
  one XML file per business day at
  `https://www.tcmb.gov.tr/kurlar/YYYYMM/DDMMYYYY.xml`. The CBRT
  publishes them at 15:30 Istanbul time (CBRT n.d.). The script averages
  the dollar’s buying and selling rates.

``` r

# Data for vignettes/articles/turkey-lira-crisis-2018.Rmd: Borsa Istanbul
# stocks around Friday 10 August 2018, when the lira fell and the US doubled
# its tariffs on Turkish steel and aluminium. Every source is free and needs
# no account:
#
# * Daily prices of 25 BIST stocks and the BIST 100 index from Yahoo
#   Finance through es_source_yahoo() (quantmod).
# * Two daily dollar-lira rates, since FRED has none: Yahoo's TRY=X through
#   quantmod, and the indicative rates the Central Bank of the Republic of
#   Turkey (CBRT) announces at 15:30 Istanbul time, one XML file per day at
#   https://www.tcmb.gov.tr/kurlar/YYYYMM/DDMMYYYY.xml
#
# Run from the package root:
#   Rscript data-raw/case_turkey-lira-crisis-2018.R
library(eventstudyfin)
cache <- es_cache_dir()
from <- as.Date("2017-06-01")
to <- as.Date("2018-09-30")
keep <- function(x) x[x$date >= from & x$date <= to, , drop = FALSE]

# Three groups by where the money comes from: banks, exporters that sell
# abroad or at dollar prices (cars, white goods, airlines, refining, steel,
# glass), and domestic firms that sell in Turkey in lira (retail, telecoms,
# real estate, car distribution, food)
firms <- data.frame(
  firm = c(
    "AKBNK", "GARAN", "ISCTR", "YKBNK", "HALKB", "VAKBN", "TSKB",
    "FROTO", "TOASO", "ARCLK", "VESTL", "THYAO", "PGSUS", "TUPRS", "EREGL", "KRDMD", "SISE",
    "BIMAS", "MGROS", "TTKOM", "TCELL", "EKGYO", "DOAS", "ULKER", "TTRAK"
  ),
  name = c(
    "Akbank", "Garanti BBVA", "Is Bankasi", "Yapi Kredi", "Halkbank", "VakifBank", "TSKB",
    "Ford Otosan", "Tofas", "Arcelik", "Vestel Elektronik", "Turkish Airlines", "Pegasus", "Tupras",
    "Eregli Demir Celik", "Kardemir", "Sisecam",
    "BIM", "Migros", "Turk Telekom", "Turkcell", "Emlak Konut", "Dogus Otomotiv", "Ulker", "Turk Traktor"
  ),
  group = rep(c("Bank", "Exporter", "Domestic"), c(7, 10, 8))
)

gently <- function(symbol, from, to) {
  Sys.sleep(1) # one request a second keeps Yahoo from throttling
  p <- quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to, auto.assign = FALSE)
  data.frame(date = as.Date(zoo::index(p)), adjusted = as.numeric(quantmod::Ad(p)))
}
ev <- data.frame(firm = firms$firm, event_date = as.Date("2018-08-10"))
got <- es_source_yahoo(exchange = "XIST", get = gently, cache = cache)$fetch(events = ev)
returns <- keep(got$returns)
bist100 <- keep(stats::setNames(got$market_data, c("date", "bist100")))
rownames(returns) <- NULL

# Yahoo quotes lira per dollar. The open and high are kept to show when
# each daily bar was quoted.
y <- quantmod::getSymbols("TRY=X", src = "yahoo", from = from, to = to, auto.assign = FALSE)
yahoo_fx <- stats::na.omit(data.frame(
  date = as.Date(zoo::index(y)), open = as.numeric(quantmod::Op(y)),
  high = as.numeric(quantmod::Hi(y)), usdtry = as.numeric(quantmod::Cl(y))
))

# CBRT: one file per business day, none on weekends and holidays. The
# dollar's buying and selling rates are averaged.
cbrt_day <- function(d) {
  f <- file.path(cache, "cbrt", format(d, "%Y%m%d.xml"))
  if (!file.exists(f)) {
    dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    url <- sprintf("https://www.tcmb.gov.tr/kurlar/%s/%s.xml", format(d, "%Y%m"), format(d, "%d%m%Y"))
    # the server sometimes stalls, so a failure other than 404 is retried
    for (i in 1:3) {
      Sys.sleep(0.5 + 5 * (i > 1))
      got <- tryCatch(utils::download.file(url, f, quiet = TRUE), error = conditionMessage, warning = conditionMessage)
      if (identical(got, 0L) || grepl("404", got)) break
    }
    if (!identical(got, 0L)) {
      unlink(f)
      if (!grepl("404", got)) stop("CBRT download failed for ", d, ": ", got)
      writeLines("", f) # no rates that day (holiday)
    }
  }
  x <- paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "")
  usd <- regmatches(x, regexpr('Kod="USD".*?</Currency>', x, perl = TRUE))
  rate <- function(tag) as.numeric(sub(sprintf(".*<%s>([0-9.]+)</%s>.*", tag, tag), "\\1", usd))
  if (!length(usd)) NULL else data.frame(date = d, usdtry = (rate("ForexBuying") + rate("ForexSelling")) / 2)
}
days <- seq(from, to, by = "day")
cbrt_fx <- do.call(rbind, lapply(days[as.POSIXlt(days)$wday %in% 1:5], cbrt_day))

saveRDS(
  list(
    firms = firms, returns = returns, bist100 = bist100, yahoo_fx = yahoo_fx, cbrt_fx = cbrt_fx
  ),
  "vignettes/articles/data/turkey-lira-crisis-2018.rds",
  compress = "xz"
)
```

The stocks fall into three groups by where their revenue comes from:
banks, exporters that sell abroad or at dollar prices, and domestic
firms that sell in Turkey in lira.

``` r

x <- readRDS("data/turkey-lira-crisis-2018.rds")
split(x$firms$name, x$firms$group)
#> $Bank
#> [1] "Akbank"       "Garanti BBVA" "Is Bankasi"   "Yapi Kredi"   "Halkbank"    
#> [6] "VakifBank"    "TSKB"        
#> 
#> $Domestic
#> [1] "BIM"            "Migros"         "Turk Telekom"   "Turkcell"      
#> [5] "Emlak Konut"    "Dogus Otomotiv" "Ulker"          "Turk Traktor"  
#> 
#> $Exporter
#>  [1] "Ford Otosan"        "Tofas"              "Arcelik"           
#>  [4] "Vestel Elektronik"  "Turkish Airlines"   "Pegasus"           
#>  [7] "Tupras"             "Eregli Demir Celik" "Kardemir"          
#> [10] "Sisecam"
```

The labels are a judgment. Section 5.1 checks them against how each
stock moved with the lira before the event. Two exporters, Eregli and
Kardemir, make steel, the product the new US duty hit.

## 3. What makes Borsa Istanbul different

``` r

es_exchange("XIST")
#> <es_exchange> XIST (BIST): Borsa Istanbul
#>   TR, TRY, Europe/Istanbul, 10:00-18:05 local
#>   Settlement T+2; price limit 10%
#>   Index: BIST 100
#>   Yahoo: index XU100.IS, suffix ".IS"
```

The hours are today’s. In 2018 continuous trading also ended at 18:00, a
schedule in force since November 2016 (see the profile’s notes), so a
15:47 announcement is a day 0 announcement. The flat 10% price limit
dates from March 2020. The notes give the wider tiered limits of the
years before, 15% or 20% by market segment. The largest move in the
sample on day 0 or day +1 was 14.7%. Settlement is T+2 business days, so
the trades of 20 August settled on 28 August, after the holiday (Dunya
2018).

Yahoo fills the days the Borsa was closed with the last price. The
calendar
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
uses is the set of days with an index return, so a stock return on any
other day is either a filled holiday or a day Yahoo’s index lacks:

``` r

open <- x$bist100$date
off <- x$returns[!x$returns$date %in% open, ]
round(tapply(off$ret == 0, off$date, mean), 2)
#> 2017-06-26 2017-06-27 2017-08-30 2017-09-01 2017-09-04 2017-12-25 2018-01-01 
#>       1.00       1.00       1.00       1.00       1.00       0.04       1.00 
#> 2018-04-23 2018-05-01 2018-06-15 2018-08-21 2018-08-22 2018-08-23 2018-08-24 
#>       1.00       1.00       1.00       1.00       1.00       1.00       1.00 
#> 2018-08-30 
#>       1.00
```

Every stock shows a zero return on the public holidays, including the
four days of Kurban Bayrami between days +6 and +7 and Victory Day on 30
August. Monday 25 December 2017 is different. The Borsa was open and the
stocks traded, but Yahoo’s BIST 100 has no value that day, so its return
on the 26th spans two sessions. Compounding each stock’s returns into
the next day with an index value handles both cases. A filled holiday
adds nothing, and on 26 December stock and index then cover the same two
days:

``` r

r <- x$returns
r$date <- open[findInterval(r$date - 1, open) + 1]
r <- aggregate(ret ~ firm + date, r, function(v) prod(1 + v) - 1)
```

The half-day session of 20 August stays in the sample as an ordinary
day. It is day +6, outside every window tested below.

## 4. The lira and its clock

[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)
turns a local return into a dollar return with the rates in a data frame
of `date`, `currency` and `rate`, quoted as dollars per lira. For each
date it takes the last rate dated on or before it. The result is only as
good as the time stamp on the rate. Converting a zero lira return gives
the lira’s own return to a dollar holder, on the Borsa calendar:

``` r

fx <- function(s) data.frame(date = s$date, currency = "TRY", rate = 1 / s$usdtry)
lira <- function(s) es_convert_currency(data.frame(date = open, lira = 0), fx(s), ret = "lira", currency = "TRY")$lira
mkt <- data.frame(x$bist100, cbrt = lira(x$cbrt_fx), yahoo = lira(x$yahoo_fx))
mkt[mkt$date >= as.Date("2018-08-08") & mkt$date <= as.Date("2018-08-17"), ]
#>           date      bist100         cbrt        yahoo
#> 288 2018-08-08  0.008453606 -0.003386271 -0.009372915
#> 289 2018-08-09  0.002177917 -0.021763068 -0.043786053
#> 290 2018-08-10 -0.023105470 -0.090945031  0.000000000
#> 291 2018-08-13 -0.023751929 -0.136762997 -0.201530202
#> 292 2018-08-14  0.007920456  0.050912643  0.090730858
#> 293 2018-08-15 -0.033780164  0.066896793  0.070154577
#> 294 2018-08-16 -0.034563487  0.058258450  0.018114841
#> 295 2018-08-17  0.018264235 -0.032726091  0.000000000
```

The two sources disagree about the day the lira fell. In Yahoo’s series
the lira did not move on Friday and lost 20.2% on Monday. In the CBRT’s
it lost 9.1% on Friday and 13.7% on Monday, as the figure below shows.
Yahoo’s rows show why:

``` r

wday <- function(d) {
  factor(
    c("Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat")[as.POSIXlt(d)$wday + 1],
    c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")
  )
}
y <- x$yahoo_fx
data.frame(y, day = wday(y$date))[y$date >= as.Date("2018-08-08") & y$date <= as.Date("2018-08-14"), ]
#>           date    open    high usdtry day
#> 311 2018-08-08 5.30501 5.49908 5.3089 Wed
#> 312 2018-08-09 5.55284 6.77575 5.5520 Thu
#> 313 2018-08-12 6.80061 7.07380 6.8178 Sun
#> 314 2018-08-13 6.95308 6.96300 6.9533 Mon
#> 315 2018-08-14 6.37300 6.56296 6.3749 Tue
```

The row dated Thursday 9 August has a high of 6.78, a level the lira
reached only on Friday afternoon. Yahoo starts each daily bar of `TRY=X`
at midnight London time, and quantmod dates the bar by the UTC date of
that start. In summer, when London is an hour ahead of UTC, this is the
day before, so the row dated Thursday holds Friday’s trading. Its close
is not Friday’s close either. On 99.7% of the rows the close is within
0.2% of the open, so it is a quote from the start of the bar, 02:00 or
03:00 in Istanbul. In summer a row therefore holds the rate a few hours
after the session it is dated with, and no row holds the rate after a
Friday session. In winter the same quote is dated by the London day and
holds the rate before the session, so every lira return comes one day
late. The correlations with the BIST 100, which falls when the lira
falls, show both patterns:

``` r

season <- ifelse(as.POSIXlt(as.POSIXct(paste(mkt$date, "12:00"), tz = "Europe/London"))$isdst == 1, "summer", "winter")
i <- seq_len(nrow(mkt))[-1]
round(sapply(split(i, season[i]), function(i) {
  c(
    yahoo_zero_on_fridays = mean(mkt$yahoo[i][wday(mkt$date[i]) == "Fri"] == 0),
    yahoo_same_day = cor(mkt$yahoo[i], mkt$bist100[i]),
    yahoo_day_before = cor(mkt$yahoo[i], mkt$bist100[i - 1]),
    cbrt_same_day = cor(mkt$cbrt[i], mkt$bist100[i]),
    cbrt_day_before = cor(mkt$cbrt[i], mkt$bist100[i - 1])
  )
}), 2)
#>                       summer winter
#> yahoo_zero_on_fridays   0.98   0.00
#> yahoo_same_day          0.24  -0.17
#> yahoo_day_before        0.03   0.44
#> cbrt_same_day           0.15   0.05
#> cbrt_day_before         0.15   0.35
```

The CBRT’s rate has a documented time but an early one. Its Friday rate,
5.94, is below the 6.13 that Bianet reported at 15:22, so it reflects
quotes from earlier in the day, and a CBRT return moves with the
previous session’s index return at least as much as with its own. The
CBRT also publishes nothing on the half days before a holiday, when the
Borsa trades. Neither source gives the rate at the Borsa close, and day
0 in dollars depends on which one you pick. Over days 0 and +1 the two
agree more closely, a loss of 21.5% with the CBRT and 20.2% with Yahoo.
The rest of the article uses the CBRT rates, whose dates do not change
with the season.

``` r

aug <- mkt[format(mkt$date, "%Y-%m") == "2018-08", ]
aug <- data.frame(
  day = format(aug$date, "%d"), lira = c(aug$cbrt, aug$yahoo),
  source = rep(c("CBRT, 15:30", "Yahoo TRY=X"), each = nrow(aug))
)
ggplot(aug, aes(day, 100 * lira, fill = source)) +
  geom_col(position = "dodge") +
  scale_fill_grey(start = 0.2, end = 0.65) +
  labs(x = "Borsa Istanbul trading day, August 2018", y = "Lira return in dollars (%)", fill = NULL)
```

## 5. The event study

Before any model, the raw prices. Each series below is set to 100 at the
close of Thursday 9 August, and the lira is the CBRT’s rate:

``` r

lv <- mkt[mkt$date >= as.Date("2018-07-16") & mkt$date <= as.Date("2018-09-14"), ]
lvl <- function(ret, series) {
  p <- cumprod(1 + ret)
  data.frame(date = lv$date, series, value = 100 * p / p[lv$date == as.Date("2018-08-09")])
}
lev <- rbind(
  lvl(lv$bist100, "BIST 100 in lira"),
  lvl((1 + lv$bist100) * (1 + lv$cbrt) - 1, "BIST 100 in dollars"),
  lvl(lv$cbrt, "Lira in dollars")
)
ggplot(lev, aes(date, value, colour = series)) +
  geom_hline(yintercept = 100, colour = "grey80") +
  geom_vline(xintercept = as.Date("2018-08-09") + 0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  scale_colour_manual(values = c("#9e2a2b", "#1d5f99", "#d08c60")) +
  labs(
    x = NULL, y = "Close of 9 August 2018 = 100", colour = NULL,
    title = "The BIST 100 and the lira around 10 August 2018"
  ) +
  theme(legend.position = "bottom")
```

**The BIST 100 and the lira around 10 August 2018**  

By the close of Monday 13 August the BIST 100 had lost 4.6% in lira and
25.2% in dollars. The lira had lost 21.5% against the dollar since
Thursday, after a loss of 10.4% from 16 July to 9 August. It regained
part of the loss that week, while the index fell further, to 90 on 16
August. In dollars the index was still 13.2% below its level of 9 August
in mid September.

### 5.1 Day 0 and the groups

[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
reads the time of the post on the exchange’s clock and keeps day 0 on
Friday, because 15:47 is before the close:

``` r

ev <- data.frame(
  firm = x$firms$firm, group = x$firms$group,
  announced = as.POSIXct("2018-08-10 15:47", tz = "Europe/Istanbul")
)
d <- es_data(r, ev,
  market_data = mkt, market = "bist100", factors = c(lira = "cbrt"),
  event_date = "announced", exchange = "XIST"
)
#> Announcements at or after the close (XIST 18:05 Europe/Istanbul) move to the next trading day. These are today's hours, so pass `after_close` where your sample had others (half-day sessions, Ramadan hours, a changed close).
table(d$events$trading_date)
#> 
#> 2018-08-10 
#>         25
```

Before the event, the groups moved with the lira only partly as their
labels suggest. The exposure model of Jorion (1990) adds the lira’s
dollar return to the market model, estimated on the same 240 days before
the event:

``` r

exposure <- es_linear_model("exposure", regressors = c("market", "lira"), label = "BIST 100 and lira")
p <- merge(es_fit(d, exposure)$params, d$events[c("event_id", "group")])
aggregate(cbind(beta_market, beta_lira) ~ group, p, function(b) round(mean(b), 2))
#>      group beta_market beta_lira
#> 1     Bank        1.32      0.03
#> 2 Domestic        0.73      0.20
#> 3 Exporter        1.05     -0.09
```

A negative lira beta means a stock did better than its market beta
predicts on days the lira fell. The exporters have the negative mean (8
of 10 are negative) and the domestic firms the positive one (7 of 8).
The banks show no exposure beyond what their market beta, the highest of
the three groups, already holds. The labels separate exporters from
domestic firms before the event, but nothing in the bank estimates
foretold the banks’ losses.

### 5.2 In lira

``` r

fit <- es_fit(d, "market")
k <- es_car(fit, c(0, 1))
caar <- function(f, w = c(0, 1)) with(es_car(f, w), round(100 * tapply(car, group, mean), 1))
es_table(es_split(fit, by = "group", test = c("t", "bmp", "kp"), window = list(c(0, 0), c(1, 1), c(0, 1))))
#>  Group    Window N  CAAR (%) Median (%) % positive t        BMP t    KP t    
#>  Bank     (0,0)   7 -3.091   -2.731     0.0        -5.44*** -5.47*** -3.18** 
#>  Bank     (1,1)   7 -7.229   -7.575     0.0        -7.37*** -7.03*** -4.09***
#>  Bank     (0,1)   7 -10.320  -10.046    0.0        -9.49*** -7.98*** -4.64***
#>  Domestic (0,0)   8 -1.799   -2.013     25.0       -2.15*   -2.16*   -1.92*  
#>  Domestic (1,1)   8 -2.303   -1.914     37.5       -1.27    -1.32    -1.17   
#>  Domestic (0,1)   8 -4.102   -4.032     25.0       -1.75    -1.80    -1.60   
#>  Exporter (0,0)  10 1.185    -0.256     50.0       1.10     1.33     1.18    
#>  Exporter (1,1)  10 2.211    0.540      60.0       1.44     1.54     1.36    
#>  Exporter (0,1)  10 3.396    2.376      60.0       1.44     1.62     1.44    
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Banks lost 3.1% beyond their market beta on Friday and 7.2% on Monday,
significant with all three tests. The standardized test of Boehmer,
Musumeci and Poulsen (1991) allows for a higher variance on the event
day, and Kolari and Pynnonen (2010) correct it for the correlation that
a common event date induces. Domestic firms lost 4.1% over the two days,
significant at 10% on Friday only. Exporters gained 3.4%, not
significantly, and differed widely, from Tupras, up 19.4%, to Pegasus,
down 5.6%. Every stock’s two-day CAR, with each group’s mean as a black
bar:

``` r

set.seed(1)
k$name <- x$firms$name[match(k$firm, x$firms$firm)]
k$row <- as.integer(factor(k$group))
k$y <- k$row + runif(nrow(k), -0.2, 0.2)
means <- aggregate(car ~ row, k, mean)
ends <- do.call(rbind, lapply(split(k, k$row), function(g) g[c(which.min(g$car), which.max(g$car)), ]))
ends$hjust <- rep(c(1.15, -0.15), length.out = nrow(ends))
ggplot(k, aes(100 * car, y)) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_point(aes(colour = group), alpha = 0.7, size = 2) +
  geom_segment(data = means, aes(xend = 100 * car, y = row - 0.3, yend = row + 0.3), linewidth = 1.2) +
  geom_text(data = ends, aes(label = name, hjust = hjust), size = 3, colour = "grey30") +
  scale_y_continuous(breaks = 1:3, labels = levels(factor(k$group)), expand = expansion(add = 0.5)) +
  scale_x_continuous(expand = expansion(mult = 0.25)) +
  scale_colour_discrete(guide = "none") +
  labs(
    x = "CAR over Friday 10 and Monday 13 August 2018, BIST 100 market model (%)", y = NULL,
    title = "Two-day abnormal returns in lira of each stock, by group"
  )
```

**Two-day abnormal returns in lira of each stock, by group**  

### 5.3 In dollars

``` r

usd <- es_convert_currency(r, fx(x$cbrt_fx), currency = "TRY", firm = "firm")
mkt_usd <- es_convert_currency(mkt, fx(x$cbrt_fx), ret = "bist100", currency = "TRY")
d_usd <- es_data(usd, ev,
  market_data = mkt_usd, market = "bist100", event_date = "announced",
  exchange = "XIST", quiet = TRUE
)
fit_usd <- es_fit(d_usd, "mean")
fit_usd_market <- es_fit(d_usd, "market")
rbind(
  "lira, BIST 100 in lira" = caar(fit),
  "dollars, BIST 100 in dollars" = caar(fit_usd_market),
  "dollars, constant mean" = caar(fit_usd)
)
#>                               Bank Domestic Exporter
#> lira, BIST 100 in lira       -10.3     -4.1      3.4
#> dollars, BIST 100 in dollars  -4.6     -5.4      2.9
#> dollars, constant mean       -36.9    -29.2    -23.8
```

The three rows answer three questions. The first is a local investor’s.
The second measures each stock against the BIST 100, both in dollars. A
stock’s abnormal return then differs from its lira one by about (1 -
beta) times the lira’s return, and with the lira down 21.5% that
matters. Banks, with an average dollar beta of 1.21, lose less than in
lira, and domestic firms, at 0.90, lose more. The third row is the view
of a dollar investor who compares each stock with its own average dollar
return, and here the lira swamps everything. In lira the exporters were
the winners of the two days. In dollars they lost almost a quarter of
their value, less than the others only because the others lost more.

The cross-section regresses each stock’s CAR over days 0 and +1 on its
group, with banks as the base and HC3 standard errors:

``` r

cs <- list(
  lira = es_cross_section(es_car(fit, c(0, 1)), car ~ group),
  dollars = es_cross_section(es_car(fit_usd, c(0, 1)), car ~ group)
)
es_table(cs)
#>  Term          lira      dollars  
#>  (Intercept)   -0.103*** -0.369***
#>                (-8.78)   (-37.07) 
#>  groupDomestic 0.062**   0.077*** 
#>                (2.25)    (3.04)   
#>  groupExporter 0.137***  0.131*** 
#>                (4.98)    (4.69)   
#>  N             25        25       
#>  R-squared     0.480     0.454    
#> Dependent variable: CAR. Values in parentheses: t statistics. Standard errors: HC3. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

``` r

cf <- do.call(rbind, lapply(names(cs), function(m) cbind(currency = m, cs[[m]]$coef)))
cf$term <- factor(cf$term, c("(Intercept)", "groupDomestic", "groupExporter"),
  c("Banks' mean", "Domestic minus banks", "Exporters minus banks")
)
cf$half <- qt(0.975, cf$df) * cf$std_error
ggplot(cf, aes(term, 100 * estimate, colour = currency)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_pointrange(aes(ymin = 100 * (estimate - half), ymax = 100 * (estimate + half)),
    position = position_dodge(width = 0.4)
  ) +
  scale_colour_manual(values = c(lira = "#9e2a2b", dollars = "#1d5f99"), breaks = c("lira", "dollars"),
    labels = c("Lira, market model", "Dollars, constant mean")
  ) +
  labs(
    x = NULL, y = "Coefficient, CAR(0, +1) (%)", colour = NULL,
    title = "The currency moves the level, not the gaps"
  )
```

**The currency moves the level, not the gaps**  

The intercept, the banks’ mean, moves from -10.3% in lira to -36.9% in
dollars. The gaps between groups barely move. Exporters beat banks by
13.7 points in lira and 13.1 in dollars, domestic firms by 6.2 and 7.7.
A currency shock adds about the same amount to every stock’s dollar
return, so it shifts the level and leaves the ranking. Which firms the
news hurt more has the same answer in both currencies. Whether exporters
were hurt at all does not.

``` r

path <- function(f, label) {
  a <- es_ar(f, c(-5, 10))
  a <- a[order(a$event_id, a$event_time), ]
  a$car <- ave(a$ar, a$event_id, FUN = cumsum)
  data.frame(aggregate(car ~ group + event_time, a, mean), view = label)
}
ggplot(
  rbind(path(fit, "Lira, market model"), path(fit_usd, "Dollars, constant mean")),
  aes(event_time, 100 * car, colour = group)
) +
  geom_hline(yintercept = 0, linewidth = 0.3) +
  geom_line() +
  geom_point(size = 1) +
  facet_wrap(~ factor(view, unique(view))) +
  labs(x = "Trading days relative to Friday 10 August 2018", y = "Average CAR (%)", colour = NULL)
```

## 6. Why the banks fell

The three groups lost for different reasons, and the lira exposure of
section 5.1 separates them. If a group’s abnormal return is a currency
effect, the exposure model, which already expects each stock to move
with the lira as it did before the event, should leave little of it.

### 6.1 How much of each loss is the lira

``` r

fit_exp <- es_fit(d, exposure)
rbind("BIST 100" = caar(fit), "BIST 100 and lira" = caar(fit_exp))
#>                    Bank Domestic Exporter
#> BIST 100          -10.3     -4.1      3.4
#> BIST 100 and lira  -9.7      0.3      1.5
es_table(es_split(fit_exp, by = "group", test = c("bmp", "kp"), window = list(c(0, 1))))
#>  Group    Window N  CAAR (%) Median (%) % positive BMP t    KP t    
#>  Bank     (0,1)   7 -9.706   -8.797     0.0        -7.50*** -4.36***
#>  Domestic (0,1)   8 0.329    -0.241     50.0       0.14     0.13    
#>  Exporter (0,1)  10 1.490    -1.796     40.0       0.83     0.73    
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

The answer differs by group. The domestic firms’ loss of 4.1 percent
becomes +0.3 percent: they fell by about what their lira exposure
predicted, and their loss is a currency effect. The exporters’ gain
shrinks from 3.4 to 1.5 percent, so the lira explains half of it. The
banks’ loss barely moves, from 10.3 to 9.7 percent. Their lira betas
were close to zero, and nothing in how they had moved with the currency
predicted these two days.

### 6.2 The banks on earlier lira shocks

The lira fell by more than 2% on several days in the year before. If the
banks lost on 10 and 13 August because the lira fell, they should have
lost on those days too. The abnormal returns of the estimation window
answer this, from the same market model:

``` r

shock <- mkt$date[abs(mkt$cbrt) > 0.02 & mkt$date < as.Date("2018-08-10")]
pre <- es_ar(fit, estimation = TRUE)
pre <- pre[pre$date %in% shock, ]
tab <- data.frame(lira = mkt$cbrt[match(shock, mkt$date)], tapply(pre$ar, list(pre$date, pre$group), mean))
round(100 * tab[tab$lira < 0, ], 2)
#>             lira  Bank Domestic Exporter
#> 2017-10-09 -2.48  0.68    -0.69    -1.02
#> 2018-05-23 -5.54  1.23    -0.33    -0.82
#> 2018-06-01 -2.43 -0.82    -1.07     1.45
#> 2018-06-13 -2.14  1.27    -0.34    -0.10
#> 2018-07-10 -3.71 -2.05    -1.14     0.89
#> 2018-08-02 -2.54 -0.38    -1.47     1.07
#> 2018-08-07 -2.22  0.72    -0.34    -1.01
#> 2018-08-09 -2.18 -1.21     0.17    -0.91
```

On these 8 days the banks’ abnormal return averaged -0.1 percent,
positive on 4 and negative on 4. On 23 May, the lira’s worst day before
August, they gained 1.2 percent. A falling lira was not by itself bad
news for Turkish bank shares. Their largest loss came on 10 July, the
first session after President Erdogan named Berat Albayrak, his
son-in-law, finance minister in the cabinet of the new presidential
system. The lira fell 3.7 percent and the banks lost 2.1 percent against
their beta.

What 10 July and 10 August share is news about the policy framework and
Turkey’s relations with its creditors, not the size of the currency
move. That points to a sovereign and funding channel. Turkish banks
financed a large part of their lending abroad in foreign currency, so a
crisis of confidence in Turkish policy raises their cost of rolling over
that debt. The fall of large European banks over the same two days
(Arbaa and Varon 2019) fits that reading. Two days cannot prove a
channel. A study of record would test it with each bank’s
foreign-currency wholesale funding from its financial statements, or
with the Turkish sovereign CDS spread as a second factor.

### 6.3 Banks against ordinary days

The tests of section 5 correct for correlation across stocks, but they
still compare the event with a model. A test that assumes less compares
the banks’ relative loss on 10 and 13 August with the same comparison on
every earlier pair of days.
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md)
regresses each two-day return on a bank dummy, on the event days and on
199 placebo windows before them, and ranks the event among them (Cohn,
Johnson, Liu and Wardlaw 2026):

``` r

is_bank <- data.frame(firm = x$firms$firm, bank = as.integer(x$firms$group == "Bank"))
cd <- es_cross_section_days(r, ret ~ bank, event_date = "2018-08-10", data = is_bank, window = c(0, 1))
cd
#> <es_cross_section_days> ret on 2018-08-10, window (0,1), 25 firms; OLS against 199 placebo windows
#>  term        effect   event    placebo_mean t     p_t    p_placebo sig
#>  (Intercept) -0.04142 -0.04121 0.00021      -2.23 0.027  0.025     ** 
#>  bank        -0.12278 -0.12575 -0.00298     -7.39 <0.001 0.005     ***
#>   95% intervals and p_placebo from the placebo slopes; t uses their standard deviation
```

The banks did 12.3 percentage points worse than the other stocks, net of
the average placebo gap, and 0 of the 199 placebo windows had a gap as
large in either direction (placebo p = 0.005).

## 7. Robustness

The dollar results depend on the rate’s clock for a single day, not for
two. With Yahoo’s rates instead of the CBRT’s, the constant-mean CAAR in
dollars by group is:

``` r

d_yahoo <- es_data(es_convert_currency(r, fx(x$yahoo_fx), currency = "TRY", firm = "firm"), ev,
  market_data = mkt_usd, market = "bist100", event_date = "announced",
  exchange = "XIST", quiet = TRUE
)
fit_yahoo <- es_fit(d_yahoo, "mean")
rbind(
  "CBRT, day 0" = caar(fit_usd, c(0, 0)), "Yahoo, day 0" = caar(fit_yahoo, c(0, 0)),
  "CBRT, days 0 and +1" = caar(fit_usd, c(0, 1)), "Yahoo, days 0 and +1" = caar(fit_yahoo, c(0, 1))
)
#>                       Bank Domestic Exporter
#> CBRT, day 0          -14.5    -12.2    -10.0
#> Yahoo, day 0          -5.9     -3.4     -1.0
#> CBRT, days 0 and +1  -36.9    -29.2    -23.8
#> Yahoo, days 0 and +1 -34.2    -26.7    -21.2
```

On day 0 Yahoo’s rates make the dollar losses look like the lira ones,
because its Friday has no currency move, and its Monday carries both
days. Over days 0 and +1 the two sources differ by two to three points
in every group, about the gap between their two-day lira returns, and
the ranking is the same.

Three other checks leave the lira results as they were. Without the two
steelmakers, whose product the new duty targeted, the exporters’ CAR
over days 0 and +1 is 4.8%. Over longer windows the ranking holds.
Through day +10, banks lost 8.1%, domestic firms 7.1%, and exporters
gained 5.0%, with the banks’ loss significant with the Kolari and
Pynnonen test. Over days -5 to -1 no group’s CAR exceeds 2.0% in
absolute value, so the news was not priced in advance.

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the headline, the seven banks’ CAAR over Friday and Monday in
lira against the BIST 100 market model, with the Kolari-Pynnonen test,
under every standard alternative. It takes the banks alone, because the
exporters moved the other way:

``` r

banks <- es_data(r, ev[ev$group == "Bank", ],
  market_data = mkt, market = "bist100", factors = c(lira = "cbrt"),
  event_date = "announced", exchange = "XIST", quiet = TRUE
)
rob <- es_robustness(banks, test = "kp", window = c(0, 1), n_sims = 100, seed = 1, quiet = TRUE)
rob
#> <es_robustness> baseline CAAR(0,1) = -0.1032 (market, kp test, p = 0.004), 7 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       7/7        
#>  models     4     4/4       4/4        
#>  windows    5     5/5       4/5        
#>  estimation 9     9/9       9/9        
#>  bootstrap  1     1/1       1/1        
#>  placebo    7     7/7       6/7        
#>   Diagnostics flag `correlation`, `event_variance`, `sample_size`, `event_dates`. Tests robust to them: `kp`, `grank`, `dutta`, `kp_overlap`, `pooled`, `fama_macbeth`
#>   Minimum detectable CAR(0,1): 0.0366 (power 80%, alpha 0.05)
#>   Skipped bootstrap: the wild bootstrap by date needs at least 5 event dates, and the sample has 1.
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob) +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(y = "CAAR(0, +1) of the seven banks", title = "The banks' loss in lira across specifications")
```

**The banks' loss in lira across specifications**  
Dashed line: baseline estimate

The bank loss survives every test, model and estimation window, and the
bootstrap. The constant mean, which counts the market’s own fall as
abnormal, makes it larger, a loss of 16.4%. The one window that loses
significance is (-5, +5). The banks regained 4.4% on days +2 to +5, and
the CAAR shrinks to -6.1% (p = 0.10). Every bank has the same event
date, so the wild bootstrap by date has a single cluster and is skipped,
and the placebo moves the seven banks together to each random date,
which keeps the correlation between them. Against those dates the KP
statistic has an empirical p-value of 0.01, the smallest that 100
samples allow. Of the placebo p-values only the generalized sign test’s
misses 5% (0.06), because banks that move together often all fall on the
same day. The diagnostics flag the shared date, the higher variance of
the event days and the small sample, and the KP test is robust to all
three.

## 8. What the evidence says

The news of 10 August hurt Turkish banks most. Against the BIST 100
market model in lira they lost 10.3% over Friday and Monday, domestic
firms lost 4.1% and exporters gained 3.4%, not significantly. The bank
loss holds under every test, model and estimation window. Against
placebo dates its Kolari and Pynnonen statistic has p = 0.01, and none
of the 199 earlier pairs of days shows a bank gap as large. In dollars
every group lost, but the gaps hardly moved.

The lira explains the domestic firms’ loss and half of the exporters’
gain, but not the banks’. With each stock’s lira exposure in the model
their loss moves only from 10.3 to 9.7 percent, and on the 8 earlier
days the lira fell by more than 2% their abnormal return averaged -0.1
percent. The evidence points away from a currency channel and towards a
sovereign and funding one, but only one earlier day, 10 July, and the
fall of European banks over the same two days support that reading.

The two days hold Albayrak’s speech, the tariff post and, on Monday, the
central bank’s promise of liquidity, and daily returns cannot tell them
apart. The seven banks share one date and move together. They regained
4.4% on days +2 to +5, and over days -5 to +5 the loss is no longer
significant. In dollars, neither rate source gives the lira at the Borsa
close, so a day 0 test depends on the source.

Each bank’s foreign-currency wholesale funding would show whether the
banks that borrowed most abroad lost most. The Turkish sovereign CDS
spread as a second factor would test the sovereign reading. A lira rate
taken at the Borsa close would settle day 0 in dollars.

## 9. Notes for your own study

- Find out when each exchange rate was quoted before you convert.
  [`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)
  uses the last rate dated on or before each day, so a rate quoted at
  15:30, or the next night, moves news between days. Yahoo’s `TRY=X`
  rows are midnight London quotes dated in UTC, so their timing even
  changes with British summer time. A two-day window is robust to that.
  A day 0 test is not.
- Put the returns on the exchange calendar first and convert second.
  Compounding a stock’s returns into the next session with an index
  value handles filled holidays and days the index file lacks.
- Choose the currency by the investor whose question you answer. A lira
  market model answers a local investor. A dollar investor who holds
  world stocks needs dollar returns against a dollar benchmark. Mixing a
  dollar stock return with a lira index return answers nobody.
- Labels such as exporter or bank are hypotheses about exposure.
  Estimate the exposure before the event, as in section 5.1, and report
  the groups where the label and the estimate disagree. An exposure
  model that leaves a group’s loss intact, as for the banks in section
  6, says the channel is something other than the factor you measured.
- Every stock here has the same event date, so abnormal returns are
  correlated across stocks. Report the Kolari and Pynnonen (2010)
  correction alongside the t test.
- For an event on 20 August 2018, pass `after_close` with the 12:40
  close, because
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  otherwise uses the profile’s 18:05.

## References

Adler, M., & Dumas, B. (1984). Exposure to currency risk: Definition and
measurement. *Financial Management*, 13(2), 41-50.
<https://doi.org/10.2307/3665446>

Al Jazeera (2018a, August 10). Erdogan says Turkey economy under attack
as Trump doubles tariffs.
<https://www.aljazeera.com/economy/2018/8/10/erdogan-says-turkey-economy-under-attack-as-trump-doubles-tariffs>

Al Jazeera (2018b, August 13). Turkey’s central bank launches
economic-stability plan.
<https://www.aljazeera.com/economy/2018/8/13/turkeys-central-bank-launches-economic-stability-plan>

American Presidency Project (2018). Tweets of August 10, 2018.
<https://www.presidency.ucsb.edu/node/340584>

Arbaa, O., & Varon, E. (2019). Turkish currency crisis: Spillover
effects on European banks. *Borsa Istanbul Review*, 19(4), 372-378.
<https://doi.org/10.1016/j.bir.2019.07.003>

Bianet (2018, August 10). Dollar hits 6.56 Turkish lira as Berat
Albayrak speaks.
<https://bianet.org/haber/dollar-hits-6-56-turkish-lira-as-berat-albayrak-speaks-199895>

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.
<https://doi.org/10.1016/0304-405X(91)90032-F>

Cohn, J. B., Johnson, T. L., Liu, Z., & Wardlaw, M. I. (2026). Past is
prologue: Inference from the cross section of returns around an event.
*Journal of Financial Economics*, 180, 104278.
<https://doi.org/10.1016/j.jfineco.2026.104278>

CBRT (n.d.). Data release calendar. Central Bank of the Republic of
Turkey. <https://www3.tcmb.gov.tr/veriyaytakvim/daily.php>

Dominguez, K. M. E., & Tesar, L. L. (2006). Exchange rate exposure.
*Journal of International Economics*, 68(1), 188-218.
<https://doi.org/10.1016/j.jinteco.2005.01.002>

Dunya (2018, August 16). Borsa arife gününde yarım gün açık olacak.
<https://www.dunya.com/finans/haberler/borsa-arife-gununde-yarim-gun-acik-olacak-haberi-425417>

Jorion, P. (1990). The exchange-rate exposure of U.S. multinationals.
*Journal of Business*, 63(3), 331-345. <https://doi.org/10.1086/296510>

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025. <https://doi.org/10.1093/rfs/hhq072>

Proclamation 9772 (2018). Adjusting imports of steel into the United
States. *Federal Register*, 83, 40429-40432, 15 August 2018.
<https://www.federalregister.gov/documents/2018/08/15/2018-17703/adjusting-imports-of-steel-into-the-united-states>

VOA News (2018, August 10). Trump doubles tariffs on Turkish steel,
aluminum imports.
<https://www.voanews.com/a/trump-doubles-tariffs-on-turkish-steel-aluminum-imports/4522980.html>
