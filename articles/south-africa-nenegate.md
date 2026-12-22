# South Africa event study: Nenegate, a finance minister fired and replaced in four days

**Abstract.** On the evening of 9 December 2015 President Jacob Zuma
removed Nhlanhla Nene as South Africa’s finance minister. Four days
later, after the rand and bank shares had collapsed, he appointed Pravin
Gordhan in his place. The two announcements give the same firms opposite
news two trading days apart. With daily Yahoo Finance prices for 49
large stocks on the Johannesburg Stock Exchange (JSE) and the rand from
FRED, banks lost 14.5% and other financial firms 14.3% against the
market over the first two days, while other firms lost nothing. Over the
two days after Gordhan’s appointment, financial firms regained about two
thirds of that loss, and a firm’s abnormal return mirrors its abnormal
return after the dismissal (correlation -0.91). Against 199 earlier
pairs of days, the financials’ loss is the largest gap of all, and their
gain and the mirror are beaten only by windows that contain the
dismissal itself. The rand, which fell 7.5% in two days, does not
explain the loss. A model with each firm’s rand exposure, estimated
before the event, still leaves the banks 13.6% down, and the firms that
moved most with the rand on ordinary days did best, the opposite of a
currency effect. What remains points to the government’s own credit,
which financial firms hold through bonds and loans. The case also shows
how Yahoo fills JSE public holidays, one of which falls inside the
second event window, and how to find them.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
pct <- function(v, digits = 1) sprintf(paste0("%.", digits, "f%%"), 100 * v)
```

## 1. The event

Shortly after 20:00 on Wednesday 9 December 2015 the Presidency issued a
statement that Nene would be replaced by David van Rooyen, a
little-known member of parliament, and moved to another post (Munusamy
2015). The JSE had closed at 17:00, so the first session that could
price the news was Thursday 10 December, day 0 of the first event. The
rand fell sharply that night and the next two days. On the evening of
Sunday 13 December the Presidency announced that Gordhan, finance
minister from 2009 to 2014, would return to the post and that Van Rooyen
would move to Cooperative Governance and Traditional Affairs (Donnelly
2015). Day 0 of the second event is Monday 14 December. Five days before
the dismissal, on Friday 4 December, Fitch had cut South Africa’s
foreign currency rating to BBB-, one notch above junk (National Treasury
2015).

We found no peer-reviewed event study of these two days in Crossref or
OpenAlex. The design is close to Acemoglu et al. (2016), who measure how
US financial stocks reacted to the news, in November 2008, that Timothy
Geithner would be nominated as Treasury Secretary. In the model of
Pastor and Veronesi (2013), uncertainty about government policy lowers
stock prices, and more so when the economy is weak, as Fitch had just
said South Africa’s was. Banks, which hold government bonds and lend to
the domestic economy, are where the news should show first.

## 2. Data

| Data | Source | How |
|----|----|----|
| Daily adjusted closes and volume, 49 JSE stocks | Yahoo Finance (`.JO` tickers) | [`quantmod::getSymbols()`](https://rdrr.io/pkg/quantmod/man/getSymbols.html) |
| FTSE/JSE All Share index (J203) | Yahoo Finance (`^J203.JO`) | [`quantmod::getSymbols()`](https://rdrr.io/pkg/quantmod/man/getSymbols.html) |
| Rand per US dollar, noon in New York | FRED (`DEXSFUS`) | `quantmod::getSymbols(src = "FRED")` |

The sample is 49 large JSE firms of 2015 that Yahoo still carries: six
banks, 13 other financial firms (insurers, asset managers, property
funds and the JSE itself, all in the Financials industry of the ICB
classification the JSE used in 2015) and 30 others. Yahoo drops delisted
firms, so SABMiller, Steinhoff, Old Mutual, Mediclinic and Liberty, all
large in 2015, are missing, and it has no 2015 prices for BHP Billiton
and Richemont. The script `data-raw/case_south-africa-nenegate.R`
downloads everything and saves the file this article reads:

``` r

# Data for the article "South Africa event study: Nenegate, a finance
# minister fired and replaced in four days". Daily prices of large JSE
# stocks and of the FTSE/JSE All Share index come from Yahoo Finance through
# quantmod, the rand from FRED (DEXSFUS). Nothing needs an account. Run from
# the package root. Saves vignettes/articles/data/south-africa-nenegate.rds.
library(eventstudyfin)
cache <- file.path(es_cache_dir(), "nenegate")
dir.create(cache, recursive = TRUE, showWarnings = FALSE)
from <- as.Date("2014-09-01") # a year of estimation data before December 2015
to <- as.Date("2016-02-29")
jse <- es_exchange("XJSE")

# Large JSE firms of 2015 that Yahoo still carries, by their current JSE
# codes. Sectors follow the ICB classification the JSE used in 2015, whose
# Financials industry held banks, insurers, real estate and financial services.
banks <- c(
  SBK = "Standard Bank", FSR = "FirstRand", ABG = "Barclays Africa (now Absa)", NED = "Nedbank",
  CPI = "Capitec", INL = "Investec Ltd"
)
other_financials <- c(
  SLM = "Sanlam", DSY = "Discovery", MTM = "MMI Holdings (now Momentum)", SNT = "Santam",
  OUT = "Rand Merchant Insurance (now OUTsurance)", RMH = "RMB Holdings", JSE = "JSE Ltd",
  CML = "Coronation", KST = "PSG Konsult", GRT = "Growthpoint", RDF = "Redefine", RES = "Resilient",
  HYP = "Hyprop"
)
others <- c(
  NPN = "Naspers", MTN = "MTN", SOL = "Sasol", AGL = "Anglo American", GLN = "Glencore",
  BTI = "British American Tobacco", SHP = "Shoprite", BVT = "Bidvest", VOD = "Vodacom", APN = "Aspen",
  WHL = "Woolworths", TBS = "Tiger Brands", NTC = "Netcare", LHC = "Life Healthcare",
  ANG = "AngloGold Ashanti", GFI = "Gold Fields", IMP = "Impala Platinum",
  VAL = "Anglo American Platinum (now Valterra)", KIO = "Kumba Iron Ore", EXX = "Exxaro", SAP = "Sappi",
  MRP = "Mr Price", TRU = "Truworths", TFG = "Foschini", CLS = "Clicks", SPP = "Spar", PIK = "Pick n Pay",
  TKG = "Telkom", MNP = "Mondi", ARI = "African Rainbow Minerals"
)
firms <- data.frame(
  firm = names(c(banks, other_financials, others)),
  name = unname(c(banks, other_financials, others)),
  sector = rep(c("Bank", "Other financial", "Non-financial"), lengths(list(banks, other_financials, others)))
)

