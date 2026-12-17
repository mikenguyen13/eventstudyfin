# Vietnam event study: cash dividend announcements on HOSE

Bản tiếng Việt: [Nghiên cứu sự kiện tại Việt Nam: thông báo cổ tức tiền
mặt trên
HOSE](https://mikenguyen13.github.io/eventstudyfin/articles/vietnam-dividends-vi.md).

**Abstract.** Do Vietnamese share prices react to news about cash
dividends? Following Aharony and Swary (1980), we classify each cash
dividend announced on the Ho Chi Minh City Stock Exchange (HOSE) from
January 2019 to February 2025 as an increase, no change or a decrease
against the same tranche of the previous fiscal year, and measure
abnormal returns around the notice for a random sample of 100 firms. All
data come from [DataCore](https://datacore.vn), and one script rebuilds
them. The 312 classified notices show no signaling: over the notice day
and the next, the gap between increases and decreases is 0.33% (p =
0.57), and no window separates them. Prices respond to the size of the
dividend instead. Over days -5 to 3, each percentage point of dividend
yield adds about 1% to the abnormal return, the third of notices with
the highest yields earns 6.8%, and the rise reverses after the ex-date,
the more so the larger the dividend: price pressure from buying for the
dividend. Three tests support that reading. The yield slope is larger
than on any of 112 ordinary nine-day windows for the same firms, it is
steeper for small firms, and what reverses after the ex-date follows the
dividend, not the stock’s own run-up. Along the way we deal with what
makes Vietnam different: daily price limits, thin trading, dividends
paid in tranches, firms that moved between exchanges, stock dividends
announced with cash ones, and the gap between the notice and the
ex-date.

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

The script `data-raw/case_vn_dividends.R` takes every input from
DataCore’s data API: the dividend and share issue notices, daily prices
and the VN-Index, the annual accounts, and the annual exchange rates and
US prices of Section 12. It needs a data API key, created under API keys
on datacore.vn and kept in `~/.Renviron` so it never appears in code:

``` r

# Add DATACORE_DATA_KEY=<key> to ~/.Renviron, then restart R
usethis::edit_r_environ()
```

The data API serves at most 100 rows a request, so the daily prices of
one stock since 2018 take about 19 requests. The script draws a random
sample of firms, asks only for their prices and accounts, and caches
every page it receives, so a rerun costs no requests. The first run took
about 2,100.

DataCore’s `close_price` is the price that traded, in thousands of dong,
and `adj_ratio` is a cumulative factor that steps down on each ex-date.
The adjusted close is `close_price / adj_ratio`, adjusted for cash
dividends, stock dividends and splits, so returns on it are total
returns.
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
reads the two tables and
[`es_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md)
returns the daily returns of the sample stocks and of the VN-Index:

``` r

# px holds the rows of dataset_historical_price for the sample and VNINDEX
prices <- es_prices(es_source_tables(function(table) px, exchange = "HOSE"), indices = TRUE)
```

Run the script from the package root with
`Rscript data-raw/case_vn_dividends.R`. It writes the file this article
reads:

``` r

vn <- readRDS("data/vn_dividends.rds")
vn$meta[c("source", "market", "from", "to", "prices_to", "firms", "eligible", "no_prices")]
#> $source
#> [1] "DataCore"
#> 
#> $market
#> [1] "VNINDEX"
#> 
#> $from
#> [1] "2019-01-01"
#> 
#> $to
#> [1] "2025-02-25"
#> 
#> $prices_to
#> [1] "2025-05-12"
#> 
#> $firms
#> [1] 100
#> 
#> $eligible
#> [1] 326
#> 
#> $no_prices
#> character(0)
vn$events[1:3, c("firm", "event_date", "ex_date", "kind", "amount", "prev_amount", "news")]
#> # A tibble: 3 × 7
#>   firm  event_date ex_date    kind    amount prev_amount news     
#>   <chr> <date>     <date>     <chr>    <dbl>       <dbl> <fct>    
#> 1 VDS   2019-01-04 2019-01-16 Interim    500          NA NA       
#> 2 HU1   2019-01-09 2019-01-14 Final     1600          NA NA       
#> 3 SSC   2019-01-10 2019-01-22 Interim   2000        2000 No change
```

### 2.2 Sample

The events are DataCore’s cash dividend notices (event code `DIV`) for
HOSE stocks from 2019, dated by the day the notice was made public. Each
notice names the tranche it pays and the fiscal year it pays for, as in
“Pays Interim 2, 2021 cash dividend at VND1000/share” or “Pay cash
dividend 2023 - Year at VND 1500/share”, where “Year” is the final
dividend. Vietnamese firms split a year’s dividend into tranches of any
size, so a second interim smaller than the first is no cut. Each payment
is therefore compared with the same tranche of the previous fiscal year,
Interim 2 of 2021 with Interim 2 of 2020 and the 2021 final with the
2020 final: higher is an increase, equal is no change, lower is a
decrease. Payments without such a counterpart (first payments,
resumptions, a tranche the firm did not pay the year before) and the few
notices that name two tranches at once are left out. Two notices on the
same day are one event, classified by their total against the total of
their counterparts.

DataCore’s notices cover 326 HOSE firms that announced a cash dividend
in some year from 2018 on and so could raise it the next year. The
sample is a random draw of 100 of them (seed 1): the script puts the
firms in random order and takes the first 100 with prices, skipping the
0 without. DataCore keeps the prices of firms that have since left the
exchange, so the draw does not lean toward survivors. Drawing from every
payer, not only from firms with a classified announcement, also keeps
the firms that stopped paying, which Section 11 needs. The prices end on
12 May 2025, so the sample keeps the notices whose windows they cover.

``` r

ev <- vn$events[!is.na(vn$events$news) & !is.na(vn$events$close), ]
table(year = format(ev$event_date, "%Y"), ev$news)
#>       
#> year   Increase No change Decrease
#>   2019       16        16       16
#>   2020       20        26       11
#>   2021       16        26       12
#>   2022       20        26       12
#>   2023       17        17       13
#>   2024       10        20       16
#>   2025        0         1        1
cal <- sort(vn$market$date)
to_ex <- findInterval(ev$ex_date, cal) - findInterval(ev$event_date, cal)
```

The sample has 312 classified announcements by 76 firms, out of 458 cash
dividend notices. The ex-date comes a median of 7 trading days after the
notice, and 68% of ex-dates fall more than five trading days after it.
So close to the ex-date, the notice is most likely the announcement of
the record date, which follows the board resolution or the AGM that set
the dividend. The median dividend yield on the last close before the
notice is 4.11%.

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
the calendar matters. The market is the VN-Index, whose trading days are
the calendar.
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
#>  247  250  252  250  249  249  250   84
```

A daily return beyond the limit points to bad data, a missing price
adjustment or a day the stock traded elsewhere. DataCore’s event table
gives each firm’s current exchange, so a firm that moved to HOSE from
UPCoM (15% limit) or HNX (10%) carries its earlier notices as HOSE ones,
and in 2021 several HOSE firms moved to HNX for a few months while HOSE
upgraded its trading system. The script reads the transfers from
DataCore’s listing notices and keeps a notice only if the firm traded on
HOSE from the start of its estimation window to a month after its
ex-date. What remains stays at the limit:

``` r

lim <- 0.07 + 0.005 # the limit, with room for rounding to the tick
beyond <- abs(vn$returns$ret) > lim & !is.na(vn$returns$ret)
c(returns = nrow(vn$returns), beyond_limit = sum(beyond))
#>      returns beyond_limit 
#>        71204            4
```

The 4 exceptions are single days of about 10%, too few to move the
averages.

Section 4.2 repeats the main test with an equal-weighted market of the
100 sample stocks.

## 3. Design

Normal returns come from the market model (MacKinlay 1997), estimated
over days -130 to -11, so each estimation window holds about half a year
of trading. The event window ends at day 5, before the ex-date of 68% of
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
#> Dropped 17 of 312 events (thin trading: 17). See `$events` for details.
#> 46 kept events overlap another event of the same firm (see `$events$overlap`); 737 estimation-window returns in another event window were masked.
fit <- es_fit(d, model = "market")
fit
#> <es_fit> Market model, 295 events
#>   Estimation window: (-130,-11); event window: (-10,5)
#>   Median estimation obs: 120; median sigma: 0.0210
#>   AAR(0) = 0.00162 (t = 1.15); CAAR(-10,5) = 0.02705
#>   Dropped events: 17 (see `$events`)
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
#>  Increase  (-5,-1)  94 1.261    0.424      57.4       2.67*** 2.55**  2.18** 
#>  Increase  (0,0)    94 -0.037   0.029      51.1       -0.15   0.22    0.19   
#>  Increase  (0,1)    94 0.477    0.314      54.3       1.22    1.47    1.26   
#>  Increase  (0,3)    94 1.309    0.427      56.4       2.64*** 2.73*** 2.33** 
#>  Increase  (2,5)    94 0.689    0.345      53.2       1.40    0.99    0.85   
#>  No change (-5,-1) 128 2.072    1.419      62.5       4.36*** 4.79*** 3.73***
#>  No change (0,0)   128 0.597    0.081      53.9       2.75*** 2.65*** 2.06** 
#>  No change (0,1)   128 1.071    0.599      57.8       3.34*** 3.40*** 2.65***
#>  No change (0,3)   128 1.901    0.875      62.5       4.37*** 4.73*** 3.68***
#>  No change (2,5)   128 1.041    0.452      57.0       2.72*** 3.20*** 2.50** 
#>  Decrease  (-5,-1)  73 0.311    -0.062     47.9       0.54    0.44    0.41   
#>  Decrease  (0,0)    73 -0.343   -0.262     42.5       -1.25   -1.39   -1.30  
#>  Decrease  (0,1)    73 0.144    -0.144     47.9       0.33    0.40    0.37   
#>  Decrease  (0,3)    73 0.416    0.701      58.9       0.65    1.56    1.45   
#>  Decrease  (2,5)    73 -0.103   -0.248     47.9       -0.16   1.02    0.94   
#>  GRANK t
#>  2.42** 
#>  0.81   
#>  1.49   
#>  2.71***
#>  1.39   
#>  5.06***
#>  3.08***
#>  3.42***
#>  4.92***
#>  3.19***
#>  0.53   
#>  -0.88  
#>  0.45   
#>  1.94*  
#>  0.71   
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
by_news$difference[c("window", "comparison", "difference", "t_p_value", "w_p_value")]
#> # A tibble: 5 × 5
#>   window  comparison          difference t_p_value w_p_value
#>   <chr>   <chr>                    <dbl>     <dbl>     <dbl>
#> 1 (-5,-1) Increase - Decrease    0.00950     0.204     0.250
#> 2 (0,0)   Increase - Decrease    0.00306     0.404     0.451
#> 3 (0,1)   Increase - Decrease    0.00333     0.568     0.589
#> 4 (0,3)   Increase - Decrease    0.00893     0.274     0.641
#> 5 (2,5)   Increase - Decrease    0.00792     0.332     0.261
```

Over (0, 1), increases earn an average CAR of 0.48% (p = 0.212 by the
Kolari-Pynnonen test), unchanged dividends 1.07% (p = 0.009) and
decreases 0.14% (p = 0.711). The gap between increases and decreases is
0.33% over (0, 1) (Welch t test, p = 0.568) and 0.89% over (0, 3) (p =
0.274). Aharony and Swary (1980) found increases rising and decreases
falling. Here decreases do not fall, and in no window do increases beat
decreases by a significant margin.

What the data show instead is a rise around the notice for every group
but the decreases. Over the five days before it, increases earn 1.26%,
unchanged dividends 2.07% and decreases 0.31%, and unchanged dividends
earn the most in every window. A dividend that merely matches last
year’s cannot be good news about earnings, so the rise needs another
explanation. The figure shows the three paths:

``` r

autoplot(by_news)
```

**CAAR by news**  

### 4.1 Not any ten days

A market model can leave a drift in abnormal returns of its own, for
instance when stocks with high past returns keep beating the index. The
placebo test of Brown and Warner (1985) checks this.
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md)
moves the notices of each date together to a random date away from every
notice of the same firms, refits, and repeats this 100 times:

``` r

pl_news <- es_placebo(d,
  n_sims = 100, test = c("t", "kp"), window = list(c(-5, -1), c(0, 3)),
  cluster = "date", seed = 1
)
pl_news$actual[c("test", "window", "n", "estimate", "p_value", "empirical_p")]
#> # A tibble: 4 × 6
#>   test  window      n estimate    p_value empirical_p
#>   <chr> <chr>   <int>    <dbl>      <dbl>       <dbl>
#> 1 t     (-5,-1)   295   0.0138 0.00000438     0.00990
#> 2 kp    (-5,-1)   295   0.0138 0.000973       0.00990
#> 3 t     (0,3)     295   0.0134 0.00000717     0.00990
#> 4 kp    (0,3)     295   0.0134 0.000396       0.00990
```

All notices together earn 1.38% over (-5, -1) and 1.34% over (0, 3), and
no placebo sample comes close (empirical p = 0.010 and p = 0.010, the
smallest that 100 samples allow). The rise belongs to the dividend
notices, not to the model. Section 7 shows what drives it.

### 4.2 An equal-weighted market

``` r

by_news_ew <- es_split(est(ev, index = "market_ew"),
  by = "news", test = c("t", "kp"),
  window = list(c(-5, -1), c(0, 1), c(0, 3)), compare = c("Increase", "Decrease")
)
es_table(by_news_ew, test = c("t", "kp"))
#>  Group     Window  N   CAAR (%) Median (%) % positive t       KP t   
#>  Increase  (-5,-1)  94 1.050    0.557      56.4       2.21**  2.10** 
#>  Increase  (0,1)    94 0.521    0.289      54.3       1.34    1.64   
#>  Increase  (0,3)    94 1.441    0.547      59.6       3.07*** 3.18***
#>  No change (-5,-1) 128 2.074    1.064      60.9       4.32*** 4.64***
#>  No change (0,1)   128 0.988    0.307      57.0       3.05*** 3.11***
#>  No change (0,3)   128 1.764    0.765      65.6       4.01*** 4.42***
#>  Decrease  (-5,-1)  73 0.369    0.060      50.7       0.63    0.50   
#>  Decrease  (0,1)    73 0.158    -0.021     49.3       0.37    0.36   
#>  Decrease  (0,3)    73 0.537    0.418      58.9       0.84    1.84*  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

With the equal-weighted market of the sample stocks, increases earn
0.52% over (0, 1) and decreases 0.16%, a gap of 0.36% (p = 0.528), and
the gap over (-5, -1) is 0.68% (p = 0.366). The choice of index changes
little over windows this short.

### 4.3 Every check at once

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the Aharony-Swary headline, the (0, 1) CAAR of dividend increases
from the market model, tested with the Kolari-Pynnonen statistic, under
every standard alternative at once: other tests, models, event windows
and estimation windows, bootstraps, placebo dates, the diagnostics and
the minimum detectable effect. The battery runs on the increases alone:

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
#> <es_robustness> baseline CAAR(0,1) = 0.0048 (market, kp test, p = 0.211), 94 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       0/7        
#>  models     4     4/4       0/4        
#>  windows    4     3/4       1/4        
#>  estimation 9     9/9       0/9        
#>  bootstrap  2     2/2       0/2        
#>  placebo    7     7/7       0/7        
#>   Diagnostics flag `kp_calibration`, `thin_trading`. Tests robust to them: `t`, `crude`, `patell`, `cluster`, `bmp`, `adj_patell`, `corrado`, `cz_sign`, `sign`, `gen_sign` (+17 more)
#>   Minimum detectable CAR(0,1): 0.0111 (power 80%, alpha 0.05)
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

``` r

autoplot(rob)
```

**Specification curve**  
Dashed line: baseline estimate

The baseline has 94 events and a CAAR of 0.48% (p = 0.211). It is built
from the increases alone, so the other notices are no longer masked out
of each estimation window, which moves the estimates a little. 32 of the
33 specifications keep the positive sign, but only 1 is significant at
5%, and only by widening the window to (-5,5), which adds the days
around the notice. The minimum detectable two-day CAR is 1.11%, above
the estimate: with 94 increases the test cannot tell a two-day reaction
of this size from zero. So the data neither confirm nor rule out a
modest reaction to the increase itself. What they do show, in every
group but the decreases and well beyond what this test can miss, is the
rise of Section 4.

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
#>   Increase          9           85
#>   No change        14          114
#>   Decrease          9           64
# no-change events are left out (NA) to keep the groups to the signed news
fit$events$news_limit <- ifelse(fit$events$news == "No change", NA,
  paste(fit$events$news, fit$events$limit, sep = ", ")
)
by_limit <- es_split(fit,
  by = "news_limit", test = c("t", "kp"),
  window = list(c(0, 0), c(0, 1), c(0, 3))
)
es_table(by_limit, test = c("t", "kp"))
#>  Group                  Window N  CAAR (%) Median (%) % positive t      
#>  Decrease, limit hit    (0,0)   9 0.488    0.709      66.7       0.30   
#>  Decrease, limit hit    (0,1)   9 1.314    6.058      66.7       0.46   
#>  Decrease, limit hit    (0,3)   9 -1.565   1.591      66.7       -0.41  
#>  Decrease, no limit hit (0,0)  64 -0.460   -0.293     39.1       -2.03**
#>  Decrease, no limit hit (0,1)  64 -0.020   -0.206     45.3       -0.07  
#>  Decrease, no limit hit (0,3)  64 0.695    0.505      57.8       1.34   
#>  Increase, limit hit    (0,0)   9 0.367    -0.271     44.4       0.43   
#>  Increase, limit hit    (0,1)   9 3.852    5.535      77.8       1.98*  
#>  Increase, limit hit    (0,3)   9 3.770    4.986      66.7       1.16   
#>  Increase, no limit hit (0,0)  85 -0.080   0.029      51.8       -0.32  
#>  Increase, no limit hit (0,1)  85 0.119    0.038      51.8       0.33   
#>  Increase, no limit hit (0,3)  85 1.048    0.335      55.3       2.42** 
#>  KP t   
#>  0.42   
#>  0.55   
#>  -0.29  
#>  -2.02**
#>  -0.02  
#>  1.89*  
#>  0.51   
#>  1.81   
#>  0.84   
#>  0.07   
#>  0.75   
#>  2.38** 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Only 32 of the 295 events hit a limit on day 0 or day 1. Increases that
did earn 3.85% over (0, 1) and decreases that did 1.31%, averages of 9
and 9 events with wide intervals. Without the limit hits, increases earn
0.12% over (0, 1) and decreases -0.02%. Limits are too rare here to hide
a reaction that would separate the two.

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
#>  Group              Window N  CAAR (%) Median (%) % positive t       KP t   
#>  Final: Decrease    (0,1)  42 0.281    -0.171     47.6       0.44    0.26   
#>  Final: Decrease    (0,3)  42 0.063    0.277      54.8       0.06    0.53   
#>  Final: Increase    (0,1)  49 0.431    0.038      53.1       0.70    0.95   
#>  Final: Increase    (0,3)  49 1.610    0.335      53.1       2.16**  2.25** 
#>  Final: No change   (0,1)  71 1.162    0.416      56.3       2.63**  2.01** 
#>  Final: No change   (0,3)  71 2.058    0.799      62.0       3.33*** 2.77***
#>  Interim: Decrease  (0,1)  31 -0.041   -0.122     48.4       -0.08   0.26   
#>  Interim: Decrease  (0,3)  31 0.895    0.760      64.5       1.49    1.86*  
#>  Interim: Increase  (0,1)  45 0.527    0.605      55.6       1.11    0.95   
#>  Interim: Increase  (0,3)  45 0.981    0.441      60.0       1.51    1.19   
#>  Interim: No change (0,1)  57 0.958    0.620      59.6       2.04**  2.06** 
#>  Interim: No change (0,3)  57 1.705    1.010      63.2       2.81*** 2.87***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

If the AGM makes a final dividend known before its notice, final
increases should react less than interim ones. The direct test compares
the two kinds among the increases:

``` r

inc_kind <- fit
inc_kind$events$kind[!inc_kind$events$news %in% "Increase"] <- NA
by_inc_kind <- es_split(inc_kind,
  by = "kind", test = c("t", "kp"),
  window = list(c(-5, -1), c(0, 1), c(0, 3)), compare = c("Interim", "Final")
)
by_inc_kind$difference[c("window", "comparison", "difference", "t_p_value", "w_p_value")]
#> # A tibble: 3 × 5
#>   window  comparison      difference t_p_value w_p_value
#>   <chr>   <chr>                <dbl>     <dbl>     <dbl>
#> 1 (-5,-1) Interim - Final  -0.00816      0.387     0.477
#> 2 (0,1)   Interim - Final   0.000960     0.902     0.728
#> 3 (0,3)   Interim - Final  -0.00630      0.526     0.809
```

Interim increases earn 0.53% over (0, 1) (p = 0.347) and final ones
0.43% (p = 0.345), a difference of 0.10% (p = 0.902). The timing of the
decision does not show in the reaction. In both kinds, unchanged
dividends earn as much as increases or more, as in Section 4.

The CAAR paths of each group:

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

Each group has at most 71 events, so the bands are wide.

## 7. The size of the change and the size of the dividend

If dividends signal, larger changes should move prices more. We regress
the CAR on the dividend change scaled by the share price and on the
dividend yield, both in percent of the last close before the notice and
winsorized at the 1st and 99th percentiles because a few firms change
their dividend by a large multiple. Column (2) adds the yield, column
(3) widens the window to (-5, 3) to take in the rise before the notice,
and column (4) replaces the change by the news groups:

``` r

w <- function(x) pmin(pmax(x, stats::quantile(x, 0.01, na.rm = TRUE)), stats::quantile(x, 0.99, na.rm = TRUE))
fit$events$dchange_pct <- 100 * w(fit$events$dchange)
fit$events$yield_pct <- 100 * w(fit$events$yield)
cl <- function(f, win) es_cross_section(fit, f, window = win, se = "cluster", cluster = "date")
m1 <- cl(car ~ dchange_pct, c(0, 1))
m2 <- cl(car ~ dchange_pct + yield_pct, c(0, 1))
m3 <- cl(car ~ dchange_pct + yield_pct, c(-5, 3))
m4 <- cl(car ~ yield_pct + news, c(-5, 3))
es_table(list("(1) (0,1)" = m1, "(2) (0,1)" = m2, "(3) (-5,3)" = m3, "(4) (-5,3)" = m4),
  stat = "std_error", digits = 4
)
#>  Term          (1) (0,1) (2) (0,1) (3) (-5,3) (4) (-5,3)
#>  (Intercept)   0.0064*** -0.0045   -0.0204**  -0.0351***
#>                (0.0022)  (0.0045)  (0.0080)   (0.0093)  
#>  dchange_pct   0.0006    -0.0004   -0.0008              
#>                (0.0011)  (0.0012)  (0.0018)             
#>  yield_pct               0.0024*** 0.0102***  0.0106*** 
#>                          (0.0009)  (0.0015)   (0.0014)  
#>  newsNo change                                0.0291*** 
#>                                               (0.0090)  
#>  newsDecrease                                 0.0005    
#>                                               (0.0097)  
#>  N             295       295       295        295       
#>  R-squared     0.001     0.030     0.152      0.190     
#> Dependent variable: CAR. Values in parentheses: standard errors. Standard errors: cluster. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

Standard errors are clustered by event date (Petersen 2009), since
notices bunch on the same days. Raising the dividend by 1% of the share
price changes the two-day CAR by -0.04% (p = 0.710): the size of the
change adds nothing. The size of the dividend does. Each percentage
point of yield comes with a 0.24% higher CAR over (0, 1) (p = 0.008) and
1.02% over (-5, 3) (p \< 0.001). Holding the yield fixed in column (4),
decreases earn 0.05% relative to increases (p = 0.959). Increases have
the highest yields, a median of 5.1% against 3.1% for decreases, so what
separates them in Section 4 is the size of the dividend, not the
direction of its change. Unchanged dividends earn 2.91% more than
increases at the same yield (p = 0.001), which no signaling story
predicts. Investors who favour steady payers would produce it, but this
sample cannot tell that apart from other explanations.

The yield is measured on the close of day -1, which shares that day’s
noise with the window. A price that fell over days -5 to -1 raises the
yield and lowers the CAR, so the bias runs against the slope over (-5,
3), but it could run either way over (0, 1). Measuring the yield on the
close of day -11, before the event window, leaves the result in place:

``` r

ar <- es_ar(fit)
pre <- ar[ar$event_time %in% -10:-1, ]
growth <- tapply(1 + pre$ret, pre$event_id, prod, na.rm = TRUE) # close on day -1 over close on day -11
fit$events$yield11_pct <- 100 * w(fit$events$yield * growth[fit$events$event_id])
m5 <- cl(car ~ yield11_pct + news, c(-5, 3))
tidy(m5)[c("term", "estimate", "std.error", "p.value")]
#> # A tibble: 4 × 4
#>   term          estimate std.error  p.value
#>   <chr>            <dbl>     <dbl>    <dbl>
#> 1 (Intercept)   -0.0385    0.00881 1.82e- 5
#> 2 yield11_pct    0.0108    0.00128 2.50e-15
#> 3 newsNo change  0.0299    0.00876 7.47e- 4
#> 4 newsDecrease   0.00228   0.00951 8.11e- 1
```

Grouping the events by thirds of the yield on day -11 shows the size of
the effect:

``` r

cs <- es_car(fit, window = c(-5, 3))
cs <- cs[!is.na(cs$yield11_pct), ]
cs$yield_third <- cut(cs$yield11_pct, stats::quantile(cs$yield11_pct, 0:3 / 3),
  include.lowest = TRUE, labels = c("Low", "Middle", "High")
)
cs$news <- factor(cs$news, levels = names(by_news$fits))
thirds <- do.call(rbind, lapply(split(cs, cs$yield_third), function(x) {
  data.frame(
    yield_third = x$yield_third[1], n = nrow(x), yield_pct = round(median(x$yield11_pct), 1),
    car_pct = round(100 * mean(x$car), 2), median_car_pct = round(100 * median(x$car), 2),
    t = round(mean(x$car) / (stats::sd(x$car) / sqrt(nrow(x))), 2)
  )
}))
thirds
#>        yield_third  n yield_pct car_pct median_car_pct    t
#> Low            Low 99       1.9    0.57           0.25 0.85
#> Middle      Middle 98       4.2    0.85           1.37 1.33
#> High          High 98       7.9    6.78           5.10 9.48
table(cs$yield_third, cs$news)
#>         
#>          Increase No change Decrease
#>   Low          14        50       35
#>   Middle       34        44       20
#>   High         46        34       18
```

The third of events with the highest yields, a median of 7.9%, earn
6.78% over (-5, 3) (t = 9.48), while the other two thirds earn 0.57% and
0.85%. The ex-date falls a median of 7 trading days after the notice, so
this is a price rise in the days before the share stops carrying a large
dividend. It fits investors buying ahead of the ex-date to collect the
dividend, which Section 9 follows past the ex-date, better than it fits
a signal: the size of the change explains nothing once the size of the
dividend is known (column 3).

``` r

ggplot(cs, aes(yield11_pct, 100 * car)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_point(aes(colour = news), alpha = 0.6) +
  geom_smooth(method = "lm", formula = y ~ x, colour = "black", linewidth = 0.8) +
  labs(
    x = "Dividend yield on the close of day -11 (%, winsorized)",
    y = "CAR (-5, 3) (%)", colour = NULL,
    title = "CAR around the notice against the dividend yield"
  ) +
  theme(legend.position = "bottom")
```

**CAR around the notice against the dividend yield**  

## 8. Stock dividends announced together

Vietnamese firms can announce a cash dividend and a stock dividend on
the same day. The stock dividend is news in its own right, and it also
changes the number of shares, so a constant cash dividend per share
after it is a larger total payout. In the sample, 36 notices came within
three days of a stock dividend and 22 more followed one since the
previous payment. Dropping both:

``` r

clean <- ev[!(ev$stock_same | ev$stock_between), ]
by_news_clean <- es_split(est(clean),
  by = "news", test = c("t", "kp"),
  window = list(c(0, 1), c(0, 3)), compare = c("Increase", "Decrease")
)
es_table(by_news_clean, test = c("t", "kp"))
#>  Group     Window N  CAAR (%) Median (%) % positive t       KP t   
#>  Increase  (0,1)  86 0.401    0.198      53.5       0.96    1.07   
#>  Increase  (0,3)  86 1.353    0.584      57.0       2.52**  2.27** 
#>  No change (0,1)  93 1.001    0.277      53.8       2.50**  2.01** 
#>  No change (0,3)  93 1.871    0.842      62.4       3.51*** 3.20***
#>  Decrease  (0,1)  58 0.343    -0.001     50.0       0.70    0.61   
#>  Decrease  (0,3)  58 1.004    1.166      60.3       1.37    1.96*  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Without them the increase-minus-decrease gap over (0, 1) is 0.06% (p =
0.928), against 0.33% in the full sample.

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
#>   test  window      n estimate statistic   p_value
#>   <chr> <chr>   <int>    <dbl>     <dbl>     <dbl>
#> 1 t     (-1,-1)   294  0.00238      1.91 0.0567   
#> 2 kp    (-1,-1)   294  0.00238      1.28 0.203    
#> 3 t     (0,0)     294  0.00427      2.58 0.0104   
#> 4 kp    (0,0)     294  0.00427      1.98 0.0487   
#> 5 t     (1,1)     294 -0.00617     -4.05 0.0000666
#> 6 kp    (1,1)     294 -0.00617     -2.91 0.00385
m_ex <- es_cross_section(fit_ex, car ~ 0 + yield, window = c(0, 0))
tidy(m_ex, conf.int = TRUE)
#> # A tibble: 1 × 8
#>   term  estimate std.error statistic    df p.value conf.low conf.high
#>   <chr>    <dbl>     <dbl>     <dbl> <int>   <dbl>    <dbl>     <dbl>
#> 1 yield   0.0315    0.0356     0.882   293   0.378  -0.0387     0.102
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

The slope is 0.03 (95% interval -0.04 to 0.10). DataCore’s adjusted
close removes the cash dividend: these are total returns, as they should
be for an announcement study. On the ex-date itself the abnormal total
return is 0.43% (p = 0.049), and -0.62% the next day (p = 0.004): on
average the price falls by a little less than the dividend, and part of
the difference reverses a day later. The announcement windows above end
at day 5 and so exclude the ex-date for 68% of the events, and longer
windows include it.

If investors bid prices up to collect a large dividend (Section 7), the
rise should undo itself once the share goes ex-dividend, and more so the
larger the dividend. Measured around the ex-date, the ten days before it
and the five after it:

``` r

fit_ex$events$yield_pct <- 100 * w(fit_ex$events$yield)
around_ex <- es_test(fit_ex, test = c("t", "kp"), window = list(c(-10, -1), c(1, 5)))
around_ex[c("test", "window", "n", "estimate", "statistic", "p_value")]
#> # A tibble: 4 × 6
#>   test  window       n estimate statistic      p_value
#>   <chr> <chr>    <int>    <dbl>     <dbl>        <dbl>
#> 1 t     (-10,-1)   294   0.0216      4.71 0.00000384  
#> 2 kp    (-10,-1)   294   0.0216      3.74 0.000224    
#> 3 t     (1,5)      294  -0.0185     -5.75 0.0000000229
#> 4 kp    (1,5)      294  -0.0185     -3.72 0.000238
m_after <- es_cross_section(fit_ex, car ~ yield_pct, window = c(1, 5), se = "cluster", cluster = "date")
tidy(m_after)[c("term", "estimate", "std.error", "p.value")]
#> # A tibble: 2 × 4
#>   term         estimate std.error p.value
#>   <chr>           <dbl>     <dbl>   <dbl>
#> 1 (Intercept) -0.000451   0.00590 0.939  
#> 2 yield_pct   -0.00384    0.00122 0.00183
```

Before the ex-date the abnormal return is 2.16% (p \< 0.001), and over
the five days after it -1.85% (p \< 0.001). Each percentage point of
yield takes 0.38% more off the return after the ex-date (p = 0.002). The
price rises before the share goes ex-dividend and falls back after, the
more so the larger the dividend. That looks like temporary price
pressure from buying for the dividend, not a lasting revaluation of the
firm. Section 10 tests this reading.

## 10. Buying for the dividend

Hartzmark and Solomon (2013) find that US stocks earn more in months
when they are expected to pay a dividend, and more so when the dividend
is large. They trace this to investors who buy for the dividend itself,
a demand that arrives on a schedule and does not depend on news. If the
same demand drives the rise of Sections 7 and 9, three things should
hold. The yield should predict returns around the notice but not on
ordinary days. The rise should be larger where a given amount of buying
moves the price more. And the fall after the ex-date should follow the
dividend, which sets the demand, rather than the stock’s own run-up.

### 10.1 The yield on ordinary days

High-yield stocks may beat the market model on any day, for instance if
the yield picks up a value premium. Each event’s estimation window holds
120 ordinary trading days of the same firm. Sliding a nine-day window
across them and regressing each window’s CAR on the yield gives a
placebo slope for every start day, with the same firms and the same
yields as the slope over (-5, 3). The same pass also records the
interaction of the yield with firm size that Section 10.2 uses:

``` r

ar_est <- es_ar(fit, estimation = TRUE)
ar_mat <- with(ar_est, tapply(ar, list(event_id, event_time), sum))
evs <- fit$events[fit$events$status == "ok", ]
evs$log_mv <- log(evs$mcap_vnd / 1e12)
# the yield on the close of day -131, before every placebo window
before <- ar_est$event_time <= -1
g131 <- tapply(1 + ar_est$ret[before], ar_est$event_id[before], prod, na.rm = TRUE)
evs$yield131_pct <- 100 * w(evs$yield * g131[evs$event_id])
window_slopes <- function(from) {
  evs$car <- rowSums(ar_mat[evs$event_id, as.character(from + 0:8)])
  c(
    yield = coef(stats::lm(car ~ yield11_pct, evs))[[2]],
    yield_131 = coef(stats::lm(car ~ yield131_pct, evs))[[2]],
    yield_x_size = coef(stats::lm(car ~ yield11_pct * log_mv, evs))[["yield11_pct:log_mv"]]
  )
}
actual <- window_slopes(-5)
placebo <- t(vapply(-130:-19, window_slopes, numeric(3)))
ranks <- colSums(abs(placebo) >= rep(abs(actual), each = nrow(placebo))) + 1
data.frame(
  actual = round(100 * actual, 3), placebo_max = round(100 * apply(abs(placebo), 2, max), 3),
  rank = ranks, of = nrow(placebo) + 1
)
#>              actual placebo_max rank  of
#> yield         1.021       0.417    1 113
#> yield_131     0.528       0.331    1 113
#> yield_x_size -0.188       0.231    2 113
```

Over (-5, 3), each point of yield adds 1.02% to the CAR. On ordinary
days the slope is close to zero, with a median of -0.011%, and the
largest of the 112 placebo slopes is 0.42%. The event window ranks 1 of
113. Measured on the close of day -11, the yield comes after the placebo
windows, and a placebo window with a rise would lower it. Measured on
the close of day -131, before all of them, the slope is 0.53% and still
ranks 1. The placebo windows overlap and their abnormal returns are
residuals of the model fitted on those same days, so the rank is a guide
rather than an exact p-value. Still, high-yield stocks do not drift up
on ordinary days. The rise belongs to the dividend.

### 10.2 Small firms move more

The same buying moves the price of a small firm more than that of a
large one. If the rise is price pressure, the yield slope should be
steeper for small firms. The measure is the log of market value on the
day before the notice, in trillion dong. Column (2) uses the share of
zero returns in the estimation window instead, the thin-trading measure
of Section 3:

``` r

fit$events$log_mv <- log(fit$events$mcap_vnd / 1e12)
est_rows <- ar_est$window == "estimation"
zero <- tapply(ar_est$ret[est_rows] == 0, ar_est$event_id[est_rows], mean, na.rm = TRUE)
fit$events$zero_pct <- 100 * zero[fit$events$event_id]
m_size <- cl(car ~ yield11_pct * log_mv, c(-5, 3))
m_zero <- cl(car ~ yield11_pct * zero_pct, c(-5, 3))
es_table(list("(1) size" = m_size, "(2) zero returns" = m_zero), stat = "std_error", digits = 4)
#>  Term                 (1) size   (2) zero returns
#>  (Intercept)          -0.0251**  -0.0260**       
#>                       (0.0105)   (0.0105)        
#>  yield11_pct          0.0100***  0.0076***       
#>                       (0.0016)   (0.0021)        
#>  log_mv               0.0062**                   
#>                       (0.0030)                   
#>  yield11_pct:log_mv   -0.0019***                 
#>                       (0.0006)                   
#>  zero_pct                        0.0005          
#>                                  (0.0005)        
#>  yield11_pct:zero_pct            0.0001          
#>                                  (0.0001)        
#>  N                    295        295             
#>  R-squared            0.199      0.209           
#> Dependent variable: CAR. Values in parentheses: standard errors. Standard errors: cluster. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

A firm at the 25th percentile of size, worth VND 471 billion, gains
1.14% per point of yield, and one at the 75th, worth VND 4,465 billion,
0.72% (interaction p = 0.002). On ordinary days the interaction ranks 2
of 113 (Section 10.1), so this is not a standing difference between
small and large firms. The share of zero returns does not change the
slope (p = 0.281). The screen of Section 3 has already removed the
stocks that trade least, which leaves it little range. Size fits Section
12 as well: the rise adds little wealth because it belongs to the
smaller firms.

### 10.3 What reverses after the ex-date

If the run-up were an overreaction to news, the stocks that rose most
before the ex-date should fall most after it. If it is demand that the
dividend schedules, the fall should follow the dividend. Section 9’s
ex-date fit gives each event its run-up over the ten days before the
ex-date, and both enter the regression for the five days after:

``` r

pre_ex <- es_car(fit_ex, window = c(-10, -1))
fit_ex$events$runup <- pre_ex$car[match(fit_ex$events$event_id, pre_ex$event_id)]
m_mirror <- es_cross_section(fit_ex, car ~ runup + yield_pct,
  window = c(1, 5), se = "cluster", cluster = "date"
)
tidy(m_mirror)[c("term", "estimate", "std.error", "p.value")]
#> # A tibble: 3 × 4
#>   term        estimate std.error p.value
#>   <chr>          <dbl>     <dbl>   <dbl>
#> 1 (Intercept) -0.00101   0.00595 0.865  
#> 2 runup       -0.0254    0.0506  0.617  
#> 3 yield_pct   -0.00361   0.00125 0.00434
```

Each point of run-up predicts -0.025 points of return after the ex-date
(p = 0.617), and each point of yield -0.36% (p = 0.004). The 95%
interval for the run-up reaches only -0.12, so a stock gives back at
most about an eighth of its own run-up beyond what its dividend
predicts. The fall follows the size of the dividend, not how far the
stock rose.

The three tests agree with buying for the dividend. The yield explains
returns around the notice and not on ordinary days, the effect is larger
for small firms, and what reverses is set by the dividend. A steady
premium on high-yield stocks would show on ordinary days, and news about
earnings would not undo itself after the ex-date. The tests cannot say
who does the buying. That needs account-level trading data, which
DataCore does not hold.

## 11. Firms that choose to raise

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

### 11.1 Firm-years that could raise

The selection model needs the firm-years in which a firm could have
raised its dividend and did not. A HOSE firm could raise in year t if it
announced a cash dividend in year t - 1, and it raised if a notice in
year t is classified as an increase (Section 2.2). The data script
builds this panel from the notices of the sampled firms for the years
2019 to 2024 (the prices stop in May 2025, so 2025 is incomplete), and
adds DataCore’s annual accounts at the end of fiscal year t - 1, the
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
# Legal room for a dividend, as a fraction of par (Section 11.2)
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
#>   2019    37   13
#>   2020    44   16
#>   2021    42   13
#>   2022    45   17
#>   2023    36   14
#>   2024    39    6
```

The panel has 322 firm-years of 77 firms, and 25% of them raise the
dividend. Raises whose CAR could not be measured, 5 of them, left the
sample.

### 11.2 The exclusion restriction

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

### 11.3 Estimates

The first stage is a probit of the decision to raise:

``` r

probit <- stats::glm(announce ~ fcf + roa + size + room + factor(year), binomial("probit"), data = p)
round(summary(probit)$coefficients[c("fcf", "roa", "size", "room"), ], 3)
#>      Estimate Std. Error z value Pr(>|z|)
#> fcf     0.003      0.007   0.496    0.620
#> roa     0.027      0.013   2.109    0.035
#> size   -0.027      0.061  -0.441    0.659
#> room    0.158      0.555   0.284    0.776
```

Legal room does not predict raises in this sample (z = 0.28, p = 0.776).
Profitability does (z = 2.11): profitable firms raise, whatever room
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
#> (Intercept)    0.0018 0.0114                 0.0021 0.2791
#> fcf           -0.0001 0.0004                -0.0001 0.0006
#> roa            0.0001 0.0006                 0.0001 0.0039
#> size          -0.0032 0.0043                -0.0032 0.0046
#> invMillsRatio      NA     NA                -0.0002 0.1953
#>               Heckman, no exclusion     se
#> (Intercept)                  0.0381 0.5062
#> fcf                         -0.0002 0.0009
#> roa                         -0.0004 0.0071
#> size                        -0.0028 0.0068
#> invMillsRatio               -0.0254 0.3541
```

Lennox, Francis and Wang (2012) ask for the correlation between the
inverse Mills ratio and the characteristics among the raisers, and its
variance inflation factor:

``` r

imr <- heck_room$invMillsRatio[p$announce]
x_raise <- p[p$announce, c("fcf", "roa", "size")]
round(stats::cor(imr, x_raise), 2)
#>        fcf   roa size
#> [1,] -0.56 -0.84 0.12
vif_imr <- 1 / (1 - summary(stats::lm(imr ~ fcf + roa + size + factor(year), p[p$announce, ]))$r.squared)
round(vif_imr, 1)
#> [1] 94.4
```

The inverse Mills ratio is almost a function of profitability: their
correlation among the raisers is -0.84, and the variance inflation
factor is 94.4, above the usual threshold of 10. With an exclusion
restriction this weak, the two-step estimates cannot separate selection
from the effect of the characteristics, and they are not credible. The
coefficient on the inverse Mills ratio is -0.0002 with a standard error
of 0.1953 (p = 0.999). What the data do say is narrower. None of the OLS
slopes on the raisers is significant at 5% (smallest p = 0.462), and the
two-step slopes are as small, so in this sample the reaction to a raise
shows no relation to cash flow, profitability or size, with or without
the correction. The two-step standard errors treat firm-years as
independent, while a firm’s decisions in successive years are not.
`method = "ml"` in
[`sampleSelection::selection()`](https://rdrr.io/pkg/sampleSelection/man/selection.html)
gives the maximum likelihood estimates. A stronger test of the legal
ceiling needs more firm-years near it than a sample of 100 firms holds.

## 12. Value in dong and in dollars

A two-day CAR of 1% is worth little for a small firm and a lot for a
large one.
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md)
turns each event’s abnormal return into a change in shareholder wealth:
the buy-and-hold abnormal return over (0, 1) times the firm’s market
value on the last trading day before the notice. Market value is that
day’s traded price times the shares in issue at the end of the previous
fiscal year, which for a Vietnamese firm is its charter capital divided
by the VND 10,000 par value. Both the price and the charter capital come
from DataCore.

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
#>  group     n   total  ci              mean   median top5 ew_ar vw_ar 
#>  All       295 -6.88T [ -55T, 41.3T]  -23.3B 2.08B  41%  0.66% -0.14%
#>  Decrease   73 -4.61T [-15.8T, 6.56T] -63.2B -527M  78%  0.16% -0.46%
#>  Increase   94 6.45T  [-27.3T, 40.2T] 68.6B  1.53B  76%  0.48% 0.41% 
#>  No change 128 -8.72T [-37.1T, 19.6T] -68.1B 3.57B  61%  1.08% -0.37%
#>   95% t intervals, standard errors clustered by date.
v_usd
#> <es_value> BHAR(0,1) x market value on day -1, in USD at 2025-01-01 prices
#>  group     n   total ci              mean   median top5 ew_ar vw_ar 
#>  All       295 -463M [-2.81B, 1.89B] -1.57M  108K  41%  0.66% -0.19%
#>  Decrease   73 -207M [-750M,  336M]  -2.84M -26.1K 78%  0.16% -0.43%
#>  Increase   94  278M [-1.42B, 1.97B] 2.96M  75.5K  78%  0.48% 0.37% 
#>  No change 128 -534M [-1.87B,  807M] -4.17M  182K  60%  1.08% -0.46%
#>   95% t intervals, standard errors clustered by date.
```

295 of the 295 events have a market value. Over (0, 1), increases come
to US\$278 million of shareholder wealth in 2025 dollars (95% interval
-1,418 to 1,974 million), unchanged dividends to minus US\$534 million
and decreases to minus US\$207 million (-750 to 336 million). Every
interval includes zero. The five largest events make up 41% of the gross
value, so a few large firms drive the totals, and the median event is
worth about US\$108 thousand. The equal-weighted abnormal return of all
events is 0.66% and the value-weighted one -0.19%: the rise of Section 4
belongs to the smaller firms and adds little wealth in total. Converting
changes the unit, not the result. The value-weighted return is -0.14% in
dong and -0.19% in constant dollars, and the two can differ only because
events from different years are converted at different rates and price
levels.

The chart below ranks each group’s events by absolute value and adds
them up, largest first. The largest single increase changes shareholder
wealth by minus US\$672 million, against US\$278 million for the whole
group:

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

## 13. Summary and notes for your own study

- Increases and decreases do not differ: the gap over (0, 1) is 0.33% (p
  = 0.568), and no window separates them. Vietnamese prices do not treat
  a dividend change as news about earnings in this sample.
- Prices rise with the size of the dividend instead. Over (-5, 3), each
  percentage point of yield adds 1.02%, the highest third of yields
  earns 6.78%, and the rise reverses after the ex-date. Control for the
  yield before reading a dividend change as a signal, and run windows
  past the ex-date.
- The yield effect is price pressure. It ranks 1 of 113 windows of the
  same firms on ordinary days, it is steeper for small firms, and the
  fall after the ex-date follows the dividend. The estimation window
  gives each event a set of placebo windows for free, so test a
  candidate mechanism against them before reading it as news.
- Interim and final increases react alike, so the timing of the decision
  does not show in the reaction.
- Price limits can delay part of the reaction, so test (0, 1) and (0, 3)
  as well as day 0, and report how many events hit a limit.
- Vietnamese firms pay a year’s dividend in tranches of any size.
  Compare each payment with the same tranche of the previous fiscal
  year, not with the previous payment. Report how that rule and the
  removal of stock dividends announced with cash ones change the sample.
- Check how the price adjustment treats cash dividends before studying
  ex-dates. DataCore’s adjusted close gives total returns.
- The average CAR of the raisers needs no correction for the choice to
  raise, but regressions of CARs on firm characteristics do. The legal
  rule that dividends come only from retained profit is a candidate
  exclusion restriction, but in this sample it is too weak to use.
- Check returns against the daily limit. A return beyond it is bad data,
  a missing adjustment or a day the stock traded on another market. Take
  each firm’s exchange on the event date from its transfer notices, not
  from its current listing.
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

Brown, S. J., and Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.
<https://doi.org/10.1016/0304-405X(85)90042-X>

DeAngelo, H., DeAngelo, L., and Stulz, R. M. (2006). Dividend policy and
the earned/contributed capital mix: A test of the life-cycle theory.
*Journal of Financial Economics*, 81(2), 227-254.
<https://doi.org/10.1016/j.jfineco.2005.07.005>

Grullon, G., Michaely, R., and Swaminathan, B. (2002). Are dividend
changes a sign of firm maturity? *Journal of Business*, 75(3), 387-424.
<https://doi.org/10.1086/339889>

Hartzmark, S. M., and Solomon, D. H. (2013). The dividend month premium.
*Journal of Financial Economics*, 109(3), 640-660.
<https://doi.org/10.1016/j.jfineco.2013.02.015>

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
