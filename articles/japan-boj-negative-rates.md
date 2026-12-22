# Japan event study: the Bank of Japan's negative interest rate, in and out

**Abstract.** On Friday 29 January 2016 the Bank of Japan surprised
markets with a negative interest rate on part of the reserves that banks
hold with it. On Tuesday 19 March 2024 it ended the policy. With free
Yahoo Finance prices for 54 large Tokyo stocks and a TOPIX ETF as the
market, banks lost 11.3 percent relative to the market model over the
decision day and the next session in 2016, and real estate firms gained
12.9 percent, a gap of 24 percentage points (t = 15.7 with portfolio
standard errors that allow for the common event date). The banks’ loss
alone is less secure. Against 100 placebo dates it has p = 0.08 under
the Kolari and Pynnonen test and p = 0.01 under the generalized rank
test. The losses followed business models, not industry labels. Seven
Bank, which runs ATMs rather than lending, lost 1.7 percent while the
other banks lost 7 to 16. Life insurers, whose guaranteed long-term
policies make them sensitive to long rates, lost 13.5 and 17.5 percent,
while all three non-life insurers gained. Both gaps are larger than in
any of 199 earlier two-day windows. The exit in 2024, which markets
largely expected, did not reverse the pattern. Both decisions came out
within minutes of 12:30 Tokyo time, when trading resumes after the lunch
break, so day 0 is the decision day. The article shows
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
and
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md)
on industry groups, and why standard errors that treat firms on the same
date as independent overstate the evidence.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
pct <- function(x, digits = 1) sprintf(paste0("%.", digits, "f"), 100 * x)
```

## 1. The decisions and the papers

The Policy Board met on 28 and 29 January 2016. The minutes record that
the meeting ended at 12:31 on Friday 29 January. By five votes to four,
the Board decided to charge minus 0.1 percent on part of the current
account balances that financial institutions hold at the Bank, under a
three-tier system in which the other parts of each balance earn a
positive rate or zero. The rate applied from the reserve maintenance
period starting 16 February 2016. Reuters reported the same day that
Governor Kuroda had said the week before that he was not thinking of a
negative rate, and that the Nikkei 225 swung between gains and losses
before closing 2.8 percent higher.

The exit came at the meeting of 18 and 19 March 2024, which ended at
12:28 on Tuesday 19 March. By seven votes to two, the Board set the
overnight call rate at around 0 to 0.1 percent from 21 March, ended
yield curve control and stopped buying ETFs and J-REITs. The statement
also said that financial conditions would stay accommodative for the
time being. Reuters reported that many market participants had expected
the end of negative rates in March or April, so a large part of this
news was priced before day 0.

Ampudia and Van den Heuvel (2022) give the prediction for banks. In
high-frequency data around ECB announcements, a surprise rate cut raises
bank share prices in normal times, but lowers them once rates are near
or below zero, and more so for banks funded by deposits, because banks
cannot pass negative rates on to retail depositors. Japanese banks are
funded mainly by deposits. For real estate, Honda and Inoue (2019) find
that the negative rate policy had expansionary effects on the Japanese
economy, residential investment included. Lower discount rates and
cheaper mortgages both favour property owners and developers.

This page pairs with the US case study [FOMC announcements and industry
returns](https://mikenguyen13.github.io/eventstudyfin/articles/fomc-industries.md),
which measures policy surprises from futures prices and asks how
industries load on them across many meetings. Here there are two
decisions and a simpler question: which industries won and lost on each
day, and how sure can we be with every firm reacting on the same date?

## 2. Data and how to rebuild it

The script `data-raw/case_japan-boj-negative-rates.R` downloads daily
prices of 54 large Tokyo stocks, the Nikkei 225 and the NEXT FUNDS TOPIX
ETF (code 1306) from Yahoo Finance with
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
keeps about fourteen months before and two months after each decision,
and saves one small file. Yahoo does not carry TOPIX itself, so the ETF
stands in for it.

``` r

# Data for vignettes/articles/japan-boj-negative-rates.Rmd: daily returns
# of large stocks on the Tokyo Stock Exchange, the Nikkei 225 and a TOPIX
# ETF around two Bank of Japan decisions, the adoption of negative interest
# rates (29 January 2016) and their end (19 March 2024). Yahoo Finance
# through es_source_yahoo() (quantmod). Free, no account. Saves
# the file the article reads, vignettes/articles/data/japan-boj-negative-rates.rds.
#
# Run from the package root:
#   Rscript data-raw/case_japan-boj-negative-rates.R
library(eventstudyfin)
cache <- file.path(es_cache_dir(), "japan-boj-negative-rates")

