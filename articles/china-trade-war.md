# China event study: the 2018 US tariff announcements

**Abstract.** When the US government announced tariffs on Chinese goods
in 2018, which of China’s largest listed companies lost, and why? This
case study follows the main event of Huang, Lin, Liu and Tang (2023),
the US presidential memorandum of 22 March 2018, and the final tariff
lists of June and September, with free daily prices of 117 large A
shares from Yahoo Finance. Over the three days around the memorandum the
average stock lost 4.0 percent, close to the 4.1 percent the paper
reports for all nonfinancial firms, but that was the fall of the two
exchange indices: the abnormal return is -0.07 percent. Which firms did
better or worse than the market was not all noise. The firms that beat
or trailed their beta on 23 March did so again around the final list of
19 June. Of 240 trading days in the year before the June list, 23 March
is the third best predictor of the June abnormal returns, while the
three other largest falls of the Shanghai index rank 53rd or lower. The
exposure varies within sectors, and an electronics and appliance label,
our stand-in for US sales, adds nothing once the March reaction is
known. Earlier US trade actions and the September list show no such
link, and with six news days tested, a Bonferroni bound puts the p-value
at 0.075. Along the way the article shows how to flag A-share limit hits
with
[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md),
how a limit and a long trading halt turned one day of news about ZTE
into eight days of returns, and how to keep suspended days out of the
estimates.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
pct <- function(x, digits = 1) sprintf(paste0("%.", digits, "f"), 100 * x)
pick <- function(res, group, w, test = "t", what = if (test == "t") "estimate" else "statistic") {
  res[[what]][res$group == group & res$window_start == w[1] & res$window_end == w[2] & res$test == test]
}
```

## 1. The events and the paper

On Thursday 22 March 2018 the US president signed a memorandum under
Section 301 of the Trade Act of 1974 that proposed tariffs on about USD
50 billion of imports from China and gave the US Trade Representative 15
days to list the products. The signing took place during the US trading
day (a PBS NewsHour report on it is time-stamped 13:29 Washington time),
and the Dow Jones index fell 2.9 percent. The Shanghai and Shenzhen
exchanges had closed at 15:00 Beijing time, which was 03:00 in
Washington, so the first session that could price the news was Friday 23
March. That is day 0.

The memorandum and two later rounds have clean dates in China:

| Day 0 in China | News in Washington | What happened |
|----|----|----|
| Fri 23 March 2018 | Thu 22 March, US trading hours | Section 301 memorandum |
| Tue 19 June 2018 | Fri 15 June, and Mon 18 June evening | Final list of USD 50 billion (25% on USD 34 billion from 6 July), then an order to list USD 200 billion more |
| Tue 18 September 2018 | Mon 17 September, evening | 10% on USD 200 billion from 24 September, rising to 25% on 1 January 2019 |

The final list came out on Friday 15 June, after the Chinese close, and
the mainland markets were shut on Monday 18 June for the Dragon Boat
Festival. That evening in Washington the president ordered a list of USD
200 billion more, a few hours before Tuesday’s open, so day 0 on 19 June
carries both pieces of news. On that day Bloomberg counted 1,023
mainland stocks that fell by the 10% limit. The September list was
announced on Monday evening in Washington and priced on Tuesday 18
September. The rounds of early April are left out: several announcements
fell between 2 and 5 April, as Huang et al. (2023) note, and the
mainland markets closed on 5 and 6 April for the Qingming festival.

Huang et al. (2023) study mostly US firms. For China they match 2,588
nonfinancial listed firms from CSMAR to the 2016 customs records and
measure each firm’s exports to the US as a share of its revenue. The raw
return from day -1 to day +1 around 23 March averages -4.1%, and a firm
with 10 percentage points more of its revenue from US exports lost about
1.3 percentage points more. That share is not in free data. We use a
coarser stand-in: a hand classification of each company by its main
business.

## 2. Data and how to rebuild it

The script `data-raw/case_china-trade-war.R` downloads daily prices of
117 large A shares and the two exchange indices from Yahoo Finance with
quantmod, keeps February 2017 to October 2018, and saves the file this
article reads. Nothing needs an account:

``` r

# Data for vignettes/articles/china-trade-war.Rmd: daily prices of large
# A shares on the Shanghai and Shenzhen stock exchanges and the two exchange
# indices, February 2017 to October 2018, from Yahoo Finance through
# quantmod. Free, no account. Saves vignettes/articles/data/china-trade-war.rds.
#
# Run from the package root:
#   Rscript data-raw/case_china-trade-war.R
library(eventstudyfin)
cache <- file.path(es_cache_dir(), "china-trade-war")
dir.create(cache, recursive = TRUE, showWarnings = FALSE)
from <- as.Date("2017-02-15") # 250 trading days before the first event, and some
to <- as.Date("2018-10-12") # ten trading days after the last