# Adjusted closes with volume, one request a second. Volume matters: Yahoo
# pads JSE holidays with rows that repeat a price on zero volume.
yahoo <- function(symbol) {
  path <- file.path(cache, paste0(symbol, ".rds"))
  if (!file.exists(path)) {
    Sys.sleep(1)
    x <- quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to + 1, auto.assign = FALSE)
    saveRDS(data.frame(
      date = as.Date(zoo::index(x)), price = as.numeric(quantmod::Ad(x)), volume = as.numeric(quantmod::Vo(x))
    ), path)
  }
  p <- readRDS(path)
  p[!is.na(p$price), ]
}
px <- do.call(rbind, lapply(firms$firm, function(f) cbind(firm = f, yahoo(paste0(f, jse$yahoo_suffix)))))
j203 <- cbind(firm = "J203", yahoo(jse$yahoo_index))

# What a source that keeps every Yahoo row returns
raw <- es_returns_from_prices(px)
raw_j203 <- es_returns_from_prices(j203)
traded <- tapply(px$volume > 0, px$date, mean)
yahoo_days <- data.frame(date = as.Date(names(traded)), traded = as.numeric(traded))
yahoo_days$stocks <- as.numeric(tapply(raw$ret, raw$date, mean, na.rm = TRUE))
yahoo_days$j203 <- raw_j203$ret[match(yahoo_days$date, raw_j203$date)]

# The JSE calendar: days on which most stocks traded. Returns are rebuilt on
# it, so the return after a holiday runs from the last real close.
calendar <- yahoo_days$date[yahoo_days$traded > 0.5]
returns <- es_returns_from_prices(px[px$date %in% calendar, ], calendar = calendar)
returns <- returns[!is.na(returns$ret), c("firm", "date", "ret")]
market <- es_returns_from_prices(j203[j203$date %in% calendar, ], calendar = calendar)
market <- data.frame(date = market$date, market = market$ret)[!is.na(market$ret), ]

# FRED quotes rand per US dollar, es_convert_currency() wants dollars per rand
fred <- quantmod::getSymbols("DEXSFUS", src = "FRED", auto.assign = FALSE)
fx <- data.frame(date = as.Date(zoo::index(fred)), currency = "ZAR", rate = 1 / as.numeric(fred))
fx <- fx[fx$date >= from & fx$date <= to & !is.na(fx$rate), ]

rownames(returns) <- rownames(market) <- rownames(fx) <- NULL
saveRDS(
  list(firms = firms, returns = returns, market = market, fx = fx, yahoo_days = yahoo_days),
  "vignettes/articles/data/south-africa-nenegate.rds",
  compress = "xz"
)
```

``` r

x <- readRDS("data/south-africa-nenegate.rds")
table(x$firms$sector)
#> 
#>            Bank   Non-financial Other financial 
#>               6              30              13
x$firms[x$firms$sector != "Non-financial", c("firm", "name", "sector")]
#>    firm                                     name          sector
#> 1   SBK                            Standard Bank            Bank
#> 2   FSR                                FirstRand            Bank
#> 3   ABG               Barclays Africa (now Absa)            Bank
#> 4   NED                                  Nedbank            Bank
#> 5   CPI                                  Capitec            Bank
#> 6   INL                             Investec Ltd            Bank
#> 7   SLM                                   Sanlam Other financial
#> 8   DSY                                Discovery Other financial
#> 9   MTM              MMI Holdings (now Momentum) Other financial
#> 10  SNT                                   Santam Other financial
#> 11  OUT Rand Merchant Insurance (now OUTsurance) Other financial
#> 12  RMH                             RMB Holdings Other financial
#> 13  JSE                                  JSE Ltd Other financial
#> 14  CML                               Coronation Other financial
#> 15  KST                              PSG Konsult Other financial
#> 16  GRT                              Growthpoint Other financial
#> 17  RDF                                 Redefine Other financial
#> 18  RES                                Resilient Other financial
#> 19  HYP                                   Hyprop Other financial
```

## 3. What makes the JSE different

``` r

jse <- es_exchange("XJSE")
jse
#> <es_exchange> XJSE (JSE): Johannesburg Stock Exchange
#>   ZA, ZAR, Africa/Johannesburg, 09:00-17:00 local
#>   Settlement T+3; price limit NA
#>   Index: FTSE/JSE All Share Index (J203)
#>   Yahoo: index ^J203.JO, suffix ".JO"
jse$settlement
#>         from days
#> 1 2016-07-11    3
```

The profile gives today’s rules with the date each took effect. Trading
ends with a closing auction from 16:50 to 17:00, so an evening statement
moves day 0 to the next session. Settlement was T+5 in 2015 and became
T+3 on 11 July 2016, which matters for studies of ex-dividend days but
not here. The profile leaves the daily price limit blank: its sources
mention volatility auctions, but none states whether a daily limit
exists. Prices are quoted in cents, which does not affect returns.
Several of the largest stocks (Glencore, British American Tobacco, Anglo
American, Mondi) have their main listing in London, and their rand price
follows the London price times the pound-rand rate. They are the “rand
hedges” that rise in rand when the rand falls.

### 3.1 Holidays filled in by Yahoo

The Day of Reconciliation, Wednesday 16 December, is a public holiday
and falls between days +1 and +2 of the second event. Yahoo keeps a row
for JSE holidays: for stocks it repeats the last close on zero volume,
and for the J203 index it either leaves the row empty or reports a level
that is not the last close. The data script records, for each date Yahoo
returns, the share of the 49 stocks that traded, their average return
and the index return:

``` r

y <- x$yahoo_days
y[y$traded == 0, ]
#>           date traded stocks         j203
#> 18  2014-09-24      0      0  0.008623124
#> 77  2014-12-16      0      0  0.013624153
#> 84  2014-12-25      0      0           NA
#> 85  2014-12-26      0      0           NA
#> 89  2015-01-01      0      0           NA
#> 155 2015-04-03      0      0  0.000992169
#> 156 2015-04-06      0      0           NA
#> 171 2015-04-27      0      0 -0.009092515
#> 175 2015-05-01      0      0  0.001860907
#> 207 2015-06-16      0      0  0.010349021
#> 246 2015-08-10      0      0  0.008644223
#> 279 2015-09-24      0      0 -0.010490710
#> 338 2015-12-16      0      0 -0.007166372
#> 345 2015-12-25      0      0           NA
#> 350 2016-01-01      0      0           NA
```

Every one of these 15 dates is a South African public holiday. The index
return on them is not zero, so the zero-return check of
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
passes on the index. The average stock return is exactly zero, and the
check catches it:

``` r