# Large stocks listed under the same code in 2015 and 2024. Groups are our
# own, by main business. Banks whose code changed when they formed a holding
# company (Shizuoka, Iyo, Kyoto) or merged (Yokohama) are not on Yahoo under
# their 2016 codes and are left out.
firms <- read.csv(text = "
firm,name,group
8306,Mitsubishi UFJ Financial Group,Banks
8316,Sumitomo Mitsui Financial Group,Banks
8411,Mizuho Financial Group,Banks
8308,Resona Holdings,Banks
8309,Sumitomo Mitsui Trust Holdings,Banks
8331,Chiba Bank,Banks
8354,Fukuoka Financial Group,Banks
8334,Gunma Bank,Banks
8359,Hachijuni Bank,Banks
8366,Shiga Bank,Banks
8377,Hokuhoku Financial Group,Banks
8418,Yamaguchi Financial Group,Banks
8381,San-in Godo Bank,Banks
8304,Aozora Bank,Banks
8410,Seven Bank,Banks
7182,Japan Post Bank,Banks
8766,Tokio Marine Holdings,Insurers
8725,MS&AD Insurance Group,Insurers
8630,Sompo Holdings,Insurers
8750,Dai-ichi Life Holdings,Insurers
8795,T&D Holdings,Insurers
7181,Japan Post Insurance,Insurers
8604,Nomura Holdings,Other financials
8601,Daiwa Securities Group,Other financials
8591,ORIX,Other financials
8473,SBI Holdings,Other financials
8801,Mitsui Fudosan,Real estate
8802,Mitsubishi Estate,Real estate
8830,Sumitomo Realty and Development,Real estate
3289,Tokyu Fudosan Holdings,Real estate
3231,Nomura Real Estate Holdings,Real estate
3003,Hulic,Real estate
8804,Tokyo Tatemono,Real estate
1878,Daito Trust Construction,Real estate
7203,Toyota Motor,Others
7267,Honda Motor,Others
6758,Sony,Others
6501,Hitachi,Others
6954,Fanuc,Others
6861,Keyence,Others
4063,Shin-Etsu Chemical,Others
8058,Mitsubishi Corporation,Others
8031,Mitsui and Co,Others
9432,Nippon Telegraph and Telephone,Others
9433,KDDI,Others
9984,SoftBank Group,Others
4502,Takeda Pharmaceutical,Others
2914,Japan Tobacco,Others
9020,East Japan Railway,Others
9501,Tokyo Electric Power,Others
9503,Kansai Electric Power,Others
3382,Seven and i Holdings,Others
9983,Fast Retailing,Others
6098,Recruit Holdings,Others
", colClasses = "character")

# One Yahoo source for the Tokyo Stock Exchange: it adds the ".T" suffix
# and uses the exchange's index, the Nikkei 225. buffer_days covers a year
# of estimation data before each decision.
events <- data.frame(event_date = as.Date(c("2016-01-29", "2024-03-19")))
src <- es_source_yahoo(exchange = "XTKS", buffer_days = 420, cache = cache)
got <- src$fetch(events = merge(firms["firm"], events, by = NULL))
# A TOPIX ETF (NEXT FUNDS TOPIX, 1306) stands in for TOPIX, which Yahoo
# does not carry
topix <- es_source_yahoo(market = "1306.T", exchange = "XTKS", buffer_days = 420, cache = cache)$fetch(
  events = data.frame(firm = "7203", event_date = events$event_date)
)

# Keep about fourteen months before and two months after each decision
keep <- function(x) {
  in_2016 <- x$date >= as.Date("2014-12-01") & x$date <= as.Date("2016-03-31")
  in_2024 <- x$date >= as.Date("2023-01-04") & x$date <= as.Date("2024-05-31")
  x[in_2016 | in_2024, , drop = FALSE]
}
returns <- keep(got$returns)
rownames(returns) <- NULL
market <- keep(merge(
  setNames(got$market_data, c("date", "nikkei")),
  setNames(topix$market_data, c("date", "topix")),
  by = "date", all = TRUE
))

saveRDS(
  list(firms = firms, returns = returns, market = market),
  "vignettes/articles/data/japan-boj-negative-rates.rds",
  compress = "xz"
)
```

``` r

x <- readRDS("data/japan-boj-negative-rates.rds")
m <- x$market
table(x$firms$group)
#> 
#>            Banks         Insurers Other financials           Others 
#>               16                6                4               20 
#>      Real estate 
#>                8
```

The five groups are our own, by main business: 16 banks (the three
megabanks, trust and regional banks, Japan Post Bank), 6 insurers, 4
other financial firms (Nomura, Daiwa, ORIX, SBI), 8 real estate firms
and 20 large firms from other industries. The sample holds only firms
that kept the same stock code from 2015 to 2024. Regional banks that
changed code when they formed a holding company (Shizuoka, Iyo, Kyoto)
or merged (Yokohama) are not on Yahoo under their 2016 codes and are
left out, so the bank group leans towards survivors.

## 3. What makes Tokyo different

``` r

tse <- es_exchange("XTKS")
tse
#> <es_exchange> XTKS (TSE): Tokyo Stock Exchange
#>   JP, JPY, Asia/Tokyo, 09:00-15:30 local
#>   Settlement T+2; price limit tiered
#>   Index: Nikkei 225
#>   Yahoo: index ^N225, suffix ".T"
cat(strwrap(tse$notes, 78), sep = "\n")
#> ISO 10383 lists XTKS as a segment MIC of operating MIC XJPX. Morning
#> 09:00-11:30, afternoon 12:30-15:30; continuous to 15:25, closing auction
#> (itayose) at 15:30. Close was 15:00 before 2024-11-05. Settlement T+3 -> T+2
#> for trades from 2019-07-16. Daily limits are yen amounts by base-price
#> bracket (e.g. under 100 yen: 30 yen; 100-200: 50; 200-500: 80; 500-700: 100;
#> 700-1,000: 150). All Japan values from broker pages (Matsui, au kabu.com)
#> because jpx.co.jp returned 403. TOPIX is the other main benchmark.
```

Four rules of the Tokyo Stock Exchange matter for this study.

- Lunch break. Trading stops from 11:30 to 12:30. The 2016 meeting ended
  at 12:31, one minute into the afternoon session, and the 2024 meeting
  at 12:28, two minutes before it. In both cases the morning session
  predates the news and the whole afternoon trades on it, so day 0 is
  the decision day, but its daily return mixes about two hours before
  the news with two and a half hours after it.
- The close moved. The session closed at 15:00 before 5 November 2024
  and has closed at 15:30 since. The profile holds today’s hours, so for
  older events pass `after_close = "15:00"`.
- Settlement moved from T+3 to T+2 for trades from 16 July 2019. This
  shifts ex-dividend dates relative to record dates, not returns.
- Daily price limits are yen amounts by price bracket rather than
  percentages, so the profile has no single percentage limit. This study
  does not need them.

| Decision | Meeting ended (Tokyo) | Market at that moment | Day 0 | Day +1 |
|----|----|----|----|----|
| Negative rate adopted | Fri 29 Jan 2016, 12:31 | afternoon session (opened 12:30) | 29 Jan 2016 | Mon 1 Feb 2016 |
| Negative rate ended | Tue 19 Mar 2024, 12:28 | lunch break (11:30 to 12:30) | 19 Mar 2024 | Thu 21 Mar 2024 |

Wednesday 20 March 2024 was a public holiday (Vernal Equinox Day), so
the session after the exit was on Thursday. Giving the announcement as a
date-time lets
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
place day 0 itself. The closing time decides the day for news late in
the afternoon. Had the 2016 decision come at 15:10, after that day’s
15:00 close, the profile’s 15:30 close would keep it on Friday, and only
`after_close = "15:00"` moves it to Monday:

``` r

late <- data.frame(firm = "8306", announced = as.POSIXct("2016-01-29 15:10", tz = "Asia/Tokyo"))
sapply(c(profile = "15:30", in_2016 = "15:00"), function(close) {
  d <- es_data(x$returns, late,
    market_data = m, market = "topix", event_date = "announced",
    exchange = "XTKS", after_close = close, calendar = m$date, quiet = TRUE
  )
  format(d$events$trading_date)
})
#>      profile      in_2016 
#> "2016-01-29" "2016-02-01"
```

The trading calendar comes from the market data.
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
flags the TOPIX ETF in the 2016 sample:

``` r

early <- m$date < as.Date("2020-01-01")
es_check_calendar(m$date[early], market = m$topix[early])
#> <es_source_check> 2 passed, 1 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [FAIL] market return not filled with zeros: The calendar has a market return of exactly 0 on 6 of 321 dates (e.g. `2015-02-13`, `2015-03-02`, `2015-06-15` (+3 more)), the usual sign of holidays filled with the last close.
#>   [ok  ] no gap longer than 20 days
es_check_calendar(m$date[early], market = m$nikkei[early])
#> <es_source_check> 3 passed, 0 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [ok  ] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
m[early & m$topix == 0, ]
#>           date        nikkei topix
#> 44  2015-02-13 -0.0036908987     0
#> 55  2015-03-02  0.0015396052     0
#> 126 2015-06-15 -0.0009453099     0
#> 150 2015-07-17  0.0024660431     0
#> 197 2015-09-28 -0.0131651946     0
#> 234 2015-11-20  0.0010070590     0
```

An ETF price moves in ticks and can close unchanged on a quiet day. The
Nikkei 225 moved on each of those days, so they are trading days, not
holidays filled with the last close. The two samples are also seven
years apart by design. We therefore pass the dates as a checked
calendar, which
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
takes as given.

## 4. The event study

Before any model, the raw prices. Each series below is the TOPIX ETF or
an equal-weighted average of the group’s prices, set to 100 at the close
of the session before the decision:

``` r

day0 <- setNames(as.Date(c("2016-01-29", "2024-03-19")), c("Negative rate adopted", "Negative rate ended"))
raw <- do.call(rbind, lapply(1:2, function(k) {
  t <- -10:10
  dates <- m$date[match(day0[k], m$date) + t]
  r <- merge(x$returns[x$returns$date %in% dates, ], x$firms, by = "firm")
  r <- r[r$group %in% c("Banks", "Real estate"), ]
  r <- r[order(r$firm, r$date), ]
  r$t <- t[match(r$date, dates)]
  r$value <- ave(1 + r$ret, r$firm, FUN = cumprod)
  r$value <- 100 * r$value / setNames(r$value[r$t == -1], r$firm[r$t == -1])[r$firm]
  mk <- cumprod(1 + m$topix[match(dates, m$date)])
  rbind(
    data.frame(decision = names(day0)[k], series = "TOPIX ETF", t = t, value = 100 * mk / mk[t == -1]),
    cbind(decision = names(day0)[k], setNames(aggregate(value ~ group + t, r, mean), c("series", "t", "value")))
  )
}))
raw$decision <- factor(raw$decision, names(day0))
ggplot(raw, aes(t, value, colour = series)) +
  geom_hline(yintercept = 100, colour = "grey80") +
  geom_vline(xintercept = -0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  facet_wrap(~decision) +
  scale_colour_manual(values = c(Banks = "#F8766D", "Real estate" = "#00B0F6", "TOPIX ETF" = "grey30")) +
  labs(
    x = "Trading days relative to the decision", y = "Close before day 0 = 100", colour = NULL,
    title = "Bank and real estate prices around the two decisions"
  ) +
  theme(legend.position = "bottom")
```

**Bank and real estate prices around the two decisions**  

Over days 0 and +1 in 2016 the TOPIX ETF rose 5.0 percent, the real
estate firms 16.1 percent and the banks fell 8.4 percent. In 2024 all
three rose over the same two days, the TOPIX ETF by 2.7 percent, the
banks by 3.7 percent and real estate by 5.5 percent. The models below
ask how much of each move the market explains.

Each firm enters twice, once per decision. The estimation window is the
package default, trading days -250 to -11, and the event window runs
from day -5 to day +10.

``` r

decisions <- data.frame(
  decision = c("Negative rate adopted", "Negative rate ended"),
  announced = as.POSIXct(c("2016-01-29 12:31", "2024-03-19 12:28"), tz = "Asia/Tokyo")
)
ev <- merge(x$firms, decisions, by = NULL)
ev$decision <- factor(ev$decision, decisions$decision)
ev$group <- factor(ev$group, c("Banks", "Insurers", "Other financials", "Real estate", "Others"))
study <- function(events = ev, market = "topix") {
  es_data(x$returns, events,
    market_data = m, market = market, event_date = "announced",
    exchange = "XTKS", after_close = "15:00", calendar = m$date, event_window = c(-5, 10), quiet = TRUE
  )
}
d <- study()
es_attrition(d)
#> # A tibble: 3 × 3
#>   step                                  n_dropped n_remaining
#>   <chr>                                     <int>       <int>
#> 1 Events in input                              NA         108
#> 2 Dropped: insufficient estimation data         2         106
#> 3 Final sample                                 NA         106
d$events[d$events$status == "dropped", c("name", "decision", "reason")]
#> # A tibble: 2 × 3
#>   name                 decision              reason                             
#>   <chr>                <fct>                 <chr>                              
#> 1 Japan Post Bank      Negative rate adopted insufficient estimation data (46 <…
#> 2 Japan Post Insurance Negative rate adopted insufficient estimation data (46 <…
fit <- es_fit(d, "market")
```

Japan Post Bank and Japan Post Insurance listed on 4 November 2015 and
have only 46 days of estimation data before the 2016 decision, short of
the default minimum of 100. They stay in the 2024 sample.

Across all firms the abnormal returns are small, as they must be when
the sample is close to the market itself:

``` r

es_table(es_split(fit, by = "decision", test = c("t", "kp"), window = list(c(0, 0), c(0, 1), c(0, 5))))
#>  Group                 Window N  CAAR (%) Median (%) % positive t       KP t 
#>  Negative rate adopted (0,0)  52 0.985    1.659      65.4       1.41    0.29 
#>  Negative rate adopted (0,1)  52 0.296    2.630      61.5       0.21    0.02 
#>  Negative rate adopted (0,5)  52 -3.593   0.415      53.8       -2.55** -0.51
#>  Negative rate ended   (0,0)  54 0.366    0.258      57.4       1.36    0.75 
#>  Negative rate ended   (0,1)  54 0.887    0.612      63.0       3.25*** 1.06 
#>  Negative rate ended   (0,5)  54 1.292    0.538      61.1       3.12*** 1.12 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

The usual t statistic treats the 52 or 54 firms as independent. They are
not: they share the event date, so a common shock moves them all. The
Kolari and Pynnonen (2010) version, which corrects the t statistic for
the average correlation of abnormal returns, is several times smaller.
The averages hide what matters here, which is that some industries
gained what others lost.

## 5. Who gained and who lost

### 5.1 Groups with es_split()

[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md)
runs the tests within each group and tests the difference between two of
them. We fit each decision on its own and compare real estate with
banks.

``` r

by_group <- lapply(split(ev, ev$decision), function(e) {
  es_split(es_fit(study(e), "market"),
    by = "group", compare = c("Real estate", "Banks"),
    test = c("t", "kp"), window = list(c(0, 0), c(0, 1), c(0, 5))
  )
})
by_group[["Negative rate adopted"]]
#> <es_split> CAR by `group`: Banks (15), Insurers (5), Other financials (4), Others (20), Real estate (8)
#>  Group            Window N  CAAR (%) Median (%) % positive t         KP t   
#>  Banks            (0,0)  15 -3.00    -3.50      6.7        -4.03***  -0.92  
#>  Banks            (0,1)  15 -11.28   -12.22     0.0        -11.75*** -2.72**
#>  Banks            (0,5)  15 -15.17   -15.05     6.7        -9.01***  -2.09* 
#>  Insurers         (0,0)   5 -1.21    0.83       60.0       -0.75     -0.21  
#>  Insurers         (0,1)   5 -3.37    2.63       60.0       -0.66     -0.17  
#>  Insurers         (0,5)   5 -9.49    -6.75      20.0       -2.33*    -0.69  
#>  Other financials (0,0)   4 4.85     4.30       100.0      8.35***   1.95   
#>  Other financials (0,1)   4 9.10     8.80       100.0      8.15***   3.37** 
#>  Other financials (0,5)   4 1.41     2.58       75.0       0.78      0.29   
#>  Real estate      (0,0)   8 8.14     7.85       100.0      7.19***   2.20*  
#>  Real estate      (0,1)   8 12.85    14.07      100.0      9.38***   3.17** 
#>  Real estate      (0,5)   8 6.34     5.60       100.0      5.65***   2.13*  
#>  Others           (0,0)  20 0.89     1.76       90.0       0.95      0.47   
#>  Others           (0,1)  20 3.11     3.39       85.0       2.51**    1.04   
#>  Others           (0,5)  20 1.59     1.93       75.0       1.25      0.45   
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided). 
#> Difference tests:
#>  window comparison          difference welch_t p      wilcoxon_p kruskal_p
#>  (0,0)  Real estate - Banks 0.1114     8.22    <0.001 <0.001     <0.001   
#>  (0,1)  Real estate - Banks 0.2413     14.42   <0.001 <0.001     <0.001   
#>  (0,5)  Real estate - Banks 0.2151     10.63   <0.001 <0.001     <0.001   
#>  welch_anova_p
#>  <0.001       
#>  <0.001       
#>  <0.001
by_group[["Negative rate ended"]]
#> <es_split> CAR by `group`: Banks (16), Insurers (6), Other financials (4), Others (20), Real estate (8)
#>  Group            Window N  CAAR (%) Median (%) % positive t        KP t 
#>  Banks            (0,0)  16 -0.91    -1.01      18.8       -3.39*** -0.64
#>  Banks            (0,1)  16 1.24     1.42       68.8       3.16***  0.66 
#>  Banks            (0,5)  16 0.95     1.04       68.8       2.02*    0.47 
#>  Insurers         (0,0)   6 0.35     0.60       66.7       1.04     0.45 
#>  Insurers         (0,1)   6 0.89     1.06       83.3       2.17*    0.91 
#>  Insurers         (0,5)   6 2.11     2.31       83.3       2.60**   1.14 
#>  Other financials (0,0)   4 0.93     1.07       100.0      2.87*    1.51 
#>  Other financials (0,1)   4 0.53     0.32       75.0       1.31     0.73 
#>  Other financials (0,5)   4 0.71     0.54       100.0      2.87*    1.47 
#>  Real estate      (0,0)   8 3.71     4.15       100.0      4.50***  1.81 
#>  Real estate      (0,1)   8 2.62     3.02       75.0       2.42**   0.85 
#>  Real estate      (0,5)   8 5.10     5.48       75.0       3.40**   1.24 
#>  Others           (0,0)  20 -0.06    0.20       60.0       -0.23    0.46 
#>  Others           (0,1)  20 -0.01    -0.33      45.0       -0.03    -0.26
#>  Others           (0,5)  20 -0.09    -0.58      35.0       -0.15    -0.19
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided). 
#> Difference tests:
#>  window comparison          difference welch_t p      wilcoxon_p kruskal_p
#>  (0,0)  Real estate - Banks 0.0462     5.33    <0.001 <0.001     <0.001   
#>  (0,1)  Real estate - Banks 0.0138     1.20    0.261  0.150      0.073    
#>  (0,5)  Real estate - Banks 0.0414     2.64    0.029  0.022      0.011    
#>  welch_anova_p
#>  <0.001       
#>  0.162        
#>  0.047
```

In 2016 the banks fell 3.0 percent on day 0 and 11.3 percent over days 0
and 1, relative to the market model, so most of the fall came on Monday
1 February. Real estate moved the other way, by 8.1 percent on day 0 and
12.9 percent over two days. Brokers and ORIX gained too. Insurers fell,
but less than banks and not significantly by the Kolari and Pynnonen
test.

In 2024 the signs did not flip. Banks fell 0.9 percent on day 0, then
recovered on 21 March, and real estate rose 3.7 percent on day 0. One
reading is that the rate rise itself was expected, while the promise
that conditions would stay accommodative was news, and good news for
property.

Every firm’s CAR over days 0 and 1, with the mean of each group as a
black bar, shows how uniform the 2016 moves were within the two groups:

``` r

fc <- es_car(fit, c(0, 1))
set.seed(1)
fc$group <- factor(fc$group, levels(ev$group))
fc$row <- 6 - as.integer(fc$group)
fc$y <- fc$row + runif(nrow(fc), -0.2, 0.2)
means <- aggregate(car ~ row + decision, fc, mean)
ends <- do.call(rbind, lapply(split(fc, fc$decision), function(f) {
  f <- f[order(f$car), ][c(1, nrow(f)), ]
  data.frame(decision = f$decision, car = f$car, y = f$row - 0.38, label = f$name, hjust = c(0, 1))
}))
ggplot(fc, aes(100 * car, y)) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_point(aes(colour = group), alpha = 0.6, size = 1.8) +
  geom_segment(data = means, aes(xend = 100 * car, y = row - 0.3, yend = row + 0.3), linewidth = 1.2) +
  geom_text(data = ends, aes(label = label, hjust = hjust), size = 3, colour = "grey30") +
  facet_wrap(~decision) +
  scale_y_continuous(breaks = 5:1, labels = levels(fc$group), expand = expansion(add = 0.5)) +
  scale_colour_discrete(guide = "none") +
  labs(
    x = "CAR over days 0 and 1 (%)", y = NULL,
    title = "Two-day abnormal returns of each firm, by group"
  )
```

**Two-day abnormal returns of each firm, by group**  

The difference tests of
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md)
(Welch, Wilcoxon, Kruskal-Wallis and Welch’s ANOVA) still treat firms as
independent draws, which they are not on a single date.

### 5.2 Cross-section with portfolio standard errors

[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
regresses each firm’s CAR on group and decision dummies. Without an
intercept, each coefficient is the mean CAR of one group in one
decision. The default HC3 standard errors allow each firm its own
variance but no correlation across firms. With `portfolio = TRUE` the
package follows Sefcik and Thompson (1986): each coefficient is the CAR
of a portfolio of the firms, and its standard error comes from that
portfolio’s abnormal returns in the estimation window, which keeps the
correlation between firms.

``` r

cell <- car ~ 0 + decision:group
hc3 <- es_cross_section(fit, cell, window = c(0, 1))
pf <- es_cross_section(fit, cell, window = c(0, 1), portfolio = TRUE)
lab <- function(term) paste(ifelse(grepl("adopted", term), 2016, 2024), sub(".*:group", "", term))
data.frame(
  cell = lab(pf$coef$term), car_pct = pct(pf$coef$estimate, 2),
  t_hc3 = round(hc3$coef$statistic, 2), t_portfolio = round(pf$coef$statistic, 2)
)
#>                     cell car_pct  t_hc3 t_portfolio
#> 1             2016 Banks  -11.28 -11.35       -7.21
#> 2             2024 Banks    1.24   3.06        0.73
#> 3          2016 Insurers   -3.37  -0.59       -1.57
#> 4          2024 Insurers    0.89   1.98        0.56
#> 5  2016 Other financials    9.10   7.05        5.24
#> 6  2024 Other financials    0.53   1.13        0.45
#> 7       2016 Real estate   12.85   8.77        7.64
#> 8       2024 Real estate    2.62   2.26        2.28
#> 9            2016 Others    3.11   2.44        2.49
#> 10           2024 Others   -0.01  -0.03       -0.03
```

The point estimates are the same, and the two sets of t statistics tell
different stories in 2024. HC3 makes the 2024 bank gain of 1.2 percent
look significant (t = 3.06), because the 16 banks moved together. As a
portfolio the gain is within normal day-to-day noise (t = 0.73). For
real estate in 2024 both agree that the gain is significant. In 2016 the
bank and real estate moves are far outside normal noise either way.

The two sets of t statistics side by side, with dashed lines at 1.96:

``` r

tst <- data.frame(
  group = factor(sub(".*:group", "", pf$coef$term), rev(levels(ev$group))),
  decision = factor(ifelse(grepl("adopted", pf$coef$term), "Adopted, Jan 2016", "Ended, Mar 2024")),
  HC3 = hc3$coef$statistic, Portfolio = pf$coef$statistic
)
tst <- rbind(
  cbind(tst[1:2], se = "HC3, firms independent", t = tst$HC3),
  cbind(tst[1:2], se = "Portfolio", t = tst$Portfolio)
)
ggplot(tst, aes(t, group)) +
  geom_vline(xintercept = c(-1.96, 1.96), linetype = "dashed", colour = "grey60") +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_line(aes(group = group), colour = "grey60") +
  geom_point(aes(shape = se), size = 2.4) +
  facet_wrap(~decision, scales = "free_x") +
  scale_shape_manual(values = c("HC3, firms independent" = 1, Portfolio = 16)) +
  labs(
    x = "t statistic of the two-day CAR", y = NULL, shape = NULL,
    title = "HC3 and portfolio t statistics, by group"
  ) +
  theme(legend.position = "bottom")
```

**HC3 and portfolio t statistics, by group**  

Adding the decision dummies with an interaction measures each group
against banks, which is the long-short portfolio a trader would hold:

``` r

vs_banks <- es_cross_section(fit, car ~ 0 + decision + decision:group, window = c(0, 1), portfolio = TRUE)
vs_banks
#> <es_cross_section> CAR(0,1) on 106 events: OLS, portfolio standard errors
#>  term                                                estimate std_error t    
#>  decisionNegative rate adopted                       -0.11282 0.01564   -7.21
#>  decisionNegative rate ended                         0.01235  0.01690   0.73 
#>  decisionNegative rate adopted:groupInsurers         0.07916  0.01659   4.77 
#>  decisionNegative rate ended:groupInsurers           -0.00349 0.01353   -0.26
#>  decisionNegative rate adopted:groupOther financials 0.20385  0.01374   14.84
#>  decisionNegative rate ended:groupOther financials   -0.00705 0.01494   -0.47
#>  decisionNegative rate adopted:groupReal estate      0.24135  0.01535   15.73
#>  decisionNegative rate ended:groupReal estate        0.01381  0.02132   0.65 
#>  decisionNegative rate adopted:groupOthers           0.14392  0.01223   11.76
#>  decisionNegative rate ended:groupOthers             -0.01247 0.01818   -0.69
#>  p_value sig
#>  <0.001  ***
#>  0.466      
#>  <0.001  ***
#>  0.796      
#>  <0.001  ***
#>  0.637      
#>  <0.001  ***
#>  0.518      
#>  <0.001  ***
#>  0.493      
#>   R-squared 0.711, adjusted 0.684; largest VIF 3.5 (decisionNegative rate adopted)
```

Real estate beat banks by 24.1 percentage points over two days in 2016
(t = 15.7) and by 1.4 points in 2024 (t = 0.6).

``` r

est <- data.frame(
  group = factor(sub(".*:group", "", pf$coef$term), levels(ev$group)),
  decision = ifelse(grepl("adopted", pf$coef$term), "Adopted, Jan 2016", "Ended, Mar 2024"),
  car = pf$coef$estimate, se = pf$coef$std_error
)
ggplot(est, aes(100 * car, group, colour = decision)) +
  geom_vline(xintercept = 0, colour = "grey70") +
  geom_pointrange(aes(xmin = 100 * (car - 1.96 * se), xmax = 100 * (car + 1.96 * se)),
    position = position_dodge(width = 0.5)
  ) +
  scale_y_discrete(limits = rev) +
  labs(x = "CAR over days 0 and 1 (%), 95% interval from portfolio standard errors", y = NULL, colour = NULL) +
  theme(legend.position = "bottom")
```

The paths show when the moves happened:

``` r

ar <- es_ar(fit) # carries the decision and group of each event
path <- aggregate(ar ~ decision + group + event_time, ar, mean)
path <- path[order(path$decision, path$group, path$event_time), ]
path$caar <- ave(path$ar, path$decision, path$group, FUN = cumsum)
ggplot(path, aes(event_time, 100 * caar, colour = group)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = -0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  facet_wrap(~decision) +
  labs(x = "Trading days relative to the decision", y = "Cumulative average abnormal return (%)", colour = NULL) +
  theme(legend.position = "bottom")
```

In 2016 the paths drift a little before the decision, within normal
noise, and split sharply on days 0 and 1. Banks kept falling for another
week, while real estate gave back about half of its gain and the other
financials most of theirs. In 2024 real estate rose in the week before
the decision, when an exit was widely expected, and kept rising after
it. The other groups barely moved.

## 6. The channel: lending margins and duration

The theory of section 1 says why banks should lose from a negative rate:
they earn a margin between loan rates, which fall, and deposit rates,
which cannot go much below zero. That is a claim about the business
model, and two kinds of firm in the sample test it. Seven Bank runs the
ATMs in Seven-Eleven stores and earns its income from ATM fees, not from
lending, so it should not lose. And insurers split in two. Life insurers
sell long-term savings policies with guaranteed returns, so their
liabilities run longer than their assets and lower long rates hurt them.
Non-life insurers have short liabilities and little exposure of this
kind.

``` r

life <- c("Dai-ichi Life Holdings", "T&D Holdings", "Japan Post Insurance")
fin <- es_car(fit, c(0, 1))
fin <- fin[fin$group %in% c("Banks", "Insurers"), ]
fin$model <- ifelse(fin$name == "Seven Bank", "ATM network",
  ifelse(fin$group == "Banks", "Lending banks", ifelse(fin$name %in% life, "Life insurers", "Non-life insurers"))
)
bm <- aggregate(car ~ model + decision, fin, function(v) {
  c(firms = length(v), mean = 100 * mean(v), min = 100 * min(v), max = 100 * max(v))
})
bm <- do.call(data.frame, bm)
bm[order(bm$decision), ]
#>               model              decision car.firms     car.mean      car.min
#> 1       ATM network Negative rate adopted         1  -1.73512922  -1.73512922
#> 2     Lending banks Negative rate adopted        14 -11.96349747 -16.17968355
#> 3     Life insurers Negative rate adopted         2 -15.49436784 -17.50070896
#> 4 Non-life insurers Negative rate adopted         3   4.72081106   2.62967357
#> 5       ATM network   Negative rate ended         1  -0.09308125  -0.09308125
#> 6     Lending banks   Negative rate ended        15   1.32394263  -1.29369376
#> 7     Life insurers   Negative rate ended         3   0.54578345  -0.67744858
#> 8 Non-life insurers   Negative rate ended         3   1.22632303   0.24001986
#>        car.max
#> 1  -1.73512922
#> 2  -7.29695160
#> 3 -13.48802672
#> 4   8.15097416
#> 5  -0.09308125
#> 6   3.57277103
#> 7   1.49484585
#> 8   2.14709684
```

In 2016 the lending banks lost between 7.3 and 16.2 percent against the
market model over two days. Seven Bank lost 1.7 percent. The life
insurers lost 13.5 and 17.5 percent, while all three non-life insurers
gained, by 4.7 percent on average. The insurer group’s small average in
section 5 hid two opposite reactions, each the one its balance sheet
predicts.

These comparisons rest on one firm against fourteen and two against
three, so a regression on them has few degrees of freedom. A placebo
test fits better.
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md)
takes the same comparison, here Seven Bank’s return minus the other
banks’ and the life insurers’ minus the non-life insurers’, over each of
199 earlier two-day windows, and asks how often a gap as large as the
decision’s turns up by chance (Cohn, Johnson, Liu and Wardlaw 2026). Raw
returns are used, so the market’s rise on the two days counts against
Seven Bank, whose beta is lower than the other banks’:

``` r

types <- data.frame(
  firm = x$firms$firm,
  atm = as.integer(x$firms$name == "Seven Bank"), life = as.integer(x$firms$name %in% life)
)
r16 <- x$returns[x$returns$date < as.Date("2020-01-01"), ]
in_group <- function(g) r16[r16$firm %in% x$firms$firm[x$firms$group == g], ]
placebo_gap <- rbind(
  es_cross_section_days(in_group("Banks"), ret ~ atm,
    event_date = "2016-01-29", data = types[c("firm", "atm")], window = c(0, 1)
  )$coef,
  es_cross_section_days(in_group("Insurers"), ret ~ life,
    event_date = "2016-01-29", data = types[c("firm", "life")], window = c(0, 1)
  )$coef
)
placebo_gap <- placebo_gap[placebo_gap$term != "(Intercept)", ]
data.frame(gap = placebo_gap$term, pct = round(100 * placebo_gap$estimate, 1), p_placebo = placebo_gap$p_value)
#>    gap   pct p_placebo
#> 1  atm  10.1     0.005
#> 2 life -19.1     0.005
```

Seven Bank beat the lending banks by 10.1 points (placebo p = 0.005),
and the life insurers trailed the non-life insurers by 19.1 points (p =
0.005). An industry label says only that financial firms lost. The
business model says which ones.

The 2024 exit is the reverse experiment, and it shows little. Lending
banks gained 1.3 percent on average and life insurers 0.5 percent. A
rate channel predicts a reversal in proportion to the surprise, and as
section 1 notes, the surprise was small: across all firms, the
correlation between the two decisions’ CARs is 0.11, where a reversal of
the 2016 pattern would make it clearly negative. A test of the channel
in 2024 needs the size of the surprise, for which intraday moves in
two-year government bond yields around 12:28 are the standard measure.

## 7. Robustness

The table gives the CAR in percent and its portfolio t statistic for
banks and real estate under other windows, models and benchmarks.

``` r

specs <- list(
  "Market model, TOPIX ETF, (0,1)" = list(fit, c(0, 1)),
  "Market model, TOPIX ETF, (0,0)" = list(fit, c(0, 0)),
  "Market model, TOPIX ETF, (0,5)" = list(fit, c(0, 5)),
  "Market model, TOPIX ETF, (-5,-1)" = list(fit, c(-5, -1)),
  "Market adjusted, TOPIX ETF, (0,1)" = list(es_fit(d, "market_adjusted"), c(0, 1)),
  "Market model, Nikkei 225, (0,1)" = list(es_fit(study(market = "nikkei"), "market"), c(0, 1))
)
rob <- t(sapply(specs, function(s) {
  cs <- es_cross_section(s[[1]], cell, window = s[[2]], portfolio = TRUE)$coef
  keep <- grepl("Banks|Real estate", cs$term)
  setNames(sprintf("%s (%.1f)", pct(cs$estimate[keep]), cs$statistic[keep]), lab(cs$term[keep]))
}))
rob[, order(colnames(rob))]
#>                                   2016 Banks      2016 Real estate
#> Market model, TOPIX ETF, (0,1)    "-11.3 (-7.2)"  "12.9 (7.6)"    
#> Market model, TOPIX ETF, (0,0)    "-3.0 (-2.7)"   "8.1 (6.8)"     
#> Market model, TOPIX ETF, (0,5)    "-15.2 (-5.6)"  "6.3 (2.2)"     
#> Market model, TOPIX ETF, (-5,-1)  "1.6 (0.7)"     "3.8 (1.4)"     
#> Market adjusted, TOPIX ETF, (0,1) "-13.1 (-7.4)"  "10.6 (5.3)"    
#> Market model, Nikkei 225, (0,1)   "-12.6 (-10.0)" "11.5 (8.2)"    
#>                                   2024 Banks    2024 Real estate
#> Market model, TOPIX ETF, (0,1)    "1.2 (0.7)"   "2.6 (2.3)"     
#> Market model, TOPIX ETF, (0,0)    "-0.9 (-0.8)" "3.7 (4.6)"     
#> Market model, TOPIX ETF, (0,5)    "1.0 (0.3)"   "5.1 (2.6)"     
#> Market model, TOPIX ETF, (-5,-1)  "-2.4 (-0.9)" "4.4 (2.4)"     
#> Market adjusted, TOPIX ETF, (0,1) "1.0 (0.6)"   "2.7 (2.3)"     
#> Market model, Nikkei 225, (0,1)   "2.2 (1.1)"   "3.1 (2.5)"
```

The 2016 result holds under every choice: banks lose and real estate
gains, by large and significant amounts. The bank loss grows to about 15
percent by day +5. In 2016 neither group moved significantly in the week
before, which fits a surprise. In 2024 banks, the group an exit should
help most, show no significant move in any window. The 2024 real estate
gain is significant under every model and window, and it came on top of
a gain of about 4 percent in the week before (t = 2.4).

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns one headline number, the 2016 banks’ CAAR over days 0 and 1 from
the market model with the TOPIX ETF and the Kolari and Pynnonen test,
under every standard alternative. The battery tests one sample mean, so
it gets the banks rather than the gap between banks and real estate. Its
placebo check draws pseudo-dates from the firms’ return history, so we
give it the 2016 sample alone. On the full calendar the pseudo-events
would take estimation windows across the seven years between the two
samples.

``` r

banks16 <- ev[ev$group == "Banks" & ev$decision == "Negative rate adopted", ]
d_banks <- es_data(x$returns[x$returns$date < as.Date("2020-01-01"), ], banks16,
  market_data = m[early, ], market = "topix", event_date = "announced",
  exchange = "XTKS", after_close = "15:00", calendar = m$date[early], event_window = c(-5, 10), quiet = TRUE
)
rob <- es_robustness(d_banks, model = "market", window = c(0, 1), test = "kp", n_sims = 100, seed = 1, quiet = TRUE)
rob
#> <es_robustness> baseline CAAR(0,1) = -0.1128 (market, kp test, p = 0.017), 15 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       7/7        
#>  models     4     4/4       3/4        
#>  windows    4     4/4       2/4        
#>  estimation 9     9/9       8/9        
#>  bootstrap  1     1/1       1/1        
#>  placebo    7     7/7       3/7        
#>   Diagnostics flag `correlation`, `event_variance`, `sample_size`, `event_dates`. Tests robust to them: `kp`, `grank`, `dutta`, `kp_overlap`, `pooled`, `fama_macbeth`
#>   Minimum detectable CAR(0,1): 0.0289 (power 80%, alpha 0.05)
#>   Skipped bootstrap: the wild bootstrap by date needs at least 5 event dates, and the sample has 1.
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob)
```

**Specification curve**  
Dashed line: baseline estimate

The loss keeps its sign in every specification. It is significant at 5
percent under all 7 tests, the bootstrap and 8 of the 9 estimation
windows. The constant mean model, which ignores the market, puts it at
8.2 percent (p = 0.15), because the market rose over those two days: the
market-adjusted model gives 13.1 percent. Day 0 alone shows a loss of
3.0 percent, not significant, since most of the fall came on Monday 1
February. The window (-5, +5) adds noise and gives p = 0.09.

The wild bootstrap by date is skipped because all the banks share one
date. The placebo moves them together to one pseudo-date at a time, most
of them in the months before the decision. On those dates the t test
rejected at 5 percent in 82 percent of the placebo samples and the
Kolari and Pynnonen test in 15 percent, so a common date makes large
statistics common on ordinary days. Against this distribution the Kolari
and Pynnonen statistic has an empirical p-value of 0.08 and the
generalized rank test 0.01. Of the battery’s tests, those two are the
ones the diagnostics leave after flagging the correlation, the
event-induced variance, the small sample and the single date. The
minimum detectable CAR of 2.9 percent is far below the loss.

## 8. What the evidence says

In 2016 the negative rate hurt banks and helped property firms. Over
days 0 and 1 banks lost 11.3 percent against the market model and real
estate firms gained 12.9 percent, a gap of 24.1 points (portfolio t =
15.7). The banks’ loss alone is less secure. Against placebo dates the
Kolari and Pynnonen test gives p = 0.08 and the generalized rank test p
= 0.01. The 2024 exit did not reverse the pattern.

The losses followed the lending margin, not the industry label. Seven
Bank, which earns ATM fees, beat the lending banks by 10.1 points, and
the life insurers trailed the non-life insurers by 19.1 points (placebo
p = 0.005 and 0.005). Each comparison rests on one firm against fourteen
or two against three, so it shows the direction more firmly than the
size.

Some doubts remain. Day 0 mixes about two hours of trading before the
news with the afternoon after it. Late January is earnings season. The
bank group leans towards survivors, and the market is a TOPIX ETF, not
the index. On ordinary dates the t test rejected in 82 percent of
placebo samples, so firm-level statistics overstate the evidence. The
2024 exit was largely expected and real estate rose in the week before,
so its small reaction says little about the channel.

Intraday prices would measure the afternoon alone. Intraday moves in
two-year government bond yields around 12:28 would size the 2024
surprise and let the exit test the channel. Deposit funding and
loan-to-asset ratios for banks, and the duration gap for insurers, would
turn the split into a dose. Data that keep the recoded and merged
regional banks would remove the survivor tilt.

## 9. Notes for your own study

- Both decisions here landed around the lunch break, so a daily return
  mixes trading before and after the news. With intraday prices you can
  measure the afternoon alone
  ([`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md)
  turns bar prices into returns).
- Profiles hold today’s hours. Pass `after_close = "15:00"` for Tokyo
  events before 5 November 2024, or a column of closing times if your
  sample spans the change.
- When every firm reacts on the same date, firm-level t statistics
  overstate the evidence. Use portfolio standard errors
  (`es_cross_section(..., portfolio = TRUE)`), the Kolari and Pynnonen
  test, or treat each industry as one portfolio. The [FOMC
  page](https://mikenguyen13.github.io/eventstudyfin/articles/fomc-industries.md)
  goes further on inference with shared event dates.
- Yahoo has no TOPIX. The ETF is a close proxy but closes unchanged on
  some days. If you have TOPIX from JPX or a data vendor, use it.
- Only firms that survived under the same code are on Yahoo. This drops
  several regional banks, so the bank group is not a random sample of
  Japanese banks.
- With two decisions, one of them expected, the size of the reaction
  depends on how much news each carried. A market measure of the
  surprise, such as the change in yen OIS rates around the announcement,
  would let you scale the response as the FOMC page does.
- Late January is earnings season. A single stock can move on its own
  news on day 0: Fanuc fell 12.7 percent on 29 January 2016 while the
  TOPIX ETF rose 3.4 percent. Read group results, and check firm news
  before you interpret one stock.
- The groups are hand-classified from company names and lines of
  business. State your rule, or use the TSE 33-industry codes if you
  have them.
- To test a mechanism, look for firms inside an industry whose business
  model gives them a different exposure, like Seven Bank or the life and
  non-life insurers here, and judge the gap against placebo windows with
  [`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md).
  For a dose rather than a split, use balance-sheet data: deposit
  funding and loan-to-asset ratios for banks, the duration gap for
  insurers.

## References

Ampudia, M., & Van den Heuvel, S. (2022). Monetary policy and bank
equity values in a time of low and negative interest rates. *Journal of
Monetary Economics*, 130, 49-67.
<https://doi.org/10.1016/j.jmoneco.2022.05.006>

Bank of Japan (2016). Minutes of the Monetary Policy Meeting on January
28 and 29, 2016. Released 18 March 2016.

Bank of Japan (2024). Minutes of the Monetary Policy Meeting on March 18
and 19, 2024. Released 2 May 2024.

Cohn, J. B., Johnson, T. L., Liu, Z., & Wardlaw, M. I. (2026). Past is
prologue: Inference from the cross section of returns around an event.
*Journal of Financial Economics*, 180, 104278.
<https://doi.org/10.1016/j.jfineco.2026.104278>

Honda, Y., & Inoue, H. (2019). The effectiveness of the negative
interest rate policy in Japan: An early assessment. *Journal of the
Japanese and International Economies*, 52, 142-153.
<https://doi.org/10.1016/j.jjie.2019.01.001>

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025. <https://doi.org/10.1093/rfs/hhq072>

Reuters (2016, January 29). BOJ stuns markets with negative interest
rate surprise.

Reuters (2024, March 19). Bank of Japan ends negative rates, closing era
of radical policy.

Sefcik, S. E., & Thompson, R. (1986). An approach to statistical
inference in cross-sectional models with security abnormal returns as
dependent variable. *Journal of Accounting Research*, 24(2), 316-334.
<https://doi.org/10.2307/2491136>