# Large A shares listed before 2017, by six-digit code. The sector is our own
# classification from each company's main business, not an official one.
# Haitong Securities (600837), which has since merged into Guotai Junan
# (now Guotai Haitong), is no longer on Yahoo and is left out.
firms <- read.csv(text = "
firm,name,sector
600000,Shanghai Pudong Development Bank,Banks
600015,Hua Xia Bank,Banks
600016,China Minsheng Bank,Banks
600036,China Merchants Bank,Banks
601009,Bank of Nanjing,Banks
601166,Industrial Bank,Banks
601169,Bank of Beijing,Banks
601288,Agricultural Bank of China,Banks
601328,Bank of Communications,Banks
601398,Industrial and Commercial Bank of China,Banks
601818,China Everbright Bank,Banks
601939,China Construction Bank,Banks
601988,Bank of China,Banks
601998,China CITIC Bank,Banks
000001,Ping An Bank,Banks
002142,Bank of Ningbo,Banks
600030,CITIC Securities,Insurers and brokers
600999,China Merchants Securities,Insurers and brokers
601211,Guotai Junan Securities,Insurers and brokers
601688,Huatai Securities,Insurers and brokers
000166,Shenwan Hongyuan,Insurers and brokers
000776,GF Securities,Insurers and brokers
300059,East Money Information,Insurers and brokers
601318,Ping An Insurance,Insurers and brokers
601336,New China Life Insurance,Insurers and brokers
601601,China Pacific Insurance,Insurers and brokers
601628,China Life Insurance,Insurers and brokers
600048,Poly Real Estate,Property and construction
600340,China Fortune Land Development,Property and construction
600383,Gemdale,Property and construction
600606,Greenland Holdings,Property and construction
601186,China Railway Construction,Property and construction
601390,China Railway Group,Property and construction
601668,China State Construction Engineering,Property and construction
601800,China Communications Construction,Property and construction
000002,China Vanke,Property and construction
000069,Overseas Chinese Town,Property and construction
001979,China Merchants Shekou,Property and construction
600019,Baoshan Iron and Steel,Energy and materials
600028,Sinopec,Energy and materials
600111,China Northern Rare Earth,Energy and materials
600309,Wanhua Chemical,Energy and materials
600362,Jiangxi Copper,Energy and materials
600585,Anhui Conch Cement,Energy and materials
601088,China Shenhua Energy,Energy and materials
601225,Shaanxi Coal Industry,Energy and materials
601600,Aluminum Corporation of China,Energy and materials
601857,PetroChina,Energy and materials
601899,Zijin Mining,Energy and materials
000786,Beijing New Building Materials,Energy and materials
002001,Zhejiang NHU,Energy and materials
002271,Oriental Yuhong,Energy and materials
002460,Ganfeng Lithium,Energy and materials
002466,Tianqi Lithium,Energy and materials
600009,Shanghai International Airport,Transport and utilities
600011,Huaneng Power International,Transport and utilities
600018,Shanghai International Port,Transport and utilities
600029,China Southern Airlines,Transport and utilities
600050,China United Network Communications,Transport and utilities
600115,China Eastern Airlines,Transport and utilities
600900,China Yangtze Power,Transport and utilities
601006,Daqin Railway,Transport and utilities
601111,Air China,Transport and utilities
601919,COSCO Shipping Holdings,Transport and utilities
601985,China National Nuclear Power,Transport and utilities
002352,S.F. Holding,Transport and utilities
600031,Sany Heavy Industry,Machinery and autos
600066,Yutong Bus,Machinery and autos
600104,SAIC Motor,Machinery and autos
600660,Fuyao Glass,Machinery and autos
600741,Huayu Automotive Systems,Machinery and autos
600893,AECC Aviation Power,Machinery and autos
601012,LONGi Green Energy,Machinery and autos
601633,Great Wall Motor,Machinery and autos
601727,Shanghai Electric,Machinery and autos
601766,CRRC,Machinery and autos
000157,Zoomlion,Machinery and autos
000338,Weichai Power,Machinery and autos
000425,XCMG,Machinery and autos
000625,Changan Automobile,Machinery and autos
002008,Han's Laser,Machinery and autos
002594,BYD,Machinery and autos
300124,Inovance Technology,Machinery and autos
600703,Sanan Optoelectronics,Electronics and appliances
600690,Qingdao Haier,Electronics and appliances
000063,ZTE,Electronics and appliances
000100,TCL,Electronics and appliances
000333,Midea Group,Electronics and appliances
000651,Gree Electric Appliances,Electronics and appliances
000725,BOE Technology,Electronics and appliances
000977,Inspur Electronic Information,Electronics and appliances
002050,Zhejiang Sanhua,Electronics and appliances
002236,Dahua Technology,Electronics and appliances
002241,GoerTek,Electronics and appliances
002415,Hikvision,Electronics and appliances
002456,O-film Tech,Electronics and appliances
002475,Luxshare Precision,Electronics and appliances
300408,Chaozhou Three-Circle,Electronics and appliances
600519,Kweichow Moutai,Consumer and health
600887,Inner Mongolia Yili,Consumer and health
600809,Shanxi Xinghuacun Fen Wine,Consumer and health
601888,China International Travel Service,Consumer and health
000858,Wuliangye Yibin,Consumer and health
000568,Luzhou Laojiao,Consumer and health
002304,Jiangsu Yanghe Brewery,Consumer and health
000895,Henan Shuanghui Investment,Consumer and health
002714,Muyuan Foodstuff,Consumer and health
300498,Wens Foodstuff,Consumer and health
002024,Suning.com,Consumer and health
002027,Focus Media,Consumer and health
600276,Jiangsu Hengrui Medicine,Consumer and health
600196,Shanghai Fosun Pharmaceutical,Consumer and health
600436,Zhangzhou Pientzehuang,Consumer and health
000538,Yunnan Baiyao,Consumer and health
000963,Huadong Medicine,Consumer and health
300015,Aier Eye Hospital,Consumer and health
300003,Lepu Medical,Consumer and health
", colClasses = "character")
# Shanghai codes start with 6, Shenzhen codes with 0 or 3 (300: ChiNext)
firms$exchange <- ifelse(startsWith(firms$firm, "6"), "XSHG", "XSHE")
firms$board <- ifelse(startsWith(firms$firm, "300"), "ChiNext", "main")

# Open, high, low, close, volume and adjusted close, one symbol at a time
ohlcv <- function(symbol) {
  path <- file.path(cache, paste0(symbol, ".rds"))
  if (file.exists(path)) {
    return(readRDS(path))
  }
  Sys.sleep(1) # gently: Yahoo throttles bursts
  x <- tryCatch(quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to + 1, auto.assign = FALSE),
    error = function(e) NULL
  )
  if (is.null(x)) {
    return(NULL)
  }
  cols <- c("open", "high", "low", "close", "volume", "adjusted")
  x <- data.frame(date = as.Date(zoo::index(x)), setNames(as.data.frame(x), cols))
  saveRDS(x, path)
  x
}

suffix <- vapply(firms$exchange, function(m) es_exchange(m)$yahoo_suffix, "")
prices <- do.call(rbind, lapply(seq_len(nrow(firms)), function(i) {
  p <- ohlcv(paste0(firms$firm[i], suffix[i]))
  if (is.null(p)) {
    message("Not on Yahoo: ", firms$firm[i], " ", firms$name[i])
    return(NULL)
  }
  p <- p[!is.na(p$adjusted), ]
  data.frame(
    firm = firms$firm[i], date = p$date[-1],
    ret = p$adjusted[-1] / p$adjusted[-nrow(p)] - 1,
    # millions of shares, rounded up so that any trade stays above zero
    volume = as.integer(ceiling(p$volume[-1] / 1e6)),
    # one price all day: the stock opened and stayed at its close
    one_price = p$high[-1] == p$low[-1]
  )
}))
prices <- prices[prices$date >= from & prices$date <= to, ]
rownames(prices) <- NULL

# Yahoo lacks the Shenzhen index on two trading days of 2017. Its return
# that day and the next stay missing, so neither enters the calendar.
index <- function(m) {
  p <- ohlcv(es_exchange(m)$yahoo_index)
  setNames(data.frame(p$date[-1], p$adjusted[-1] / p$adjusted[-nrow(p)] - 1), c("date", m))
}
indices <- merge(index("XSHG"), index("XSHE"), by = "date", all = TRUE)
indices <- indices[indices$date >= from & indices$date <= to, ]

# ZTE's H shares in Hong Kong, which has no daily price limit, around the
# A and H shares' common trading halt of April to June 2018
zte_h <- ohlcv(paste0("0763", es_exchange("XHKG")$yahoo_suffix))
zte_h <- zte_h[zte_h$date >= as.Date("2018-04-02") & zte_h$date <= as.Date("2018-07-13"), c("date", "close", "volume")]

saveRDS(
  list(firms = firms, prices = prices, indices = indices, zte_h = zte_h),
  "vignettes/articles/data/china-trade-war.rds",
  compress = "xz"
)
```

``` r

