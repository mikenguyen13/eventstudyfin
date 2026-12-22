# Germany event study: Bayer and the Roundup verdicts

**Abstract.** Bayer’s shares on Xetra fell about 10% and 8% on the first
two US jury verdicts that Monsanto’s weed killer Roundup had caused
cancer, and about 2% on the third, which conformal inference cannot tell
from an ordinary day. The pattern is what a market learning about
Bayer’s liability for thousands of pending claims would produce. The
third reaction is smaller than the first (conformal p = 0.01). The \$80
million damages award of the second trial, which came a week after the
jury’s finding of liability, did not move the stock. And neither BASF,
the other agrochemical firm in the DAX, nor the other members reacted
more often than chance. What moved the price was whether a jury found
against Roundup, not how much it awarded. With one firm and three
verdicts this is a consistent account, not a proof. The data are free,
from Yahoo Finance. One firm and one day per event is the hardest case
for event-study inference, because nothing averages out and the usual
t-test leans entirely on normal tails. The article compares the
market-model t-test with a rank test and with the conformal inference of
Chernozhukov, Wuthrich and Zhu (2021), which builds Bayer’s
counterfactual from the other DAX members. For the third verdict the
t-test and the rank test reject at the 5% level and the conformal test
does not.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
```

## 1. The event and the question

Bayer completed its acquisition of Monsanto on 7 June 2018 and took on
thousands of US lawsuits claiming that glyphosate, the active ingredient
of Roundup, causes non-Hodgkin lymphoma. Three jury verdicts went
against Monsanto in the first year:

| Case | Court | Verdict (California date) | Award | Day 0 on Xetra |
|----|----|----|----|----|
| Johnson | San Francisco Superior Court | Friday 10 Aug 2018 | \$289 million | Monday 13 Aug 2018 |
| Hardeman | US District Court, San Francisco | Tuesday 19 Mar 2019 | causation phase, about \$80 million on 27 Mar | Wednesday 20 Mar 2019 |
| Pilliod | Alameda County Superior Court, Oakland | Monday 13 May 2019 | \$2.055 billion | Tuesday 14 May 2019 |

The Hardeman trial was split in two. The first phase asked only whether
Roundup was a substantial factor in the plaintiff’s cancer, and the
jury’s yes was the news. Xetra closes at 17:35 Frankfurt time, which is
08:35 in California in August and May. On 19 March 2019 it was 09:35,
because the United States had moved to summer time and Germany had not.
California juries deliver their verdicts during the court day, so each
verdict reached the market after the Xetra close, and day 0 is the next
Xetra trading day. The data agree: Bayer’s abnormal return on the
verdict date itself (day -1 below) is small every time.

The question for the method is how to test a single firm’s reaction to a
single day’s news. Gelbach, Helland and Klick (2013) show, for the
single-firm event studies used in securities litigation, that the
t-test’s p-value comes from the normal tail, and daily returns of one
stock are not normal. They propose comparing the event-day abnormal
return with the empirical distribution of the firm’s own
estimation-window abnormal returns. Chernozhukov, Wuthrich and Zhu
(2021) go further: they estimate the counterfactual from control units
with the null imposed and obtain a permutation test that is exact when
the residuals are exchangeable over time.

## 2. Data

### 2.1 Sample

The treated firm is Bayer (`BAYN`). The candidate controls are the other
29 members of the DAX 30 in August 2018. Three drop out. Yahoo has no
2018 history for Covestro, its Linde line jumps by 93% in one day around
the completion of the Linde and Praxair merger, and Commerzbank left the
DAX on 24 September 2018, before the second verdict. The remaining 26
firms were DAX members on all three verdict dates.

``` r

x <- readRDS("data/germany-bayer-roundup.rds")
x$firms[!x$firms$on_yahoo | x$firms$firm %in% c("CBK", "LIN"), ]
#>    firm        name on_yahoo
#> 7   CBK Commerzbank     TRUE
#> 9  1COV    Covestro    FALSE
#> 22  LIN       Linde     TRUE
r <- es_returns_from_prices(x$prices, price = "adjusted")
r[r$firm == "LIN" & !is.na(r$ret) & r$ret > 0.5, ]
#>       firm       date adjusted       ret
#> 11341  LIN 2018-10-29 127.9311 0.9332544
```

### 2.2 Rebuilding the data

The script `data-raw/case_germany-bayer-roundup.R` downloads adjusted
closes for the 30 members and the DAX from Yahoo Finance through
quantmod and writes the file this article reads. Nothing needs an
account:

``` r

# Data for the article "Germany event study: Bayer and the Roundup verdicts".
# Daily adjusted closes of Bayer, the other DAX members and the DAX from
# Yahoo Finance through quantmod. Free, no account. Run from the package
# root with Rscript data-raw/case_germany-bayer-roundup.R. Saves
# the file the article reads, vignettes/articles/data/germany-bayer-roundup.rds.
library(eventstudyfin)
cache <- file.path(es_cache_dir(), "germany-bayer-roundup")
dir.create(cache, showWarnings = FALSE, recursive = TRUE)
from <- as.Date("2017-06-01")
to <- as.Date("2019-07-31")