es_check_calendar(y$date, market = y$j203)
#> <es_source_check> 3 passed, 0 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [ok  ] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
es_check_calendar(y$date, market = y$stocks)
#> <es_source_check> 2 passed, 1 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [FAIL] market return not filled with zeros: The calendar has a market return of exactly 0 on 15 of 391 dates (e.g. `2014-09-24`, `2014-12-16`, `2014-12-25` (+12 more)), the usual sign of holidays filled with the last close.
#>   [ok  ] no gap longer than 20 days
```

Kept as trading days, these rows would add a day of zero return to every
stock, shift event time by one day after each holiday, and give the
index a false return on the holiday and the day after: Yahoo’s J203
level for 16 December 2015 is the close of 14 December, so the raw
series shows -0.72% that day. The data script keeps the days on which
most stocks traded and rebuilds every return on that calendar with
[`es_returns_from_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_returns_from_prices.md),
so the return of 17 December runs from the close of 15 December. The
cleaned calendar passes:

``` r

es_check_calendar(x$market$date, market = x$market$market)
#> <es_source_check> 3 passed, 0 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [ok  ] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
```

## 4. The event study

Before any model, the raw prices. Each series below is set to 100 at the
last close before the dismissal, that of the JSE on 9 December for the
stocks and the noon rate in New York for the rand:

``` r

banks_ret <- aggregate(ret ~ date, x$returns[x$returns$firm %in% x$firms$firm[x$firms$sector == "Bank"], ], mean)
fx_ok <- x$fx[!is.na(x$fx$rate), ]
lvl <- function(date, value, series) {
  k <- date >= as.Date("2015-11-23") & date <= as.Date("2015-12-31")
  data.frame(date = date[k], series, value = 100 * value[k] / value[date == as.Date("2015-12-09")])
}
lev <- rbind(
  lvl(x$market$date, cumprod(1 + x$market$market), "FTSE/JSE All Share"),
  lvl(banks_ret$date, cumprod(1 + banks_ret$ret), "Six banks, equal-weighted"),
  lvl(fx_ok$date, fx_ok$rate, "Rand in dollars")
)
ggplot(lev, aes(date, value, colour = series)) +
  geom_hline(yintercept = 100, colour = "grey80") +
  geom_vline(xintercept = as.Date(c("2015-12-09", "2015-12-13")) + 0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  scale_colour_manual(values = c("#1d5f99", "#d08c60", "#9e2a2b")) +
  labs(
    x = NULL, y = "Close of 9 December 2015 = 100", colour = NULL,
    title = "JSE stocks and the rand around Nenegate"
  ) +
  theme(legend.position = "bottom")
```

**JSE stocks and the rand around Nenegate**  

By 11 December the J203 had fallen 2.9%, the banks 16.8% and the rand
7.5%. The banks recovered part of the loss on 14 and 15 December and
ended the year 5.8% below their close of 9 December, while the index
ended 2.4% above it. The rand fell again after its rebound and ended the
year 5.7% lower.

Each firm has two events. The announcement times go in as date-times in
Johannesburg time, and `exchange = "XJSE"` moves any announcement at or
after the 17:00 close to the next trading day:

``` r

announced <- as.POSIXct(c("2015-12-09 20:00", "2015-12-13 21:00"), tz = "Africa/Johannesburg")
news <- c("Nene dismissed", "Gordhan appointed")
ev <- do.call(rbind, lapply(1:2, function(i) cbind(x$firms, news = news[i], announced = announced[i])))
ev$bank <- ev$sector == "Bank"
ev$other_fin <- ev$sector == "Other financial"
d <- es_data(x$returns, ev,
  market_data = x$market, market = "market", event_date = "announced",
  exchange = "XJSE", event_window = c(-5, 9), quiet = TRUE
)
table(d$events$news, d$events$trading_date)
#>                    
#>                     2015-12-10 2015-12-14
#>   Gordhan appointed          0         49
#>   Nene dismissed            49          0
```

The event windows overlap, which
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
flags in `d$events$overlap`. Both estimation windows, 240 trading days
ending 11 days before day 0, end in November, so neither is
contaminated, but the first event’s days +2 and later contain the second
event. The tests therefore use the windows (0, 0) and (0, +1), which do
not overlap. The market is the J203 index:

``` r

fit <- es_fit(d, "market")
by_news <- es_split(fit, by = "news", test = c("t", "crude", "bmp", "kp"), window = list(c(0, 0), c(0, 1)))
es_table(by_news)
#>  Group             Window N  CAAR (%) Median (%) % positive t        Crude t 
#>  Gordhan appointed (0,0)  49 3.706    4.550      71.4       4.30***  7.80*** 
#>  Gordhan appointed (0,1)  49 4.380    6.500      73.5       4.30***  6.52*** 
#>  Nene dismissed    (0,0)  49 -3.370   -4.963     26.5       -3.22*** -7.09***
#>  Nene dismissed    (0,1)  49 -5.578   -7.084     26.5       -3.82*** -8.30***
#>  BMP t    KP t    
#>  5.32***  2.81*** 
#>  5.58***  2.95*** 
#>  -4.70*** -2.49** 
#>  -5.25*** -2.78***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
fired <- by_news$fits[["Nene dismissed"]]
back <- by_news$fits[["Gordhan appointed"]]
```

Every firm’s news fell on the same day, so their abnormal returns share
that day’s shocks. The crude dependence adjustment (Brown and Warner
1985) uses the time series of average abnormal returns, and the Kolari
and Pynnonen (2010) test corrects the standardized test of Boehmer,
Musumeci and Poulsen (1991) for the average correlation of the firms’
estimation-window residuals, 0.05 here. Both events are significant
under every test. The average conceals the split by sector, which the
next sections examine.

The second event’s clock skips the holiday, so day +2 is 17 December:

``` r

ar2 <- es_ar(back)
unique(ar2[ar2$event_time %in% 0:3, c("event_time", "date")])
#> # A tibble: 4 × 2
#>   event_time date      
#>        <int> <date>    
#> 1          0 2015-12-14
#> 2          1 2015-12-15
#> 3          2 2015-12-17
#> 4          3 2015-12-18
```