x <- readRDS("data/china-trade-war.rds")
table(x$firms$sector, x$firms$exchange)
#>                             
#>                              XSHE XSHG
#>   Banks                         2   14
#>   Consumer and health          12    7
#>   Electronics and appliances   13    2
#>   Energy and materials          5   11
#>   Insurers and brokers          3    8
#>   Machinery and autos           7   10
#>   Property and construction     3    8
#>   Transport and utilities       1   11
```

Yahoo keeps no delisted firms, Haitong Securities among them. A study of
record should use CSMAR or Wind, which also hold the special treatment
(ST) flags and halt notices.

## 3. What makes the A-share market different

[`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md)
holds the rules an event study depends on, with a source for each:

``` r

es_exchange("XSHG")
#> <es_exchange> XSHG (SSE): Shanghai Stock Exchange
#>   CN, CNY, Asia/Shanghai, 09:30-15:00 local
#>   Settlement T+1; price limit 10%
#>   Index: SSE Composite Index
#>   Yahoo: index 000001.SS, suffix ".SS"
es_exchange("XSHE")$limits
#>         from limit   board
#> 1 1996-12-16  0.10    main
#> 2 1998-04-22  0.05      ST
#> 3 2009-10-30  0.10 ChiNext
#> 4 2020-08-24  0.20 ChiNext
#> 5 2026-07-06  0.10      ST
```

Four of them matter here.

- Sessions. Both exchanges open with a call auction from 09:15 to 09:25
  and trade continuously from 09:30 to 11:30 and from 13:00. The last
  three minutes before the 15:00 close are a call auction (in Shanghai
  since 20 August 2018). The close is before the US opens, so US news of
  day t is priced in China on day t + 1.
