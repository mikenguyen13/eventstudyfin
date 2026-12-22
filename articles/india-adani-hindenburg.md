# India event study: the Hindenburg report on the Adani Group

**Abstract.** After the short seller Hindenburg Research published its
report on the Adani Group in January 2023, the ten group companies
listed on the National Stock Exchange of India (NSE) lost on average
4.4% against the NIFTY 50 on the first session and 23.8% over the four
sessions to the close of Adani Enterprises’ share offering. The loss
spread to the group’s creditors. The two state-owned lenders with
disclosed exposure, State Bank of India and the Life Insurance
Corporation, lost 5.4 percentage points more than twenty large NSE firms
outside the group over the same four sessions, a gap matched by only 3
of 199 earlier windows, and they lost on the days the group fell. Five
large private lenders, which share their industry but not the exposure
in the news, did not fall, and the lenders’ gap against them alone is
3.7 points (placebo p = 0.055). Within the group, neither the past
year’s run-up, the only valuation measure the data allow, nor volatility
predicts which firms lost most. The data are daily Yahoo Finance prices.
The event also raises three problems that a textbook event study does
not: a national holiday inside the event window, daily price bands that
locked six of the ten stocks at their limit for days, and returns that
are correlated because every firm had its news on the same day. Tests
that ignore the correlation overstate the evidence by a factor of two to
three.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
```

## 1. The event

Hindenburg Research, a US short seller, published “Adani Group: How The
World’s 3rd Richest Man Is Pulling The Largest Con In Corporate History”
on 24 January 2023, New York time. The report alleged stock manipulation
and accounting fraud through offshore entities, and Hindenburg disclosed
short positions in the group through bonds and non-Indian-traded
derivatives. The Securities and Exchange Board of India (SEBI) later
stated in its show-cause notice to Hindenburg (June 2024) that the
report appeared on 25 January in India, before the market opened. The
NSE had closed at 15:30 IST on 24 January, so the first session that
could price the report was 25 January. That is day 0. The group’s stocks
barely moved on 24 January, which agrees with this timing.

Four other dates fall inside the event window:

- 26 January (Thursday) was Republic Day, a market holiday. Day +1 is
  therefore Friday 27 January.
- Adani Enterprises’ follow-on public offering of Rs 20,000 crore was
  open from 27 to 31 January (days +1 to +3). It was fully subscribed,
  and the board withdrew it on the evening of 1 February (day +4), the
  day of the Union Budget.
- LIC disclosed its holdings in the group on 30 January (day +2): Rs
  35,917 crore of equity and debt at book value, 0.975% of its assets
  under management (LIC press release, 30 January 2023).
- SBI’s chairman put the bank’s exposure at about Rs 27,000 crore, 0.88%
  of its loan book, on 3 February, day +6 (PTI, 3 February 2023).

The main window is therefore (0, +3), the report up to the close of the
offering. Mallesha and Archana (2023) study the same event over a 21-day
window, and Albuquerque, Martins and Moutinho (2025) study the stock
market effects of Hindenburg’s reports more broadly. Two older
literatures explain why a report about one family’s companies should
move all of them together: Indian business groups share owners, lenders
and reputation (Khanna and Palepu 2000), and their controlling
shareholders can move resources between them (Bertrand, Mehta and
Mullainathan 2002). Ljungqvist and Qian (2016) show how activist short
sellers publish their research to make prices adjust.

## 2. Data

### 2.1 Rebuilding the data

The script `data-raw/case_india-adani-hindenburg.R` downloads the prices
from Yahoo Finance with `es_source_yahoo(exchange = "XNSE")`, which adds
the `.NS` suffix to NSE symbols and uses the NIFTY 50 (`^NSEI`) as the
market. A small replacement for the source’s downloader keeps the close,
high and low of each day as well, for the price bands of Section 6.
Nothing needs an account:

``` r

# Data for the article "India event study: the Hindenburg report on the
# Adani Group". Prices come from Yahoo Finance through es_source_yahoo()
# (quantmod) and need no account. Saves
# the file the article reads, vignettes/articles/data/india-adani-hindenburg.rds.
library(eventstudyfin)
cache <- es_cache_dir()
from <- as.Date("2021-12-01")
to <- as.Date("2023-03-31")
keep <- function(x) x[x$date >= from & x$date <= to, , drop = FALSE]

# The ten listed group companies of January 2023 (Adani Transmission now
# trades as Adani Energy Solutions, ADANIENSOL), two state-owned lenders
# that disclosed their exposure (LIC on 30 January, SBI on 3 February 2023)
# and twenty large NSE firms outside the group as controls
firms <- data.frame(
  firm = c(
    "ADANIENT", "ADANIPORTS", "ADANIPOWER", "ADANIENSOL", "ADANIGREEN", "ATGL", "AWL",
    "AMBUJACEM", "ACC", "NDTV", "LICI", "SBIN",
    "RELIANCE", "TCS", "HDFCBANK", "ICICIBANK", "INFY", "HINDUNILVR", "ITC", "BHARTIARTL",
    "KOTAKBANK", "LT", "BAJFINANCE", "ASIANPAINT", "AXISBANK", "MARUTI", "SUNPHARMA",
    "TITAN", "HCLTECH", "NESTLEIND", "WIPRO", "TATASTEEL"
  ),
  name = c(
    "Adani Enterprises", "Adani Ports", "Adani Power", "Adani Transmission", "Adani Green Energy",
    "Adani Total Gas", "Adani Wilmar", "Ambuja Cements", "ACC", "NDTV", "LIC", "State Bank of India",
    "Reliance Industries", "TCS", "HDFC Bank", "ICICI Bank", "Infosys", "Hindustan Unilever", "ITC",
    "Bharti Airtel", "Kotak Mahindra Bank", "Larsen & Toubro", "Bajaj Finance", "Asian Paints",
    "Axis Bank", "Maruti Suzuki", "Sun Pharma", "Titan", "HCL Technologies", "Nestle India",
    "Wipro", "Tata Steel"
  ),
  group = rep(c("Adani", "Lender", "Control"), c(10, 2, 20)),
  event_date = as.Date("2023-01-25")
)