Over (0, +1) of the dismissal, banks lost 14.5% and other financial
firms 14.3% against the market, while non-financial firms on average did
not move (0.00%). Over (0, +1) of Gordhan’s appointment, banks gained
9.3%, other financial firms 9.8% and non-financial firms 1.0%. The path
from the first event’s estimates shows both shocks:

``` r

ar <- es_ar(fired) # keeps each event's sector
ar <- ar[ar$window == "event", ]
path <- aggregate(ar ~ sector + event_time + date, ar, mean)
path <- path[order(path$sector, path$event_time), ]
path$caar <- ave(path$ar, path$sector, FUN = cumsum)
days <- unique(path[c("event_time", "date")])
ggplot(path, aes(event_time, 100 * caar, colour = sector)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = c(-0.5, 1.5), linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  geom_point() +
  annotate("text",
    x = c(-0.6, 1.6), y = -16, label = c("Nene dismissed", "Gordhan appointed"),
    hjust = c(1, 0), size = 3
  ) +
  scale_x_continuous(breaks = days$event_time, labels = sub("^0", "", format(days$date, "%d %b"))) +
  scale_colour_manual(values = c(Bank = "#9e2a2b", "Other financial" = "#d08c60", "Non-financial" = "#1d5f99")) +
  labs(
    x = NULL, y = "CAAR from 3 December (%)", colour = NULL,
    title = "JSE stocks around Nenegate, December 2015"
  ) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1), legend.position = "bottom")
```

**JSE stocks around Nenegate, December 2015**  

## 5. Same firms, opposite news

If the market read the second announcement as undoing the first, a
firm’s abnormal return after Gordhan’s appointment should mirror its
abnormal return after Nene’s dismissal.
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
takes further event characteristics through `data`, joined by
`event_id`, so the dismissal CAR can explain the appointment CAR:

``` r

car1 <- es_car(fired, c(0, 1))
car2 <- es_car(back, c(0, 1))
car2$car_fired <- car1$car[match(car2$firm, car1$firm)]
mirror <- es_cross_section(back, car ~ car_fired, window = c(0, 1), data = car2[c("event_id", "car_fired")])
mirror$coef[c("term", "estimate", "std_error", "statistic", "p_value")]
#> # A tibble: 2 × 5
#>   term        estimate std_error statistic  p_value
#>   <chr>          <dbl>     <dbl>     <dbl>    <dbl>
#> 1 (Intercept)  0.00822   0.00579      1.42 1.63e- 1
#> 2 car_fired   -0.638     0.0446     -14.3  9.84e-19
slope <- mirror$coef$estimate[2]
```

The slope is -0.64: across firms, the two days after Gordhan’s
appointment undid about 64% of each firm’s abnormal return over the two
days after the dismissal, and the correlation of the two is -0.91. A
full reversal would put the points on the dashed line:

``` r

car2$sector <- x$firms$sector[match(car2$firm, x$firms$firm)]
ggplot(car2, aes(100 * car_fired, 100 * car, colour = sector)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_abline(slope = -1, linetype = "dashed", colour = "grey60") +
  geom_smooth(aes(group = 1), method = "lm", formula = y ~ x, se = FALSE, colour = "grey30", linewidth = 0.5) +
  geom_point(size = 2) +
  geom_text(aes(label = firm), size = 2.5, vjust = -0.8, show.legend = FALSE) +
  scale_colour_manual(values = c(Bank = "#9e2a2b", "Other financial" = "#d08c60", "Non-financial" = "#1d5f99")) +
  labs(
    x = "CAR(0, +1) after Nene's dismissal (%)", y = "CAR(0, +1) after Gordhan's appointment (%)",
    colour = NULL, title = "The same firms, opposite news"
  )
```

**The same firms, opposite news**  

Non-financial firms split in two. Domestic retailers such as Truworths,
Woolworths and Foschini fell about as much as the banks and recovered
with them. Gold Fields, AngloGold Ashanti, Glencore, Sasol and Sappi,
which sell in dollars, rose against the market after the dismissal and
fell back after the appointment. The sector average of zero hides both
groups.

The reversal was partial. From the first event’s estimates, the abnormal
return over the five days before the dismissal (which include the Fitch
downgrade), over the four trading days from 10 to 15 December, and over
the ten days to 24 December:

``` r

net <- es_split(fired, by = "sector", test = c("t", "kp"), window = list(c(-5, -1), c(0, 3), c(0, 9)))
net$results[c("group", "window", "n", "estimate", "test", "statistic", "p_value")]
#> # A tibble: 18 × 7
#>    group           window      n  estimate test  statistic    p_value
#>    <chr>           <chr>   <int>     <dbl> <chr>     <dbl>      <dbl>
#>  1 Bank            (-5,-1)     6 -0.000430 t       -0.0462 0.965     
#>  2 Bank            (-5,-1)     6 -0.000430 kp       0.0193 0.985     
#>  3 Bank            (0,3)       6 -0.0522   t       -7.78   0.000562  
#>  4 Bank            (0,3)       6 -0.0522   kp      -3.75   0.0134    
#>  5 Bank            (0,9)       6 -0.0514   t       -9.04   0.000277  
#>  6 Bank            (0,9)       6 -0.0514   kp      -7.57   0.000640  
#>  7 Non-financial   (-5,-1)    30 -0.00360  t       -0.419  0.679     
#>  8 Non-financial   (-5,-1)    30 -0.00360  kp      -0.199  0.844     
#>  9 Non-financial   (0,3)      30  0.0105   t        1.26   0.218     
#> 10 Non-financial   (0,3)      30  0.0105   kp       0.900  0.376     
#> 11 Non-financial   (0,9)      30  0.0385   t        3.51   0.00147   
#> 12 Non-financial   (0,9)      30  0.0385   kp       2.30   0.0289    
#> 13 Other financial (-5,-1)    13 -0.0121   t       -1.72   0.111     
#> 14 Other financial (-5,-1)    13 -0.0121   kp      -0.787  0.447     
#> 15 Other financial (0,3)      13 -0.0452   t       -7.59   0.00000639
#> 16 Other financial (0,3)      13 -0.0452   kp      -4.32   0.000995  
#> 17 Other financial (0,9)      13 -0.0204   t       -2.15   0.0529    
#> 18 Other financial (0,9)      13 -0.0204   kp      -1.24   0.240
```

