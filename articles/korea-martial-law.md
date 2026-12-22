# South Korea event study: martial law and the impeachment votes of 2024

**Abstract.** When martial law was declared late on 3 December 2024, the
large Korean firms that lost most against their index were four
financials whose shares had risen on the government’s Value-up program.
The three bank holding companies lost 5.5% to 14.1% more than the KOSPI
in three days, and the four financials trailed the other large KOSPI
firms by 7.6 percentage points (placebo p = 0.01 against 199 earlier
windows). Was it the program? The same four firms had moved apart from
the rest on earlier news about it. On 26 February 2024, when the
government presented the program’s details, they did 4.7 points worse
than the other KOSPI firms, the 8th largest gap of 241 days before the
event, and in the crash of 5 August 2024 they did slightly better. A
regression of the martial law CAR on those news days across all 40 firms
fails, because the program concerned four of them. The two impeachment
votes moved the financials in the directions the program predicts, but
no more than an ordinary day. At the index level the KOSDAQ fell more
than the KOSPI each time the news was bad, 2.0% against 1.4% on the
morning after martial law and 5.2% against 2.8% after the first
impeachment vote failed. Along the way the page moves evening and
weekend news to day 0, measures firms on two boards against their own
index or one benchmark, and checks the 30% price limit, which never came
close to binding.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
```

## 1. The events

President Yoon Suk Yeol declared emergency martial law in a televised
address shortly before 22:30 KST on Tuesday 3 December 2024, seven hours
after the Korea Exchange had closed. The National Assembly voted to lift
it after midnight, and the government lifted it before dawn, about six
hours after the declaration (Asia Economy, 4 December 2024). The market
opened as usual on Wednesday 4 December, which is day 0.

The National Assembly then voted twice on impeachment, both times on a
Saturday:

- On 7 December the first motion lapsed without a count, because most
  lawmakers of the ruling People Power Party left the chamber and fewer
  than the 200 members needed cast a ballot. Day 0 is Monday 9 December.
- On 14 December the second motion passed with 204 votes of 300,
  announced at 17:00 KST (Korea Times, 14 December 2024). Day 0 is
  Monday 16 December.

Two policies shape the setting. The Financial Services Commission had
banned short selling of all listed stocks from November 2023 to 30 March
2025 (FSC press releases of 13 June 2024 and 24 March 2025), so
pessimistic investors could only sell what they held. And the Corporate
Value-up Program of 2024, a government plan to raise shareholder
returns, had lifted the shares of banks and insurers, which analysts
expected to pay out more. The martial law episode put the program’s
future in doubt (Asia Economy, 5 December 2024).

Political uncertainty is priced (Pastor and Veronesi 2013), and event
studies of political news go back at least to Fisman (2001). Here the
news reached every firm on the same day, so the questions are how much
the market as a whole fell, and which firms fell more than their market.

## 2. Data

### 2.1 Rebuilding the data

The script `data-raw/case_korea-martial-law.R` downloads the prices from
Yahoo Finance. Korean stocks have six-digit codes. KOSPI stocks carry
the suffix `.KS` and KOSDAQ stocks `.KQ`. The two boards have their own
profiles, XKRX with the KOSPI as its index and XKOS with the KOSDAQ
(`^KQ11`), so the script calls
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
once per board:

``` r

# Data for the article "South Korea event study: martial law and the
# impeachment votes of December 2024". Prices come from Yahoo Finance
# through es_source_yahoo() (quantmod) and need no account. Saves
# the file the article reads, vignettes/articles/data/korea-martial-law.rds.
library(eventstudyfin)
cache <- es_cache_dir()
from <- as.Date("2023-10-01")
to <- as.Date("2025-01-31")

# Twenty large firms of each board, by market value in late 2024
kospi <- data.frame(
  firm = c(
    "005930", "000660", "373220", "207940", "005380", "000270", "068270", "105560", "055550",
    "086790", "005490", "035420", "035720", "012450", "028260", "012330", "006400", "051910",
    "032830", "033780"
  ),
  name = c(
    "Samsung Electronics", "SK hynix", "LG Energy Solution", "Samsung Biologics", "Hyundai Motor",
    "Kia", "Celltrion", "KB Financial", "Shinhan Financial", "Hana Financial", "POSCO Holdings",
    "NAVER", "Kakao", "Hanwha Aerospace", "Samsung C&T", "Hyundai Mobis", "Samsung SDI", "LG Chem",
    "Samsung Life", "KT&G"
  )
)
kosdaq <- data.frame(
  firm = c(
    "196170", "247540", "086520", "028300", "141080", "348370", "214150", "000250", "403870",
    "277810", "058470", "263750", "035900", "145020", "068760", "293490", "140860", "039030",
    "257720", "214450"
  ),
  name = c(
    "Alteogen", "EcoPro BM", "EcoPro", "HLB", "LigaChem Biosciences", "Enchem", "Classys",
    "Sam Chun Dang Pharm", "HPSP", "Rainbow Robotics", "Leeno Industrial", "Pearl Abyss",
    "JYP Entertainment", "Hugel", "Celltrion Pharm", "Kakao Games", "Park Systems", "EO Technics",
    "Silicon2", "PharmaResearch"
  )
)
kospi$board <- "KOSPI"
kosdaq$board <- "KOSDAQ"
firms <- rbind(kospi, kosdaq)

# Three events, each priced first on the Monday or Wednesday given here
events <- merge(firms, data.frame(
  event = c("Martial law", "Failed vote", "Impeachment"),
  event_date = as.Date(c("2024-12-04", "2024-12-09", "2024-12-16"))
))