# Keep the close, high and low with the adjusted close, for the price bands.
# Each symbol is downloaded once and cached.
ohlc <- function(symbol, from, to) {
  f <- file.path(cache, sprintf("yahoo_ohlc_%s_%s_%s.rds", symbol, from, to))
  if (!file.exists(f)) {
    x <- quantmod::getSymbols(symbol, src = "yahoo", from = from, to = to, auto.assign = FALSE)
    saveRDS(data.frame(
      date = as.Date(zoo::index(x)), close = as.numeric(quantmod::Cl(x)),
      high = as.numeric(quantmod::Hi(x)), low = as.numeric(quantmod::Lo(x)),
      adjusted = as.numeric(quantmod::Ad(x))
    ), f)
    Sys.sleep(1)
  }
  readRDS(f)
}

nse <- es_source_yahoo(exchange = "XNSE", get = ohlc)$fetch(events = firms)
returns <- keep(nse$returns)
nifty <- keep(stats::setNames(nse$market_data, c("date", "nifty")))

# Closes and day ranges of the group firms around the report, from the
# files the source cached (it asks for 420 days either side of the event)
rng <- as.Date("2023-01-25") + c(-420, 420)
bands <- do.call(rbind, lapply(firms$firm[firms$group == "Adani"], function(s) {
  p <- ohlc(paste0(s, ".NS"), rng[1], rng[2])
  p <- p[!is.na(p$close), ]
  p$prev_close <- c(NA, p$close[-nrow(p)])
  near <- p$date >= as.Date("2023-01-18") & p$date <= as.Date("2023-03-10")
  data.frame(firm = s, p[near, c("date", "close", "prev_close", "high", "low")])
}))

# The same stocks on BSE, for a check that the two venues agree
bse_firms <- firms[firms$firm %in% c("ADANIENT", "ADANIPORTS", "ADANIPOWER"), ]
bse <- es_source_yahoo(exchange = "XBOM", get = ohlc)$fetch(events = bse_firms)
bse_returns <- bse$returns[bse$returns$date >= as.Date("2022-07-01") & bse$returns$date <= to, ]

rownames(returns) <- rownames(bse_returns) <- rownames(bands) <- NULL
saveRDS(
  list(firms = firms, returns = returns, nifty = nifty, bands = bands, bse_returns = bse_returns),
  "vignettes/articles/data/india-adani-hindenburg.rds",
  compress = "xz"
)
```

``` r

x <- readRDS("data/india-adani-hindenburg.rds")
table(x$firms$group)
#> 
#>   Adani Control  Lender 
#>      10      20       2
x$firms[x$firms$group != "Control", c("firm", "name", "group")]
#>          firm                name  group
#> 1    ADANIENT   Adani Enterprises  Adani
#> 2  ADANIPORTS         Adani Ports  Adani
#> 3  ADANIPOWER         Adani Power  Adani
#> 4  ADANIENSOL  Adani Transmission  Adani
#> 5  ADANIGREEN  Adani Green Energy  Adani
#> 6        ATGL     Adani Total Gas  Adani
#> 7         AWL        Adani Wilmar  Adani
#> 8   AMBUJACEM      Ambuja Cements  Adani
#> 9         ACC                 ACC  Adani
#> 10       NDTV                NDTV  Adani
#> 11       LICI                 LIC Lender
#> 12       SBIN State Bank of India Lender
```

The group firms are the ten listed in January 2023: the seven that carry
the Adani name, the cement makers Ambuja and ACC (bought in September
2022) and the broadcaster NDTV (control acquired in December 2022).
Adani Transmission has since been renamed Adani Energy Solutions, and
Yahoo keeps its history under the new symbol. Adani Wilmar listed in
February 2022 and LIC in May 2022, so their estimation windows are
shorter.

### 2.2 NSE and BSE prices agree

Most large Indian stocks trade on both the NSE and BSE, and Yahoo
carries both (`.NS` and `.BO`). The script downloads three group stocks
from BSE with `es_source_yahoo(exchange = "XBOM")`. Their daily returns
match the NSE returns closely, so the choice of venue does not matter
for this study:

``` r

both <- merge(x$returns, x$bse_returns, by = c("firm", "date"), suffixes = c("_nse", "_bse"))
t(sapply(split(both, both$firm), function(b) {
  c(days = nrow(b), correlation = cor(b$ret_nse, b$ret_bse), max_gap_pct = 100 * max(abs(b$ret_nse - b$ret_bse)))
}))
#>            days correlation max_gap_pct
#> ADANIENT    187   0.9998307   0.5507393
#> ADANIPORTS  187   0.9995938   0.5093441
#> ADANIPOWER  187   0.9989783   0.5944232
```

## 3. What makes the NSE different

The exchange profile holds the rules an event study depends on:

``` r

nse <- es_exchange("XNSE")
nse
#> <es_exchange> XNSE (NSE): National Stock Exchange of India
#>   IN, INR, Asia/Kolkata, 09:15-15:30 local
#>   Settlement T+1; price limit tiered
#>   Index: NIFTY 50
#>   Yahoo: index ^NSEI, suffix ".NS"
writeLines(strwrap(nse$notes, 78))
#> Pre-open 09:00-09:15; normal market to 15:30; closing price is the VWAP of
#> 15:00-15:30. SEBI closing auction for F&O stocks (which include all NIFTY 50
#> constituents): from 2026-12-07 continuous trading runs to 15:30 and an
#> auction 15:30-15:40 (random end 15:38-15:40) sets their close; from
#> 2026-08-03 to 2026-12-06 it ran 15:15-15:35. Settlement T+2 (since
#> 2003-04-01) -> T+1 phased from February 2022, complete 2023-01-27
#> (secondary). Stock price bands up to +/-20% (exchanges may set 10% or 5%);
#> stocks with derivatives have dynamic bands starting at 10%, widened in 5%
#> steps. nseindia.com unreachable.
```

Three of them matter here.

- Closing price. The NSE close is the volume-weighted average price of
  the last 30 minutes, not the last trade. A stock that closes at its
  day’s low therefore traded at that price for the whole final half
  hour.
- Price bands. Stocks without derivatives contracts have a band of up to
  20% around the previous close (often 10% or 5%), which the exchange
  sets and changes stock by stock. Stocks with derivatives have dynamic
  bands that widen during the day. Section 6 shows what this did to the
  Adani stocks.
- Settlement. The last group of stocks moved from T+2 to T+1 settlement
  on 27 January 2023, day +1 of this event. It changes nothing in daily
  returns but matters for studies of short selling and lending.

### 3.1 The trading calendar

Event time counts trading days. Yahoo leaves NSE holidays out of its
history, and
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
finds nothing wrong with the NIFTY 50 dates:

``` r