No sector moved before the dismissal. Banks ended 5.2% below the market
over the four days and 5.1% over the ten, significant with the
Kolari-Pynnonen test. With six banks the test has few degrees of
freedom, so read the size of the loss more than its p-value.

## 6. The rand: returns in rand and in dollars

A foreign investor in JSE shares earns the rand return plus the change
in the dollar value of the rand. FRED’s `DEXSFUS` is the noon buying
rate in New York, 19:00 in Johannesburg in December, an hour before the
first announcement. So FRED’s rate of 10 December is the first to price
the dismissal, and its rate of 14 December the first to price the
reversal. The data script inverts it to dollars per rand, the quote
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)
takes. Converting a zero rand return gives the rand’s own return to a
dollar holder, on the JSE calendar:

``` r

rand <- es_convert_currency(data.frame(date = x$market$date, rand = 0), x$fx, ret = "rand", currency = "ZAR")
fx <- merge(x$fx[c("date", "rate")], rand, by = "date")
fx$zar_per_usd <- 1 / fx$rate
fx[fx$date >= as.Date("2015-12-08") & fx$date <= as.Date("2015-12-18"), c("date", "zar_per_usd", "rand")]
#>           date zar_per_usd         rand
#> 308 2015-12-08     14.6000 -0.003938356
#> 309 2015-12-09     14.5775  0.001543475
#> 310 2015-12-10     15.2519 -0.044217442
#> 311 2015-12-11     15.7510 -0.031686877
#> 312 2015-12-14     15.1465  0.039910210
#> 313 2015-12-15     14.9815  0.011013583
#> 314 2015-12-17     15.2060 -0.014763909
#> 315 2015-12-18     15.0435  0.010802008
```

The rand lost 7.5% against the dollar over 10 and 11 December and
regained 5.1% over the next two trading days.
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)
turns every stock and the index into dollar returns. The raw two-day
returns, averaged by sector:

``` r

usd <- es_convert_currency(x$returns, x$fx, currency = "ZAR", firm = "firm")
market_usd <- es_convert_currency(x$market, x$fx, ret = "market", currency = "ZAR")
two_days <- function(r, from, to) {
  r <- r[r$date >= as.Date(from) & r$date <= as.Date(to), ]
  g <- tapply(r$ret, r$firm, function(v) prod(1 + v) - 1)
  100 * tapply(g, x$firms$sector[match(names(g), x$firms$firm)], mean)
}
round(rbind(
  "Dismissal, rand" = two_days(x$returns, "2015-12-10", "2015-12-11"),
  "Dismissal, dollars" = two_days(usd, "2015-12-10", "2015-12-11"),
  "Appointment, rand" = two_days(x$returns, "2015-12-14", "2015-12-15"),
  "Appointment, dollars" = two_days(usd, "2015-12-14", "2015-12-15")
), 1)
#>                       Bank Non-financial Other financial
#> Dismissal, rand      -16.9          -2.8           -15.8
#> Dismissal, dollars   -23.1         -10.1           -22.0
#> Appointment, rand     10.3           1.7            10.5
#> Appointment, dollars  16.0           6.9            16.2
```

In dollars, the average bank lost close to a quarter of its value in two
days. The abnormal returns hardly change, because the market model in
dollars measures each stock against the index in dollars. With a beta of
one the currency return cancels, and otherwise the dollar CAR differs
from the rand CAR by about (1 - beta) times the currency return:

``` r

d_usd <- es_data(usd, ev,
  market_data = market_usd, market = "market", event_date = "announced",
  exchange = "XJSE", event_window = c(-5, 9), quiet = TRUE
)
fit_usd <- es_fit(d_usd, "market")
car_usd <- es_car(fit_usd, c(0, 1))
car_zar <- es_car(fit, c(0, 1))
round(100 * rbind(
  rand = tapply(car_zar$car, list(car_zar$news, car_zar$sector), mean)["Nene dismissed", ],
  dollars = tapply(car_usd$car, list(car_usd$news, car_usd$sector), mean)["Nene dismissed", ]
), 1)
#>          Bank Non-financial Other financial
#> rand    -14.5           0.0           -14.3
#> dollars -13.4           0.7           -14.1
```

The noon rate is fixed two hours after the JSE close, so the dollar
return of a day mixes two clocks. For a question about firms, local
returns against a local index avoid that noise (Campbell, Cowan and
Salotti 2010). For a question about what foreign investors lost, the raw
dollar returns are the answer.

## 7. Banks against other firms

The split by sector is a cross-sectional regression of CARs on a bank
dummy and a dummy for other financial firms, with non-financial firms as
the base. HC3 standard errors (MacKinnon and White 1985) use the
dispersion of the event-window CARs. Because every firm shares the event
date, the portfolio method of Sefcik and Thompson (1986) is the natural
alternative: each coefficient is the CAR of a long-short portfolio, and
its standard error comes from that portfolio’s estimation-window
returns, which absorbs the correlation across firms.

``` r

sectors <- list(
  "Dismissal, HC3" = es_cross_section(fired, car ~ bank + other_fin, window = c(0, 1)),
  "Dismissal, portfolio" = es_cross_section(fired, car ~ bank + other_fin, window = c(0, 1), portfolio = TRUE),
  "Appointment, HC3" = es_cross_section(back, car ~ bank + other_fin, window = c(0, 1)),
  "Appointment, portfolio" = es_cross_section(back, car ~ bank + other_fin, window = c(0, 1), portfolio = TRUE)
)
es_table(sectors)
#>  Term          Dismissal, HC3 Dismissal, portfolio Appointment, HC3
#>  (Intercept)   0.000          0.000                0.010           
#>                (0.00)         (0.00)               (0.80)          
#>  bankTRUE      -0.145***      -0.145***            0.083***        
#>                (-6.89)        (-9.99)              (3.79)          
#>  other_finTRUE -0.143***      -0.143***            0.088***        
#>                (-7.06)        (-11.47)             (5.79)          
#>  N             49             49                   49              
#>  R-squared     0.480          0.480                0.354           
#>  Appointment, portfolio
#>  0.010                 
#>  (1.10)                
#>  0.083***              
#>  (5.69)                
#>  0.088***              
#>  (6.95)                
#>  49                    
#>  0.354                 
#> Dependent variable: CAR. Values in parentheses: t statistics. Standard errors: HC3, portfolio. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
b1 <- sectors[[1]]$coef
b3 <- sectors[[3]]$coef
```