# Each board has its own profile: XKRX (KOSPI, .KS) and XKOS (KOSDAQ, .KQ)
got <- list(
  KOSPI = es_source_yahoo(exchange = "XKRX", cache = cache)$fetch(events = events[events$board == "KOSPI", ]),
  KOSDAQ = es_source_yahoo(exchange = "XKOS", cache = cache)$fetch(events = events[events$board == "KOSDAQ", ])
)
keep <- function(x) x[x$date >= from & x$date <= to, , drop = FALSE]
returns <- keep(rbind(got$KOSPI$returns, got$KOSDAQ$returns))
indices <- keep(merge(
  stats::setNames(got$KOSPI$market_data, c("date", "kospi")),
  stats::setNames(got$KOSDAQ$market_data, c("date", "kosdaq")),
  by = "date", all = TRUE
))

rownames(returns) <- rownames(events) <- NULL
saveRDS(
  list(events = events, returns = returns, indices = indices),
  "vignettes/articles/data/korea-martial-law.rds",
  compress = "xz"
)
```

``` r

x <- readRDS("data/korea-martial-law.rds")
ev <- x$events
table(ev$event, ev$board)
#>              
#>               KOSDAQ KOSPI
#>   Failed vote     20    20
#>   Impeachment     20    20
#>   Martial law     20    20
```

Each of the 40 firms has three events, one per date. `event_date` holds
day 0, the first session after each announcement.

### 2.2 From announcement time to day 0

[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
can find day 0 itself from the clock time of an announcement. With
`exchange = "XKRX"` it reads date-times in Seoul time and moves any
announcement at or after the 15:30 close, or on a weekend, to the next
trading day:

``` r

announced <- data.frame(
  firm = "005930",
  event_date = as.POSIXct(c("2024-12-03 22:28", "2024-12-14 17:00"), tz = "Asia/Seoul")
)
d0 <- es_data(x$returns, announced, market_data = x$indices, market = "kospi", exchange = "XKRX", quiet = TRUE)
data.frame(announced = format(announced$event_date, "%a %d %b %H:%M"), day_0 = d0$events$trading_date)
#>          announced      day_0
#> 1 Tue 03 Dec 22:28 2024-12-04
#> 2 Sat 14 Dec 17:00 2024-12-16
```

## 3. What makes the Korea Exchange different

``` r

krx <- es_exchange("XKRX")
krx
#> <es_exchange> XKRX (KRX): Korea Exchange (Stock Market)
#>   KR, KRW, Asia/Seoul, 09:00-15:30 local
#>   Settlement T+2; price limit 30%
#>   Index: KOSPI
#>   Yahoo: index ^KS11, suffix ".KS"
writeLines(strwrap(krx$notes, 78))
#> Continuous 09:00-15:20, closing call auction 15:20-15:30, no lunch break;
#> close was 15:00 before 2016-08-01 (news). An after-market session 16:00-20:00
#> from 2026-09-14 does not change the regular session. Settlement T+2 (start
#> date not found). Daily limit +/-30% since 2015-06-15 (15% from 1998-12-07).
#> KOSDAQ, a segment of this exchange, has its own profile (XKOS).
krx$limits
#>         from limit board
#> 1 1998-12-07  0.15  main
#> 2 2015-06-15  0.30  main
es_exchange("XKOS")$limits
#>         from limit board
#> 1 2005-03-28  0.15  main
#> 2 2015-06-15  0.30  main
```

- Two boards, one exchange. The Korea Exchange runs the KOSPI market
  (XKRX) for large firms and KOSDAQ (XKOS) for younger and smaller ones.
  They share hours and settlement, and price limits since March 2005,
  but have separate indices and Yahoo suffixes.
- Hours. Continuous trading runs from 09:00 to 15:20 and a closing
  auction sets the 15:30 close. All three announcements fell outside
  these hours.
- Price limits. A stock may move at most 30% from the previous close in
  a day, on both boards, since 15 June 2015 (15% before). Section 7
  checks whether the limit bound.

### 3.1 The trading calendar

Korea’s holidays include some that no fixed rule predicts: election days
and holidays the government designates at short notice. Yahoo leaves
them out of both index histories, and
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
passes them:

``` r

es_check_calendar(x$indices$date, x$indices$kospi)
#> <es_source_check> 3 passed, 0 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [ok  ] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
weekdays <- seq(min(x$indices$date), max(x$indices$date), by = "day")
weekdays <- weekdays[!format(weekdays, "%u") %in% c("6", "7")]
format(as.Date(setdiff(weekdays, x$indices$date)), "%a %d %b %Y")
#>  [1] "Mon 25 Dec 2023" "Fri 29 Dec 2023" "Mon 01 Jan 2024" "Fri 09 Feb 2024"
#>  [5] "Mon 12 Feb 2024" "Fri 01 Mar 2024" "Wed 10 Apr 2024" "Wed 01 May 2024"
#>  [9] "Mon 06 May 2024" "Wed 15 May 2024" "Thu 06 Jun 2024" "Thu 15 Aug 2024"
#> [13] "Mon 16 Sep 2024" "Tue 17 Sep 2024" "Wed 18 Sep 2024" "Tue 01 Oct 2024"
#> [17] "Thu 03 Oct 2024" "Wed 09 Oct 2024" "Wed 25 Dec 2024" "Tue 31 Dec 2024"
#> [21] "Wed 01 Jan 2025" "Mon 27 Jan 2025" "Tue 28 Jan 2025" "Wed 29 Jan 2025"
#> [25] "Thu 30 Jan 2025"
```

The list holds the general election of 10 April 2024, the temporary
holiday of 1 October 2024, the exchange’s year-end closing days (29
December 2023 and 31 December 2024) and 27 January 2025, a temporary
holiday added to the Lunar New Year break. None falls inside the event
windows, but a calendar built from rules would miss them and shift event
time.

## 4. The market’s reaction

The two indices are the first thing to measure. With the market itself
as the “firm”, the market model has nothing to explain it with, so the
constant mean model is the benchmark: the abnormal return is the day’s
return minus the index’s mean return over trading days -250 to -11, and
its standardized value divides by the standard deviation of that window.

``` r