# The DAX 30 in August 2018 (Covestro joined on 19 March 2018, Wirecard
# replaced Commerzbank on 24 September 2018). Firms carry their Xetra codes
# of today: Daimler is now Mercedes-Benz Group (MBG), Deutsche Post is DHL
# Group (DHL).
dax <- data.frame(
  firm = c(
    "BAYN", "ADS", "ALV", "BAS", "BEI", "BMW", "CBK", "CON", "1COV", "MBG", "DBK", "DB1", "LHA", "DHL", "DTE",
    "EOAN", "FRE", "FME", "HEI", "HEN3", "IFX", "LIN", "MRK", "MUV2", "RWE", "SAP", "SIE", "TKA", "VOW3", "VNA"
  ),
  name = c(
    "Bayer", "Adidas", "Allianz", "BASF", "Beiersdorf", "BMW", "Commerzbank", "Continental", "Covestro",
    "Daimler", "Deutsche Bank", "Deutsche Boerse", "Lufthansa", "Deutsche Post", "Deutsche Telekom", "E.ON",
    "Fresenius", "Fresenius Medical Care", "HeidelbergCement", "Henkel", "Infineon", "Linde", "Merck KGaA",
    "Munich Re", "RWE", "SAP", "Siemens", "Thyssenkrupp", "Volkswagen", "Vonovia"
  )
)

get <- function(s) {
  f <- file.path(cache, paste0(s, ".rds"))
  if (file.exists(f)) {
    return(readRDS(f))
  }
  Sys.sleep(1)
  # Yahoo has no 2018 history for some lines (Covestro's starts in 2026)
  x <- tryCatch(quantmod::getSymbols(s, from = from, to = to + 1, auto.assign = FALSE), error = function(e) NULL)
  if (is.null(x)) {
    return(NULL)
  }
  p <- data.frame(date = as.Date(zoo::index(x)), adjusted = as.numeric(quantmod::Ad(x)))
  saveRDS(p, f)
  p
}
prices <- do.call(rbind, lapply(dax$firm, function(s) {
  p <- get(paste0(s, ".DE"))
  if (!is.null(p)) data.frame(firm = s, p)
}))
prices <- prices[!is.na(prices$adjusted), ]
dax$on_yahoo <- dax$firm %in% prices$firm
# Yahoo's ^GDAXI is the DAX performance index, which reinvests dividends
dax_index <- stats::setNames(get("^GDAXI"), c("date", "dax"))
dax_index <- dax_index[!is.na(dax_index$dax), ]

saveRDS(
  list(firms = dax, prices = prices, index = dax_index),
  "vignettes/articles/data/germany-bayer-roundup.rds",
  compress = "xz"
)
```

## 3. What makes Xetra different

### 3.1 The exchange

``` r

es_exchange("XETR")
#> <es_exchange> XETR (Xetra): Xetra (Deutsche Boerse)
#>   DE, EUR, Europe/Berlin, 09:00-17:35 local
#>   Settlement T+2; price limit none
#>   Index: DAX
#>   Yahoo: index ^GDAXI, suffix ".DE"
```

Xetra opens with an auction at 09:00 and ends with a closing auction
that finishes around 17:35, so the daily close is an auction price.
There are no daily price limits. A potential price far from the last one
triggers a volatility interruption, a short auction that slows a large
move without capping the day’s return. Settlement is T+2. Yahoo’s
`^GDAXI` is the DAX itself, which is a performance index: it reinvests
dividends, so it matches adjusted closes better than a price index
would.

### 3.2 Holidays and padded rows

The DAX has no row on the weekdays without trading. Besides Christmas,
New Year, Easter and 1 May, they include German holidays on which Xetra
did not trade in these years: Whit Monday 2017, 2018 and 2019, German
Unity Day 2017 and 2018, and the one-off Reformation Day holiday of 31
October 2017.

``` r

dax <- x$index
m <- data.frame(date = dax$date[-1], dax = dax$dax[-1] / dax$dax[-nrow(dax)] - 1)
es_check_calendar(m$date, m$dax)
#> <es_source_check> 3 passed, 0 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [ok  ] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
days <- seq(min(m$date), max(m$date), by = "day")
days[!format(days, "%u") %in% c("6", "7") & !days %in% m$date]
#>  [1] "2017-06-05" "2017-10-03" "2017-10-31" "2017-12-25" "2017-12-26"
#>  [6] "2018-01-01" "2018-03-30" "2018-04-02" "2018-05-01" "2018-05-21"
#> [11] "2018-10-03" "2018-12-24" "2018-12-25" "2018-12-26" "2018-12-31"
#> [16] "2019-01-01" "2019-04-19" "2019-04-22" "2019-05-01" "2019-06-10"
```

On four of these days Yahoo nevertheless has rows for the shares, with
the previous close carried forward, so every share shows a zero return
on a day without trading. A zero return is harmless in a sum, but it
counts as an observation, and with the DAX missing on those days
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
would warn and ignore them anyway. We keep only the returns on DAX
trading days, and drop the three firms of section 2.1:

``` r