es_check_calendar(x$nifty$date, x$nifty$nifty)
#> <es_source_check> 3 passed, 0 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [ok  ] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
weekdays <- seq(min(x$nifty$date), max(x$nifty$date), by = "day")
weekdays <- weekdays[!format(weekdays, "%u") %in% c("6", "7")]
format(as.Date(setdiff(weekdays, x$nifty$date)), "%a %d %b %Y")
#>  [1] "Wed 26 Jan 2022" "Tue 01 Mar 2022" "Fri 18 Mar 2022" "Thu 14 Apr 2022"
#>  [5] "Fri 15 Apr 2022" "Tue 03 May 2022" "Tue 09 Aug 2022" "Mon 15 Aug 2022"
#>  [9] "Wed 31 Aug 2022" "Wed 05 Oct 2022" "Wed 26 Oct 2022" "Tue 08 Nov 2022"
#> [13] "Thu 26 Jan 2023" "Tue 07 Mar 2023" "Thu 30 Mar 2023"
```

The weekday holidays include Republic Day, 26 January 2023. Diwali, 24
October 2022, is not among them although it was an NSE holiday: the
exchange held its one-hour Muhurat session that evening, and Yahoo
records the session as an ordinary trading day.

Some vendors fill holidays with the last close, which turns each holiday
into a day with a return of exactly zero. A padded calendar shifts every
later event day by one, and here it puts day +1 on Republic Day. The
calendar check catches it:

``` r

pad <- function(r) {
  r <- merge(data.frame(date = weekdays[weekdays >= min(r$date)]), r, all.x = TRUE)
  r[is.na(r)] <- 0
  r
}
nifty_padded <- pad(x$nifty)
es_check_calendar(nifty_padded$date, nifty_padded$nifty)
#> <es_source_check> 2 passed, 1 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [FAIL] market return not filled with zeros: The calendar has a market return of exactly 0 on 15 of 347 dates (e.g. `2022-01-26`, `2022-03-01`, `2022-03-18` (+12 more)), the usual sign of holidays filled with the last close.
#>   [ok  ] no gap longer than 20 days
```

## 4. The event study

The market model with the NIFTY 50, estimated over trading days -250 to
-11, gives the abnormal returns. The event window runs from day -5 to
day +10, to 9 February.

``` r

d <- es_data(x$returns, x$firms, market_data = x$nifty, market = "nifty", event_window = c(-5, 10))
fit <- es_fit(d, "market")
d$panel[d$panel$firm == "ADANIENT" & d$panel$event_time %in% -1:2, c("event_time", "date", "ret")]
#> # A tibble: 4 × 3
#>   event_time date            ret
#>        <int> <date>        <dbl>
#> 1         -1 2023-01-24  0.00164
#> 2          0 2023-01-25 -0.0154 
#> 3          1 2023-01-27 -0.185  
#> 4          2 2023-01-30  0.0476
```

Day +1 is 27 January, and the holiday is skipped. With the padded data
of Section 3.1, day +1 would be the holiday with a zero return, and the
window (0, +1) would miss the largest fall:

``` r

padded <- do.call(rbind, lapply(split(x$returns, x$returns$firm), function(r) {
  cbind(firm = r$firm[1], pad(r[c("date", "ret")]))
}))
adani <- x$firms[x$firms$group == "Adani", ]
d_adani <- es_data(x$returns, adani,
  market_data = x$nifty, market = "nifty", event_window = c(-5, 10), quiet = TRUE
)
d_padded <- es_data(padded, adani,
  market_data = nifty_padded, market = "nifty", event_window = c(-5, 10), quiet = TRUE
)
#> Warning in es_data(padded, adani, market_data = nifty_padded, market = "nifty", : The trading calendar has a market return of exactly 0 on 15 of 347 dates (e.g. `2022-01-26`, `2022-03-01`, `2022-03-18` (+12 more)), the usual sign of holidays filled with the last close.
#> i Fix: Drop the filled-in rows from the market data, or pass a checked `calendar =`.
fit_adani <- es_fit(d_adani, "market")
fit_padded <- suppressWarnings(es_fit(d_padded, "market"))
sapply(list(trading_days = fit_adani, padded_weekdays = fit_padded), function(f) {
  pct(es_test(f, test = "t", window = c(0, 1))$estimate)
})
#>    trading_days padded_weekdays 
#>        "-16.9%"         "-4.6%"
```

[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
itself warns about the padded market data (the warning is silenced
above). The reaction by group:

``` r

by_group <- es_split(fit, by = "group", test = c("t", "kp"), window = list(c(0, 0), c(0, 1), c(0, 3)))
r <- by_group$results[by_group$results$test == "t", c("group", "window", "n", "estimate", "median")]
r[c("estimate", "median")] <- round(100 * r[c("estimate", "median")], 2)
r
#> # A tibble: 9 × 5
#>   group   window     n estimate median
#>   <chr>   <chr>  <int>    <dbl>  <dbl>
#> 1 Adani   (0,0)     10    -4.4   -4.61
#> 2 Adani   (0,1)     10   -16.9  -18.3 
#> 3 Adani   (0,3)     10   -23.8  -18.3 
#> 4 Control (0,0)     20     0.48   0.6 
#> 5 Control (0,1)     20     1.01   1.22
#> 6 Control (0,3)     20     0.91   0.79
#> 7 Lender  (0,0)      2    -1.87  -1.87
#> 8 Lender  (0,1)      2    -4.57  -4.57
#> 9 Lender  (0,3)      2    -4.49  -4.49
```

The ten group firms lost 4.4% on day 0, 16.9% by the close of day +1 and
23.8% by day +3, against the NIFTY 50. Every one of them had a negative
abnormal return on day 0. The two lenders lost 4.5% over (0, +3), a
meaningful loss for a bank and an insurer of their size, but with two
firms there is nothing to test. The control firms gained 0.9% relative
to the index, which says less about them than about the index: the NIFTY
50 holds Adani Enterprises, Adani Ports and SBI, and it fell with them.

The paths show that the fall did not end with the offering:

``` r