idx <- rbind(
  data.frame(firm = "KOSPI", date = x$indices$date, ret = x$indices$kospi),
  data.frame(firm = "KOSDAQ", date = x$indices$date, ret = x$indices$kosdaq)
)
idx_events <- merge(data.frame(firm = c("KOSPI", "KOSDAQ")), unique(ev[c("event", "event_date")]))
d_idx <- es_data(idx, idx_events, event_window = c(-1, 2), quiet = TRUE)
fit_idx <- es_fit(d_idx, "mean")
day0 <- es_ar(fit_idx) # keeps the `event` column of the event table
day0 <- day0[day0$event_time == 0, ]
day0 <- day0[order(day0$date, day0$firm), c("event", "firm", "date", "ar", "sar", "p_value")]
day0$ar <- round(100 * day0$ar, 2)
day0
#> # A tibble: 6 × 6
#>   event       firm   date          ar    sar  p_value
#>   <chr>       <chr>  <date>     <dbl>  <dbl>    <dbl>
#> 1 Martial law KOSDAQ 2024-12-04 -1.91 -1.32  0.187   
#> 2 Martial law KOSPI  2024-12-04 -1.44 -1.20  0.230   
#> 3 Failed vote KOSDAQ 2024-12-09 -5.12 -3.54  0.000478
#> 4 Failed vote KOSPI  2024-12-09 -2.79 -2.32  0.0209  
#> 5 Impeachment KOSDAQ 2024-12-16  0.76  0.519 0.604   
#> 6 Impeachment KOSPI  2024-12-16 -0.22 -0.183 0.855
```

On the morning after martial law the abnormal return was -1.44% for the
KOSPI and -1.91% for the KOSDAQ. Neither fall is unusual for a single
day: the estimation window holds the crash of 5 August 2024, and the
standardized returns are -1.20 and -1.32. The losses continued over the
next two days, to 2.9% and 4.1% over (0, +2). The failed vote produced
the largest one-day abnormal loss, 2.79% for the KOSPI and 5.12% for the
KOSDAQ, and both indices recovered it over the next two days. The passed
vote moved neither. Individual investors sold heavily on the morning
after the failed vote (Asia Economy, 9 December 2024).

``` r