pad <- r[!r$date %in% m$date & !is.na(r$ret), ]
tapply(pad$ret, pad$date, function(v) c(firms = length(v), max_abs = max(abs(v))))
#> $`2017-06-05`
#>   firms max_abs 
#>      29       0 
#> 
#> $`2017-10-03`
#>   firms max_abs 
#>      29       0 
#> 
#> $`2017-10-31`
#>   firms max_abs 
#>      29       0 
#> 
#> $`2018-05-21`
#>   firms max_abs 
#>      29       0
r <- r[r$date %in% m$date & !r$firm %in% c("1COV", "LIN", "CBK"), ]
length(unique(r$firm))
#> [1] 27
```

### 3.3 Bayer is part of the market

Bayer was one of the largest DAX members, so the DAX return on day 0
contains part of Bayer’s own fall. A market model therefore explains a
little of the event with the event itself and understates the abnormal
return. Control firms that exclude Bayer avoid this.

## 4. The market-model event study

Before any model, the raw prices. Figure 1 sets Bayer’s adjusted close
and the DAX to 100 at the close of Friday 10 August 2018, the last close
before the first verdict:

``` r

since <- function(d, v) {
  d <- d[d$date >= as.Date("2018-06-01"), ]
  data.frame(date = d$date, value = 100 * d[[v]] / d[[v]][d$date == as.Date("2018-08-10")])
}
lev <- rbind(
  cbind(series = "Bayer", since(x$prices[x$prices$firm == "BAYN", ], "adjusted")),
  cbind(series = "DAX", since(x$index, "dax"))
)
day0 <- data.frame(
  date = as.Date(c("2018-08-13", "2019-03-20", "2019-05-14")),
  verdict = c("Johnson", "Hardeman", "Pilliod")
)
ggplot(lev, aes(date, value, colour = series)) +
  geom_hline(yintercept = 100, colour = "grey80") +
  geom_vline(xintercept = day0$date, linetype = "dashed", colour = "grey60") +
  geom_text(
    data = day0, aes(date, max(lev$value), label = verdict), inherit.aes = FALSE,
    hjust = -0.1, size = 3, colour = "grey30"
  ) +
  geom_line(linewidth = 0.7) +
  scale_colour_manual(values = c(Bayer = "#B2182B", DAX = "grey55")) +
  labs(x = NULL, y = "Close of 10 August 2018 = 100", colour = NULL) +
  theme(legend.position = "bottom")
```

On Monday 13 August Bayer closed at 90 while the DAX stood at 99. By the
end of July 2019 Bayer was at 66 and the DAX at 98. The first two
verdicts show as steps down, the third is hard to tell from an ordinary
bad day, and the gap between the two lines never closes.

The design uses the DAX as the market, an estimation window of 240
trading days, (-250, -11), and an event window from day -5 to day +10:

``` r

ev <- data.frame(
  firm = "BAYN", event_date = as.Date(c("2018-08-13", "2019-03-20", "2019-05-14")),
  verdict = c("Johnson", "Hardeman", "Pilliod")
)
d <- es_data(r, ev, market_data = m, market = "dax", event_window = c(-5, 10))
#> 2 kept events overlap another event of the same firm (see `$events$overlap`); 48 estimation-window returns in another event window were masked.
fit_mm <- es_fit(d, "market")
fit_mm$params[c("event_id", "n_estimation", "sigma", "beta_market")]
#> # A tibble: 3 × 4
#>   event_id        n_estimation   sigma beta_market
#>   <chr>                  <int>   <dbl>       <dbl>
#> 1 BAYN_2018-08-13          240 0.00806        1.04
#> 2 BAYN_2019-03-20          224 0.0133         1.22
#> 3 BAYN_2019-05-14          208 0.0140         1.21
```

The 2019 verdicts are only 36 trading days apart, so the estimation
windows of the later verdicts contain the event windows of the earlier
ones.
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
masks those days rather than letting one verdict’s reaction inflate the
residual variance of the next, which is why the later events have fewer
estimation days. Bayer’s residual standard deviation rose from 0.81%
before the first verdict to 1.40% before the third: the litigation made
the stock riskier, and the market model of a later event inherits that
risk.

``` r