ar <- es_ar(fit)
ar <- ar[order(ar$firm, ar$event_time), ]
ar$bhar <- ave(1 + ar$ret, ar$firm, FUN = cumprod) - ave(1 + ar$expected, ar$firm, FUN = cumprod)
ar$group <- x$firms$group[match(ar$firm, x$firms$firm)]
path <- aggregate(bhar ~ group + event_time, ar, mean)
ggplot(path, aes(event_time, 100 * bhar, colour = group)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = c(-0.5, 3.5), linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  geom_point() +
  annotate("text", x = 3.6, y = 5, label = "offering closes", hjust = 0, size = 3, colour = "grey40") +
  scale_colour_manual(values = c(Adani = "#9e2a2b", Lender = "#d08c60", Control = "#1d5f99")) +
  labs(x = "Trading day relative to 25 January 2023", y = "Average BHAR from day -5 (%)", colour = NULL)
```

Buy-and-hold abnormal returns compound the daily returns, which matters
when a stock loses a fifth of its value in a day: a sum of daily
abnormal returns over (0, +10) exceeds -100% for Adani Total Gas, a loss
no shareholder can suffer.

## 5. One date for every firm

Every firm had its news on the same day, and the group firms share
owners, lenders and the same allegations. Their abnormal returns are
correlated, and tests that treat them as ten independent observations
overstate the evidence (Brown and Warner 1985). The average correlation
of the group firms’ estimation-window residuals is large:

``` r

residual_correlation(fit_adani)
#> [1] 0.2498043
```

The cross-sectional t test, the Patell test and the standardized test of
Boehmer, Musumeci and Poulsen (1991) ignore it. The crude dependence
adjustment, the test of Kolari and Pynnonen (2010), the adjusted Patell
test and the generalized rank test allow for it. The Kolari-Pynnonen
test multiplies the BMP statistic by the square root of (1 - r) / (1 +
(N - 1) r), with r the average residual correlation and N the number of
firms:

``` r

tests <- c("t", "patell", "bmp", "crude", "kp", "adj_patell", "grank")
all_tests <- es_test(fit_adani, test = tests, window = list(c(0, 0), c(0, 1), c(0, 3), c(-5, -1)))
es_table(all_tests)
#>  Window  N  CAAR (%) Median (%) % positive t        Patell z  BMP t    Crude t 
#>  (0,0)   10 -4.405   -4.613     0.0        -6.20*** -5.78***  -4.37*** -2.86***
#>  (0,1)   10 -16.864  -18.318    0.0        -7.81*** -16.22*** -5.66*** -7.74***
#>  (0,3)   10 -23.837  -18.291    0.0        -5.27*** -14.20*** -6.12*** -7.74***
#>  (-5,-1) 10 -4.462   -4.246     10.0       -3.66*** -2.41**   -3.73*** -1.30   
#>  KP t    adj_patell z GRANK t 
#>  -2.10*  -3.20***     -2.16** 
#>  -2.72** -9.00***     -2.35** 
#>  -2.94** -7.88***     -2.65***
#>  -1.79   -1.34        -1.89*  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

The same statistics as a chart, with the tests that ignore the
correlation in red:

``` r

tl <- all_tests
tl$test <- factor(tl$test, rev(tests), rev(c(
  "t", "Patell", "BMP", "Crude dependence", "Kolari-Pynnonen", "Adjusted Patell", "Generalized rank"
)))
tl$window <- factor(tl$window, c("(-5,-1)", "(0,0)", "(0,1)", "(0,3)"),
  c("Days -5 to -1", "Day 0", "Days 0 to +1", "Days 0 to +3")
)
tl$family <- ifelse(tl$test %in% c("t", "Patell", "BMP"), "Ignores the correlation", "Allows for the correlation")
tl$sig <- ifelse(tl$p_value < 0.05, "Significant at 5%", "Not significant")
ggplot(tl, aes(statistic, test, colour = family, shape = sig)) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_point(size = 2.4) +
  facet_wrap(~window, scales = "free_x") +
  scale_colour_manual(values = c("Ignores the correlation" = "#9e2a2b", "Allows for the correlation" = "#1d5f99")) +
  scale_shape_manual(values = c("Significant at 5%" = 16, "Not significant" = 1)) +
  labs(
    x = "Test statistic", y = NULL, colour = NULL, shape = NULL,
    title = "Test statistics for the ten group firms, by window"
  ) +
  theme(legend.position = "bottom")
```

**Test statistics for the ten group firms, by window**  

With r = 0.25 and ten firms, the Kolari-Pynnonen factor is 0.48, so the
BMP statistic of -5.66 over (0, +1) becomes -2.72. On day 0 alone the t
statistic of -6.20 becomes a Kolari-Pynnonen statistic of -2.10,
significant only at the 10% level. The losses over (0, +1) and (0, +3)
are large enough to survive every test. The five days before the report
show a loss of 4.5% that the naive t test calls significant at 1%. The
Kolari-Pynnonen test does not, and the generalized rank test only at 10%
(p = 0.06).

[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
measures each assumption behind the tests on the sample and lists the
tests that survive every problem it finds:

``` r

es_diagnose(fit_adani, window = c(0, 1))
#> <es_diagnose> Market model, CAR (0,1), 10 events, checked for 5% tests
#>   !! correlation      variance inflation                 4.330  size 34.6%
#>       Event windows share calendar days and their residuals are correlated (mean 0.250
#>       over shared days); tests that treat events as independent reject a true null 35% of
#>       the time.
#>       Unreliable: t, patell, bmp, sign, gen_sign, skew_adj_t, wilcoxon, hall, permutation, pw, egls, egls_z
#>   ok kp_calibration   KP / actual variance factor            1  size 5.0%
#>   !! event_variance   SCAR variance ratio                8.209  size 49.4%
#>       CARs vary 8.21 times as much as the estimation window predicts; tests using the
#>       estimation-window variance reject a true null 49% of the time.
#>       Unreliable: patell, adj_patell, crude, corrado, cz_sign, date_portfolio, egls_z, lamb, sq
#>   ok autocorrelation  residual lag-1 autocorrelation     0.053  size 5.6%
#>   ok skewness         skewness                           0.327
#>   ok tails            excess kurtosis                   -1.585
#>   !! sample_size      events                                10
#>       Only 10 events: tests with a normal reference distribution are approximate.
#>       Unreliable: patell, adj_patell, corrado, cz_sign, sign, gen_sign, skew_adj_t, wilcoxon, hall, date_portfolio, grank_z, egls_z, lamb
#>   !! event_dates      distinct event dates                   1
#>       1 distinct event date: too few clusters for the event-date clustered test and for
#>       the CRS test to reject.
#>       Unreliable: cluster, crs
#>   ok thin_trading     share of zero returns              0.002
#> Tests robust to every flagged problem: kp, grank, dutta, kp_overlap, pooled, fama_macbeth
#> Rules of thumb, not guarantees: es_placebo() measures each test's size on your data.
```

Besides the correlation, it flags the large event-induced variance (the
firms fell by very different amounts), which invalidates the tests that
take their variance from the estimation window, the crude and adjusted
Patell tests among them. Of the tests above, it leaves the
Kolari-Pynnonen and the generalized rank tests.

## 6. Price bands

The lower price band stops a stock from falling further that day. A
stock locked at its band has not finished reacting, and the rest of its
reaction arrives on later days (Kim and Rhee 1997).
[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
flags returns at a limit. The NSE profile has no single limit
(`limit_type` is `"tiered"`), so we pass the smallest band, 5%, which
flags every fall of 5% or more. Because the NSE close is an average over
the last half hour, a flagged day whose close equals the day’s low is a
day the stock spent locked at its band:

``` r

b <- x$bands[x$bands$date >= as.Date("2023-01-25") & x$bands$date <= as.Date("2023-02-09"), ]
b$ret <- b$close / b$prev_close - 1
b <- es_limit_hits(b, "NSE", limits = c(NSE = 0.05))
b$locked <- b$limit_down & b$close == b$low
b$name <- x$firms$name[match(b$firm, x$firms$firm)]
table(b$name[b$locked], round(100 * b$ret[b$locked]))
#>                     
#>                      -20 -10 -5
#>   Adani Green Energy   2   2  4
#>   Adani Power          0   0  9
#>   Adani Total Gas      2   3  5
#>   Adani Transmission   1   3  1
#>   Adani Wilmar         0   0  8
#>   NDTV                 0   0  7
```

Over days 0 to +10, six of the ten stocks closed locked at a fall of
exactly 5, 10 or 20%. The three with a 20% band on 27 January, Adani
Transmission, Adani Green Energy and Adani Total Gas, show the exchanges
cutting their bands to 10% and then 5% in the days that followed. Adani
Power, Adani Wilmar and NDTV had a 5% band throughout and lost 5% on
most days. The other four (Adani Enterprises, Adani Ports, Ambuja and
ACC) never closed at a band: they fell by up to 28% in a day and
recovered part of it the next, as only a stock with a dynamic band can.

``` r

b$status <- ifelse(b$firm %in% b$firm[b$locked], "Locked at a band", "No fixed band")
p <- x$bands[x$bands$date >= as.Date("2023-01-24") & x$bands$date <= max(b$date), ]
p$rel <- 100 * (p$close / ave(p$close, p$firm, FUN = function(c) c[1]) - 1)
p <- merge(p, unique(b[c("firm", "name", "status")]), by = "firm")
ends <- p[p$date == max(p$date), ]
ends <- ends[order(ends$rel), ]
for (i in seq_len(nrow(ends))[-1]) ends$rel[i] <- max(ends$rel[i], ends$rel[i - 1] + 3) # keep labels apart
ggplot(p, aes(date, rel, group = firm, colour = status)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_line(linewidth = 0.7) +
  geom_text(data = ends, aes(label = name), hjust = -0.05, size = 2.8, show.legend = FALSE) +
  scale_x_date(expand = expansion(mult = c(0.02, 0.3))) +
  scale_colour_manual(values = c("Locked at a band" = "#9e2a2b", "No fixed band" = "#1d5f99")) +
  labs(x = NULL, y = "Close relative to 24 January (%)", colour = NULL)
```

For the event study the bands have two consequences. First, short
windows understate the reaction of the locked stocks. Average CARs of
the two kinds of stock, in percent:

``` r

car <- merge(es_car(fit_adani, c(0, 1)), es_car(fit_adani, c(0, 10))[c("firm", "car")],
  by = "firm", suffixes = c("_01", "_010")
)
car$status <- b$status[match(car$firm, b$firm)]
band_car <- round(100 * sapply(split(car[c("car_01", "car_010")], car$status), colMeans), 1)
band_car
#>         Locked at a band No fixed band
#> car_01             -15.4         -19.0
#> car_010            -61.3         -28.1
```

Firm by firm, the gap between the two windows is widest for the stocks
that locked:

``` r

car$name <- x$firms$name[match(car$firm, x$firms$firm)]
car$name <- factor(car$name, car$name[order(-car$car_010)])
cl <- rbind(
  data.frame(name = car$name, status = car$status, window = "Days 0 to +1", car = car$car_01),
  data.frame(name = car$name, status = car$status, window = "Days 0 to +10", car = car$car_010)
)
ggplot(cl, aes(100 * car, name)) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_line(aes(group = name, colour = status), linewidth = 0.8, alpha = 0.5) +
  geom_point(aes(colour = status, shape = window), size = 2.4) +
  scale_colour_manual(values = c("Locked at a band" = "#9e2a2b", "No fixed band" = "#1d5f99")) +
  scale_shape_manual(values = c("Days 0 to +1" = 1, "Days 0 to +10" = 16)) +
  labs(
    x = "CAR (%)", y = NULL, colour = NULL, shape = NULL,
    title = "CAR over two windows, by firm"
  ) +
  theme(legend.position = "bottom")
```

**CAR over two windows, by firm**  

By day +1 the average CAR of the stocks that locked was -15.4%, smaller
than the -19.0% of the others. By day +10 it was -61.3%, more than twice
the -28.1% of the others, because the band spread their fall over two
weeks while the others fell and partly recovered within days. Second, a
locked stock’s return on a band day is the band, not the market’s view
of the news, which compresses the cross-section of returns on that day.
Report results with and without the locked stocks, or use a window long
enough for them to trade freely again.

## 7. Contagion through the lenders

A business group’s troubles can reach firms outside it through the
group’s creditors. State Bank of India (SBI) and the Life Insurance
Corporation (LIC), both state-owned, were among its creditors: SBI had
lent to the group, and LIC held its shares and bonds. Both disclosed
their exposure in the days after the report (section 1). If the market
priced the group’s troubles into its lenders, these two should lose more
than other large Indian firms. They should also lose more than the large
private banks and lenders, which share their industry but whose exposure
was not in the news. If the market instead sold Indian financials in
general, the private banks should fall with them. We fixed these two
comparisons and the window, the article’s main window (0, +3), before
looking at the results.

### 7.1 The lenders against other large firms

Every firm had its news on the same day, so the gap is tested against
ordinary days.
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md)
regresses each firm’s return over the four sessions on a lender dummy,
on the event window and on 199 earlier windows of the same length, and
ranks the event among them (Cohn, Johnson, Liu and Wardlaw 2026). The
first regression has the two lenders and the twenty control firms. The
second keeps the lenders and the five large private financials among the
controls, four banks and Bajaj Finance:

``` r

non_group <- x$firms[x$firms$group != "Adani", ]
lender_data <- data.frame(firm = non_group$firm, lender = as.integer(non_group$group == "Lender"))
peers <- c("HDFCBANK", "ICICIBANK", "KOTAKBANK", "AXISBANK", "BAJFINANCE")
ng_ret <- x$returns[x$returns$firm %in% non_group$firm, ]
lend_all <- es_cross_section_days(ng_ret, ret ~ lender,
  event_date = "2023-01-25", data = lender_data, window = c(0, 3)
)
lend_fin <- es_cross_section_days(ng_ret[ng_ret$firm %in% c("SBIN", "LICI", peers), ], ret ~ lender,
  event_date = "2023-01-25", data = lender_data[lender_data$firm %in% c("SBIN", "LICI", peers), ], window = c(0, 3)
)
data.frame(
  against = c("20 control firms", "5 private financials"),
  round(rbind(lend_all$coef[2, ], lend_fin$coef[2, ])[c("estimate", "conf_low", "conf_high", "p_value")], 3)
)
#>                against estimate conf_low conf_high p_value
#> 1     20 control firms   -0.054   -0.091    -0.016   0.020
#> 2 5 private financials   -0.037   -0.076     0.001   0.055
```

Over the four sessions the two lenders did 5.4 percentage points worse
than the control firms, net of the average placebo gap, and 3 of the 199
placebo windows had a gap as large (placebo p = 0.020). Against the
private financials alone the gap is 3.7 points (p = 0.055), smaller and
significant only at 10%, with seven firms in the regression. The daily
abnormal returns show when the losses came, in percent:

``` r

lend_ar <- es_ar(fit, c(0, 6))
lend_ar$who <- ifelse(lend_ar$firm %in% peers, "Private financials", lend_ar$group)
lend_ar$who[lend_ar$group == "Lender"] <- lend_ar$name[lend_ar$group == "Lender"]
round(100 * tapply(lend_ar$ar, list(as.character(lend_ar$date), lend_ar$who), mean), 1)
#>            Adani Control  LIC Private financials State Bank of India
#> 2023-01-25  -4.4     0.7 -0.7               -0.2                -3.1
#> 2023-01-27 -12.5     0.9 -2.0               -0.5                -3.4
#> 2023-01-30  -6.8    -0.1 -1.5                0.9                -0.7
#> 2023-01-31  -0.2    -0.2 -0.4               -0.4                 2.7
#> 2023-02-01 -10.3     0.6 -8.0                0.6                -4.5
#> 2023-02-02  -7.5     0.7  0.3                0.1                 0.1
#> 2023-02-03  -3.8    -0.1 -0.9                0.9                 1.5
```

SBI lost 3.1% and 3.4% against its beta on the first two sessions, as
the group fell. LIC lost 2.0% on 27 January and 1.5% on 30 January, the
day it disclosed its holdings. On average the private financials moved
by no more than 0.9% on any of these four days. Stopping the window at
day +3 also avoids a confound the table shows. On 1 February, day +4,
LIC lost 8.0% and SBI 4.5%, but that was also the day of the Union
Budget, so the later days mix the group’s news with other news for these
two firms.

The pattern fits contagion through exposure: the two firms the market
knew to be exposed lost, on the days the group lost, and the large
private lenders did not. It does not say whether the market priced the
loans and holdings themselves or the risk that the state would ask its
lenders to support the group. Comparing each lender’s loss in rupees
with its disclosed exposure would separate the two, but the file has no
market values.

### 7.2 Within the group

Hindenburg argued that the group’s shares were overvalued. If the market
agreed, the stocks that had risen most before the report should have
fallen most. The file has no accounts, so the past year’s return is the
only measure of valuation it allows, and a crude one: Adani Wilmar’s
year starts at its listing, and NDTV’s includes the takeover. Pre-event
volatility is the second characteristic. The window is (0, +10), because
the price bands of section 6 spread some stocks’ losses over two weeks:

``` r

grp <- es_car(fit_adani, c(0, 10))
year_ret <- x$returns[x$returns$date > as.Date("2022-01-24") & x$returns$date <= as.Date("2023-01-24"), ]
grp$run_up <- tapply(year_ret$ret, year_ret$firm, function(v) prod(1 + v) - 1)[grp$firm]
grp$volatility <- tapply(year_ret$ret, year_ret$firm, sd)[grp$firm]
grp_rho <- sapply(c("run_up", "volatility"), function(v) {
  ct <- cor.test(grp$car, grp[[v]], method = "spearman")
  c(rho = unname(ct$estimate), p_value = ct$p.value)
})
round(grp_rho, 2)
#>         run_up volatility
#> rho      -0.21      -0.42
#> p_value   0.56       0.23
```

Neither predicts the loss. The rank correlation of the CAR with the
run-up is -0.21 (p = 0.56), and with volatility -0.42 (p = 0.23). With
ten firms that share one date, only a strong pattern could show, and
these are not strong. What did separate the group’s stocks in the data
is a trading rule, not a characteristic of the firm: the stocks without
derivatives had fixed bands and fell longest (section 6). A test of the
report’s own argument needs each firm’s leverage, pledged promoter
shares and valuation ratios before the report.

## 8. Robustness

The NIFTY 50 fell on days 0 and +1, partly because of the Adani stocks
and the banks in it, so the market model credits part of the fall to the
market. An equal-weighted index of the twenty control firms is a
benchmark the news touched less. The market-adjusted model, which
assumes a beta of one, is a third:

``` r

ctrl <- x$returns[x$returns$firm %in% x$firms$firm[x$firms$group == "Control"], ]
ctrl_index <- aggregate(cbind(controls = ret) ~ date, ctrl, mean)
m <- merge(x$nifty, ctrl_index, by = "date")
ev <- x$firms[x$firms$group != "Control", ]
d_nifty <- es_data(x$returns, ev, market_data = m, market = "nifty", event_window = c(-5, 10), quiet = TRUE)
d_ctrl <- es_data(x$returns, ev, market_data = m, market = "controls", event_window = c(-5, 10), quiet = TRUE)
fits <- list(
  "Market model, NIFTY 50" = es_fit(d_nifty, "market"),
  "Market-adjusted, NIFTY 50" = es_fit(d_nifty, "market_adjusted"),
  "Market model, control index" = es_fit(d_ctrl, "market")
)
cmp <- do.call(rbind, lapply(fits, function(f) {
  r <- es_split(f, by = "group", test = "kp", window = list(c(0, 0), c(0, 3)))$results
  stats::setNames(round(100 * r$estimate, 1), paste(r$group, r$window))
}))
cmp
#>                             Adani (0,0) Adani (0,3) Lender (0,0) Lender (0,3)
#> Market model, NIFTY 50             -4.4       -23.8         -1.9         -4.5
#> Market-adjusted, NIFTY 50          -4.3       -23.2         -1.8         -4.5
#> Market model, control index        -5.0       -25.0         -2.4         -5.5
```

Over (0, +3) the three benchmarks put the group’s loss between 23.2% and
25.0%, and the lenders’ loss between 4.5% and 5.5%. Both are largest
against the control index, which rose relative to the NIFTY 50 in those
days. The choice of benchmark matters little next to a loss of a quarter
of the group’s value in four sessions.

The two benchmarks themselves, each set to 100 at the close of 24
January:

``` r

bm <- m[m$date >= as.Date("2023-01-10") & m$date <= as.Date("2023-02-09"), ]
lv <- function(r) {
  v <- cumprod(1 + r)
  100 * v / v[bm$date == as.Date("2023-01-24")]
}
bm <- rbind(
  data.frame(date = bm$date, series = "NIFTY 50", value = lv(bm$nifty)),
  data.frame(date = bm$date, series = "Control index", value = lv(bm$controls))
)
ggplot(bm, aes(date, value, colour = series)) +
  geom_hline(yintercept = 100, colour = "grey80") +
  geom_vline(xintercept = as.Date("2023-01-24") + 0.5, linetype = "dashed", colour = "grey60") +
  geom_line(linewidth = 0.8) +
  geom_point(size = 1.2) +
  scale_colour_manual(values = c("NIFTY 50" = "grey30", "Control index" = "#1d5f99")) +
  labs(
    x = NULL, y = "Close of 24 January 2023 = 100", colour = NULL,
    title = "The NIFTY 50 and the equal-weighted control index"
  ) +
  theme(legend.position = "bottom")
```

**The NIFTY 50 and the equal-weighted control index**  

By 31 January, day +3, the NIFTY 50 had lost 2.5% and the control index
1.4%. The index that holds Adani stocks and SBI fell more, so it
absorbed more of the group’s loss as market movement.

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the headline, the ten group firms’ CAAR over (0, +3) from the
market model with the NIFTY 50 and the Kolari-Pynnonen test, under every
standard alternative. Its placebo check moves the event to random
pseudo-dates of the same firms, and the weeks after the report were not
quiet ones for the group. We therefore end the return history at day
+10, 9 February, so that every pseudo-date falls before the report. No
other check uses the later days.

``` r

d_pre <- es_data(x$returns[x$returns$date <= as.Date("2023-02-09"), ], adani,
  market_data = x$nifty, market = "nifty", event_window = c(-5, 10), quiet = TRUE
)
rob <- es_robustness(d_pre, model = "market", window = c(0, 3), test = "kp", n_sims = 100, seed = 1, quiet = TRUE)
rob
#> <es_robustness> baseline CAAR(0,3) = -0.2384 (market, kp test, p = 0.016), 10 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       7/7        
#>  models     4     4/4       4/4        
#>  windows    4     4/4       3/4        
#>  estimation 9     9/9       6/9        
#>  bootstrap  1     1/1       1/1        
#>  placebo    7     7/7       3/7        
#>   Diagnostics flag `correlation`, `event_variance`, `sample_size`, `event_dates`. Tests robust to them: `kp`, `grank`, `dutta`, `kp_overlap`, `pooled`, `fama_macbeth`
#>   Minimum detectable CAR(0,3): 0.1426 (power 80%, alpha 0.05)
#>   Skipped bootstrap: the wild bootstrap by date needs at least 5 event dates, and the sample has 1.
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob)
```

**Specification curve**  
Dashed line: baseline estimate

The loss keeps its sign in every specification. It is significant at 5%
under all 7 tests, all 4 models and the bootstrap. The constant mean
model, which uses no index, puts the loss at 26.7%, so the group firms
in the NIFTY 50 do not drive the result. Day 0 alone gives p = 0.065, as
Section 5 found. And 3 of the 9 estimation windows, all of them 60 or
120 days long, give p-values between 0.05 and 0.08 while the CAAR stays
between 21.0% and 24.1%.

The placebo is the hardest check. On ordinary dates in the months before
the report, the Kolari-Pynnonen test rejected at 5% in 14% of the
placebo samples, not 5%, so this group’s ordinary days often produce
large statistics. Against this distribution the actual statistic has an
empirical p-value of 0.069, and the generalized rank test 0.069. Only 3
of the 7 tests stay significant against the placebo, and those are tests
the diagnostics reject. The diagnostics flag the correlation, the
event-induced variance, the small sample and the single date, and of the
tests in the battery they leave only the Kolari-Pynnonen and generalized
rank tests. The wild bootstrap by date is skipped because there is one
date, and one date is one draw of the common shock however the firms are
resampled. The bootstrap that remains resamples firms as independent, so
like the t test it ignores their correlation. The minimum detectable CAR
of 14.3% is well below the loss. A fall of a quarter in four sessions is
not in doubt, but with one date and ten correlated firms the formal
evidence for it is weaker than the parametric tests suggest.

## 9. What the evidence says

The report cost the ten group firms 4.4% on its first session and 23.8%
over the four sessions to the close of the offering, against the NIFTY
50. The three benchmarks of section 8 put the four-session loss between
23.2% and 25.0%. The loss survives the two tests the diagnostics leave,
but its Kolari-Pynnonen placebo p-value is 0.069. The fall is not in
doubt. The formal evidence for it is weaker than the parametric tests
suggest.

The loss reached the two state-owned lenders through their exposure. SBI
and LIC did 5.4 points worse than the control firms over (0, +3), a gap
matched by 3 of 199 placebo windows, while the private financials moved
by no more than 0.9% on any of those days. That argues against a general
sale of Indian financials. The verdict rests on two lenders, though, and
against the private financials alone the 3.7-point gap is significant
only at 10%. Within the group, ten firms are too few to judge
Hindenburg’s claim of overvaluation.

All the firms share one date, so the sample is one draw of the common
shock. A loss of 4.5% in the five days before the report, not
significant under the robust tests, leaves room for anticipation. The
NIFTY 50 holds Adani stocks and SBI and so absorbs part of the loss.
Price bands spread six stocks’ losses past day +3. The lenders’ loss
also cannot separate the loans and holdings from the risk that the state
would ask them to support the group.

Market values of SBI and LIC would let a study compare each lender’s
loss in rupees with its disclosed exposure. Each group firm’s leverage,
pledged promoter shares and valuation ratios before the report would
test Hindenburg’s own argument.

## 10. Notes for your own study

- Day 0. A report published in New York on one date reaches Indian
  investors on the next. Find the time in IST and compare it with the
  15:30 close. For a date-time,
  `es_data(after_close = , exchange = "XNSE")` does this for you.
- Holidays. Check the calendar with
  [`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md),
  and pass `calendar =` if your vendor pads holidays. Remember Muhurat
  sessions and the occasional special weekend session.
- Price bands. Find which band each stock had on each day. The NSE
  changes them stock by stock, and stocks with derivatives have dynamic
  bands instead. Pass the bands to `es_limit_hits(limits = )`, and
  confirm hits with the day’s low or high.
- Business groups. Group firms share news, owners and lenders. Use a
  test robust to cross-correlation, and include lenders, auditors and
  rivals only if their exposure is documented.
- Contagion. To test whether news spread through a group’s lenders, name
  the exposed lenders and a comparison group before you look, as in
  section 7, and judge the gap against placebo windows. Check what else
  happened to the lenders in the window. Here the Union Budget on day +4
  limits the clean window to four sessions.
- Survivorship. Yahoo keeps firms that still trade under their current
  symbols. For a sample that includes delisted firms use a research
  database such as CMIE Prowess through
  [`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md).

## References

Albuquerque, B., Martins, A. M., & Moutinho, N. (2025). Stock market
effects of corporate malpractices and misconduct: Evidence from the
short-seller Hindenburg. *Finance Research Letters*, 72, 106495.
<https://doi.org/10.1016/j.frl.2024.106495>

Bertrand, M., Mehta, P., & Mullainathan, S. (2002). Ferreting out
tunneling: An application to Indian business groups. *Quarterly Journal
of Economics*, 117(1), 121-148.
<https://doi.org/10.1162/003355302753399463>

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.
<https://doi.org/10.1016/0304-405X(91)90032-F>

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.
<https://doi.org/10.1016/0304-405X(85)90042-X>

Cohn, J. B., Johnson, T. L., Liu, Z., & Wardlaw, M. I. (2026). Past is
prologue: Inference from the cross section of returns around an event.
*Journal of Financial Economics*, 180, 104278.
<https://doi.org/10.1016/j.jfineco.2026.104278>

Khanna, T., & Palepu, K. (2000). Is group affiliation profitable in
emerging markets? An analysis of diversified Indian business groups.
*Journal of Finance*, 55(2), 867-891.
<https://doi.org/10.1111/0022-1082.00229>

Kim, K. A., & Rhee, S. G. (1997). Price limit performance: Evidence from
the Tokyo Stock Exchange. *Journal of Finance*, 52(2), 885-901.
<https://doi.org/10.1111/j.1540-6261.1997.tb04827.x>

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025. <https://doi.org/10.1093/rfs/hhq072>

Ljungqvist, A., & Qian, W. (2016). How constraining are limits to
arbitrage? *Review of Financial Studies*, 29(8), 1975-2028.
<https://doi.org/10.1093/rfs/hhw028>

Mallesha, L., & Archana, H. N. (2023). Impact of Hindenburg Research
report on the stock prices of Adani Group companies: An event study.
*Asia-Pacific Journal of Management Research and Innovation*, 19(1),
40-46. <https://doi.org/10.1177/2319510X231169338>