- Daily price limits. A main-board stock may not close more than 10%
  above or below the previous close. In 2018 ChiNext stocks (codes
  starting 300) had the same 10% limit, and stocks under special
  treatment had 5%. ChiNext moved to 20% on 24 August 2020 and the STAR
  Market started with 20% in 2019.
  [`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
  reads the limit in force on each date.
- T+1. Under Article 3.1.4 of the Shanghai trading rules, securities
  bought may not be sold before settlement, which comes after the close,
  and A shares are not among the products allowed same-day turnaround. A
  share bought on day 0 can be sold on day 1 at the earliest.
- Trading halts. Companies halt trading for pending announcements,
  restructurings and regulatory events, sometimes for months. Yahoo
  carries the last close forward through a halt with zero volume, which
  looks like a string of zero returns.

The trading calendar comes from the Shanghai index.
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
passes it, and the long closures are the holidays:

``` r

cal <- x$indices$date[!is.na(x$indices$XSHG)]
es_check_calendar(cal, market = x$indices$XSHG[!is.na(x$indices$XSHG)])
#> <es_source_check> 3 passed, 0 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [ok  ] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
gap <- diff(cal)
data.frame(closed_from = cal[-length(cal)] + 1, reopened = cal[-1], days = as.integer(gap))[gap > 3, ]
#>     closed_from   reopened days
#> 33   2017-04-01 2017-04-05    5
#> 51   2017-04-29 2017-05-02    4
#> 70   2017-05-27 2017-05-31    5
#> 158  2017-09-30 2017-10-09   10
#> 218  2017-12-30 2018-01-02    4
#> 250  2018-02-15 2018-02-22    8
#> 280  2018-04-05 2018-04-09    5
#> 295  2018-04-28 2018-05-02    5
#> 328  2018-06-16 2018-06-19    4
#> 397  2018-09-22 2018-09-25    4
#> 401  2018-09-29 2018-10-08   10
```

Yahoo lacks the Shenzhen index on two days the market was open, so its
return on those days and the next is missing:

``` r

cal[!cal %in% x$indices$date[!is.na(x$indices$XSHE)]]
#> [1] "2017-08-28" "2017-08-29" "2017-09-04" "2017-09-05"
```

A calendar built from the Shenzhen index would skip those days and shift
event time for Shenzhen firms. Both exchanges keep the same holidays, so
we pass the Shanghai calendar to both.

## 4. The event study

Each firm is measured against the index of its own exchange, the SSE
Composite or the SZSE Component, with a market model estimated over
trading days -250 to -11. `volume` with `zero_volume = "missing"` turns
the days a stock did not trade into missing returns, and an event whose
window from day -5 to day +10 contains such a day is dropped. `study()`
builds the data for any set of events:

``` r

study <- function(events, window = c(-5, 10)) {
  es_data(x$prices, events,
    market_data = x$indices, factors = c(XSHG = "XSHG", XSHE = "XSHE"), market_by = "exchange",
    calendar = list(XSHG = cal, XSHE = cal), event_window = window,
    volume = "volume", zero_volume = "missing", quiet = TRUE
  )
}
events <- data.frame(
  event = c("Section 301 memorandum", "Final USD 50 billion list", "USD 200 billion list"),
  event_date = as.Date(c("2018-03-23", "2018-06-19", "2018-09-18"))
)
events$event <- factor(events$event, events$event)
ev <- merge(x$firms, events, by = NULL)
ev$electronics <- ev$sector == "Electronics and appliances"
d <- study(ev)
es_attrition(d)
#> # A tibble: 4 × 3
#>   step                                  n_dropped n_remaining
#>   <chr>                                     <int>       <int>
#> 1 Events in input                              NA         351
#> 2 Dropped: insufficient estimation data         1         350
#> 3 Dropped: missing event-window returns         7         343
#> 4 Final sample                                 NA         343
fit <- es_fit(d, "market")
```

Section 5.4 lists the eight events that were dropped. The raw return,
the return the market model expected and the abnormal return, summed
over days -1 to +1 and averaged over firms, in percent:

``` r

ar <- es_ar(fit) # with the event table's columns: event, sector, electronics, ...
three <- aggregate(cbind(ret, expected, ar) ~ event_id + event + sector, ar[ar$event_time %in% -1:1, ], sum)
raw <- aggregate(cbind(ret, expected, ar) ~ event, three, function(v) round(100 * mean(v), 2))
raw
#>                       event   ret expected    ar
#> 1    Section 301 memorandum -4.05    -3.98 -0.07
#> 2 Final USD 50 billion list -2.95    -4.84  1.89
#> 3      USD 200 billion list  2.38     2.20  0.18
nonfin <- !three$sector %in% c("Banks", "Insurers and brokers")
mar <- three$event == "Section 301 memorandum"
```

The same in levels, for the two indices and the equal-weighted average
of the large A shares on the days they traded, each set to 100 at the
close before day 0:

``` r

ew <- aggregate(ret ~ date, x$prices[x$prices$volume > 0, ], mean)
mk <- merge(x$indices, setNames(ew, c("date", "large")), by = "date")
lev <- do.call(rbind, lapply(seq_len(nrow(events)), function(i) {
  r <- mk[match(cal[match(events$event_date[i], cal) + -5:10], mk$date), c("XSHG", "XSHE", "large")]
  r[1, ] <- 0
  data.frame(
    event = events$event[i], event_time = -5:10,
    series = rep(c("SSE Composite", "SZSE Component", "117 large A shares"), each = 16),
    value = unlist(lapply(r, function(v) 100 * cumprod(1 + v) / prod(1 + v[1:5])))
  )
}))
ggplot(lev, aes(event_time, value, colour = series)) +
  geom_hline(yintercept = 100, colour = "grey80") +
  geom_vline(xintercept = -0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  facet_wrap(~event) +
  scale_colour_manual(values = c("grey20", "#1d5f99", "#d08c60")) +
  labs(
    x = "Trading day relative to day 0 in China", y = "Close of day -1 = 100", colour = NULL,
    title = "The two indices and the average large A share"
  ) +
  theme(legend.position = "bottom")
```

**The two indices and the average large A share**  

The indices and the large shares fell together in March and June and
rose together in September. By day +10 the SSE Composite was 2.2 percent
below its close before the memorandum, 7.8 percent below its close
before the June list, and 2.8 percent above its close before the
September list.

Around the memorandum the large A shares lost 4.05% on average, and the
nonfinancial ones 3.75%, close to the paper’s 4.1% for all nonfinancial
firms. Nearly all of it is the market: the SSE Composite fell 3.4% and
the SZSE Component 4.0% on 23 March. The tests below are for abnormal
returns. Every firm shares the event date, so the crude dependence
adjustment and the test of Kolari and Pynnonen (2010) matter more than
the cross-sectional t:

``` r

by_event <- es_split(fit, by = "event", test = c("t", "crude", "kp"), window = list(c(0, 0), c(-1, 1), c(0, 5)))
es_table(by_event)
#>  Group                     Window N   CAAR (%) Median (%) % positive t       
#>  Section 301 memorandum    (0,0)  116 1.217    1.135      74.1       5.61*** 
#>  Section 301 memorandum    (-1,1) 116 -0.073   0.026      50.9       -0.23   
#>  Section 301 memorandum    (0,5)  116 -1.530   -1.451     37.1       -3.71***
#>  Final USD 50 billion list (0,0)  113 1.578    1.690      73.5       6.02*** 
#>  Final USD 50 billion list (-1,1) 113 1.893    2.129      72.6       5.68*** 
#>  Final USD 50 billion list (0,5)  113 0.367    0.153      52.2       0.78    
#>  USD 200 billion list      (0,0)  114 0.174    -0.159     42.1       1.02    
#>  USD 200 billion list      (-1,1) 114 0.181    0.142      50.9       0.79    
#>  USD 200 billion list      (0,5)  114 0.789    0.621      57.0       2.41**  
#>  Crude t KP t  
#>  3.24*** 2.08**
#>  -0.11   -0.29 
#>  -1.67*  -1.67*
#>  4.42*** 2.16**
#>  3.06*** 2.25**
#>  0.42    0.11  
#>  0.54    0.56  
#>  0.33    0.49  
#>  1.00    1.26  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

The large stocks fell less than the indices on day 0 of the memorandum,
by 1.2 percent of abnormal return (Kolari-Pynnonen t = 2.08), and gave
it back over the next days: from day 0 to day +5 the abnormal return is
-1.5 percent (t = -1.67). On 19 June they again beat the indices, which
include many small companies, by 1.6 percent, and this time kept the
gain. The September list moved the market up, not down, and left no
abnormal return.

``` r

path <- aggregate(ar ~ event + event_time, ar[ar$window == "event", ], mean)
path <- path[order(path$event, path$event_time), ]
path$caar <- ave(path$ar, path$event, FUN = cumsum)
ggplot(path, aes(event_time, 100 * caar, colour = event)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = -0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  geom_point(size = 1.2) +
  scale_colour_manual(values = c("#9e2a2b", "#1d5f99", "#d08c60")) +
  labs(
    x = "Trading day relative to day 0 in China", y = "CAAR from day -5 (%)", colour = NULL,
    title = "117 large A shares against their exchange index"
  ) +
  theme(legend.position = "bottom")
```

**117 large A shares against their exchange index**  

## 5. Price limits, T+1 and halts

### 5.1 Flagging limit hits

[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
flags each day a stock closed within half a percentage point of its
limit, with the limit in force on that date from the exchange profile:

``` r

hits <- es_limit_hits(x$prices, setNames(x$firms$exchange, x$firms$firm))
hits$hit <- hits$limit_up | hits$limit_down
colSums(with(hits, cbind(limit_up, limit_down, locked = hit & one_price & volume > 0)), na.rm = TRUE)
#>   limit_up limit_down     locked 
#>        111         66         22
```

The profile holds the main-board limit. For a sample with ChiNext or
STAR stocks after 2020, or stocks under special treatment, give each
firm its board and pass the limits. In 2018 every board in this sample
had 10%, so the flags are the same:

``` r

by_board <- es_limit_hits(x$prices, setNames(x$firms$board, x$firms$firm),
  limits = c(main = 0.10, ChiNext = 0.10)
)
identical(by_board$limit_up, hits$limit_up)
#> [1] TRUE
```

That is one hit in 268 firm-days. A locked day is one at the limit with
a single price all day: orders queued at the limit and the other side
never came, so the close says only that the price wanted to go further.
In the event windows, from day -1 to day +5:

``` r

ar <- merge(ar, hits[c("firm", "date", "limit_up", "limit_down", "one_price")], by = c("firm", "date"))
at_limit <- ar[ar$event_time %in% -1:5 & (ar$limit_up | ar$limit_down), ]
at_limit$name <- x$firms$name[match(at_limit$firm, x$firms$firm)]
at_limit[order(at_limit$event, at_limit$event_time), c("name", "event", "event_time", "ret", "ar", "one_price")]
#>                                   name                     event event_time
#> 1638                   Ganfeng Lithium    Section 301 memorandum          0
#> 919      Inspur Electronic Information    Section 301 memorandum          1
#> 1030                      Zhejiang NHU Final USD 50 billion list          0
#> 1654                   Ganfeng Lithium Final USD 50 billion list          0
#> 2554           China Southern Airlines Final USD 50 billion list          4
#> 2986            China Eastern Airlines Final USD 50 billion list          4
#> 4106                         Air China Final USD 50 billion list          4
#> 4262        China Railway Construction      USD 200 billion list          0
#> 5046 China Communications Construction      USD 200 billion list          0
#> 1673                   Ganfeng Lithium      USD 200 billion list          3
#> 4121                         Air China      USD 200 billion list          3
#>              ret          ar one_price
#> 1638 -0.09999962 -0.04748787     FALSE
#> 919   0.10009817  0.08480291     FALSE
#> 1030 -0.10005663 -0.04774114     FALSE
#> 1654 -0.10005071 -0.03266124     FALSE
#> 2554 -0.09741553 -0.08614622     FALSE
#> 2986 -0.10013178 -0.08957516     FALSE
#> 4106 -0.10027598 -0.08933026     FALSE
#> 4262  0.10010205  0.07781407     FALSE
#> 5046  0.09982032  0.07993725     FALSE
#> 1673  0.09996546  0.07755516     FALSE
#> 4121  0.10052896  0.06382576     FALSE
```

Three day-0 returns stopped at the floor (Ganfeng Lithium in March,
Zhejiang NHU and Ganfeng in June) and two at the ceiling (two
construction companies in September), whatever the news was worth.

### 5.2 One day of news, eight days of returns: ZTE

The cleanest view of what a limit does to a day-0 return comes from a
firm with shares on two markets. The US Commerce Department’s denial
order of 15 April 2018 cut ZTE off from US suppliers. ZTE halted its A
shares in Shenzhen and its H shares in Hong Kong on 17 April. Both
resumed on 13 June, after a settlement with the US. Hong Kong has no
daily price limit (`es_exchange("XHKG")`):

``` r

zte_a <- x$prices[x$prices$firm == "000063" & x$prices$date >= as.Date("2018-06-13"), ]
h <- x$zte_h
h$ret <- c(NA, h$close[-1] / h$close[-nrow(h)] - 1)
zte <- merge(zte_a[c("date", "ret", "one_price")], h[c("date", "ret")], by = "date", suffixes = c("_a", "_h"))
zte$cum_a <- cumprod(1 + zte$ret_a) - 1
zte$cum_h <- cumprod(1 + zte$ret_h) - 1
head(zte, 10)
#>          date       ret_a one_price       ret_h       cum_a      cum_h
#> 1  2018-06-13 -0.09996801      TRUE -0.41562501 -0.09996801 -0.4156250
#> 2  2018-06-14 -0.10007106      TRUE -0.01069518 -0.19003517 -0.4218750
#> 3  2018-06-15 -0.10015768      TRUE -0.11486485 -0.27115936 -0.4882812
#> 4  2018-06-19 -0.09991241      TRUE -0.24809160 -0.34397959 -0.6152344
#> 5  2018-06-20 -0.09980514      TRUE  0.19999992 -0.40945380 -0.5382813
#> 6  2018-06-21 -0.10005418      TRUE -0.01015227 -0.46854041 -0.5429688
#> 7  2018-06-22 -0.09975971      TRUE  0.01367520 -0.52155867 -0.5367188
#> 8  2018-06-25 -0.10013338     FALSE -0.01517701 -0.56946661 -0.5437500
#> 9  2018-06-26 -0.01483693     FALSE  0.04452050 -0.57585441 -0.5234375
#> 10 2018-06-27 -0.03237947     FALSE -0.03442624 -0.58958801 -0.5398438
```

On the first day the H shares lost 41.6 percent and the A shares the 10%
allowed. The A shares then fell by the limit in each of the next 7
sessions, all but the last at one price. On 25 June the lock broke: the
stock traded at many prices, though it still closed at the limit, with a
cumulative loss of 56.9 percent against 54.4 for the H shares. A day-0
return would have measured less than a fifth of the loss.

``` r

long <- rbind(
  data.frame(date = zte$date, market = "A shares, Shenzhen (10% limit)", cum = zte$cum_a),
  data.frame(date = zte$date, market = "H shares, Hong Kong (no limit)", cum = zte$cum_h)
)
ggplot(long, aes(date, 100 * cum, colour = market)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_line(linewidth = 0.8) +
  geom_point(size = 1.2) +
  scale_colour_manual(values = c("#9e2a2b", "#1d5f99")) +
  labs(
    x = NULL, y = "Return since the halt of 17 April (%)", colour = NULL,
    title = "ZTE after trading resumed on 13 June 2018"
  ) +
  theme(legend.position = "bottom")
```

**ZTE after trading resumed on 13 June 2018**  

### 5.3 What happens after a limit hit

Kim and Rhee (1997) find on the Tokyo Stock Exchange that price limits
delay price discovery: a stock stopped at its limit keeps moving toward
its equilibrium price on the following days. T+1 adds a second friction
in China, since a buyer at the limit cannot sell until the next session.
Do the large A shares keep moving after a limit hit? Taking every first
hit of a stock (none in the five days before) as an event:

``` r

first <- hits[hits$hit %in% TRUE, ]
first <- first[order(first$firm, first$date), ]
pos <- match(first$date, cal)
prev <- c(NA, pos[-length(pos)])
first <- first[is.na(prev) | first$firm != c("", first$firm[-nrow(first)]) | pos - prev > 5, ]
first$direction <- ifelse(first$limit_up, "Limit up", "Limit down")
first$exchange <- x$firms$exchange[match(first$firm, x$firms$firm)]
d_hit <- study(data.frame(firm = first$firm, event_date = first$date, first[c("direction", "exchange")]), c(-3, 5))
after <- es_split(es_fit(d_hit, "market", quiet = TRUE), by = "direction", window = list(c(0, 0), c(1, 1), c(1, 5)))
es_table(after)
#>  Group      Window N  CAAR (%) Median (%) % positive t         BMP t    
#>  Limit down (0,0)  31 -7.729   -8.065     0.0        -22.29*** -17.50***
#>  Limit down (1,1)  31 -0.691   0.280      51.6       -1.45     -1.70*   
#>  Limit down (1,5)  31 -0.309   -1.174     45.2       -0.27     -0.50    
#>  Limit up   (0,0)  62 8.682    9.019      100.0      51.52***  22.74*** 
#>  Limit up   (1,1)  62 0.156    -0.115     48.4       0.47      0.19     
#>  Limit up   (1,5)  62 -0.001   -1.160     40.3       -0.00     -0.16    
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

``` r

autoplot(after) +
  scale_colour_manual(values = c("#9e2a2b", "#1d5f99")) +
  scale_fill_manual(values = c("#9e2a2b", "#1d5f99")) +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(
    x = "Trading day relative to the first limit hit", colour = NULL, fill = NULL,
    title = "CAAR around the first limit hit of a stock, by direction"
  )
```

**CAAR around the first limit hit of a stock, by direction**  

The day-0 abnormal returns are large by construction. Afterwards the
drift is small: -0.7 percent on the day after a limit-down hit (BMP t =
-1.70) and 0.2 percent after a limit-up hit, and nothing over days +1 to
+5. In this sample a hit that is not locked passes most of the news
through within the day. A locked hit like ZTE’s is different, since the
price cannot reach its level at all, and such hits are rare among large
firms.

### 5.4 Halts

The eight events that
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
dropped all come from halts:

``` r

dropped <- d$events[d$events$status != "ok", c("name", "event", "reason", "n_event_missing")]
as.data.frame(dropped[order(dropped$event), ])
#>                  name                     event
#> 1     Wanhua Chemical    Section 301 memorandum
#> 2 China Railway Group Final USD 50 billion list
#> 3      Tianqi Lithium Final USD 50 billion list
#> 4   Shanghai Electric Final USD 50 billion list
#> 5                 ZTE Final USD 50 billion list
#> 6     Wanhua Chemical      USD 200 billion list
#> 7         Midea Group      USD 200 billion list
#> 8       Yunnan Baiyao      USD 200 billion list
#>                                                      reason n_event_missing
#> 1 missing event-window returns (16 > max_missing_event = 0)              16
#> 2 missing event-window returns (16 > max_missing_event = 0)              16
#> 3  missing event-window returns (6 > max_missing_event = 0)               6
#> 4 missing event-window returns (16 > max_missing_event = 0)              16
#> 5  missing event-window returns (2 > max_missing_event = 0)               2
#> 6  insufficient estimation data (99 < min_estimation = 100)               1
#> 7 missing event-window returns (16 > max_missing_event = 0)              16
#> 8 missing event-window returns (10 > max_missing_event = 0)              10
```

Wanhua Chemical did not trade from December 2017 to June 2018, so it has
no returns around the memorandum, and the halt leaves it 99 estimation
days before the September event, one short of the minimum. Without
`zero_volume = "missing"`, these halts would enter the study as runs of
zero returns: an event window with “no reaction”, and an estimation
window that understates the stock’s variance.

## 6. Who lost more

The paper finds that Chinese firms selling more in the US lost more. The
nearest free stand-in is the sector. We regress each nonfinancial firm’s
CAR from day -1 to day +1 on event dummies and an indicator for
electronics and appliance makers, whose products (telecom equipment,
surveillance cameras, phone components, household appliances) are the
most traded abroad. We have not measured how much of each firm’s revenue
comes from the US. Banks, brokers and insurers are left out, as in the
paper:

``` r

car <- es_car(fit, c(-1, 1))
cs <- es_cross_section(
  car[!car$sector %in% c("Banks", "Insurers and brokers"), ],
  car ~ 0 + event + event:electronics
)
cs
#> <es_cross_section> CAR on 262 events: OLS, HC3 standard errors
#>  term                                           estimate std_error t    
#>  eventSection 301 memorandum                    0.00612  0.00396   1.54 
#>  eventFinal USD 50 billion list                 0.02134  0.00443   4.82 
#>  eventUSD 200 billion list                      0.00594  0.00256   2.32 
#>  eventSection 301 memorandum:electronicsTRUE    -0.01825 0.01026   -1.78
#>  eventFinal USD 50 billion list:electronicsTRUE -0.00475 0.01185   -0.40
#>  eventUSD 200 billion list:electronicsTRUE      -0.02194 0.01250   -1.76
#>  p_value sig
#>  0.124      
#>  <0.001  ***
#>  0.021   ** 
#>  0.077   *  
#>  0.689      
#>  0.080   *  
#>   R-squared 0.146, adjusted 0.129; largest VIF 1.2 (eventSection 301 memorandum:electronicsTRUE)
```

Around the memorandum the electronics and appliance makers lost 1.8
percentage points more than other nonfinancial firms (p = 0.08), and
around the September list 2.2 points more (p = 0.08). The sign agrees
with the paper, the evidence is weak, and the classification is ours.
All firms share each event date, so the standard errors understate the
uncertainty a little: the average correlation of the firms’
estimation-window residuals is 0.041.

Around the memorandum banks fell most against their index. Each firm’s
CAR, with the mean of its sector as a black bar and the sectors in the
order of their means. One day of sixteen banks cannot tell trade news
from other news:

``` r

m <- car[car$event == "Section 301 memorandum", c("name", "sector", "car")]
m <- m[order(m$car), ]
sectors <- names(sort(tapply(m$car, m$sector, mean)))
m$row <- match(m$sector, sectors)
set.seed(1)
m$y <- m$row + runif(nrow(m), -0.2, 0.2)
ends <- data.frame(
  car = m$car[c(1, nrow(m))], y = m$row[c(1, nrow(m))] - 0.38,
  label = m$name[c(1, nrow(m))], hjust = c(0, 1)
)
ggplot(m, aes(100 * car, y)) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_point(aes(colour = sector == "Electronics and appliances"), alpha = 0.7, size = 1.8) +
  geom_segment(
    data = aggregate(car ~ row, m, mean),
    aes(xend = 100 * car, y = row - 0.3, yend = row + 0.3), linewidth = 1.2
  ) +
  geom_text(data = ends, aes(label = label, hjust = hjust), size = 3, colour = "grey30") +
  scale_y_continuous(breaks = seq_along(sectors), labels = sectors, expand = expansion(add = 0.5)) +
  scale_colour_manual(values = c("#1d5f99", "#9e2a2b"), guide = "none") +
  labs(
    x = "CAR from day -1 to day +1 around 23 March 2018 (%)", y = NULL,
    title = "Abnormal returns around the memorandum, by sector"
  )
```

**Abnormal returns around the memorandum, by sector**  

## 7. The same firms, round after round

The mechanism in Huang et al. (2023) is a trait of each firm: how much
of its business runs through trade with the United States. A trait does
not change between March and June. If the market priced it, the firms
that did better or worse than their beta predicted on one round of
tariff news should do so again on the next, whatever the trait is. That
is a test that needs no customs data, and it asks more of the data than
a sector label does.

`es_ar(estimation = TRUE)` returns each firm’s abnormal return on every
day of the estimation window. We fit each event on its own, so that the
earlier rounds fall inside its estimation window, regress the
nonfinancial firms’ CARs from day -1 to day +1 on each earlier day’s
abnormal returns, and rank the days by the absolute t statistic of the
slope. The days to look at were fixed from the news before any rank was
computed. For the memorandum they are three earlier US trade actions in
its estimation window: on 14 August 2017 the president ordered the Trade
Representative to consider a Section 301 inquiry into China, on 22
January 2018 the United States announced safeguard tariffs on washing
machines and solar panels, and on 1 March 2018 the president said he
would put tariffs on steel and aluminium. Each was announced in
Washington after the Chinese close, so it is priced on the next session.
For the June list the day to look at is the memorandum’s day 0, and for
the September list both earlier rounds. The session after each news day
is a check, since the news should be priced on the first one:

``` r

fin_sectors <- c("Banks", "Insurers and brokers")
fit_mar <- es_fit(study(ev[ev$event == s301, ]), "market")
fit_jun <- es_fit(study(ev[ev$event == "Final USD 50 billion list", ]), "market")
fit_sep <- es_fit(study(ev[ev$event == "USD 200 billion list", ]), "market")
day_rank <- function(target, pre) {
  target <- target[!target$sector %in% fin_sectors, ]
  pre <- pre[pre$window == "estimation", ]
  out <- do.call(rbind, lapply(split(pre, pre$date), function(g) {
    s <- summary(lm(target$car ~ g$ar[match(target$event_id, g$event_id)]))$coefficients
    data.frame(date = g$date[1], slope = s[2, 1], t = s[2, 3])
  }))
  out$rank <- rank(-abs(out$t))
  out$of <- nrow(out)
  out
}
scans <- list(
  "Section 301 memorandum" = day_rank(es_car(fit_mar, c(-1, 1)), es_ar(fit_mar, estimation = TRUE)),
  "Final USD 50 billion list" = day_rank(es_car(fit_jun, c(-1, 1)), es_ar(fit_jun, estimation = TRUE)),
  "USD 200 billion list" = day_rank(es_car(fit_sep, c(-1, 1)), es_ar(fit_sep, estimation = TRUE))
)
picked <- data.frame(
  car_of = rep(names(scans), c(6, 2, 4)),
  date = as.Date(c(
    "2017-08-15", "2017-08-16", "2018-01-23", "2018-01-24", "2018-03-02", "2018-03-05",
    "2018-03-23", "2018-03-26", "2018-03-23", "2018-03-26", "2018-06-19", "2018-06-20"
  )),
  news = rep(c(
    "Section 301 inquiry ordered", "Washer and solar tariffs", "Steel and aluminium tariffs",
    "Section 301 memorandum", "Section 301 memorandum", "Final USD 50 billion list"
  ), each = 2)
)
picked$news[c(FALSE, TRUE)] <- "(session after)"
picked <- do.call(rbind, lapply(split(picked, picked$car_of), function(p) merge(p, scans[[p$car_of[1]]], by = "date")))
picked <- picked[order(match(picked$car_of, names(scans)), picked$date), ]
rownames(picked) <- NULL
picked[c("slope", "t")] <- round(picked[c("slope", "t")], 2)
picked
#>          date                    car_of                        news slope     t
#> 1  2017-08-15    Section 301 memorandum Section 301 inquiry ordered -0.53 -2.13
#> 2  2017-08-16    Section 301 memorandum             (session after)  0.24  1.11
#> 3  2018-01-23    Section 301 memorandum    Washer and solar tariffs  0.06  0.27
#> 4  2018-01-24    Section 301 memorandum             (session after)  0.40  1.98
#> 5  2018-03-02    Section 301 memorandum Steel and aluminium tariffs  0.12  0.53
#> 6  2018-03-05    Section 301 memorandum             (session after)  0.52  2.29
#> 7  2018-03-23 Final USD 50 billion list      Section 301 memorandum  0.69  4.05
#> 8  2018-03-26 Final USD 50 billion list             (session after) -0.24 -1.59
#> 9  2018-03-23      USD 200 billion list      Section 301 memorandum  0.08  0.56
#> 10 2018-03-26      USD 200 billion list             (session after) -0.15 -1.44
#> 11 2018-06-19      USD 200 billion list   Final USD 50 billion list  0.07  0.58
#> 12 2018-06-20      USD 200 billion list             (session after)  0.24  2.25
#>    rank  of
#> 1    44 240
#> 2   112 240
#> 3   201 240
#> 4    52 240
#> 5   164 240
#> 6    39 240
#> 7     3 240
#> 8    59 240
#> 9   188 240
#> 10   96 240
#> 11  186 240
#> 12   42 240
```

The memorandum’s day 0 ranks 3 of 240 earlier days as a predictor of the
June CAR, with the positive slope a common exposure implies (t = 4.1).
None of the other 11 days in the table ranks higher than 39. The rank is
the test, as in Cohn, Johnson, Liu and Wardlaw (2026): treating every
earlier day as a placebo, a day chosen in advance with rank 3 has a
p-value of about 0.013. We tested 6 news days and one passed, so a
Bonferroni bound for the best of them is 0.075.

A simpler story would be that the same large firms hold up on any day
the index falls. The SSE Composite fell 3.4 percent on 23 March. The
three other largest falls of the index in the same window, on 9 February
2018, 6 February 2018 and 30 May 2018, rank 236, 174 and 53 of 240. A
market sell-off does not predict which firms lost in June. The
memorandum does:

``` r

ggplot(jun_scan, aes(date, t)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_point(colour = "grey55", size = 1.2) +
  geom_point(data = selloffs, colour = "#1d5f99", size = 2.5) +
  geom_point(data = mar_in_jun, colour = "#9e2a2b", size = 2.5) +
  geom_text(data = mar_in_jun, aes(label = "23 March"), hjust = -0.2, size = 3.2, colour = "#9e2a2b") +
  labs(
    x = NULL, y = "t of the slope",
    title = "Which earlier day best predicts the June list's winners and losers?",
    subtitle = "Red: the memorandum's day 0. Blue: the three other largest falls of the SSE Composite"
  )
```

**Which earlier day best predicts the June list's winners and
losers?**  
Red: the memorandum's day 0. Blue: the three other largest falls of the
SSE Composite

``` r

pre_jun <- es_ar(fit_jun, estimation = TRUE)
pre_jun <- pre_jun[pre_jun$date == as.Date("2018-03-23"), ]
k_jun <- es_car(fit_jun, c(-1, 1))
k_jun <- k_jun[!k_jun$sector %in% fin_sectors, ]
k_jun$ar_0323 <- pre_jun$ar[match(k_jun$event_id, pre_jun$event_id)]
k_jun$electronics <- k_jun$sector == "Electronics and appliances"
es_cross_section(k_jun, car ~ electronics + ar_0323)
#> <es_cross_section> CAR on 85 events: OLS, HC3 standard errors
#>  term            estimate std_error t    p_value sig
#>  (Intercept)     0.00853  0.00446   1.91 0.060   *  
#>  electronicsTRUE 0.00120  0.01064   0.11 0.910      
#>  ar_0323         0.69552  0.16320   4.26 <0.001  ***
#>   R-squared 0.165, adjusted 0.145; largest VIF 1.0 (electronicsTRUE)
```

A firm that beat its beta by one point on 23 March beat it by 0.70 of a
point over the three days around 19 June. The electronics label adds
nothing once the March reaction is known (0.001, p = 0.91), and with a
dummy for every sector the slope on the March reaction is still 0.58
(HC3 t = 3.1). Whatever the market priced on both days varies within
sectors, which is what a firm’s own trade exposure would do.

The other rounds do not show it. The earlier trade actions rank 44, 201
and 164 as predictors of the memorandum’s CAR, the first with the wrong
sign. They targeted a few products or only opened an inquiry, while the
memorandum proposed tariffs across a broad list. The two earlier rounds
rank 188 and 186 for the September list. That list set a rate of 10
percent, below the 25 percent the administration had said in August it
was considering, and the market rose (Section 4), so its sign was not
clear in advance. One null cannot show which explanation is right.

The ranking says which firms the market treated as exposed to the March
and June news, not why. Matching it to the export shares from customs
records in Huang et al. (2023) would say whether the trait is US sales,
and a study with those shares can use the March reaction as a check that
its exposure measure captures what investors priced.

## 8. Robustness

The market model asks how a stock moved against what its beta predicts.
The market-adjusted model, the stock’s return minus its index’s, needs
no estimation window and would keep Wanhua Chemical. Dropping the events
with a limit hit from day -1 to day +5 removes the returns cut off by
rule. Over days -1 to +1:

``` r

fits <- list(
  "Market model" = fit,
  "Market-adjusted" = es_fit(d, "market_adjusted"),
  "No limit hits" = es_fit(study(ev[!paste(ev$firm, ev$event) %in% paste(at_limit$firm, at_limit$event), ]), "market")
)
rob <- do.call(rbind, lapply(names(fits), function(f) {
  s <- es_split(fits[[f]], by = "event", test = c("t", "kp"), window = c(-1, 1))$results
  data.frame(model = f, event = s$group, test = s$test, caar = round(100 * s$estimate, 2), t = round(s$statistic, 2))
}))
rob[rob$test == "kp", -3]
#>              model                     event  caar     t
#> 2     Market model    Section 301 memorandum -0.07 -0.29
#> 4     Market model Final USD 50 billion list  1.89  2.25
#> 6     Market model      USD 200 billion list  0.18  0.49
#> 8  Market-adjusted    Section 301 memorandum  0.18  0.40
#> 10 Market-adjusted Final USD 50 billion list  1.89  2.57
#> 12 Market-adjusted      USD 200 billion list  0.60  1.12
#> 14   No limit hits    Section 301 memorandum -0.18 -0.39
#> 16   No limit hits Final USD 50 billion list  1.97  2.24
#> 18   No limit hits      USD 200 billion list  0.11  0.32
```

No benchmark finds an abnormal return over the three days around the
memorandum, and all three find the large firms’ relative strength around
19 June.

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the headline null, the CAR from day -1 to day +1 of the
memorandum in the market model with the Kolari-Pynnonen test, under
every standard alternative. It takes the memorandum alone, the
abstract’s event, since the firms beat the indices on 19 June and
pooling the two would mix different news. The placebo refits the study
for each pseudo-date, so 50 of them keep the run under two minutes:

``` r

rob <- es_robustness(study(ev[ev$event == s301, ]),
  model = "market", test = "kp", window = c(-1, 1), n_sims = 50, seed = 1, quiet = TRUE
)
rob
#> <es_robustness> baseline CAAR(-1,1) = -0.0007 (market, kp test, p = 0.773), 116 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       0/7        
#>  models     4     3/4       1/4        
#>  windows    4     2/4       1/4        
#>  estimation 9     3/9       0/9        
#>  bootstrap  1     1/1       0/1        
#>  placebo    7     7/7       0/7        
#>   Diagnostics flag `correlation`, `event_dates`. Tests robust to them: `crude`, `kp`, `adj_patell`, `corrado`, `cz_sign`, `grank`, `dutta`, `date_portfolio`, `kp_overlap`, `sq` (+4 more)
#>   Minimum detectable CAR(-1,1): 0.0091 (power 80%, alpha 0.05)
#>   Skipped bootstrap: the wild bootstrap by date needs at least 5 event dates, and the sample has 1.
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob) +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(y = "CAAR(-1, 1) around the memorandum", title = "The memorandum's abnormal return across specifications")
```

**The memorandum's abnormal return across specifications**  
Dashed line: baseline estimate

No test rejects over the three days, under any estimation window or
against the placebo, and the estimate changes sign across estimation
windows because it is so close to zero. The 3 specifications that reject
measure something else. The mean model finds -4.5 percent, the fall of
the market itself, which Section 4 showed in the raw returns. Day 0
alone finds the gain against the indices, 1.2 percent, and the window
from day -5 to day +5 a loss of 3.1 percent, of which 1.5 percent came
in the five days before day 0 and the rest after it.

The null is informative. The minimum detectable CAR is 0.91 percent, so
a three-day abnormal loss of even a quarter of the paper’s 4.1 percent
raw fall would have shown. The diagnostics flag the correlation of 116
firms on a single date, which rules out the cross-sectional t, Patell
and BMP tests and leaves the Kolari-Pynnonen test of the baseline. One
date is also why the wild bootstrap by date was skipped.

## 9. What the evidence says

Around the memorandum the large A shares fell with the market and no
further. They lost 4.05 percent over days -1 to +1, but against its own
index the average firm moved -0.07 percent (Kolari-Pynnonen p = 0.77),
and a minimum detectable CAR of 0.91 percent makes the null informative.
Around 19 June they beat the indices under all three benchmarks.

Which firms beat or trailed their beta was not all noise. The
memorandum’s day 0 ranks 3 of 240 earlier days as a predictor of the
June CAR, and the three other largest falls of the SSE Composite rank no
higher than 53. The link holds within sectors and the electronics label
adds nothing, so the market priced a firm-level trait on both days, not
a habit of large firms to hold up on bad days. The evidence is modest.
With 6 news days tested the Bonferroni bound is 0.075.

The ranking says which firms the market treated as exposed, not why, so
the trait need not be US sales. All firms share each event date, which
rules out the cross-sectional t and a bootstrap by date. Day 0 in June
carries two pieces of tariff news. Limit hits cut some returns short,
though the results hold without them, and halts dropped 8 events. Yahoo
keeps no delisted firms.

The export shares that Huang et al. (2023) built from customs records
would say whether the trait is US sales. CSMAR or Wind would add the
delisted firms and the halt notices. For a locked stock with H shares,
the price in Hong Kong shows what the limit held back.

## 10. Notes for your own study

- Time zones. US news during the day in Washington falls after the
  Beijing close, so day 0 is the next Chinese session. Check Chinese
  holidays too: the Dragon Boat Festival moved day 0 of June 2018 by a
  day.
- Sample. CSMAR and Wind include delisted firms, ST flags, board codes
  and halt notices. With board codes, pass board-specific limits to
  [`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md):
  20% for ChiNext from 24 August 2020 and for the STAR Market.
- Limit hits. Count them in each event window, show results with and
  without them, and extend the window to the first day a locked stock
  trades freely. H shares in Hong Kong give an unconstrained price.
- Halts. Use `volume` with `zero_volume = "missing"` (or your database’s
  halt flag), and report the dropped events.
- Market-wide news. When the event moves the whole market, an index
  model measures who lost more than the market, not what the market
  lost. The raw return and the index’s own return tell that part.
- Mechanism. When news comes in rounds, a firm’s abnormal return on an
  earlier round is a free measure of its exposure, taken before the
  event. Rank that day among all estimation days, check that large
  market days of other kinds do not rank as high, and count every day
  you test.

## References

Cohn, J. B., Johnson, T. L., Liu, Z., & Wardlaw, M. I. (2026). Past is
prologue: Inference from the cross section of returns around an event.
*Journal of Financial Economics*, 180, 104278.
<https://doi.org/10.1016/j.jfineco.2026.104278>

Huang, Y., Lin, C., Liu, S., & Tang, H. (2023). Trade networks and firm
value: Evidence from the U.S.-China trade war. *Journal of International
Economics*, 145, 103811. <https://doi.org/10.1016/j.jinteco.2023.103811>

Kim, K. A., & Rhee, S. G. (1997). Price limit performance: Evidence from
the Tokyo Stock Exchange. *Journal of Finance*, 52(2), 885-901.
<https://doi.org/10.1111/j.1540-6261.1997.tb04827.x>

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025. <https://doi.org/10.1093/rfs/hhq072>

Shanghai Stock Exchange. Trading Rules of Shanghai Stock Exchange (2026
revision), English courtesy translation, Articles 3.1.4 and 3.3.13.

ZTE Corporation. Announcement on resumption of trading, Hong Kong Stock
Exchange, 12 June 2018.

Office of the US Trade Representative (15 June 2018). USTR issues
tariffs on Chinese products in response to unfair trade practices. Press
release.

News reports: PBS NewsHour, 22 March 2018 (signing of the memorandum).
Bloomberg, 19 June 2018 (“China rout has 1,023 stocks plunging 10% in
one day”). NPR, 17 September 2018 (the USD 200 billion tariffs).