ar_mm <- es_ar(fit_mm) # rows carry the event table's verdict column
ar_mm[ar_mm$event_time %in% -1:2, c("verdict", "event_time", "date", "ret", "ar")]
#> # A tibble: 12 × 5
#>    verdict  event_time date             ret        ar
#>    <chr>         <int> <date>         <dbl>     <dbl>
#>  1 Johnson          -1 2018-08-10 -0.0248   -0.00363 
#>  2 Johnson           0 2018-08-13 -0.103    -0.0972  
#>  3 Johnson           1 2018-08-14  0.000358  0.000816
#>  4 Johnson           2 2018-08-15 -0.0355   -0.0185  
#>  5 Hardeman         -1 2019-03-19  0.0245    0.0108  
#>  6 Hardeman          0 2019-03-20 -0.0961   -0.0771  
#>  7 Hardeman          1 2019-03-21 -0.0273   -0.0217  
#>  8 Hardeman          2 2019-03-22 -0.0323   -0.0128  
#>  9 Pilliod          -1 2019-05-13 -0.0186    0.000224
#> 10 Pilliod           0 2019-05-14 -0.0202   -0.0314  
#> 11 Pilliod           1 2019-05-15  0.0202    0.00984 
#> 12 Pilliod           2 2019-05-16  0.0149   -0.00570
car_mm <- es_car(fit_mm, window = c(0, 0))
car_mm[c("verdict", "car", "scar", "p_value")]
#> # A tibble: 3 × 4
#>   verdict      car   scar  p_value
#>   <chr>      <dbl>  <dbl>    <dbl>
#> 1 Johnson  -0.0972 -12.0  2.42e-26
#> 2 Hardeman -0.0771  -5.76 2.73e- 8
#> 3 Pilliod  -0.0314  -2.23 2.69e- 2
```

The abnormal return on day 0 was -9.7% after Johnson, -7.7% after
Hardeman and -3.1% after Pilliod. The t-test calls the first two
overwhelming and the third significant at the 5% level. For Johnson the
p-value is 2.4^{-26}. With 240 days of history, no method that uses only
Bayer’s own data can tell a one-in-a-thousand day from a one-in-10^26
day. That precision comes from the normal tail, not from the data.

## 5. One firm needs a different test

### 5.1 Why

With many firms, the average abnormal return is close to normal whatever
the distribution of each firm’s return, and its variance can be
estimated across firms. With one firm on one day neither holds. The test
statistic is a single abnormal return divided by a standard deviation,
its p-value depends on the shape of the tails of one stock’s daily
returns, and those tails are much fatter than normal. A large but
ordinary day, such as an earnings surprise, then looks like a rare
event.

The fix of Gelbach, Helland and Klick (2013) is to compare the event day
with the firm’s own estimation-window abnormal returns. The two-sided
version counts how many estimation days had an abnormal return at least
as large in absolute value. With `T0` estimation days the smallest
possible p-value is 1/(T0 + 1):

``` r

ar_all <- es_ar(fit_mm, estimation = TRUE)
rank_p <- sapply(split(ar_all, ar_all$verdict)[ev$verdict], function(a) {
  e <- na.omit(a$ar[a$window == "estimation"])
  (1 + sum(abs(e) >= abs(a$ar[a$event_time == 0]))) / (1 + length(e))
})
round(rank_p, 4)
#>  Johnson Hardeman  Pilliod 
#>   0.0041   0.0044   0.0431
```

Johnson and Hardeman beat every estimation day and get the minimum
p-value. For Pilliod, 8 of the 208 estimation days were larger in
absolute value than the day-0 abnormal return, and the p-value rises
from 0.027 to 0.043. These are Bayer’s largest residuals before Pilliod:

``` r

head(e3[order(-abs(e3$ar)), c("date", "ret", "ar")], n_big + 1)
#> # A tibble: 9 × 3
#>   date           ret      ar
#>   <date>       <dbl>   <dbl>
#> 1 2018-10-23 -0.0950 -0.0683
#> 2 2018-10-11  0.0308  0.0491
#> 3 2019-02-27  0.0418  0.0479
#> 4 2018-11-13 -0.0287 -0.0439
#> 5 2018-10-25 -0.0299 -0.0419
#> 6 2018-09-06 -0.0457 -0.0367
#> 7 2019-04-24 -0.0290 -0.0362
#> 8 2019-02-14 -0.0404 -0.0316
#> 9 2018-12-19 -0.0281 -0.0304
```

Figure 2 places each day-0 abnormal return among the estimation days
that the rank test compares it with:

``` r

est <- ar_all[ar_all$window == "estimation" & !is.na(ar_all$ar), ]
est$verdict <- factor(est$verdict, ev$verdict)
ar0 <- ar_all[ar_all$event_time == 0, ]
ar0$verdict <- factor(ar0$verdict, ev$verdict)
ggplot(est, aes(100 * ar)) +
  geom_histogram(binwidth = 0.5, fill = "grey65", colour = "white") +
  geom_vline(data = ar0, aes(xintercept = 100 * ar), colour = "#B2182B", linewidth = 0.8) +
  facet_wrap(~verdict) +
  labs(x = "Abnormal return (%)", y = "Estimation days")
```

### 5.2 Control firms as the counterfactual

The rank test still relies on the market model for the counterfactual,
and the DAX contains Bayer. The synthetic control of the package
(`model = "synth"`) instead fits Bayer’s estimation-window returns with
a non-negative combination of the 26 controls, without an intercept or
an adding-up constraint, so that the combination can match Bayer’s
volatility (Abadie, Diamond and Hainmueller 2010 add the constraint).

``` r

fit_sc <- es_fit(d, "synth")
fit_sc$params[c("event_id", "sigma", "n_donors")]
#> # A tibble: 3 × 3
#>   event_id          sigma n_donors
#>   <chr>             <dbl>    <int>
#> 1 BAYN_2018-08-13 0.00843       16
#> 2 BAYN_2019-03-20 0.0141        14
#> 3 BAYN_2019-05-14 0.0149        16
```

Figure 3 shows Bayer, its synthetic control and the DAX, each cumulated
from day -5. Before Johnson and Hardeman the synthetic Bayer tracks
Bayer, and on day 0 Bayer drops while the synthetic control does not.
Before Pilliod, Bayer slipped below its synthetic control in the week
before the verdict, and the day-0 gap is small.

``` r