The two sector coefficients of the four regressions, with 95% intervals:

``` r

cf <- do.call(rbind, lapply(names(sectors), function(m) cbind(model = m, sectors[[m]]$coef[-1, ])))
cf$event <- factor(sub(",.*", "", cf$model), c("Dismissal", "Appointment"))
cf$se <- sub(".*, ", "", cf$model)
cf$term <- ifelse(cf$term == "bankTRUE", "Banks", "Other financial")
cf$half <- qt(0.975, cf$df) * cf$std_error
ggplot(cf, aes(term, 100 * estimate, colour = se)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_pointrange(aes(ymin = 100 * (estimate - half), ymax = 100 * (estimate + half)),
    position = position_dodge(width = 0.4)
  ) +
  facet_wrap(~event) +
  scale_colour_manual(values = c(HC3 = "#1d5f99", portfolio = "#d08c60"), labels = c("HC3", "Portfolio")) +
  labs(
    x = NULL, y = "CAR(0, +1) against non-financial firms (%)", colour = "Standard errors",
    title = "Financial firms against the rest, after each announcement"
  )
```

**Financial firms against the rest, after each announcement**  

Banks and other financial firms moved together. After the dismissal they
fell 14.5% and 14.3% more than non-financial firms, and after the
appointment they rose 8.3% and 8.8% more. The portfolio t statistics are
larger than the HC3 ones. The portfolio variance comes from the quiet
estimation window and misses the extra variance of these two days, so it
overstates precision when an event raises volatility, as this one did.
The HC3 statistics are the conservative reading, and they also reject at
any usual level. Banks did not lose more than insurers, property funds
and asset managers, so the market priced news for the whole domestic
financial sector rather than for banks alone. The base group is a mix of
domestic firms and rand hedges, which is why the regressions explain
only about half of the variation in CARs.

## 8. Why the financial firms fell

Two channels could carry a finance minister’s dismissal into financial
shares. The first is the currency. The rand fell 7.5% over the two days,
and firms that lose when the rand falls should have lost with it. The
second is the government’s own credit. Banks and insurers hold
government bonds and lend to the domestic economy, so news that raises
the risk of the sovereign lowers the value of their assets directly,
whatever the rand does. The two make different predictions. If the
currency carried the news, each firm’s exposure to the rand, measured
before the event, should predict its loss, and a model that expects
every stock to move with the rand as it did before should leave little
of the financials’ loss. If the sovereign carried it, the rand should
explain little, and the financials’ gap should stand out against
ordinary days. We chose three tests before running them, ran each on
both announcements, and report all of them.

### 8.1 How much of each loss is the rand

The exposure model of Jorion (1990) adds the rand’s dollar return to the
market model, estimated over the same 240 days. A positive rand beta
means a stock did better than its market beta predicts on days the rand
rose, and worse on days it fell:

``` r

d_rand <- es_data(x$returns, ev,
  market_data = merge(x$market, rand, by = "date"), market = "market",
  factors = c(rand = "rand"), event_date = "announced", exchange = "XJSE",
  event_window = c(-5, 9), quiet = TRUE
)
exposure <- es_linear_model("exposure", regressors = c("market", "rand"), label = "J203 and rand")
fit_exp <- es_fit(d_rand, exposure)
betas <- merge(fit_exp$params, d_rand$events[c("event_id", "firm", "news", "sector")])
betas <- betas[betas$news == "Nene dismissed", ]
aggregate(cbind(beta_market, beta_rand) ~ sector, betas, function(b) round(mean(b), 2))
#>            sector beta_market beta_rand
#> 1            Bank        1.00      0.13
#> 2   Non-financial        0.90      0.27
#> 3 Other financial        0.69      0.15
```

Every group has a positive mean, and the financial firms the smallest.
On ordinary days in 2015, then, the financial firms were less exposed to
the rand than the rest of the market, not more. The five largest rand
betas belong to the miners Anglo American Platinum (now Valterra),
Impala Platinum, Kumba Iron Ore, Exxaro and AngloGold Ashanti, which the
label “rand hedge” would put at the other end. Only 7 firms have a
negative beta. On ordinary days the rand and the miners rose and fell
together, most likely because both follow commodity prices. The model’s
two-day CAARs, in percent, beside those of the market model:

``` r

car_m <- es_car(fit, c(0, 1))
car_e <- es_car(fit_exp, c(0, 1))
caar_m <- round(100 * tapply(car_m$car, list(car_m$news, car_m$sector), mean), 1)
caar_e <- round(100 * tapply(car_e$car, list(car_e$news, car_e$sector), mean), 1)
list("J203" = caar_m, "J203 and rand" = caar_e)
#> $J203
#>                    Bank Non-financial Other financial
#> Gordhan appointed   9.3             1             9.8
#> Nene dismissed    -14.5             0           -14.3
#> 
#> $`J203 and rand`
#>                    Bank Non-financial Other financial
#> Gordhan appointed   8.7          -0.4             9.1
#> Nene dismissed    -13.6           1.9           -13.3
```

The rand explains almost none of the financials’ loss. After the
dismissal the banks’ loss goes from 14.5 to 13.6 percent, and the other
financial firms’ from 14.3 to 13.3, with Kolari-Pynnonen statistics of
-5.0 and -6.3. The gains after the appointment shrink by less than a
point.

A sharper test asks whether the rand betas order the firms. If the rand
carried the news, a firm’s two-day return would be its market beta times
the market’s move plus its rand beta times the rand’s move. Across
firms, the slope of the return on the rand beta, holding the market beta
fixed, should then equal the rand’s move.
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md)
estimates the slope on the event days and on 199 earlier pairs of days,
and its interval comes from the spread of the placebo slopes (Cohn,
Johnson, Liu and Wardlaw 2026):

``` r

rand_betas <- betas[c("firm", "beta_market", "beta_rand")]
rand_fired <- es_cross_section_days(x$returns, ret ~ beta_market + beta_rand,
  event_date = "2015-12-10", data = rand_betas, window = c(0, 1)
)
rand_back <- es_cross_section_days(x$returns, ret ~ beta_market + beta_rand,
  event_date = "2015-12-14", data = rand_betas, window = c(0, 1)
)
rand_slope <- rbind(rand_fired$coef[3, ], rand_back$coef[3, ])
data.frame(
  news,
  predicted = round(c(rand_move(c("2015-12-10", "2015-12-11")), rand_move(c("2015-12-14", "2015-12-15"))), 3),
  round(rand_slope[c("estimate", "conf_low", "conf_high", "p_value")], 3)
)
#>                news predicted estimate conf_low conf_high p_value
#> 1    Nene dismissed    -0.075    0.102    0.024     0.181   0.035
#> 2 Gordhan appointed     0.051   -0.095   -0.183    -0.008   0.045
```