path <- x$indices[x$indices$date >= as.Date("2024-11-29") & x$indices$date <= as.Date("2024-12-20"), ]
path[1, c("kospi", "kosdaq")] <- 0 # start from the close of 29 November
path <- rbind(
  data.frame(index = "KOSPI", date = path$date, cum = cumprod(1 + path$kospi) - 1),
  data.frame(index = "KOSDAQ", date = path$date, cum = cumprod(1 + path$kosdaq) - 1)
)
ggplot(path, aes(date, 100 * cum, colour = index)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(
    xintercept = as.Date(c("2024-12-04", "2024-12-09", "2024-12-16")),
    linetype = "dashed", colour = "grey60"
  ) +
  geom_line(linewidth = 0.8) +
  geom_point() +
  annotate("text",
    x = as.Date(c("2024-12-04", "2024-12-09", "2024-12-16")), y = 4,
    label = c("martial law", "failed vote", "impeachment"), hjust = -0.05, size = 3, colour = "grey40"
  ) +
  scale_colour_manual(values = c(KOSPI = "#1d5f99", KOSDAQ = "#9e2a2b")) +
  labs(x = NULL, y = "Cumulative return since 29 November (%)", colour = NULL)
```

Each index’s abnormal returns from day -1 to day +2 of each event, with
95% prediction intervals from its estimation-window variance, show which
days were unusual for that index:

``` r

ids <- fit_idx$params$event_id
ev_lab <- c("2024-12-04" = "martial law", "2024-12-09" = "failed vote", "2024-12-16" = "impeachment")
id_lab <- setNames(paste0(sub("_.*", "", ids), ", ", ev_lab[sub(".*_", "", ids)]), ids)
autoplot(fit_idx, type = "ar", events = ids) +
  facet_wrap(~event_id, nrow = 2, labeller = as_labeller(id_lab)) +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(
    x = "Trading day relative to day 0", title = "Abnormal returns of the two indices",
    subtitle = "Constant mean model, 95% prediction intervals"
  )
```

**Abnormal returns of the two indices**  
Constant mean model, 95% prediction intervals

The intervals exclude zero on day 0 of the failed vote for both indices,
and on the KOSDAQ’s rebound the next day. On the morning after martial
law both intervals include zero.

## 5. Several events on one calendar

The firm-level study puts all 120 events, three per firm, through one
call. `market_by = "index"` gives each event the index of its board, the
KOSPI for KOSPI firms and the KOSDAQ for KOSDAQ firms, so each firm’s
abnormal return is measured against its own market (Campbell, Cowan and
Salotti 2010). The event window (-1, +2) of the martial law event ends
on 6 December, which is day -1 of the failed vote, and
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
flags the overlap:

``` r

ev$index <- tolower(ev$board)
ev$group <- paste(ev$event, ev$board)
d <- es_data(x$returns, ev,
  market_data = x$indices, factors = c(kospi = "kospi", kosdaq = "kosdaq"),
  market_by = "index", event_window = c(-1, 2)
)
#> 80 kept events overlap another event of the same firm (see `$events$overlap`).
table(d$events$event, d$events$overlap)
#>              
#>               none overlapping_event_window
#>   Failed vote    0                       40
#>   Impeachment   40                        0
#>   Martial law    0                       40
fit <- es_fit(d, "market")
```

Every event’s estimation window ends on 29 November or earlier, before
any of the news, so no event contaminates another’s benchmark. The test
windows (0, 0) and (0, +2) of the three events share no day, so each
event can be tested on its own. Within an event every firm shares the
date, so the Kolari and Pynnonen (2010) correction of the standardized
test of Boehmer, Musumeci and Poulsen (1991) guards against correlated
abnormal returns, and the generalized rank test against the fat tails of
daily returns:

``` r

wide <- function(res) { # one row per group and window, a p-value per test
  res <- as.data.frame(res[c("group", "window", "n", "estimate", "test", "p_value")])
  res$estimate <- round(100 * res$estimate, 2)
  res$p_value <- round(res$p_value, 3)
  res <- reshape(res, idvar = c("group", "window", "n", "estimate"), timevar = "test", direction = "wide")
  res <- res[order(match(sub(" KOS.*", "", res$group), c("Martial law", "Failed vote", "Impeachment"))), ]
  `rownames<-`(res, NULL)
}
by_event <- es_split(fit, by = "group", test = c("t", "kp", "grank"), window = list(c(0, 0), c(0, 2)))
wide(by_event$results)
#>                 group window  n estimate p_value.t p_value.kp p_value.grank
#> 1  Martial law KOSDAQ  (0,0) 20     0.47     0.399      0.326         0.202
#> 2  Martial law KOSDAQ  (0,2) 20     1.17     0.407      0.321         0.386
#> 3   Martial law KOSPI  (0,0) 20    -0.26     0.735      0.874         0.825
#> 4   Martial law KOSPI  (0,2) 20    -1.56     0.199      0.399         0.467
#> 5  Failed vote KOSDAQ  (0,0) 20     0.47     0.550      0.775         0.669
#> 6  Failed vote KOSDAQ  (0,2) 20    -2.71     0.022      0.008         0.011
#> 7   Failed vote KOSPI  (0,0) 20    -0.06     0.921      0.820         0.789
#> 8   Failed vote KOSPI  (0,2) 20    -0.44     0.493      0.692         0.424
#> 9  Impeachment KOSDAQ  (0,0) 20    -1.56     0.030      0.036         0.095
#> 10 Impeachment KOSDAQ  (0,2) 20    -1.13     0.473      0.405         0.362
#> 11  Impeachment KOSPI  (0,0) 20    -0.41     0.276      0.307         0.357
#> 12  Impeachment KOSPI  (0,2) 20    -0.08     0.910      0.996         0.727
```

Against their own index the average large firm moved with its market.
Only two averages stand out: a CAAR of -2.71% for KOSDAQ firms over (0,
+2) of the failed vote (Kolari-Pynnonen p = 0.008), because the large
KOSDAQ stocks rebounded less than their index on 10 and 11 December, and
-1.56% on the day after the passed vote (p = 0.036). With six groups and
two windows there are twelve tests, and after a Bonferroni correction
for twelve the two p-values become 0.10 and 0.44.

The averages hide the financial groups. Their CARs over (0, +2) of the
martial law event, against the KOSPI:

``` r

car <- es_car(fit, c(0, 2))
fin_names <- c("KB Financial", "Shinhan Financial", "Hana Financial", "Samsung Life")
fin <- car[car$event == "Martial law" & car$name %in% fin_names, ]
fin <- fin[order(fin$car), c("name", "car")]
fin$car <- round(100 * fin$car, 1)
fin
#> # A tibble: 4 × 2
#>   name                car
#>   <chr>             <dbl>
#> 1 KB Financial      -14.1
#> 2 Shinhan Financial  -6.7
#> 3 Hana Financial     -5.5
#> 4 Samsung Life       -3.4
```

The three bank holding companies lost 5.5% to 14.1% more than the KOSPI
in three days, KB Financial the most. After the failed vote they lost
another 1.5% to 3.8%. Their abnormal returns are the clearest firm-level
trace of the episode, consistent with investors marking down the
Value-up program. Section 8 tests that reading.

Every firm’s CAR over (0, +2) against its own index, with the mean of
each board as a black bar and the four financials in orange, shows that
they stand out only after martial law:

``` r

set.seed(1)
car$row <- ifelse(car$board == "KOSPI", 2, 1)
car$y <- car$row + runif(nrow(car), -0.2, 0.2)
car$kind <- ifelse(car$name %in% fin_names, "KOSPI financials", car$board)
car$event <- factor(car$event, c("Martial law", "Failed vote", "Impeachment"))
means <- aggregate(car ~ row + event, car, mean)
ends <- do.call(rbind, lapply(split(car, car$event), function(f) {
  f <- f[order(f$car), ][c(1, nrow(f)), ]
  data.frame(event = f$event, car = f$car, y = f$row + c(-0.38, 0.38), label = f$name, hjust = c(0, 1))
}))
ggplot(car, aes(100 * car, y)) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_point(aes(colour = kind), alpha = 0.7, size = 1.8) +
  geom_segment(data = means, aes(xend = 100 * car, y = row - 0.3, yend = row + 0.3), linewidth = 1.2) +
  geom_text(data = ends, aes(label = label, hjust = hjust), size = 3, colour = "grey30") +
  facet_wrap(~event) +
  scale_y_continuous(breaks = 1:2, labels = c("KOSDAQ", "KOSPI"), expand = expansion(add = 0.5)) +
  scale_colour_manual(values = c(KOSPI = "#1d5f99", KOSDAQ = "#9e2a2b", "KOSPI financials" = "#d08c2d")) +
  labs(
    x = "CAR over (0, +2) against own index (%)", y = NULL, colour = NULL,
    title = "Three-day abnormal returns of each firm, by event"
  ) +
  theme(legend.position = "bottom")
```

**Three-day abnormal returns of each firm, by event**  

``` r

ar <- es_ar(fit)
caar_path <- aggregate(ar ~ event + board + event_time, ar, mean)
caar_path <- caar_path[order(caar_path$event, caar_path$board, caar_path$event_time), ]
caar_path$caar <- ave(caar_path$ar, caar_path$event, caar_path$board, FUN = cumsum)
caar_path$event <- factor(caar_path$event, c("Martial law", "Failed vote", "Impeachment"))
ggplot(caar_path, aes(event_time, 100 * caar, colour = board)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = -0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  geom_point() +
  facet_wrap(~event) +
  scale_colour_manual(values = c(KOSPI = "#1d5f99", KOSDAQ = "#9e2a2b")) +
  labs(x = "Trading day relative to day 0", y = "CAAR from day -1, own index (%)", colour = NULL)
```

## 6. KOSPI and KOSDAQ firms against one benchmark

The firm-level comparison of Section 5 asks whether a KOSDAQ firm fell
more than the KOSDAQ. To compare the two boards directly, measure both
against the same index. With the KOSPI as everyone’s market, the KOSDAQ
firms’ abnormal return includes the KOSDAQ’s own extra fall. For KOSPI
firms the two benchmarks are the same index, so their points coincide:

``` r

d_kospi <- es_data(x$returns, ev, market_data = x$indices, market = "kospi", event_window = c(-1, 2), quiet = TRUE)
both <- list("Own index" = fit, "KOSPI for all" = es_fit(d_kospi, "market"))
day_0 <- sapply(both, function(f) {
  s <- es_split(f, by = "group", test = "kp", window = c(0, 0))$results
  stats::setNames(round(100 * s$estimate, 2), s$group)
})
grp <- rownames(day_0)[order(match(sub(" KOS.*", "", rownames(day_0)), c("Martial law", "Failed vote", "Impeachment")))]
b0 <- data.frame(
  group = factor(rep(rownames(day_0), 2), rev(grp)),
  board = sub(".* ", "", rownames(day_0)),
  benchmark = rep(colnames(day_0), each = nrow(day_0)),
  caar = c(day_0)
)
ggplot(b0, aes(caar, group)) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_line(aes(group = group), colour = "grey60") +
  geom_point(aes(colour = board, shape = benchmark), size = 2.4) +
  scale_colour_manual(values = c(KOSPI = "#1d5f99", KOSDAQ = "#9e2a2b"), guide = "none") +
  scale_shape_manual(values = c("Own index" = 1, "KOSPI for all" = 16)) +
  labs(
    x = "Day-0 CAAR (%)", y = NULL, shape = "Benchmark",
    title = "Day-0 CAAR under two benchmarks"
  ) +
  theme(legend.position = "bottom")
```

**Day-0 CAAR under two benchmarks**  

On the day after the failed vote, large KOSDAQ firms lost 2.5% more than
the KOSPI implied. The naive t statistic is -3.43, the Kolari-Pynnonen
statistic -2.01 (p = 0.059). With the KOSPI as benchmark the KOSDAQ’s
common move stays in the residuals, so the firms’ abnormal returns are
correlated (average residual correlation 0.084, against -0.005 with
their own index), and the correction takes it into account. Against
their own index the same firms had a positive abnormal return that day,
because the large firms fell less than the KOSDAQ as a whole, so the
rest of the board fell more. Both answers are right. They answer
different questions, and `market_by` decides which.

## 7. The 30% limit

[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
reads the limit in force on each date from each firm’s profile. Over the
whole sample, only a few returns reach it:

``` r

boards <- unique(ev[c("firm", "board")])
hits <- es_limit_hits(x$returns, setNames(c(KOSPI = "XKRX", KOSDAQ = "XKOS")[boards$board], boards$firm))
hits <- hits[hits$limit_up | hits$limit_down, ]
hits$name <- ev$name[match(hits$firm, ev$firm)]
hits[c("name", "date", "ret")]
#>                      name       date        ret
#> 6675            EcoPro BM 2023-11-06  0.3000000
#> 6992               EcoPro 2023-11-06  0.2998430
#> 7438                  HLB 2024-05-17 -0.2995825
#> 7439                  HLB 2024-05-20 -0.2995529
#> 7470                  HLB 2024-07-03  0.2994924
#> 8009               Enchem 2024-02-13  0.2985437
#> 8671  Sam Chun Dang Pharm 2024-03-25  0.2994152
#> 8854  Sam Chun Dang Pharm 2024-12-23  0.2997459
#> 9493     Rainbow Robotics 2025-01-02  0.2999385
#> 10834     Celltrion Pharm 2024-01-02  0.2993493
#> 12188            Silicon2 2024-05-09  0.2982005
#> 12189            Silicon2 2024-05-10  0.2995049
event_days <- unique(d$panel$date[d$panel$window == "event"])
max(abs(x$returns$ret[x$returns$date %in% event_days]))
#> [1] 0.2006993
```

None falls in an event window: the largest move on any event-window day
was 20.1%. Against a 30% limit the political news was small, and none of
the 12 hits falls near it. EcoPro and EcoPro BM rose by the limit on 6
November 2023, the first session after the FSC decided on 5 November to
ban short selling, before the estimation windows begin. Of the others, 8
fall inside the estimation windows, among them HLB’s two consecutive
days at the lower limit in May 2024. A day at the limit inflates the
firm’s estimated variance and lowers its weight in the standardized
tests, so dropping such firms is a robustness check worth running.

## 8. Why the financials fell

Section 1 names a mechanism. The Value-up program had lifted the shares
of banks and insurers on the expectation that they would pay out more,
and martial law put the program’s future in doubt. If that is why the
four financials fell, earlier news about the program should have moved
the same firms. Two days of such news fall in the estimation window and
can be dated from public sources. On Monday 26 February 2024 the
Financial Services Commission presented the details of the program (FSC
press release of 26 February 2024). On 24 September 2024 the Korea
Exchange published the members of its new Korea Value-up Index, which
left out KB Financial and Hana Financial, and bank shares closed lower
the next day (Korea Times, 25 September 2024). We fixed these two days
before looking at the returns, with three falsification days: the
session after each, and Monday 5 August 2024, the global crash in the
estimation window, a day of large losses with no news about the program.
A channel through the program predicts large moves on the two news days
and none on the other three.

### 8.1 Firm by firm

`es_ar(estimation = TRUE)` returns every firm’s abnormal return on every
day before the event, from the same market model. As in the Brexit case
study, we regress the three-day CAR of martial law on each pre-event
day’s abnormal returns, across all 40 firms, and rank the days by the
absolute t statistic of the slope. Next to it is the gap between the
four financials and the other KOSPI firms on each day, ranked by its
absolute size:

``` r

pre_ar <- es_ar(fit, estimation = TRUE)
pre_ar <- pre_ar[pre_ar$event == "Martial law" & pre_ar$event_time < 0, ]
ml_car <- es_car(fit, c(0, 2))
ml_car <- ml_car[ml_car$event == "Martial law", ]
scan <- do.call(rbind, lapply(split(pre_ar, pre_ar$date), function(g) {
  s <- summary(lm(ml_car$car ~ g$ar[match(ml_car$event_id, g$event_id)]))$coefficients
  data.frame(date = g$date[1], t = s[2, 3])
}))
scan$rank <- rank(-abs(scan$t))
kospi_ar <- pre_ar[pre_ar$board == "KOSPI", ]
fin_gap <- tapply(kospi_ar$ar, list(kospi_ar$date, kospi_ar$name %in% fin_names), mean)
scan$gap <- (fin_gap[, "TRUE"] - fin_gap[, "FALSE"])[format(scan$date)]
scan$gap_rank <- rank(-abs(scan$gap))
vu_days <- as.Date(c("2024-02-26", "2024-02-27", "2024-08-05", "2024-09-25", "2024-09-26"))
vu <- scan[scan$date %in% vu_days, ]
vu$gap <- round(100 * vu$gap, 1)
vu
#>                  date          t rank  gap gap_rank
#> 2024-02-26 2024-02-26  0.2497181  206 -4.7        8
#> 2024-02-27 2024-02-27 -1.5393815   55  1.1      113
#> 2024-08-05 2024-08-05  0.8982768  110  0.9      144
#> 2024-09-25 2024-09-25  2.5497376   21 -3.3       21
#> 2024-09-26 2024-09-26  0.7766190  125  1.9       66
```

The firm-by-firm test fails. Of the 241 trading days before the event,
26 February ranks 206 and 25 September 21 as predictors of the martial
law CAR. The session after 26 February, a falsification day, ranks 55,
better than the news day itself. On 26 February the largest abnormal
return in the sample was Alteogen’s +18.6 percent, and after martial law
the largest moves outside the financials were the gain of EO Technics
and the loss of Hanwha Aerospace, which the program does not predict. A
regression on 40 firms weighs every firm’s news equally, and the program
concerned a few of them.

The financials tell another story. On 26 February they did 4.7
percentage points worse than the other KOSPI firms, a gap that ranks 8
of 241 days by size. On 25 September they did 3.3 points worse, rank 21.
The day before, which we had not chosen, ranks 19, perhaps because the
index news reached the market on the 24th. Treating every pre-event day
as a placebo, as in Cohn, Johnson, Liu and Wardlaw (2026), the two
chosen days have p-values of about 0.033 and 0.087. The sessions after
them rank 113 and 66. On 5 August, when the KOSPI fell 8.8 percent, the
financials did 0.9 points better than the other KOSPI firms. They are
not simply the firms that fall most in any sell-off. The first news day
singles them out clearly, the second less so, and neither falsification
session does.

``` r

ggplot(scan, aes(date, 100 * gap)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_point(colour = "grey55", size = 1.2) +
  geom_point(data = scan[scan$date %in% vu_days[-c(2, 5)], ], colour = "#d08c2d", size = 2.5) +
  geom_text(
    data = scan[scan$date %in% vu_days[-c(2, 5)], ],
    aes(label = format(date, "%e %b")), hjust = -0.2, size = 3.2, colour = "#d08c2d"
  ) +
  labs(
    x = NULL, y = "Financials minus other KOSPI firms (pp)",
    title = "Abnormal return of the four financials against other KOSPI firms",
    subtitle = "Each trading day before martial law, market model"
  )
```

**Abnormal return of the four financials against other KOSPI firms**  
Each trading day before martial law, market model

### 8.2 The three events against ordinary days

The program channel also predicts the sign of each event. Martial law
and the failed vote made the program’s survival less likely, so the
financials should trail the other KOSPI firms, and the passed vote
should reverse part of that.
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md)
regresses each three-day raw return on a dummy for the four financials,
on the event window and on 199 placebo windows before it, and ranks the
event among them (Cohn, Johnson, Liu and Wardlaw 2026). The placebo
windows include the program’s news days of Section 8.1, which widen the
placebo distribution and make the test conservative:

``` r

kospi_firms <- unique(ev[ev$board == "KOSPI", c("firm", "name")])
kospi_firms$fin <- as.integer(kospi_firms$name %in% fin_names)
kospi_ret <- x$returns[x$returns$firm %in% kospi_firms$firm, ]
fin_days <- rbind(
  es_cross_section_days(kospi_ret, ret ~ fin,
    event_date = "2024-12-04", data = kospi_firms[c("firm", "fin")], window = c(0, 2)
  )$coef,
  es_cross_section_days(kospi_ret, ret ~ fin,
    event_date = "2024-12-09", data = kospi_firms[c("firm", "fin")], window = c(0, 2)
  )$coef,
  es_cross_section_days(kospi_ret, ret ~ fin,
    event_date = "2024-12-16", data = kospi_firms[c("firm", "fin")], window = c(0, 2)
  )$coef
)
fin_days <- fin_days[fin_days$term == "fin", ]
data.frame(
  event = c("Martial law", "Failed vote", "Impeachment"),
  gap = round(100 * fin_days$estimate, 1), p_placebo = fin_days$p_value
)
#>         event  gap p_placebo
#> 1 Martial law -7.6     0.010
#> 2 Failed vote -2.6     0.415
#> 3 Impeachment  1.5     0.605
```

After martial law the financials did 7.6 points worse than the other
KOSPI firms, net of the average placebo gap, and the placebo p-value is
0.010. The two votes have the signs the channel predicts, a further 2.6
points after the failed vote and +1.5 after the passed one, but neither
stands out from ordinary days (p = 0.41 and 0.60). The passed vote is
not a clean mirror either: on the same Monday the Korea Exchange
announced that KB Financial and Hana Financial would join the Value-up
index (Asia Economy, 16 December 2024), good news for the program’s
firms on top of the vote.

These are all the tests we ran: two news days and three falsification
days, used firm by firm and as a gap, and one placebo test per event.
The evidence is consistent with the program as the channel of the
martial law loss and says little about the votes. The firms that lost
are the firms that earlier news about the program moved, and they did
not lose on a global crash. A test across firms fails because the
program touched four of the 40. A study of record would measure each
firm’s exposure on all listed firms, from the value-up plans they
disclosed or their price-to-book ratios, and would add the won as a
second factor, since the currency also fell on the night of martial law.

## 9. Robustness

The two choices worth checking are the financials, which moved against
the market, and the firms with limit days in their estimation window.
Without both:

``` r

in_window <- hits$date %in% d$panel$date[d$panel$window == "estimation"]
drop <- c("105560", "055550", "086790", "032830", unique(hits$firm[in_window]))
d_rest <- es_data(x$returns, ev[!ev$firm %in% drop, ],
  market_data = x$indices, factors = c(kospi = "kospi", kosdaq = "kosdaq"),
  market_by = "index", event_window = c(-1, 2), quiet = TRUE
)
fit_rest <- es_fit(d_rest, "market")
rest <- wide(es_split(fit_rest, by = "group", test = "kp", window = list(c(0, 0), c(0, 2)))$results)
rest
#>                 group window  n estimate p_value.kp
#> 1  Martial law KOSDAQ  (0,0) 15     0.84      0.307
#> 2  Martial law KOSDAQ  (0,2) 15     2.40      0.188
#> 3   Martial law KOSPI  (0,0) 16     0.82      0.249
#> 4   Martial law KOSPI  (0,2) 16    -0.10      0.666
#> 5  Failed vote KOSDAQ  (0,0) 15     0.55      0.814
#> 6  Failed vote KOSDAQ  (0,2) 15    -2.74      0.022
#> 7   Failed vote KOSPI  (0,0) 16     0.18      0.546
#> 8   Failed vote KOSPI  (0,2) 16     0.13      0.739
#> 9  Impeachment KOSDAQ  (0,0) 15    -2.24      0.028
#> 10 Impeachment KOSDAQ  (0,2) 15    -2.16      0.202
#> 11  Impeachment KOSPI  (0,0) 16    -0.36      0.388
#> 12  Impeachment KOSPI  (0,2) 16    -0.33      0.785
```

Without the financials, the KOSPI firms’ martial law CAAR over (0, +2)
moves from -1.56% to -0.10%: the four financials were all of it. The
KOSDAQ averages move by up to 1.2 percentage points and keep their
signs, and the same two stand out, the failed vote over (0, +2) and the
day after the passed vote.

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns one firm-level average, the day-0 loss of the twenty large KOSDAQ
firms after the failed vote, measured against the KOSPI with the market
model and the Kolari-Pynnonen test, under every standard alternative. It
takes only those twenty events. Its estimation-window check by default
includes a window that ends the day before the event window, which here
would hold the martial law sessions of 4 and 5 December, so we set the
gaps to 5, 10 and 30 days.

``` r

fv_kospi <- es_data(x$returns, ev[ev$group == "Failed vote KOSDAQ", ],
  market_data = x$indices, market = "kospi", event_window = c(-1, 2), quiet = TRUE
)
rob <- es_robustness(fv_kospi,
  model = "market", window = c(0, 0), test = "kp", gaps = c(5L, 10L, 30L),
  n_sims = 100, seed = 1, quiet = TRUE
)
rob
#> <es_robustness> baseline CAAR(0,0) = -0.0247 (market, kp test, p = 0.059), 20 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       3/7        
#>  models     4     4/4       2/4        
#>  windows    3     2/3       0/3        
#>  estimation 9     9/9       0/9        
#>  bootstrap  1     1/1       1/1        
#>  placebo    7     7/7       5/7        
#>   Diagnostics flag `correlation`, `sample_size`, `event_dates`. Tests robust to them: `crude`, `kp`, `grank`, `dutta`, `kp_overlap`, `sq`, `pooled`, `fama_macbeth`
#>   Minimum detectable CAR(0,0): 0.0212 (power 80%, alpha 0.05)
#>   Skipped bootstrap: the wild bootstrap by date needs at least 5 event dates, and the sample has 1.
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob)
```

**Specification curve**  
Dashed line: baseline estimate

The loss is fragile. The baseline itself has p = 0.059, and outside the
placebo most alternatives that reach 5% ignore something. Of the tests,
only the t, Patell and BMP tests are significant, and all three ignore
the correlation of firms that share a date. The bootstrap, also
significant, resamples the firms as independent too. Of the models, the
constant mean model puts the loss at 5.3% because it counts the KOSPI’s
own fall as abnormal, and the market-adjusted model at 2.4% (p = 0.047).
None of the 9 estimation windows makes it significant, and they put it
between 1.5% and 2.5%. The extra loss reversed on day +1: the CAAR over
(0, +1) is 0.02%, the only specification with the opposite sign.

The placebo is kinder. Against pseudo-dates of the same twenty firms, 5
of the 7 tests are significant, the Kolari-Pynnonen test with an
empirical p-value of 0.020. The generalized rank test, the other test
the diagnostics leave, gives 0.079. On the pseudo-dates the
Kolari-Pynnonen test rejected in 1% of the samples and the t test in
15%, so the correction for the shared date works here and the t test
overstates. The pseudo-dates can also fall in the martial law and
impeachment weeks, which would only widen the placebo distribution. The
wild bootstrap by date is skipped because the twenty events share one
date. The minimum detectable CAR of 2.1% is just below the loss, so
twenty firms on one date can barely detect a move this size. The 30%
limit plays no part, since Section 7 found no event-window day near it.

## 10. What the evidence says

Martial law and the failed vote moved the Korean market, and the average
large firm moved with its own index. The morning after martial law the
KOSPI and KOSDAQ had abnormal losses of 1.44% and 1.91%, no more than an
ordinary day. The failed vote brought the largest, 2.79% and 5.12%,
which both indices recovered within two days. The passed vote moved
neither. The extra day-0 loss of large KOSDAQ firms against the KOSPI
after the failed vote is fragile, with a baseline p of 0.059, a
Kolari-Pynnonen placebo p of 0.020 and a minimum detectable CAR just
below the loss.

The firm-level trace is in four financials whose shares had risen on the
Value-up program. The three bank holding companies lost 5.5% to 14.1%
more than the KOSPI in three days, and the four trailed the other KOSPI
firms by 7.6 points (placebo p = 0.010). They account for all of the
KOSPI firms’ average loss. On 26 February, when the program’s details
came out, they did 4.7 points worse than the other KOSPI firms, rank 8
of 241 days, and in the crash of 5 August they did better, so they are
not just the firms that fall in any sell-off. The verdict is suggestive.
It rests on four firms and one strong news day, the regression across
all 40 firms fails, and the votes moved the financials no more than an
ordinary day.

Every firm in an event shares its date, so tests that treat firms as
independent overstate and there are no dates to bootstrap. Other news
fell in the windows. The won fell on the night of martial law, and on
the Monday after the passed vote the Korea Exchange announced that KB
Financial and Hana Financial would join its Value-up index. The
estimation windows hold the crash of 5 August and limit days, which
widen the variance the standardized tests divide by. The sample is 40
large firms that survive on Yahoo, trading under a short-selling ban.

A study of record would measure each firm’s exposure to the program
across all listed firms, from the value-up plans they disclosed or their
price-to-book ratios, add the won as a second factor, and draw the firms
from a research database with delisted firms through
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md).

## 11. Notes for your own study

- Day 0. Korean political news often breaks in the evening or on
  weekends. Record the time in KST and let `es_data(exchange = "XKRX")`
  move it to the next session.
- Boards. Give each firm the index of its own board with `market_by`,
  and decide whether you want the abnormal return against that board or
  against a single market. For KOSDAQ tickers on Yahoo, pass
  `exchange = "XKOS"`, which adds the `.KQ` suffix and uses the KOSDAQ
  index.
- Several events per firm. Check `d$events$overlap`, keep estimation
  windows before the first event, and test each event on windows that do
  not overlap.
- Limits and bans. The 30% limit rarely binds for large firms, but check
  the estimation window too. Remember the short-selling ban of November
  2023 to March 2025 when you compare reactions across periods.
- Survivorship. Yahoo drops delisted firms. For a full cross-section use
  a research database through
  [`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md).
- Mechanism. When a policy concerns a few firms in the sample, a
  regression of the event CAR on earlier news days across all firms is
  swamped by the others’ news. Rank the exposed group’s gap on news days
  fixed in advance among all pre-event days, and add a day of large
  losses without that news to rule out plain crash risk.

## References

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.
<https://doi.org/10.1016/0304-405X(91)90032-F>

Campbell, C. J., Cowan, A. R., & Salotti, V. (2010). Multi-country
event-study methods. *Journal of Banking and Finance*, 34(12),
3078-3090. <https://doi.org/10.1016/j.jbankfin.2010.07.016>

Cohn, J. B., Johnson, T. L., Liu, Z., & Wardlaw, M. I. (2026). Past is
prologue: Inference from the cross section of returns around an event.
*Journal of Financial Economics*, 180, 104278.
<https://doi.org/10.1016/j.jfineco.2026.104278>

Fisman, R. (2001). Estimating the value of political connections.
*American Economic Review*, 91(4), 1095-1102.
<https://doi.org/10.1257/aer.91.4.1095>

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025. <https://doi.org/10.1093/rfs/hhq072>

Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event
studies. *Journal of Empirical Finance*, 18(5), 953-971.
<https://doi.org/10.1016/j.jempfin.2011.08.003>

Pastor, L., & Veronesi, P. (2013). Political uncertainty and risk
premia. *Journal of Financial Economics*, 110(3), 520-545.
<https://doi.org/10.1016/j.jfineco.2013.08.007>