a <- es_ar(fit_sc)
cum <- function(v) cumprod(1 + v) - 1
path <- do.call(rbind, lapply(split(a, a$verdict), function(z) {
  z <- z[order(z$event_time), ]
  data.frame(
    verdict = z$verdict[1], event_time = z$event_time,
    series = rep(c("Bayer", "Synthetic Bayer", "DAX"), each = nrow(z)),
    cumret = c(cum(z$ret), cum(z$expected), cum(z$market))
  )
}))
path$verdict <- factor(path$verdict, ev$verdict)
ggplot(path, aes(event_time, cumret, colour = series)) +
  geom_vline(xintercept = -0.5, linetype = "dashed", colour = "grey60") +
  geom_line() +
  facet_wrap(~verdict) +
  scale_y_continuous(labels = function(v) paste0(100 * v, "%")) +
  scale_colour_manual(values = c(Bayer = "#B2182B", `Synthetic Bayer` = "#2166AC", DAX = "grey55")) +
  labs(x = "Trading days relative to the verdict", y = "Cumulative return", colour = NULL) +
  theme(legend.position = "bottom")
```

``` r

pre <- es_car(fit_sc, window = c(-5, -1))
post <- es_car(fit_sc, window = c(0, 10))
rbind(pre, post)[c("verdict", "window_start", "window_end", "car", "p_value")]
#> # A tibble: 6 × 5
#>   verdict  window_start window_end      car    p_value
#>   <chr>           <int>      <int>    <dbl>      <dbl>
#> 1 Johnson            -5         -1 -0.00849 0.653     
#> 2 Hardeman           -5         -1  0.00903 0.775     
#> 3 Pilliod            -5         -1 -0.0389  0.245     
#> 4 Johnson             0         10 -0.132   0.00000394
#> 5 Hardeman            0         10 -0.139   0.00342   
#> 6 Pilliod             0         10  0.00837 0.866
```

The gap before Pilliod is -3.9% and far from significant, so it is no
evidence of a leak. After two lost trials, though, a third loss was
hardly a surprise, and an event study measures only the surprise. Over
days 0 to 10 the first two verdicts cost Bayer about 13% and 14% against
the synthetic control. After the third, Bayer ended the period 0.8%
above it.

### 5.3 Conformal inference

[`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md)
implements the test of Chernozhukov, Wuthrich and Zhu (2021). To test
the null that the verdict changed Bayer’s day-0 return by `theta`, it
subtracts `theta` from that return, refits the synthetic control on all
estimation days and day 0 together, and compares the day-0 residual with
the residuals of every cyclic shift of the sample. Fitting with the null
imposed is what makes the test exact under exchangeability. Inverting
the test over a grid of `theta` gives a confidence interval. With
`by = "event"` each verdict is its own treated unit:

``` r

grid <- seq(-0.2, 0.06, by = 0.005)
cf <- es_conformal(d, model = "synth", window = c(0, 0), by = "event", theta = grid)
cf$tests[c("unit", "n_pre", "estimate", "p_value", "conf_low", "conf_high")]
#> # A tibble: 3 × 6
#>   unit            n_pre estimate p_value conf_low conf_high
#>   <chr>           <int>    <dbl>   <dbl>    <dbl>     <dbl>
#> 1 BAYN_2018-08-13   240  -0.103  0.00415   -0.115  -0.09   
#> 2 BAYN_2019-03-20   224  -0.0795 0.00889   -0.11   -0.045  
#> 3 BAYN_2019-05-14   208  -0.0209 0.158     -0.055   0.01000
```

``` r

autoplot(cf, type = "pvalue")
```

**Conformal inference: Synthetic control (w \>= 0)**  
The 95% interval: where the p-value is above 0.05 (dashed); red:
estimate

The three tests side by side:

``` r

data.frame(
  verdict = ev$verdict, ar_market = round(car_mm$car, 4), p_t = signif(car_mm$p_value, 2),
  p_rank = round(rank_p, 4), ar_synth = round(cf$tests$estimate, 4), p_conformal = round(cf$tests$p_value, 4)
)
#>           verdict ar_market     p_t p_rank ar_synth p_conformal
#> Johnson   Johnson   -0.0972 2.4e-26 0.0041  -0.1029      0.0041
#> Hardeman Hardeman   -0.0771 2.7e-08 0.0044  -0.0795      0.0089
#> Pilliod   Pilliod   -0.0314 2.7e-02 0.0431  -0.0209      0.1579
```

The synthetic control finds a larger fall than the market model for
Johnson and Hardeman, -10.3% and -7.9%, partly because it does not net
Bayer’s own weight in the DAX out of the event. The conformal p-values
for those two verdicts are at or near their floor of 1/(T0 + 1), and the
95% intervals exclude zero by a wide margin. For Pilliod the estimate
shrinks to -2.1%, the p-value is 0.16, and the interval runs from -5.5%
to 1.0%. After the first verdict Bayer’s own history contains enough
days of this size that 14 May 2019 does not stand out.

