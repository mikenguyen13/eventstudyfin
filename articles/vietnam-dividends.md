# Vietnam event study: cash dividend announcements on HOSE

Bản tiếng Việt: [Nghiên cứu sự kiện tại Việt Nam: thông báo cổ tức tiền
mặt trên
HOSE](https://mikenguyen13.github.io/eventstudyfin/articles/vietnam-dividends-vi.md).

**Abstract.** Do Vietnamese share prices react to news about cash
dividends? Following Aharony and Swary (1980), we compare each cash
dividend announced on the Ho Chi Minh City Stock Exchange (HOSE) from
January 2019 to April 2025 with the firm’s previous dividend of the same
kind, classify it as an increase, no change or a decrease, and measure
abnormal returns around the announcement for a random sample of 100
firms. The notices and annual accounts come from
[DataCore](https://datacore.vn), the prices from Yahoo Finance, and one
script rebuilds them. Over the notice day and the next, the 152
increases earn 0.72% (p = 0.006) and the 148 decreases 0.31% (not
significant), and the gap between them is not significant. Most of the
gap opens before the notice: over the five preceding days increases earn
1.41% and decreases 0.12%, a gap of 1.29% (p = 0.014). The notice
reaction comes from interim dividends, which the board decides, not from
final dividends, which the annual meeting approved earlier. Along the
way we deal with what makes Vietnam different: no free daily VN-Index,
daily price limits, thin trading, stock dividends announced with cash
ones, and the gap between the notice and the ex-date.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
pct <- function(x, digits = 2) paste0(formatC(100 * x, format = "f", digits = digits), "%")
fmt_p <- function(p) if (p < 0.001) "p < 0.001" else sprintf("p = %.3f", p)
```

## 1. The question

Managers know more about future earnings than investors do, and a
dividend is costly to cut, so a dividend change can tell the market what
managers expect. Aharony and Swary (1980) tested this on US quarterly
dividends. They kept only announcements at least 11 trading days away
from the firm’s earnings announcement, so the two kinds of news did not
mix, and found that dividend changes carry information beyond earnings:
prices rose on increases and fell on decreases.

Vietnam is a useful second test. Dividends are paid in cash, in shares
or both, and are quoted in dong per share (often as a percentage of the
VND 10,000 par value). Many firms pay one or more interim dividends,
decided by the board, and a final dividend approved by the annual
general meeting (AGM). Daily price limits cut off large reactions, and
some stocks trade thinly.

## 2. Data

### 2.1 Rebuilding the data

The script `data-raw/case_vn_dividends.R` takes the dividend and share
issue notices and the annual accounts from the DataCore gateway, the
endpoint DataCore’s own MCP server calls. You need a gateway credential
(`dck_...`, created as the [datacore-a2a-mcp
README](https://github.com/DataCore-VietNam/datacore-a2a-mcp) explains),
kept in `~/.Renviron` so it never appears in code:

``` r

# Add DATACORE_API_KEY=dck_... to ~/.Renviron, then restart R
usethis::edit_r_environ()
```

DataCore allows 1,000 requests per account in any 30 days. The notices
take two requests, but the price and accounts tables serve at most 10
rows a request, so daily prices are out of reach and the accounts of
every listed firm would take more than the whole quota. The script
therefore takes daily prices from Yahoo Finance, draws a random sample
of firms and asks DataCore for the accounts of those firms only, one
request a firm. Every answer is cached, so a rerun costs no requests.
The first run took about 110.

Yahoo’s `Close` is adjusted for splits and stock dividends, and its
adjusted close for cash dividends as well. The script computes returns
from the adjusted close and recovers the price that traded, for dividend
yields and market values, by undoing the splits Yahoo reports. Yahoo has
no VN-Index, so the market return is built from the sample stocks with
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md).
The core of the price step:

``` r

# get() reads each ticker's cached Yahoo prices on HOSE trading days
src <- es_source_yahoo(exchange = "XSTC", market = "E1VFVN30.VN", get = get)
rets <- src$fetch(events = div[c("firm", "event_date")])$returns
market <- es_market_return(rets, weights = "equal")
```

The source asks for an index ticker. Yahoo’s `^VNINDEX.VN` returns no
history, so the HOSE profile names no Yahoo index, and the series of the
VN30 ETF (`E1VFVN30.VN`) misses most of 2023 and 2024, so the script
passes the ETF and does not use it. Run the script from the package root
with `Rscript data-raw/case_vn_dividends.R`. It writes the file this
article reads:

``` r

vn <- readRDS("data/vn_dividends.rds")
vn$meta[c("source", "from", "to", "firms", "eligible", "not_listed")]
#> $source
#>          events        accounts          prices              fx 
#>      "DataCore"      "DataCore" "Yahoo Finance"      "DataCore" 
#> 
#> $from
#> [1] "2019-01-01"
#> 
#> $to
#> [1] "2025-04-28"
#> 
#> $firms
#> [1] 100
#> 
#> $eligible
#> [1] 222
#> 
#> $not_listed
#> [1] "BBC" "SVI" "TCD" "VAF" "VNE"
vn$events[1:3, c("firm", "event_date", "ex_date", "kind", "amount", "prev_amount", "news")]
#> # A tibble: 3 × 7
#>   firm  event_date ex_date    kind    amount prev_amount news    
#>   <chr> <date>     <date>     <chr>    <dbl>       <dbl> <fct>   
#> 1 VDS   2019-01-04 2019-01-16 Interim    500          NA NA      
#> 2 THG   2019-01-14 2019-01-21 Interim    800        1200 Decrease
#> 3 VCA   2019-01-23 2019-01-29 Interim   1000          NA NA
```

### 2.2 Sample

The events are DataCore’s cash dividend notices (event code `DIV`) for
HOSE stocks from 2019, dated by the day the notice was made public. Each
payment is compared with the firm’s previous payment of the same kind,
interim or final, announced within the previous 18 months: higher is an
increase, equal is no change, lower is a decrease. Comparing like with
like matters because interim dividends are often smaller than final
ones. Payments without such a predecessor, mostly first payments and
resumptions, are left out.

DataCore’s notices cover 222 HOSE firms that announced a cash dividend
in some year from 2018 to 2023 and so could raise it the next year. The
sample is a random draw of 100 of them (seed 1): the script puts the
firms in random order and takes the first 100 that Yahoo has, skipping
the 5 it does not have. A random draw keeps the sample representative of
the firms Yahoo still lists and only costs precision. Firms that have
left the exchange are mostly missing from Yahoo, so the sample leans
toward survivors. Drawing from every payer, not only from firms with a
classified announcement, also keeps the firms that stopped paying, which
Section 10 needs.

``` r

ev <- vn$events[!is.na(vn$events$news) & !is.na(vn$events$close), ]
table(year = format(ev$event_date, "%Y"), ev$news)
#>       
#> year   Increase No change Decrease
#>   2019       26        16       32
#>   2020       31        24       20
#>   2021       20        18       27
#>   2022       26        20       20
#>   2023       30        19       23
#>   2024       22        22       25
#>   2025        2         5        6
cal <- sort(vn$market$date)
to_ex <- findInterval(ev$ex_date, cal) - findInterval(ev$event_date, cal)
```

The sample has 434 classified announcements by 86 firms, out of 563 cash
dividend notices. The ex-date comes a median of 7 trading days after the
notice, and 72% of ex-dates fall more than five trading days after it.
So close to the ex-date, the notice is most likely the announcement of
the record date, which follows the board resolution or the AGM that set
the dividend. The median dividend yield on the last close before the
notice is 3.50%.

### 2.3 The exchange, the calendar and the market

``` r

es_exchange("HOSE")
#> <es_exchange> XSTC (HOSE): Ho Chi Minh City Stock Exchange
#>   VN, VND, Asia/Ho_Chi_Minh, 09:15-14:45 local
#>   Settlement T+2; price limit 7%
#>   Index: VN-Index (symbols VNINDEX, VN30)
#>   Yahoo: suffix ".VN"
```

HOSE opens with a call auction from 9:00, trades continuously from 9:15
to 11:30 and from 13:00 to 14:30, and closes with a call auction at
14:45, Ho Chi Minh City time. Trades settle in two days, and the daily
price limit has been 7% since 2013. Event time counts trading days, so
the calendar matters. Yahoo fills holidays with rows of zero volume at
the last close and misses some sessions, most of them in 2021. The
script keeps the days on which at least half of the sample traded, so
holidays drop out and a return after a missing session spans both days.
[`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
finds no weekend trading, no run of zero market returns and no gap
longer than 20 days:

``` r

es_check_calendar(vn$market$date, vn$market$market)
#> <es_source_check> 3 passed, 0 failed, 0 skipped
#>   [ok  ] trades on at most six days of the week
#>   [ok  ] market return not filled with zeros
#>   [ok  ] no gap longer than 20 days
table(format(vn$market$date, "%Y"))
#> 
#> 2018 2019 2020 2021 2022 2023 2024 2025 
#>  242  234  243  225  246  247  247  245
```

The market return is the equal-weighted mean return of the 100 sample
stocks on each day. It includes the event firm with a weight of 1%,
which shrinks its abnormal return by about 1%, too little to matter.
Section 4.1 repeats the main test with a value-weighted market capped at
10% per firm, closer to how the VN-Index and the VN30 are built.

## 3. Design

Normal returns come from the market model (MacKinlay 1997), estimated
over days -130 to -11, so each estimation window holds about half a year
of trading. The event window ends at day 5, before the ex-date of 72% of
the events (Section 9). Two screens deal with thin trading: at most two
missing returns in the event window, and at most half of the estimation
returns equal to zero (a stock that did not trade has a zero or missing
return, Lesmond, Ogden and Trzcinka 1999).

``` r

d <- es_data(vn$returns, ev,
  market_data = vn$market, market = "market",
  estimation_window = c(-130, -11), event_window = c(-10, 5),
  min_estimation = 80, max_missing_event = 2, max_zero_returns = 0.5
)
#> Dropped 21 of 434 events (thin trading: 15; insufficient estimation data: 6). See `$events` for details.
#> 132 kept events overlap another event of the same firm (see `$events$overlap`); 2316 estimation-window returns in another event window were masked.
fit <- es_fit(d, model = "market")
fit
#> <es_fit> Market model, 413 events
#>   Estimation window: (-130,-11); event window: (-10,5)
#>   Median estimation obs: 120; median sigma: 0.0180
#>   AAR(0) = 0.00120 (t = 1.11); CAAR(-10,5) = 0.01873
#>   Dropped events: 21 (see `$events`)
#>   Next: es_test(fit, window = c(-1, 1)), es_car(), es_aar(), autoplot()
```

Notices are often published after the close, so the reaction can fall on
day 1, and the main window is (0, 1). Price limits can spread a large
reaction over several days, so we also test (0, 3). The board may
disclose its decision before the notice, so (-5, -1) checks for earlier
news, and (2, 5) for drift. Dividend notices cluster in calendar time,
and abnormal returns on the same days are correlated, so besides the
cross-sectional t test and the Boehmer, Musumeci and Poulsen (1991) test
we report the Kolari and Pynnonen (2010) adjustment for cross-sectional
correlation and the generalized rank test (Kolari and Pynnonen 2011).

To refit on other event sets or with the other market:

``` r

# `index`, not `market`: es_data() reads a bare name that matches a column
# as that column, so `market = market` would always pick the column "market"
est <- function(events, index = "market") {
  d <- es_data(vn$returns, events,
    market_data = vn$market, market = index,
    estimation_window = c(-130, -11), event_window = c(-10, 5),
    min_estimation = 80, max_missing_event = 2, max_zero_returns = 0.5,
    quiet = TRUE
  )
  es_fit(d, model = "market")
}
```

## 4. Main results

``` r

tests <- c("t", "bmp", "kp", "grank")
by_news <- es_split(fit,
  by = "news", test = tests,
  window = list(c(-5, -1), c(0, 0), c(0, 1), c(0, 3), c(2, 5)),
  compare = c("Increase", "Decrease")
)
es_table(by_news, test = tests)
#>  Group     Window  N   CAAR (%) Median (%) % positive t       BMP t   KP t   
#>  Increase  (-5,-1) 152 1.411    0.820      63.2       3.68*** 4.31*** 4.12***
#>  Increase  (0,0)   152 0.210    0.150      59.9       1.38    1.20    1.15   
#>  Increase  (0,1)   152 0.717    0.236      57.2       2.97*** 2.94*** 2.81***
#>  Increase  (0,3)   152 0.646    0.176      51.3       2.00**  2.27**  2.17** 
#>  Increase  (2,5)   152 0.032    -0.063     48.0       0.10    -0.08   -0.08  
#>  No change (-5,-1) 113 1.118    0.851      66.4       2.79*** 3.28*** 3.18***
#>  No change (0,0)   113 0.043    -0.172     47.8       0.18    -0.03   -0.03  
#>  No change (0,1)   113 0.111    -0.126     46.9       0.32    0.36    0.35   
#>  No change (0,3)   113 0.345    0.246      55.8       0.73    1.01    0.98   
#>  No change (2,5)   113 0.020    0.294      54.9       0.03    0.50    0.48   
#>  Decrease  (-5,-1) 148 0.124    0.255      52.7       0.35    1.39    1.43   
#>  Decrease  (0,0)   148 0.085    -0.123     43.9       0.48    0.26    0.27   
#>  Decrease  (0,1)   148 0.314    -0.124     46.6       1.23    1.36    1.40   
#>  Decrease  (0,3)   148 0.661    0.258      54.7       2.04**  2.13**  2.19** 
#>  Decrease  (2,5)   148 0.251    -0.037     49.3       0.92    1.40    1.44   
#>  GRANK t
#>  4.73***
#>  2.46** 
#>  3.53***
#>  2.39** 
#>  0.33   
#>  4.27***
#>  0.15   
#>  0.15   
#>  1.87*  
#>  2.56** 
#>  1.63   
#>  -0.31  
#>  0.91   
#>  1.76*  
#>  0.93   
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
by_news$difference[c("window", "comparison", "difference", "t_p_value", "w_p_value")]
#> # A tibble: 5 × 5
#>   window  comparison          difference t_p_value w_p_value
#>   <chr>   <chr>                    <dbl>     <dbl>     <dbl>
#> 1 (-5,-1) Increase - Decrease   0.0129      0.0140    0.0241
#> 2 (0,0)   Increase - Decrease   0.00125     0.593     0.0602
#> 3 (0,1)   Increase - Decrease   0.00403     0.251     0.168 
#> 4 (0,3)   Increase - Decrease  -0.000151    0.974     0.934 
#> 5 (2,5)   Increase - Decrease  -0.00219     0.599     0.584
```

Over (0, 1), increases earn an average CAR of 0.72% (p = 0.006 by the
Kolari-Pynnonen test), no change 0.11% and decreases 0.31% (p = 0.163).
Decreases do not fall. The gap between increases and decreases is 0.40%
over (0, 1) (Welch t test, p = 0.251) and -0.02% over (0, 3), so the
notice itself does not separate good news from bad.

The days before the notice do. Over (-5, -1), increases earn 1.41%,
unchanged dividends 1.12% and decreases 0.12%, a gap of 1.29% (p =
0.014). The figure below shows all three groups drifting up over the ten
days before the notice, decreases the least. This is what one expects if
the notice DataCore dates is not the first news of the dividend. A study
that needs the first disclosure should date each event by the board
resolution or the AGM, which the event table used here does not give.

``` r

autoplot(by_news)
```

**CAAR by news**  

### 4.1 A value-weighted market

``` r

by_news_vw <- es_split(est(ev, index = "market_vw"),
  by = "news", test = c("t", "kp"),
  window = list(c(-5, -1), c(0, 1), c(0, 3)), compare = c("Increase", "Decrease")
)
es_table(by_news_vw, test = c("t", "kp"))
#>  Group     Window  N   CAAR (%) Median (%) % positive t       KP t   
#>  Increase  (-5,-1) 152 1.429    1.054      61.2       3.71*** 3.49***
#>  Increase  (0,1)   152 0.708    0.328      60.5       2.91*** 2.29** 
#>  Increase  (0,3)   152 0.669    0.161      52.6       2.06**  1.92*  
#>  No change (-5,-1) 113 0.998    0.887      60.2       2.36**  2.48** 
#>  No change (0,1)   113 0.197    -0.119     46.9       0.56    0.54   
#>  No change (0,3)   113 0.574    0.415      55.8       1.15    1.24   
#>  Decrease  (-5,-1) 148 0.217    0.405      57.4       0.60    1.30   
#>  Decrease  (0,1)   148 0.393    -0.036     48.0       1.51    1.58   
#>  Decrease  (0,3)   148 0.673    0.264      53.4       2.01**  1.97*  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

With the capped value-weighted market, increases earn 0.71% over (0, 1)
and decreases 0.39%, a gap of 0.32% (p = 0.377), and the gap over (-5,
-1) is 1.21% (p = 0.023). The choice of index changes little over
windows this short.

### 4.2 Every check at once

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the headline, the (0, 1) CAAR of dividend increases from the
market model, tested with the Kolari-Pynnonen statistic, under every
standard alternative at once: other tests, models, event windows and
estimation windows, bootstraps, placebo dates, the diagnostics and the
minimum detectable effect. Increases and decreases do not react alike,
so the battery runs on the increases alone:

``` r

d_inc <- es_data(vn$returns, ev[ev$news %in% "Increase", ],
  market_data = vn$market, market = "market",
  estimation_window = c(-130, -11), event_window = c(-10, 5),
  min_estimation = 80, max_missing_event = 2, max_zero_returns = 0.5,
  quiet = TRUE
)
rob <- es_robustness(d_inc,
  model = "market", test = "kp", window = c(0, 1),
  n_sims = 100, seed = 1, quiet = TRUE
)
rob
#> <es_robustness> baseline CAAR(0,1) = 0.0071 (market, kp test, p = 0.006), 153 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       7/7        
#>  models     4     4/4       3/4        
#>  windows    4     4/4       3/4        
#>  estimation 9     9/9       9/9        
#>  bootstrap  2     2/2       2/2        
#>  placebo    7     7/7       7/7        
#>   Diagnostics flag `tails`, `thin_trading`. Tests robust to them: `t`, `crude`, `patell`, `cluster`, `bmp`, `kp`, `adj_patell`, `corrado`, `cz_sign`, `sign` (+17 more)
#>   Minimum detectable CAR(0,1): 0.0068 (power 80%, alpha 0.05)
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob)
```

**Specification curve**  
Dashed line: baseline estimate

The baseline has 153 events and a CAAR of 0.71%, against 152 and 0.72%
in Section 4. Built from the increases alone, the data no longer mask
the other notices out of each estimation window, which moves the market
model estimates a little and changes which events reach the minimum of
80 estimation days.

All 33 specifications keep the positive sign, and 31 are significant at
5%. The other 2 say something about the data. Day 0 alone earns 0.20% (p
= 0.247): notices often come after the close, and the reaction falls on
day 1. The constant-mean model earns 0.91% (p = 0.101): without a market
term, the market’s moves stay in every abnormal return and drown the
effect. The window (-5, 5) earns the most, 2.13%, because it adds the
run-up before the notice.

The 153 increases fall on 144 dates, so a few share one, and the placebo
moves the events of each date together to one pseudo-date. None of the
100 placebo samples gave a Kolari-Pynnonen statistic as large as the
real one (empirical p = 0.010, the smallest that 100 samples allow).
With that many dates the wild bootstrap clustered by date can run, and
it agrees with the bootstrap-t. The diagnostics flag fat tails and thin
trading, as one expects on HOSE, and every test in the battery is among
those robust to them. The minimum detectable two-day CAR is 0.68%, just
below the estimate. A sample of this size would likely miss an effect
much smaller than the one found here, so the insignificant decreases do
not show that decreases have no effect.

## 5. Price limits

A stock that closes at its limit has not finished reacting.
[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
flags those days, using the limit HOSE had in force on each date. We
mark the events that hit the limit, up or down, on day 0 or day 1, and
follow the increases and decreases that did:

``` r

hits <- es_limit_hits(vn$returns, "HOSE")
hit_key <- with(hits[which(hits$limit_up | hits$limit_down), ], paste(firm, date))
day1 <- cal[match(fit$events$trading_date, cal) + 1]
hit <- paste(fit$events$firm, fit$events$trading_date) %in% hit_key |
  paste(fit$events$firm, day1) %in% hit_key
fit$events$limit <- ifelse(hit, "limit hit", "no limit hit")
ok <- fit$events$status == "ok"
table(fit$events$news[ok], fit$events$limit[ok])
#>            
#>             limit hit no limit hit
#>   Increase          9          143
#>   No change        13          100
#>   Decrease          8          140
# no-change events are left out (NA) to keep the groups to the signed news
fit$events$news_limit <- ifelse(fit$events$news == "No change", NA,
  paste(fit$events$news, fit$events$limit, sep = ", ")
)
by_limit <- es_split(fit,
  by = "news_limit", test = c("t", "kp"),
  window = list(c(0, 0), c(0, 1), c(0, 3))
)
es_table(by_limit, test = c("t", "kp"))
#>  Group                  Window N   CAAR (%) Median (%) % positive t      KP t  
#>  Decrease, limit hit    (0,0)    8 2.309    2.849      75.0       1.44   1.77  
#>  Decrease, limit hit    (0,1)    8 3.342    4.868      87.5       1.30   1.70  
#>  Decrease, limit hit    (0,3)    8 4.766    3.477      75.0       1.31   1.33  
#>  Decrease, no limit hit (0,0)  140 -0.042   -0.130     42.1       -0.26  -0.62 
#>  Decrease, no limit hit (0,1)  140 0.141    -0.143     44.3       0.64   0.72  
#>  Decrease, no limit hit (0,3)  140 0.426    0.192      53.6       1.59   1.76* 
#>  Increase, limit hit    (0,0)    9 2.575    1.553      77.8       2.24*  2.81**
#>  Increase, limit hit    (0,1)    9 5.566    7.659      77.8       2.64** 3.21**
#>  Increase, limit hit    (0,3)    9 5.047    2.832      77.8       1.55   2.05* 
#>  Increase, no limit hit (0,0)  143 0.062    0.112      58.7       0.45   0.44  
#>  Increase, no limit hit (0,1)  143 0.412    0.171      55.9       2.08** 1.86* 
#>  Increase, no limit hit (0,3)  143 0.369    -0.022     49.7       1.38   1.47  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Only 30 of the 413 events hit a limit. Increases that did earn 2.57% on
day 0 and 5.57% over (0, 1): the limit holds part of the reaction back
for a day, so the day-0 return understates it. Decreases that hit a
limit rose as well, by 2.31% on day 0 and 4.77% over (0, 3), so their
hits were mostly at the upper limit and on news other than the dividend.
Groups this small give imprecise averages. Without the limit hits,
increases earn 0.41% over (0, 1) and decreases 0.14%.

## 6. Interim and final dividends

A final dividend has been approved by the AGM before the notice, so its
size may already be known, while an interim dividend is a board decision
that can reach the market close to the notice. We cross kind and news:

``` r

fit$events$kind_news <- paste(fit$events$kind, fit$events$news, sep = ": ")
by_kind <- es_split(fit,
  by = "kind_news", test = c("t", "kp"),
  window = list(c(0, 1), c(0, 3))
)
es_table(by_kind, test = c("t", "kp"))
#>  Group              Window N   CAAR (%) Median (%) % positive t       KP t   
#>  Final: Decrease    (0,1)   44 0.478    -0.017     47.7       0.96    1.41   
#>  Final: Decrease    (0,3)   44 0.738    0.907      59.1       1.41    1.81*  
#>  Final: Increase    (0,1)   47 0.277    -0.114     48.9       0.59    1.09   
#>  Final: Increase    (0,3)   47 0.641    0.472      55.3       0.90    1.13   
#>  Final: No change   (0,1)   55 0.466    0.044      50.9       0.80    1.06   
#>  Final: No change   (0,3)   55 0.789    0.326      54.5       0.98    1.26   
#>  Interim: Decrease  (0,1)  104 0.245    -0.136     46.2       0.83    0.76   
#>  Interim: Decrease  (0,3)  104 0.629    0.070      52.9       1.55    1.51   
#>  Interim: Increase  (0,1)  105 0.915    0.302      61.0       3.27*** 2.69***
#>  Interim: Increase  (0,3)  105 0.648    -0.024     49.5       1.88*   1.91*  
#>  Interim: No change (0,1)   58 -0.225   -0.330     43.1       -0.59   -0.80  
#>  Interim: No change (0,3)   58 -0.076   0.209      56.9       -0.15   0.10   
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

The reaction to increases comes from interim dividends: 0.91% over
(0, 1) (p = 0.008), against 0.28% (p = 0.282) for final dividends. The
increase-minus-decrease gap over (0, 1) is 0.67% for interim dividends
and -0.20% for final ones. This is the pattern the timing predicts: by
the time a final dividend’s record date is announced, the AGM has made
its size public.

The CAAR paths of each group add the timing:

``` r

paths <- do.call(rbind, Map(function(f, g) cbind(group = g, es_aar(f)), by_kind$fits, names(by_kind$fits)))
paths$kind <- factor(sub(":.*", "", paths$group), levels = c("Interim", "Final"))
paths$news <- factor(sub(".*: ", "", paths$group), levels = names(by_news$fits))
ggplot(paths, aes(event_time, 100 * caar, colour = news, fill = news)) +
  geom_hline(yintercept = 0, colour = "grey50") +
  geom_vline(xintercept = 0, linetype = "dotted", colour = "grey40") +
  geom_ribbon(aes(ymin = 100 * caar_low, ymax = 100 * caar_high), alpha = 0.12, colour = NA) +
  geom_line(linewidth = 0.8) +
  facet_wrap(~kind) +
  labs(
    x = "Trading day relative to the notice", y = "CAAR (%)", colour = NULL, fill = NULL,
    title = "CAAR of interim and final dividends, by news"
  ) +
  theme(legend.position = "bottom")
```

**CAAR of interim and final dividends, by news**  

Increases of both kinds run up before the notice, and decreases rise
less. At the notice only interim increases keep rising, from a CAAR of
1.47% on day -1 to 2.38% on day 1, while final increases move from 2.68%
to 2.96%. Each final group has at most 55 events, so its band is wide.

## 7. The size of the change

If dividends signal, larger changes should move prices more. We regress
the (0, 1) CAR on the dividend change scaled by the share price, in
percent, and control for the dividend yield. The change is winsorized at
the 1st and 99th percentiles because a few firms change their dividend
by a large multiple:

``` r

w <- function(x) pmin(pmax(x, stats::quantile(x, 0.01, na.rm = TRUE)), stats::quantile(x, 0.99, na.rm = TRUE))
fit$events$dchange_pct <- 100 * w(fit$events$dchange)
fit$events$yield_pct <- 100 * w(fit$events$yield)
m1 <- es_cross_section(fit, car ~ dchange_pct, window = c(0, 1))
m2 <- es_cross_section(fit, car ~ dchange_pct + yield_pct, window = c(0, 1))
m3 <- es_cross_section(fit, car ~ dchange_pct + yield_pct,
  window = c(0, 1), se = "cluster", cluster = "date"
)
es_table(list("(1) OLS" = m1, "(2) OLS" = m2, "(3) Date cluster" = m3),
  stat = "std_error", digits = 4
)
#>  Term        (1) OLS   (2) OLS   (3) Date cluster
#>  (Intercept) 0.0042*** -0.0041   -0.0041         
#>              (0.0016)  (0.0031)  (0.0030)        
#>  dchange_pct 0.0013    0.0003    0.0003          
#>              (0.0008)  (0.0009)  (0.0009)        
#>  yield_pct             0.0021*** 0.0021***       
#>                        (0.0008)  (0.0007)        
#>  N           413       413       413             
#>  R-squared   0.007     0.034     0.034           
#> Dependent variable: CAR. Values in parentheses: standard errors. Standard errors: HC3, cluster. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

Columns (1) and (2) use HC3 standard errors, and column (3) clusters by
event date (Petersen 2009), since notices bunch on the same days. In
column (3), raising the dividend by 1% of the share price comes with a
0.03% higher two-day CAR (p = 0.738), so the size of the change adds
nothing. The yield does: each percentage point of yield comes with a
0.21% higher CAR (p = 0.004). With the ex-date a week away, this fits
investors buying ahead of a large dividend at least as well as it fits a
signal.

Each event’s CAR against its yield, with the least squares line of the
CAR on the yield alone, shows how gentle that slope is next to the
spread of the CARs, which run from -11% to 14%:

``` r

ggplot(cs, aes(yield_pct, 100 * car)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_point(aes(colour = news), alpha = 0.6) +
  geom_smooth(method = "lm", formula = y ~ x, colour = "black", linewidth = 0.8) +
  labs(
    x = "Dividend yield on the last close before the notice (%, winsorized)",
    y = "CAR (0, 1) (%)", colour = NULL,
    title = "Two-day CAR against the dividend yield"
  ) +
  theme(legend.position = "bottom")
```

**Two-day CAR against the dividend yield**  

## 8. Stock dividends announced together

Vietnamese firms can announce a cash dividend and a stock dividend on
the same day. The stock dividend is news in its own right, and it also
changes the number of shares, so a constant cash dividend per share
after it is a larger total payout. In the sample, 25 notices came within
three days of a stock dividend and 23 more followed one since the
previous payment. Dropping both:

``` r

clean <- ev[!(ev$stock_same | ev$stock_between), ]
by_news_clean <- es_split(est(clean),
  by = "news", test = c("t", "kp"),
  window = list(c(0, 1), c(0, 3)), compare = c("Increase", "Decrease")
)
es_table(by_news_clean, test = c("t", "kp"))
#>  Group     Window N   CAAR (%) Median (%) % positive t       KP t   
#>  Increase  (0,1)  142 0.796    0.258      59.2       3.15*** 3.04***
#>  Increase  (0,3)  142 0.699    0.176      52.1       2.05**  2.25** 
#>  No change (0,1)   93 0.153    -0.476     43.0       0.42    0.27   
#>  No change (0,3)   93 0.413    0.326      54.8       0.81    0.93   
#>  Decrease  (0,1)  132 0.252    -0.103     47.0       0.96    1.15   
#>  Decrease  (0,3)  132 0.726    0.321      56.1       2.16**  2.25** 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Without them the increase-minus-decrease gap over (0, 1) is 0.54% (p =
0.135), against 0.40% in the full sample.

## 9. Announcement date and ex-date

The notice is the news. The ex-date is when the share stops carrying the
dividend, and the price should fall by about the dividend on that day.
Whether that drop shows up as a negative return depends on the price
adjustment: returns from prices adjusted for cash dividends are total
returns and show no drop. Regressing each event’s ex-date abnormal
return on its dividend yield, without an intercept, tells the two apart:
a slope near -1 means the full drop is in the returns, a slope near 0
means none of it is.

``` r

ex <- ev[!is.na(ev$ex_date), ]
ex$event_date <- ex$ex_date
fit_ex <- est(ex)
ex_tests <- es_test(fit_ex, test = c("t", "kp"), window = list(c(-1, -1), c(0, 0), c(1, 1)))
ex_tests[c("test", "window", "n", "estimate", "statistic", "p_value")]
#> # A tibble: 6 × 6
#>   test  window      n  estimate statistic  p_value
#>   <chr> <chr>   <int>     <dbl>     <dbl>    <dbl>
#> 1 t     (-1,-1)   412  0.000198     0.198 0.844   
#> 2 kp    (-1,-1)   412  0.000198     0.836 0.404   
#> 3 t     (0,0)     412  0.00460      3.37  0.000814
#> 4 kp    (0,0)     412  0.00460      2.78  0.00567 
#> 5 t     (1,1)     412 -0.00298     -2.52  0.0122  
#> 6 kp    (1,1)     412 -0.00298     -1.99  0.0471
m_ex <- es_cross_section(fit_ex, car ~ 0 + yield, window = c(0, 0))
tidy(m_ex, conf.int = TRUE)
#> # A tibble: 1 × 8
#>   term  estimate std.error statistic    df p.value conf.low conf.high
#>   <chr>    <dbl>     <dbl>     <dbl> <int>   <dbl>    <dbl>     <dbl>
#> 1 yield   0.0133    0.0327     0.405   411   0.685  -0.0510    0.0775
```

If the returns kept the price drop, each event would sit near the dashed
line of slope -1 below:

``` r

ex_car <- es_car(fit_ex, window = c(0, 0))
ex_car <- ex_car[!is.na(ex_car$yield), ]
ggplot(ex_car, aes(100 * yield, 100 * car)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_abline(slope = -1, intercept = 0, linetype = "dashed", colour = "grey50") +
  geom_point(colour = "#4C72B0", alpha = 0.5) +
  geom_abline(slope = b_ex$estimate, intercept = 0, linewidth = 0.8) +
  labs(
    x = "Dividend yield (%)", y = "Abnormal return on the ex-date (%)",
    title = "Ex-date abnormal return against the dividend yield",
    subtitle = "Solid line: fitted slope through the origin. Dashed line: slope of -1, a full price drop"
  )
```

**Ex-date abnormal return against the dividend yield**  
Solid line: fitted slope through the origin. Dashed line: slope of -1, a
full price drop

The slope is 0.01 (95% interval -0.05 to 0.08). Yahoo’s adjusted close
removes the cash dividend: these are total returns, as they should be
for an announcement study. On the ex-date itself the abnormal total
return is 0.46% (p = 0.006), and -0.30% the next day (p = 0.047): on
average the price falls by a little less than the dividend, and part of
the difference reverses a day later. The announcement windows above end
at day 5 and so exclude the ex-date for 72% of the events, and longer
windows include it.

## 10. Firms that choose to raise

A firm raises its dividend because its managers choose to, often on news
the market does not have, and the price reacts to what the choice
reveals. Prabhala (1997) shows that the average CARs of Section 4 stay
valid: they measure what the firms that chose to raise gained.
Regressions of CARs on firm characteristics, like those of Section 7, do
not. When a characteristic also drives the decision, the regression
leaves out the inverse Mills ratio of the decision, which moves with the
characteristic (Heckman 1979). [Section 11.6 of the complete
guide](https://mikenguyen13.github.io/eventstudyfin/articles/complete-guide.html#selection)
shows the bias on simulated data. Here we fit the same model to the HOSE
data.

### 10.1 Firm-years that could raise

The selection model needs the firm-years in which a firm could have
raised its dividend and did not. A HOSE firm could raise in year t if it
announced a cash dividend in year t - 1, and it raised if a notice in
year t is classified as an increase (Section 2.2). The data script
builds this panel from the notices of the sampled firms for the years
2019 to 2024 (the notices stop in April 2025, so 2025 is incomplete),
and adds DataCore’s annual accounts at the end of fiscal year t - 1, the
year whose profit the final dividend announced in t pays out. Because
the sample is a random draw of firms, it keeps firm-years with and
without a raise in proportion. We drop financial firms (ICB industry
30), whose payouts regulators oversee.

The characteristics are free cash flow (operating cash flow less capital
expenditure) and net profit, both as a percentage of assets and
winsorized as in Section 7, and the log of assets in trillion dong. All
three are public before the notice and plausibly move both the decision
to raise and how the market reads a raise. Both equations also get year
effects, because payouts moved with the economy over the sample. Each
firm-year takes the CAR over (0, 1) of its first measured increase.
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
keeps every column of the event table, including the firm-year `id`, so
the CARs merge onto the panel with
[`match()`](https://rdrr.io/r/base/match.html):

``` r

p <- vn$panel[vn$panel$financial %in% FALSE, ]
p$fcf <- 100 * w(p$fcf)
p$roa <- 100 * w(p$roa)
p$size <- log(p$assets / 1e12)
# Legal room for a dividend, as a fraction of par (Section 10.2)
p$room <- pmin(pmax(p$headroom, 0), 0.5)
p <- p[stats::complete.cases(p[c("fcf", "roa", "size", "room")]), ]
cars <- es_car(fit, window = c(0, 1))
inc <- cars[cars$news %in% "Increase", ]
inc <- inc[order(inc$event_id), ] # event ids are firm_date, so each firm's raises in date order
p$event_id <- inc$event_id[match(p$id, inc$id)]
p$car <- inc$car[match(p$id, inc$id)]
dropped <- sum(p$announce & is.na(p$car))
p <- p[!p$announce | !is.na(p$car), ] # raises that failed the screens of Section 3
table(year = p$year, raise = p$announce)
#>       raise
#> year   FALSE TRUE
#>   2019    45   23
#>   2020    41   24
#>   2021    45   17
#>   2022    38   21
#>   2023    32   24
#>   2024    38   18
```

The panel has 366 firm-years of 88 firms, and 35% of them raise the
dividend. Raises whose CAR could not be measured, 7 of them, left the
sample.

### 10.2 The exclusion restriction

The two-step estimator needs a variable that moves the decision to raise
but not the reaction to a raise. Without one, the inverse Mills ratio is
identified only by the curvature of the probit, it is nearly collinear
with the characteristics, and the estimates say little (Lennox, Francis
and Wang 2012). Vietnamese law offers a candidate. A joint stock company
may pay dividends on ordinary shares only out of realized after-tax
profit, and only after it has met its tax obligations and made up its
past losses (Law on Enterprises 2014, Article 132, and Law on
Enterprises 2020, Article 135, which kept the rule). Undistributed
profit at the end of year t - 1 is therefore a legal ceiling on the
final dividend announced in year t. Interim dividends paid during year t
can also draw on that year’s profit, so the ceiling binds them more
loosely. Divided by charter capital, undistributed profit is the largest
cash dividend the books allow as a fraction of par value, the unit in
which Vietnamese firms set their dividends. We call it `room`, set it to
zero when past losses exceed past profits, and cap it at half of par,
above which it rarely binds.

Why it should not move the reaction: `room` is printed in the audited
accounts before the notice, so the market already knows it. What a raise
tells investors about future earnings depends on the firm’s cash flow
and profitability, which the regression holds fixed, not on how much
accounting room is left. A firm near its ceiling cannot raise, whatever
its news.

The argument has a weak point. Undistributed profit accumulates past
profits, so it also measures how mature a firm is (DeAngelo, DeAngelo
and Stulz 2006), and the market reacts less to dividend increases by
mature firms (Grullon, Michaely and Swaminathan 2002). Profitability and
size in both equations absorb part of this. The cap at half of par
discards the high values, where `room` says more about maturity than
about the law. What remains is the range in which the law can stop a
raise.

### 10.3 Estimates

The first stage is a probit of the decision to raise:

``` r

probit <- stats::glm(announce ~ fcf + roa + size + room + factor(year), binomial("probit"), data = p)
round(summary(probit)$coefficients[c("fcf", "roa", "size", "room"), ], 3)
#>      Estimate Std. Error z value Pr(>|z|)
#> fcf    -0.004      0.006  -0.710    0.478
#> roa     0.073      0.015   4.955    0.000
#> size   -0.011      0.057  -0.196    0.845
#> room    0.343      0.562   0.611    0.541
```

Legal room does not predict raises in this sample (z = 0.61, p = 0.541).
Profitability does (z = 4.96): profitable firms raise, whatever room
their books leave.

The second stage compares OLS on the raisers, as in Section 7 but with
these characteristics, with the two-step estimator of Heckman (1979)
from sampleSelection (Toomet and Henningsen 2008), with `room` excluded
from the CAR equation and without any exclusion:

``` r

raisers <- p[p$announce, c("event_id", "fcf", "roa", "size", "year")]
ols_raise <- es_cross_section(fit, car ~ fcf + roa + size + factor(year),
  window = c(0, 1), data = raisers
)
heck_room <- sampleSelection::selection(
  announce ~ fcf + roa + size + room + factor(year), car ~ fcf + roa + size + factor(year),
  data = p, method = "2step"
)
heck_none <- sampleSelection::selection(
  announce ~ fcf + roa + size + factor(year), car ~ fcf + roa + size + factor(year),
  data = p, method = "2step"
)
outcome <- function(h) cbind(coef(h, part = "outcome"), sqrt(diag(vcov(h, part = "outcome"))))
terms <- c("(Intercept)", "fcf", "roa", "size", "invMillsRatio")
b_ols <- as.matrix(ols_raise$coef[c("estimate", "std_error")])
tab <- cbind(
  b_ols[match(terms, ols_raise$coef$term), ],
  outcome(heck_room)[terms, ], outcome(heck_none)[terms, ]
)
dimnames(tab) <- list(terms, c("OLS", "se", "Heckman, room excluded", "se", "Heckman, no exclusion", "se"))
round(tab, 4)
#>                   OLS     se Heckman, room excluded     se
#> (Intercept)    0.0097 0.0054                 0.0118 0.0406
#> fcf           -0.0003 0.0002                -0.0003 0.0003
#> roa           -0.0001 0.0003                -0.0002 0.0012
#> size          -0.0016 0.0026                -0.0016 0.0020
#> invMillsRatio      NA     NA                -0.0014 0.0276
#>               Heckman, no exclusion     se
#> (Intercept)                 -0.0010 0.0454
#> fcf                         -0.0004 0.0003
#> roa                          0.0002 0.0013
#> size                        -0.0015 0.0020
#> invMillsRatio                0.0074 0.0309
```

Lennox, Francis and Wang (2012) ask for the correlation between the
inverse Mills ratio and the characteristics among the raisers, and its
variance inflation factor:

``` r

imr <- heck_room$invMillsRatio[p$announce]
x_raise <- p[p$announce, c("fcf", "roa", "size")]
round(stats::cor(imr, x_raise), 2)
#>        fcf   roa size
#> [1,] -0.47 -0.94 0.22
vif_imr <- 1 / (1 - summary(stats::lm(imr ~ fcf + roa + size + factor(year), p[p$announce, ]))$r.squared)
round(vif_imr, 1)
#> [1] 18.4
```

The inverse Mills ratio is almost a function of profitability: their
correlation among the raisers is -0.94, and the variance inflation
factor is 18.4, above the usual threshold of 10. With an exclusion
restriction this weak, the two-step estimates cannot separate selection
from the effect of the characteristics, and they are not credible. The
coefficient on the inverse Mills ratio is -0.0014 with a standard error
of 0.0276 (p = 0.958). What the data do say is narrower. None of the OLS
slopes on the raisers is significant at 5% (smallest p = 0.094), and the
two-step slopes are as small, so in this sample the reaction to a raise
shows no relation to cash flow, profitability or size, with or without
the correction. The two-step standard errors treat firm-years as
independent, while a firm’s decisions in successive years are not.
`method = "ml"` in
[`sampleSelection::selection()`](https://r-forge.r-project.org/projects/sampleselection/reference/selection.html)
gives the maximum likelihood estimates. A stronger test of the legal
ceiling needs more firm-years near it than a sample of 100 firms holds.

## 11. Value in dong and in dollars

A two-day CAR of 1% is worth little for a small firm and a lot for a
large one.
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md)
turns each event’s abnormal return into a change in shareholder wealth:
the buy-and-hold abnormal return over (0, 1) times the firm’s market
value on the last trading day before the notice. Market value is that
day’s traded price times the shares in issue at the end of the previous
fiscal year, which for a Vietnamese firm is its charter capital divided
by the VND 10,000 par value. The price comes from Yahoo, the charter
capital from DataCore.

A Vietnamese reader can stop at dong. A reader comparing with US studies
needs dollars, and DataCore has no daily exchange rates. Its GDP table
does give each country’s GDP in local currency and in US dollars, and
their ratio is the annual average rate the IMF used to convert one into
the other. Its CPI table gives the US price level, so dollar values can
be stated at the prices of one year. Each event is converted at the rate
and price level of its own year:

``` r

vn$fx
#> # A tibble: 8 × 3
#>   date       currency   rate
#>   <date>     <chr>     <dbl>
#> 1 2018-01-01 VND      23020.
#> 2 2019-01-01 VND      23227.
#> 3 2020-01-01 VND      23229.
#> 4 2021-01-01 VND      22934.
#> 5 2022-01-01 VND      23406.
#> 6 2023-01-01 VND      23834.
#> 7 2024-01-01 VND      25055.
#> 8 2025-01-01 VND      26122.
v_vnd <- es_value(fit,
  window = c(0, 1), mcap = "mcap_vnd", currency = "VND",
  by = "news", cluster = "date", quiet = TRUE
)
v_usd <- es_value(fit,
  window = c(0, 1), mcap = "mcap_vnd", currency = "VND",
  to = "USD", fx = vn$fx, deflator = vn$cpi,
  by = "news", cluster = "date", quiet = TRUE
)
v_vnd
#> <es_value> BHAR(0,1) x market value on day -1, in VND
#>  group     n   total  ci              mean  median top5 ew_ar vw_ar 
#>  All       413 3.29T  [-36.9T, 43.5T] 7.97B 92.1M  37%  0.41% 0.09% 
#>  Decrease  148 6.06T  [-10.6T, 22.7T]   41B -833M  67%  0.31% 0.55% 
#>  Increase  152 9.54T  [-7.05T, 26.1T] 62.7B 1.67B  64%  0.72% 0.63% 
#>  No change 113 -12.3T [-38.7T, 14.1T] -109B -1.59B 65%  0.11% -1.15%
#>   95% t intervals, standard errors clustered by date.
v_usd
#> <es_value> BHAR(0,1) x market value on day -1, in USD at 2025-01-01 prices
#>  group     n   total ci              mean   median top5 ew_ar vw_ar 
#>  All       413  156M [-1.75B, 2.06B]  377K  4.94K  36%  0.41% 0.09% 
#>  Decrease  148  246M [-563M, 1.05B]  1.66M   -37K  68%  0.31% 0.44% 
#>  Increase  152  483M [-309M, 1.28B]  3.18M  89.8K  64%  0.72% 0.67% 
#>  No change 113 -573M [-1.82B,  674M] -5.07M -81.7K 65%  0.11% -1.11%
#>   95% t intervals, standard errors clustered by date.
```

413 of the 413 events have a market value. Over (0, 1), increases added
US\$483 million of shareholder wealth in 2025 dollars (95% interval -309
to 1,275 million), and decreases US\$246 million (-563 to 1,054
million). Both intervals include zero. The five largest events make up
36% of the gross value, so a few large firms drive the totals, and the
median event is worth about US\$5 thousand. Converting changes the unit,
not the result. The value-weighted abnormal return is 0.09% in dong and
0.09% in constant dollars, and the two can differ only because events
from different years are converted at different rates and price levels.

The chart below ranks each group’s events by absolute value and adds
them up, largest first. The largest single increase is worth US\$241
million, about half the group’s total, and in the other two groups the
largest event alone comes close to the total:

``` r

autoplot(v_usd) +
  facet_wrap(~ factor(group, levels = names(by_news$fits)), scales = "free") +
  labs(
    y = sprintf("Cumulative value (US$, %s prices)", base_year),
    title = "Shareholder wealth over (0, 1), largest events first"
  )
```

**Shareholder wealth over (0, 1), largest events first**  

Two approximations come with these numbers. An annual average rate
misses moves within the year, and a rate 2% off puts a dollar value 2%
off. The dong is managed against the dollar, and its yearly average
moved only from 22,934 to 26,122 per dollar between 2019 and 2025, so
errors of a few percent are what to expect. They are small next to the
confidence intervals above, so the annual rate serves for money values.
It does not serve for returns:
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)
needs daily rates, and annual ones would put a whole year’s currency
move on 1 January. And the share count comes from the previous year end,
so a stock dividend paid since then is missing from it and market value
is understated by up to the stock dividend ratio.

## 12. Summary and notes for your own study

- Over (0, 1), increases earn 0.72% and decreases 0.31%, and the gap of
  0.40% is not significant (p = 0.251). Over the five days before the
  notice the gap is 1.29% (p = 0.014). Date events by the first
  disclosure (the board resolution or the AGM) if you can, or test the
  days before the notice.
- The notice moves prices for interim increases, which the board
  decides, and not for final dividends, which the AGM approved earlier.
- Price limits can delay part of the reaction, so test (0, 1) and (0, 3)
  as well as day 0, and report how many events hit a limit.
- Comparing a dividend with the previous one of the same kind, and
  separating cash dividends from stock dividends announced with them,
  changes the sample and should be reported.
- Check how the price adjustment treats cash dividends before studying
  ex-dates. Yahoo’s adjusted close gives total returns.
- The average CAR of the raisers needs no correction for the choice to
  raise, but regressions of CARs on firm characteristics do. The legal
  rule that dividends come only from retained profit is a candidate
  exclusion restriction, but in this sample it is too weak to use.
- Without a free VN-Index, a market built from the sample with
  [`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md)
  serves for short windows. Check its calendar, since Yahoo pads
  holidays and misses sessions.
- Money values need market values and, for readers outside Vietnam, a
  reporting currency. DataCore’s GDP and CPI tables give annual VND per
  USD and US prices, enough for
  [`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md)
  but not for currency returns.

To update the results, rerun `data-raw/case_vn_dividends.R` and rebuild
this article.

## References

Aharony, J., and Swary, I. (1980). Quarterly dividend and earnings
announcements and stockholders’ returns: An empirical analysis. *Journal
of Finance*, 35(1), 1-12.
<https://doi.org/10.1111/j.1540-6261.1980.tb03466.x>

Boehmer, E., Musumeci, J., and Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.
<https://doi.org/10.1016/0304-405X(91)90032-F>

DeAngelo, H., DeAngelo, L., and Stulz, R. M. (2006). Dividend policy and
the earned/contributed capital mix: A test of the life-cycle theory.
*Journal of Financial Economics*, 81(2), 227-254.
<https://doi.org/10.1016/j.jfineco.2005.07.005>

Grullon, G., Michaely, R., and Swaminathan, B. (2002). Are dividend
changes a sign of firm maturity? *Journal of Business*, 75(3), 387-424.
<https://doi.org/10.1086/339889>

Heckman, J. J. (1979). Sample selection bias as a specification error.
*Econometrica*, 47(1), 153-161. <https://doi.org/10.2307/1912352>

Kolari, J. W., and Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025. <https://doi.org/10.1093/rfs/hhq072>

Kolari, J. W., and Pynnonen, S. (2011). Nonparametric rank tests for
event studies. *Journal of Empirical Finance*, 18(5), 953-971.
<https://doi.org/10.1016/j.jempfin.2011.08.003>

Law on Enterprises No. 68/2014/QH13 (2014). National Assembly of
Vietnam. In force from 1 July 2015 to 31 December 2020. Article 132.

Law on Enterprises No. 59/2020/QH14 (2020). National Assembly of
Vietnam. In force from 1 January 2021. Article 135.

Lennox, C. S., Francis, J. R., and Wang, Z. (2012). Selection models in
accounting research. *The Accounting Review*, 87(2), 589-616.
<https://doi.org/10.2308/accr-10195>

Lesmond, D. A., Ogden, J. P., and Trzcinka, C. A. (1999). A new estimate
of transaction costs. *Review of Financial Studies*, 12(5), 1113-1141.
<https://doi.org/10.1093/rfs/12.5.1113>

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

Petersen, M. A. (2009). Estimating standard errors in finance panel data
sets. *Review of Financial Studies*, 22(1), 435-480.
<https://doi.org/10.1093/rfs/hhn053>

Prabhala, N. R. (1997). Conditional methods in event studies and an
equilibrium justification for standard event-study procedures. *Review
of Financial Studies*, 10(1), 1-38. <https://doi.org/10.1093/rfs/10.1.1>

Toomet, O., and Henningsen, A. (2008). Sample selection models in R:
Package sampleSelection. *Journal of Statistical Software*, 27(7), 1-23.
<https://doi.org/10.18637/jss.v027.i07>