The prediction fails twice, with the wrong sign both times. After the
dismissal the rand fell and the slope is positive, 0.10: firms that
moved most with the rand on ordinary days did best. After the
appointment the rand rose and the slope is negative, -0.10. Neither 95%
interval contains the predicted slope. A beta from ordinary days
measures exposure to the shocks of ordinary days, here mostly commodity
prices, and the dismissal was a shock of another kind. FRED’s noon rate
is fixed two hours after the JSE close, which blurs the betas a little,
but no blurring turns a negative slope into a positive one.

### 8.2 Financials against ordinary days

The tests so far compare the event with a model. A test that assumes
less asks how often a gap as large as the financials’ arises on an
ordinary pair of days.
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md)
regresses each firm’s two-day return on a dummy for financial firms, on
the event days and on the 199 windows before them. The same tool tests
the mirror of section 5: the appointment’s two-day return regressed on
each firm’s CAR after the dismissal.

``` r

fin <- data.frame(firm = x$firms$firm, financial = as.integer(x$firms$sector != "Non-financial"))
fin$car_fired <- car1$car[match(fin$firm, car1$firm)]
gap_fired <- es_cross_section_days(x$returns, ret ~ financial, event_date = "2015-12-10", data = fin, window = c(0, 1))
gap_back <- es_cross_section_days(x$returns, ret ~ financial, event_date = "2015-12-14", data = fin, window = c(0, 1))
mirror_days <- es_cross_section_days(x$returns, ret ~ car_fired,
  event_date = "2015-12-14", data = fin, window = c(0, 1)
)
cd <- rbind(gap_fired$coef[2, ], gap_back$coef[2, ], mirror_days$coef[2, ])
data.frame(
  test = c("Financials, dismissal", "Financials, appointment", "Mirror slope, appointment"),
  round(cd[c("estimate", "conf_low", "conf_high", "p_value")], 3)
)
#>                        test estimate conf_low conf_high p_value
#> 1     Financials, dismissal   -0.140   -0.166    -0.114   0.005
#> 2   Financials, appointment    0.086    0.059     0.113   0.015
#> 3 Mirror slope, appointment   -0.639   -0.850    -0.428   0.015
```

The financial firms did 14.0 percentage points worse than the rest over
10 and 11 December, net of the average placebo gap, and none of the 199
earlier windows had a gap as large (placebo p = 0.005, the smallest 199
windows allow). After the appointment they did 8.6 points better (p =
0.015), and the mirror slope is -0.64 (p = 0.015). The placebo windows
that beat the gain start on 9 December and 10 December, and those that
beat the mirror on 9 December and 10 December. Each contains 10
December, the dismissal’s first day, where the financials’ gap is the
dismissal itself and the mirror slope is mechanically positive. Against
every other window, both rank first.

### 8.3 What the rand does not explain

The currency channel fails each of its tests. The rand exposure measured
before the event leaves the financials’ loss intact, the firms most
exposed to the rand did best, and the financial firms were the least
exposed group. Two variants we tried while exploring agree: the
financials’ abnormal returns on the days of 2015 when the rand fell
most, and a regression of their daily gap over other firms on the rand.
Both predict that the rand’s fall should have helped the financials
slightly. What the data do show fits the sovereign channel. Banks lost
no more than insurers, asset managers and property funds (section 7),
and all of them hold assets whose value depends on domestic interest
rates and on the government’s credit. Domestic retailers fell with them
(section 5). And the market reversed two thirds of the loss as soon as a
minister it knew was back, which is what a change in the perceived risk
of the government, rather than in the exchange rate, would produce. This
is a test by elimination. A study of record would add the ten-year
government bond yield, or the sovereign CDS spread, as a factor, and use
each bank’s holdings of government securities from its regulatory
returns.

## 9. Robustness

The bank loss hardly depends on the benchmark. CAARs over (0, +1) in
percent, from the market model, the market-adjusted model (beta of one),
the constant-mean model, and a model that adds the rand’s return to the
market:

``` r

models <- list(
  "Market model" = es_fit(d, "market"), "Market-adjusted" = es_fit(d, "market_adjusted"),
  "Constant mean" = es_fit(d, "mean"), "Market and rand" = fit_exp
)
round(sapply(models, function(f) {
  a <- es_car(f, c(0, 1))
  100 * tapply(a$car, paste(a$news, a$sector, sep = ": "), mean)
}), 1)
#>                                    Market model Market-adjusted Constant mean
#> Gordhan appointed: Bank                     9.3             9.4          10.0
#> Gordhan appointed: Non-financial            1.0             0.9           1.7
#> Gordhan appointed: Other financial          9.8             9.6          10.3
#> Nene dismissed: Bank                      -14.5           -14.5         -17.6
#> Nene dismissed: Non-financial               0.0             0.0          -2.9
#> Nene dismissed: Other financial           -14.3           -13.5         -16.5
#>                                    Market and rand
#> Gordhan appointed: Bank                        8.7
#> Gordhan appointed: Non-financial              -0.4
#> Gordhan appointed: Other financial             9.1
#> Nene dismissed: Bank                         -13.6
#> Nene dismissed: Non-financial                  1.9
#> Nene dismissed: Other financial              -13.3
```

The constant-mean model attributes the market’s own fall to the event,
so it shows larger losses for every sector. The rand model of section
8.1 takes out the part of each firm’s move that its usual sensitivity to
the rand explains, and it changes the financials’ loss by about a point.
Two limits remain. Financial firms are part of the J203 index, so their
fall lowered every firm’s benchmark and biased the non-financial
abnormal returns upward. And Old Mutual and Liberty, missing, were large
financials.

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the headline, the six banks’ CAAR over days 0 and +1 of Nene’s
dismissal from the market model, with the Kolari-Pynnonen test, under
every standard alternative. It takes the dismissal alone, because the
appointment carried the opposite news and pooling the two would cancel
them:

``` r

banks <- es_data(x$returns, ev[ev$bank & ev$news == "Nene dismissed", ],
  market_data = x$market, market = "market", event_date = "announced",
  exchange = "XJSE", event_window = c(-5, 9), quiet = TRUE
)
rob <- es_robustness(banks, test = "kp", window = c(0, 1), n_sims = 100, seed = 1, quiet = TRUE)
rob
#> <es_robustness> baseline CAAR(0,1) = -0.1453 (market, kp test, p = 0.004), 6 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       7/7        
#>  models     4     4/4       4/4        
#>  windows    4     4/4       3/4        
#>  estimation 9     9/9       9/9        
#>  bootstrap  1     1/1       1/1        
#>  placebo    7     7/7       5/7        
#>   Diagnostics flag `correlation`, `event_variance`, `sample_size`, `event_dates`. Tests robust to them: `kp`, `grank`, `dutta`, `kp_overlap`, `pooled`, `fama_macbeth`
#>   Minimum detectable CAR(0,1): 0.0407 (power 80%, alpha 0.05)
#>   Skipped bootstrap: the wild bootstrap by date needs at least 5 event dates, and the sample has 1.
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob) +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(y = "CAAR(0, +1) of the six banks", title = "The banks' loss after the dismissal across specifications")
```

**The banks' loss after the dismissal across specifications**  
Dashed line: baseline estimate

The bank loss survives every test, model and estimation window, and the
bootstrap. One event window and the placebo versions of two tests fall
short, as the rest of this section explains. The constant mean, which
counts the market’s own fall as abnormal, makes it larger. The one
window that loses significance is (-5, +5). It takes in days +2 and +3,
when Gordhan’s appointment returned much of the loss, and the CAAR
shrinks to -5.0% (p = 0.08). All six banks share one event date, so the
wild bootstrap by date has a single cluster and is skipped, and the
placebo moves the six banks together to each random date, which keeps
the correlation between them. Against those dates the KP statistic has
an empirical p-value of 0.01, the smallest that 100 samples allow. The
generalized sign and rank tests are the exceptions (empirical p = 0.16
and 0.07). They look only at signs and ranks, and banks that move
together often all fall on the same day, so six losses out of six are
not rare. The diagnostics flag the shared date, the higher variance of
the event days and the small sample, and the KP test is robust to all
three. With six banks the minimum detectable CAR is 4.1%, far below the
loss.

## 10. What the evidence says

Firing Nene cut the value of South Africa’s financial firms. In two days
the banks lost 14.5% and other financial firms 14.3% against the market,
while other firms on average did not move. The Kolari-Pynnonen test,
which allows for the shared date and the jump in variance, rejects, with
an empirical p-value of 0.01 against 100 random dates. Gordhan’s
appointment undid about 64% of each firm’s dismissal CAR.

The currency did not carry the news. A model with each firm’s rand
exposure still leaves the banks 13.6 percent down, and the slope of
returns on the pre-event rand beta has the wrong sign after both
announcements. The financials’ gap over other firms is larger than in
any of 199 earlier pairs of days. The government’s credit is what
remains, but only by elimination. Banks lost no more than insurers and
property funds, and the loss reversed when a known minister returned.
That fits a sovereign channel without measuring one.

Several doubts remain. Fitch cut the rating five days before, though no
sector moved over days -5 to -1. Financial firms are part of the J203,
so their fall biased the non-financial abnormal returns upward. Yahoo
drops delisted firms, and Old Mutual and Liberty were large financials.
The six banks share one date, so the wild bootstrap is skipped and the
sign and rank tests do not reject against random dates. The rand betas
measure exposure to ordinary shocks, mostly commodity prices.

The ten-year government bond yield or the sovereign CDS spread as a
factor, with each bank’s holdings of government securities from its
regulatory returns, would test the sovereign channel directly. A
database that keeps delisted firms would restore the missing ones.

## 11. Notes for your own study

- Announcement times. Both announcements here came after the close, one
  on a Sunday. Give
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  the date-time and `exchange = "XJSE"`, and check the close in force in
  your sample.
- Holidays. Yahoo fills JSE public holidays with stale rows.
  [`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
  drops a day on which the index, or every stock in the sample, shows no
  volume and no price change, but data from elsewhere may keep them.
  Check the calendar with
  [`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
  on a market series built from the stocks, not only on the index, and
  rebuild returns on a clean calendar.
- Rand hedges. Firms that sell in dollars or list mainly abroad rise
  when the rand falls. Split them from domestic firms, or averages
  mislead.
- Currency. Use rand returns against a rand index for questions about
  firms, and dollar returns for questions about foreign investors.
- Survivorship. Yahoo keeps no delisted firms. For published work use a
  database with dead firms, read with
  [`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md).
- Mechanism. A currency that crashes with the shares invites a currency
  story, so test it before you tell it. Add the currency to the market
  model, and compare the slope of returns on each firm’s pre-event
  currency beta with the currency’s move, as in section 8. Here both
  reject the currency. Testing the sovereign channel directly needs bond
  yields or CDS spreads, which a study of record should add.

## References

Acemoglu, D., Johnson, S., Kermani, A., Kwak, J., & Mitton, T. (2016).
The value of connections in turbulent times: Evidence from the United
States. *Journal of Financial Economics*, 121(2), 368-391.
<https://doi.org/10.1016/j.jfineco.2015.10.001>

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

Donnelly, L. (2015, December 13). Zuma appoints Pravin Gordhan as
finance minister. *Mail & Guardian*.

Jorion, P. (1990). The exchange-rate exposure of U.S. multinationals.
*Journal of Business*, 63(3), 331-345. <https://doi.org/10.1086/296510>

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025. <https://doi.org/10.1093/rfs/hhq072>

MacKinnon, J. G., & White, H. (1985). Some heteroskedasticity-consistent
covariance matrix estimators with improved finite sample properties.
*Journal of Econometrics*, 29(3), 305-325.
<https://doi.org/10.1016/0304-4076(85)90158-7>

Munusamy, R. (2015, December 10). The unthinkable: Nene has fallen.
*Daily Maverick*.

National Treasury of South Africa (2015, December 4). Press statement on
the Fitch and S&P ratings.

Pastor, L., & Veronesi, P. (2013). Political uncertainty and risk
premia. *Journal of Financial Economics*, 110(3), 520-545.
<https://doi.org/10.1016/j.jfineco.2013.08.007>

Sefcik, S. E., & Thompson, R. (1986). An approach to statistical
inference in cross-sectional models with security abnormal returns as
dependent variable. *Journal of Accounting Research*, 24(2), 316-334.
<https://doi.org/10.2307/2491136>