## 6. What the market was pricing

A verdict against Monsanto was news about more than one plaintiff.
Thousands of similar claims were pending, so each verdict told the
market something about how juries would treat the rest, and Bayer’s
value fell by the market’s estimate of the total. If that is what the
market priced, three things follow. Each loss should move the stock less
than the one before, because after a loss the market expects more. A
damages award that follows a finding of liability should matter little,
because the size of one award says less about the total than whether
juries find against Roundup at all. And the news should belong to Bayer,
so BASF, the other agrochemical firm in the file, and the other DAX
members should have ordinary days. These are the only three predictions
we tested. The first is already visible in section 5, the other two are
new.

### 6.1 Each loss surprised less

The conformal test of section 5.3 gives a p-value for every null value
of the day-0 effect. Two nulls matter here: that a verdict cost Bayer
10%, about as much as Johnson did, and that it cost 8%, about as much as
Hardeman did. The second line gives each day-0 abnormal return of the
market model in units of the residual standard deviation before that
verdict:

``` r

same_size <- cf$curve[round(cf$curve$theta, 3) %in% c(-0.1, -0.08), ]
same_size$verdict <- factor(ev$verdict[match(same_size$unit, cf$tests$unit)], ev$verdict)
xtabs(p_value ~ verdict + theta, same_size)
#>           theta
#> verdict           -0.1       -0.08
#>   Johnson  0.659751037 0.029045643
#>   Hardeman 0.111111111 0.982222222
#>   Pilliod  0.009569378 0.014354067
round(setNames(car_mm$car / fit_mm$params$sigma, ev$verdict), 1)
#>  Johnson Hardeman  Pilliod 
#>    -12.1     -5.8     -2.2
```

Pilliod’s effect is smaller than a 10% fall (p = 0.01) and than an 8%
fall (p = 0.014). Hardeman’s cannot be told from Johnson’s (p = 0.111
for a 10% fall). Measured against Bayer’s own volatility, the decline is
steeper, from 12.1 residual standard deviations after Johnson to 5.8
after Hardeman and 2.2 after Pilliod, because the stock grew more
volatile as the litigation went on. With three verdicts a shrinking
sequence would turn up one time in six by chance, so the order alone
proves little. The comparison of Pilliod with Johnson is the test, and
it uses Pilliod’s own, more volatile history, so the larger residuals
before the third verdict do not explain it.

### 6.2 The damages award did not move the stock

The Hardeman trial separated the two kinds of news. The jury found on 19
March that Roundup had caused the plaintiff’s cancer, and awarded about
\$80 million on 27 March, a week later. The table gives Bayer’s
market-model abnormal returns on 27 March and on 28 March, the first
Xetra session after a verdict delivered during the California court day,
each ranked among the estimation days as in section 5.1:

``` r

dmg <- ar_all[ar_all$verdict == "Hardeman", ]
dmg_e <- na.omit(dmg$ar[dmg$window == "estimation"])
dmg <- dmg[dmg$date %in% as.Date(c("2019-03-27", "2019-03-28")), c("date", "event_time", "ar")]
dmg$p_rank <- sapply(dmg$ar, function(a) (1 + sum(abs(dmg_e) >= abs(a))) / (1 + length(dmg_e)))
dmg
#> # A tibble: 2 × 4
#>   date       event_time       ar p_rank
#>   <date>          <int>    <dbl>  <dbl>
#> 1 2019-03-27          5 -0.0130   0.222
#> 2 2019-03-28          6 -0.00174  0.818
```

Neither day stands out. The finding of liability cost Bayer 7.7% against
the market model, and the award cost 0.2% the session after it. The same
holds across trials: the Pilliod award of \$2.055 billion, by far the
largest, came with the smallest reaction. What moved the price was
whether a jury found against Roundup, not how much it awarded.

### 6.3 Bayer alone

If the verdicts had raised the litigation risk of agrochemicals, or of
German industry, other firms would have moved too. The market model of
section 4 cannot judge them, because the DAX contains Bayer’s own fall
(section 3.3). Here the market is the equally weighted return of the
other 26 members, and each member’s day-0 abnormal return is ranked
among its own estimation days:

``` r

ew_ex <- aggregate(ret ~ date, r[r$firm != "BAYN", ], mean)
names(ew_ex)[2] <- "ex_bayer"
members_ev <- merge(data.frame(firm = unique(r$firm)), ev[c("event_date", "verdict")], by = NULL)
d_members <- es_data(r, members_ev,
  market_data = merge(m, ew_ex), market = "ex_bayer", event_window = c(-5, 10), quiet = TRUE
)
fit_members <- es_fit(d_members, "market")
member_ar <- es_ar(fit_members, estimation = TRUE)
member_rank <- do.call(rbind, lapply(split(member_ar, member_ar$event_id), function(a) {
  e <- na.omit(a$ar[a$window == "estimation"])
  a0 <- a$ar[a$event_time == 0]
  data.frame(
    firm = a$firm[1], verdict = a$verdict[1], ar = a0, p_rank = (1 + sum(abs(e) >= abs(a0))) / (1 + length(e))
  )
}))
member_rank[member_rank$firm %in% c("BAYN", "BAS"), ]
#>                 firm  verdict            ar      p_rank
#> BAS_2018-08-13   BAS  Johnson -0.0009520816 0.863070539
#> BAS_2019-03-20   BAS Hardeman  0.0075336929 0.306666667
#> BAS_2019-05-14   BAS  Pilliod -0.0060798489 0.387559809
#> BAYN_2018-08-13 BAYN  Johnson -0.1047435197 0.004149378
#> BAYN_2019-03-20 BAYN Hardeman -0.0853766988 0.004444444
#> BAYN_2019-05-14 BAYN  Pilliod -0.0256596946 0.076555024
aggregate(cbind(firms = 1, p_below_0.05 = p_rank < 0.05) ~ verdict, member_rank[member_rank$firm != "BAYN", ], sum)
#>    verdict firms p_below_0.05
#> 1 Hardeman    26            3
#> 2  Johnson    26            0
#> 3  Pilliod    26            3
```

BASF’s abnormal returns were -0.1%, 0.8% and -0.6%, none unusual for
BASF (rank p-values of 0.86, 0.31 and 0.39). Of the 26 other members, 0,
3 and 3 had a rank p-value below 0.05 on the three days, where chance
alone gives about 1.3 a day. The ones that do show up differ from
verdict to verdict and include gains as well as losses. Neither
contagion, a fall in a peer, nor a competitive gain, a rise in a rival
(Lang and Stulz 1992), shows in the data. Against this market Bayer lost
10.5%, 8.5% and 2.6%, the largest fall of all 27 members after Johnson,
the largest after Hardeman and the third largest after Pilliod.

Together the three tests fit a market that priced Bayer’s exposure to
the whole body of claims and revised it with each finding of liability,
by less each time. One firm and three verdicts cannot rule out every
other story. The counts of pending claims in Bayer’s quarterly reports,
and the dates of later rulings and settlement news, would give more days
of liability news to rank in the same way.

## 7. Robustness

The conformal result for each verdict should not hinge on one way of
building the counterfactual. Chernozhukov et al. (2021) recommend the
constrained lasso (`"classo"`), which nests difference in differences
and the canonical synthetic control. We also run difference in
differences, the synthetic control with weights that sum to one, and the
default synthetic control without BASF, the other German agrochemical
firm, which bought several Bayer businesses in 2018 that Bayer had to
sell to win approval for the Monsanto deal:

``` r

others <- setdiff(unique(r$firm), c("BAYN", "BAS"))
models <- list(
  did = "did", synth_sum1 = es_model_synth(sum_to_one = TRUE), classo = "classo",
  synth_no_basf = es_model_synth(controls = others)
)
rob <- sapply(models, function(mod) es_conformal(d, model = mod, window = c(0, 0), by = "event")$tests$p_value)
rownames(rob) <- ev$verdict
round(rob, 4)
#>             did synth_sum1 classo synth_no_basf
#> Johnson  0.0041     0.0041 0.0041        0.0041
#> Hardeman 0.0044     0.0089 0.0089        0.0089
#> Pilliod  0.0766     0.1579 0.1866        0.1531
```

Every model gives p-values at the floor for Johnson and below 0.01 for
Hardeman, and none rejects for Pilliod at the 5% level. A three-day
window, from day 0 to day 2, tests the joint null of no effect on any of
the three days with the default `q = 1` statistic:

``` r

cf3 <- es_conformal(d, model = "synth", window = c(0, 2), by = "event", theta = seq(-0.15, 0.08, by = 0.0025))
#> Warning in es_conformal(d, model = "synth", window = c(0, 2), by = "event", :
#> Of 12 confidence intervals, 0 reach the end of the `theta` grid and 1 contain
#> none of it; widen `theta`.
cf3$tests[c("unit", "p_value")]
#> # A tibble: 3 × 2
#>   unit            p_value
#>   <chr>             <dbl>
#> 1 BAYN_2018-08-13 0.00412
#> 2 BAYN_2019-03-20 0.0132 
#> 3 BAYN_2019-05-14 0.270
cf3$path[c("unit", "event_time", "estimate", "conf_low", "conf_high")]
#> # A tibble: 9 × 5
#>   unit            event_time  estimate conf_low conf_high
#>   <chr>                <int>     <dbl>    <dbl>     <dbl>
#> 1 BAYN_2018-08-13          0 -0.103     -0.118   -0.09   
#> 2 BAYN_2018-08-13          1 -0.00104   -0.0150   0.0125 
#> 3 BAYN_2018-08-13          2 -0.0247    -0.04    -0.01000
#> 4 BAYN_2019-03-20          0 -0.0795    -0.11    -0.045  
#> 5 BAYN_2019-03-20          1 -0.0185    -0.05     0.0125 
#> 6 BAYN_2019-03-20          2 -0.0108    -0.04     0.0200 
#> 7 BAYN_2019-05-14          0 -0.0209    -0.055    0.0125 
#> 8 BAYN_2019-05-14          1  0.0167    -0.0175   0.05   
#> 9 BAYN_2019-05-14          2  0.000121  -0.035    0.035
```

The ranking is the same. The warning concerns the interval for a
constant daily effect over the three days. No constant fits a fall of
10% followed by two quieter days, so for Johnson every value on the grid
is rejected and the set is empty. The pointwise intervals in `$path`
answer the better question, one day at a time, and Figure 5 draws them.

``` r

autoplot(cf3, type = "path") +
  facet_wrap(~unit, labeller = as_labeller(setNames(ev$verdict, cf3$tests$unit))) +
  scale_x_continuous(breaks = 0:2) +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(x = "Trading days relative to the verdict", y = "Bayer minus synthetic Bayer", title = NULL, subtitle = NULL)
```

Most of each loss comes on day 0, and after Pilliod every pointwise
interval includes zero.

## 8. What the evidence says

Against the market model, Bayer’s day-0 abnormal return was -9.7% after
Johnson, -7.7% after Hardeman and -3.1% after Pilliod. The conformal
test, which does not rest on normal tails, rejects no effect for the
first two under the default synthetic control and all 4 alternatives of
section 7, and for Pilliod under none of them at 5% (p = 0.16 with the
default). The first two verdicts moved the stock. The third cannot be
told from an ordinary day.

The evidence fits a market that priced Bayer’s liability for the whole
body of pending claims. Pilliod’s effect is smaller than Johnson’s 10%
fall (p = 0.01), though Hardeman’s cannot be told from Johnson’s.
Neither the day of the \$80 million Hardeman award nor the session after
it stood out. BASF had no unusual day. Of the 26 other members, 0, 3 and
3 did, against about 1.3 by chance, a mix of gains and losses that
changes from verdict to verdict. With one firm and three verdicts this
is a consistent account, not a proof.

Bayer’s residual standard deviation rose from 0.81% before the first
verdict to 1.40% before the third, so the failure to reject for Pilliod
is partly low power. Bayer slipped 3.9% below its synthetic control in
the week before Pilliod. The slip is far from significant, but that
cannot rule out a leak. The conformal null is a shift in the mean, so a
verdict that only raised Bayer’s volatility could also produce a
rejection.

The counts of pending claims in Bayer’s quarterly reports, and the dates
of later rulings and settlement news, would give more days of liability
news to rank among Bayer’s own estimation days. They would show whether
the market kept revising its estimate of the total by less each time.

## 9. Notes for your own study

- One firm. Report a p-value that does not depend on normal tails: the
  rank of the event day among the estimation days, or
  [`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md).
  Both have a floor of 1/(T0 + 1), so a 240-day window cannot give a
  p-value below 0.004, and that is an honest limit, not a weakness.
- Control firms. When the firm is a large member of the index, the index
  return contains the event. A counterfactual from control firms avoids
  this. Drop controls that the same news could move, such as
  competitors, suppliers and buyers of the firm’s assets, and check the
  result without them.
- Repeated events. A second verdict sits in a market that has already
  priced the litigation and in a stock that has become more volatile.
  The estimation window of the later event then reflects the new risk,
  and
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  masks the earlier event windows inside it.
- Timing. US court news reaches Europe after the close. Check the weeks
  around the clock changes in March and October, when the gap between
  Frankfurt and California is one hour shorter.
- Calendars. Keep only returns on days when the index traded. Yahoo pads
  some German holidays with the previous close.
- Volatility. The conformal null is that the event shifted the mean and
  nothing else. A verdict that only raised Bayer’s volatility could also
  produce a large day-0 residual, so a rejection is evidence of a break,
  in the mean or in the variance.
- Mechanism. One firm still allows tests of why it moved. Each account
  of the news predicts something about other days and other firms: a
  smaller reaction to each new verdict, none to an award that follows a
  known finding of liability, none in peers. Rank each of those days
  among the firm’s own estimation days, and judge peers against a market
  that leaves the firm out.

## References

Abadie, A., Diamond, A., & Hainmueller, J. (2010). Synthetic control
methods for comparative case studies: Estimating the effect of
California’s tobacco control program. *Journal of the American
Statistical Association*, 105(490), 493-505.
<https://doi.org/10.1198/jasa.2009.ap08746>

Chernozhukov, V., Wuthrich, K., & Zhu, Y. (2021). An exact and robust
conformal inference method for counterfactual and synthetic controls.
*Journal of the American Statistical Association*, 116(536), 1849-1864.
<https://doi.org/10.1080/01621459.2021.1920957>

Gelbach, J. B., Helland, E., & Klick, J. (2013). Valid inference in
single-firm, single-event studies. *American Law and Economics Review*,
15(2), 495-541. <https://doi.org/10.1093/aler/aht009>

Lang, L. H. P., & Stulz, R. M. (1992). Contagion and competitive
intra-industry effects of bankruptcy announcements. *Journal of
Financial Economics*, 32(1), 45-60.
<https://doi.org/10.1016/0304-405X(92)90024-R>
