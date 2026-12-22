# The complete guide: event studies from design to publication

**Abstract.** This guide is written like an empirical finance paper, and
it runs every analysis such a paper needs. One study runs from start to
finish: the stock-price reaction to 200 quarterly earnings
announcements. The data are simulated, so the true effects are known and
you can check that each method recovers them. We set out the econometric
framework, build the sample, choose the normal-return model and the test
statistics, and report the average reaction and its value in
**dollars**. We then ask which firms react more (heterogeneity) and why
(mechanisms: timing, trading volume, volatility and channel tests). A
causal section covers control-firm estimators that do not rely on a
correct factor model, and events whose occurrence or timing the firm
chooses. The guide closes with robustness checks, long-horizon methods,
publication tables, data sources, how the package is validated and how
to extend it. For a five-minute start, see
[`vignette("eventstudyfin")`](https://mikenguyen13.github.io/eventstudyfin/articles/eventstudyfin.md).

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
```

## 1. Introduction

An event study measures how security prices respond to new information
(Fama, Fisher, Jensen and Roll 1969; Ball and Brown 1968). In an
efficient market the price change at the moment of the news is the
market’s estimate of how much the event changes the firm’s value. That
makes event studies the main tool for valuing corporate decisions
(mergers, issues, dividends), regulation, litigation, political
connections and disclosures (MacKinlay 1997; Kothari and Warner 2007).

A credible study answers six questions, and this guide follows them:

1.  **Is there an effect?** The average abnormal return and its test
    (sections 5 to 7).
2.  **How large is it economically?** Percent and dollar value created
    or destroyed (section 8).
3.  **For whom?** Heterogeneity across firms and events (section 9).
4.  **Why?** Mechanisms (section 10).
5.  **Is it causal?** Identification when the factor model is wrong or
    the firm chooses whether and when to announce (section 11).
6.  **Is it robust?** Models, tests, windows, inference and sample
    choices (section 12).

Long horizons (section 13) and reporting (section 14) complete the
analysis. Data sources, validation and extending the package are in the
appendices. Figure 1 maps the workflow; decision trees for the design
choices are in sections 4 (windows and measures), 5 (models) and 6
(tests).

![Figure 1. The research workflow: each question, its section and the
main functions.](figures/workflow.svg)

Figure 1. The research workflow: each question, its section and the main
functions.

## 2. Framework

### 2.1 Abnormal returns

Let $`R_{it}`$ be the return of firm $`i`$ on trading day $`t`$,
measured in *event time*: day 0 is the first trading day on which the
market could react. The **abnormal return** is the actual return minus
the normal (expected) return,

``` math
AR_{it} = R_{it} - E[R_{it} \mid X_t],
```

where $`X_t`$ is the conditioning information (for the market model,
$`E[R_{it} \mid X_t] = \alpha_i + \beta_i R_{mt}`$). The model is
estimated on an **estimation window** $`[T_0, T_1]`$ before the event
and applied in the **event window** $`[T_1 + 1, T_2]`$.

### 2.2 Aggregation

Over a test window $`[\tau_1, \tau_2]`$, each event’s **cumulative
abnormal return** and its variance are

``` math
CAR_i(\tau_1, \tau_2) = \sum_{t=\tau_1}^{\tau_2} AR_{it}, \qquad
\operatorname{Var}(CAR_i) = \sigma_i^2 \, \iota' \left(I + X_0 (X'X)^{-1} X_0'\right) \iota,
```

where the second term inside the brackets accounts for estimation error
in $`\hat\alpha_i, \hat\beta_i`$ (MacKinlay 1997, eq. 13); the package
always uses this exact form. Averaging over $`N`$ events gives the
**CAAR**, $`\overline{CAR} = N^{-1} \sum_i CAR_i`$, with equal weights
unless you choose others ([section 8.3](#weighting)). The **buy-and-hold
abnormal return** compounds instead of summing,

``` math
BHAR_i = \prod_{t}(1 + R_{it}) - \prod_{t}(1 + E[R_{it}]),
```

which is what an investor actually earned over the benchmark and the
natural measure over months (Barber and Lyon 1997).

### 2.3 From returns to dollars

A percent abnormal return times the firm’s market value just before the
window is the **change in shareholder wealth** caused by the event, in
dollars:

``` math
\Delta V_i = BHAR_i(\tau_1, \tau_2) \times MV_{i,\tau_1 - 1}.
```

Summed across firms, this is how papers report the aggregate value
created or destroyed by a class of decisions (Malatesta 1983; Moeller,
Schlingemann and Stulz 2004, 2005), or the value of an asset such as a
patent (Kogan, Papanikolaou, Seru and Stoffman 2017).
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md)
computes it, in any currency and in constant prices (section 8).

### 2.4 What is being estimated

The CAAR is a causal effect only if the normal-return model gives the
correct counterfactual. Goldsmith-Pinkham and Lyu (2025) frame the
target as the **average treatment effect on the treated** (ATT) on each
event day. Factor-model abnormal returns estimate it consistently only
when the factor model is correctly specified, or when the factors it
omits are unrelated to which firms are treated and when. Section 11
relaxes this assumption.

## 3. Data and sample

### 3.1 The running example

We simulate 200 quarterly earnings announcements. Each has a
standardised unexpected earnings score (SUE). The true two-day price
reaction is 1.5% per unit of SUE, 30% larger for small firms.
Announcements raise return variance by half and log trading volume by
0.6 on days 0 and 1. Firm size is the log of market capitalisation in
millions of dollars.

``` r

set.seed(2024)
n <- 200
sue <- round(rnorm(n), 2)
size <- round(rnorm(n, 7, 1.5), 2)
sim <- es_simulate(
  n_events = n, abnormal = 0.015 * sue * (1 + 0.3 * (size < 6)),
  abnormal_window = c(0, 1), event_variance = 1.5,
  volume = TRUE, abnormal_volume = 0.6, post_days = 150, seed = 12
)
returns <- sim$returns
events <- data.frame(
  firm = sim$events$firm, sue = sue, size = size,
  btm = round(exp(rnorm(n, -0.5, 0.5)), 2),
  industry = sample(c(
    "Tech", "Health", "Energy", "Finance",
    "Retail", "Industrials"
  ), n, replace = TRUE)
)
head(returns, 3)
#> # A tibble: 3 × 11
#>   firm  date            ret     mkt     rf       smb       hml      rmw      cma
#>   <chr> <date>        <dbl>   <dbl>  <dbl>     <dbl>     <dbl>    <dbl>    <dbl>
#> 1 F001  2016-07-19  0.00949 0.00345 0.0001  0.000348  0.000727  0.00418 -3.82e-3
#> 2 F001  2016-07-20  0.00328 0.00195 0.0001 -0.00493   0.00827  -0.00475  3.36e-3
#> 3 F001  2016-07-21 -0.0300  0.00254 0.0001  0.0143   -0.00587  -0.00411  3.94e-5
#> # ℹ 2 more variables: umd <dbl>, turnover <dbl>
```

The two tables have the shape every analysis uses: `returns` holds one
row per firm and trading day (simple returns in decimals, the market
return, the risk-free rate, factors and turnover); `events` holds one
row per event, and any extra columns travel through the whole pipeline.

### 3.2 Event dates and announcement timing

Many firms announce after the market closes, so the first day the market
can react is the next trading day. Here 40% of announcements are stamped
16:30 on the previous trading day and the rest 08:00 on the event day.
`after_close = "16:00"` moves late announcements to the next trading
day.

``` r

cal <- sort(unique(returns$date))
day0 <- sim$events$event_date
late <- runif(n) < 0.4
stamp <- ifelse(late, format(cal[match(day0, cal) - 1]), format(day0))
events$announced <- as.POSIXct(paste(stamp, ifelse(late, "16:30", "08:00")),
  tz = "America/New_York"
)
head(events, 3)
#>   firm   sue size  btm    industry           announced
#> 1 F001  0.98 7.00 1.65      Health 2017-07-18 08:00:00
#> 2 F002  0.47 7.71 0.90 Industrials 2016-07-05 08:00:00
#> 3 F003 -0.11 5.83 0.67        Tech 2019-01-30 16:30:00
```

Other date rules: event dates that are not trading days roll to the next
trading day (`nontrading_event = "next"`, or `"previous"`, or `"drop"`).
Overlapping events of the same firm are flagged in `$events$overlap`. By
default (`overlap = "mask"`) a firm’s other event windows are left out
of its estimation window, so every event is kept; `overlap = "drop"`
drops them instead, which with quarterly events keeps only each firm’s
first.
[`es_exclusion_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exclusion_sim.md)
shows what each choice, and excluding events with confounding news, does
to bias, size and power.

The announcement date is also the firm’s choice. Firms with bad news
tend to announce late, which changes what a window around the
announcement measures (section 11.7).

### 3.3 Building the sample

Every analysis starts from one `es_data` object. Most functions take the
fitted `es_fit`; those that refit or rebuild the sample take the
`es_data` itself (Figure 2).

![Figure 2. Objects and functions: grey boxes are data, blue boxes
functions.](figures/pipeline.svg)

Figure 2. Objects and functions: grey boxes are data, blue boxes
functions.

``` r

d <- es_data(returns, events,
  event_date = "announced", after_close = "16:00",
  market = "mkt", rf = "rf", factors = c(smb = "smb", hml = "hml"),
  volume = "turnover", estimation_window = c(-250, -21),
  event_window = c(-20, 20), min_estimation = 120,
  max_zero_returns = 0.2, quiet = TRUE
)
d
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            200 usable of 200 (200 firms)
#>   Estimation window: (-250,-21), min 120 obs
#>   Event window:      (-20,20)
#>   Returns:           simple
#>   Roles available:   market, rf, smb, hml, mktrf
#>   Trading calendar:  1408 days, 2015-01-05 to 2020-05-27
```

**Table 1** of most papers is the sample-construction table. Every
screen (missing firms, non-trading dates, overlapping events, too few
estimation returns, thin trading, missing event-window returns, failed
fits) gets a row when it removes events. Nothing is dropped silently.

``` r

es_attrition(d)
#> # A tibble: 2 × 3
#>   step            n_dropped n_remaining
#>   <chr>               <int>       <int>
#> 1 Events in input        NA         200
#> 2 Final sample           NA         200
```

### 3.4 Return definitions

State these choices in the paper; they change the numbers.

**Simple or log.** Inputs are simple returns $`R = P_t / P_{t-1} - 1`$.
`return_type = "log"` converts firm, market and risk-free returns to
$`r = \log(1 + R)`$ first.

| Quantity | Simple returns | Log returns |
|----|----|----|
| AR | $`R_{it} - E[R_{it}]`$ | $`r_{it} - E[r_{it}]`$ |
| CAR | $`\sum_t AR_{it}`$, approximates the multi-day abnormal return | $`\sum_t AR_{it}`$, exact in logs |
| BHAR | $`\prod_t(1+R_{it}) - \prod_t(1+E[R_{it}])`$ | compounded on the simple scale |
| Calendar-time portfolios | supported | not allowed (portfolios average simple returns) |

Over two days the choice barely matters:

``` r

base <- list(returns, events,
  event_date = "announced", after_close = "16:00",
  market = "mkt", rf = "rf", estimation_window = c(-250, -21),
  event_window = c(-20, 20), min_estimation = 120, quiet = TRUE
)
car_simple <- es_car(es_fit(do.call(es_data, base)), c(0, 1))$car
car_log <- es_car(es_fit(do.call(es_data, c(base, return_type = "log"))), c(0, 1))$car
c(
  correlation = cor(car_simple, car_log),
  mean_abs_difference = mean(abs(car_simple - car_log))
)
#>         correlation mean_abs_difference 
#>        0.9997825901        0.0005608253
```

Against the market benchmark, BHARs are identical on both scales because
they always compound on the simple scale.

**Raw or excess.** `excess = TRUE` subtracts the risk-free rate from
firm and market returns. CAPM and Fama-French abnormal returns do not
change (they already use excess returns); the mean and market models
become their excess-return versions. With daily data this matters only
over long windows or in high-rate periods.

**Returns from prices.** Many local data sets give prices. Pass
`price =` to
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
with `dividend =` (cash dividends on the ex-date) and `adjust =` (a
cumulative adjustment factor, the CRSP `cfacpr` convention). A 2-for-1
split leaves the return at zero; the dividend adds $`1/51`$:

``` r

p <- data.frame(
  firm = "A", date = as.Date("2024-01-01") + 0:4,
  price = c(100, 102, 51, 52, 52), dividend = c(0, 0, 0, 1, 0),
  adjust = c(2, 2, 1, 1, 1)
)
es_returns_from_prices(p, dividend = "dividend", adjust = "adjust")
#>   firm       date price dividend adjust        ret
#> 1    A 2024-01-01   100        0      2         NA
#> 2    A 2024-01-02   102        0      2 0.02000000
#> 3    A 2024-01-03    51        0      1 0.00000000
#> 4    A 2024-01-04    52        1      1 0.03921569
#> 5    A 2024-01-05    52        0      1 0.00000000
```

A missing price gives a missing return on the next day, never a two-day
return booked on one day, so thin trading stays visible.

**Outliers.** Two places, two purposes. `es_data(winsorize = , trim = )`
acts on pooled daily firm returns, to tame data errors in the estimation
regressions. `es_test(winsorize = , trim = )` acts on the cross-section
of CARs in each test window, the familiar “CARs winsorized at 1% and
99%” (section 12.5).

**Thin trading.** `min_estimation` drops events with too few estimation
returns; `max_zero_returns` drops events whose estimation window has too
many zero returns, the usual sign of a stock that rarely trades
(Lesmond, Ogden and Trzcinka 1999). Thin trading biases betas towards
zero (Scholes and Williams 1977).

### 3.5 Who set off the event, and who disclosed it

Every listed firm must announce its earnings. Most other events are not
required, and two questions decide what the abnormal return around them
measures. First, who set off the event: the firm (a merger, a buyback, a
new chief executive) or an outside party (a lawsuit, a cyberattack, a
downgrade)? Second, who controlled the disclosure: a rule that forces
the news out by a deadline, or the firm, which can delay it or stay
silent? When the firm sets off the event, the price reacts to the
decision as well as to the news, and the firms that chose to act are not
a random sample. An event imposed from outside comes closer to an
experiment, but only when a rule, not the firm, decides whether and when
the market hears of it.

**Coding the two layers.** In the United States most corporate events
trigger a Form 8-K. Since 23 August 2004 most items must be filed within
four business days of the event, and the cover page reports the date of
the earliest event reported. Bochkay, Chychyla, Joffre and Krupa (2026)
call these items event-driven. They treat Items 2.02 (results of
operations), 7.01 (Regulation FD disclosure) and 8.01 (other events) as
disclosure-driven, because firms file them largely at their own
discretion, and leave out Item 9.01, which carries exhibits.
`es_8k_items` holds their split and a rough coding of who usually sets
off each event:

``` r

table(es_8k_items$driver, es_8k_items$initiator)
#>                    
#>                     Either Firm Not applicable Outside party Varies
#>   Disclosure-driven      0    0              0             0      3
#>   Event-driven          12   14              0             3      0
#>   Exhibit                0    0              1             0      0
```

The item number fixes the disclosure rule, not the initiator. Item 5.02
covers a planned retirement, a dismissal and a death alike, so the
`initiator` column is where the coding of an event starts, and reading
the filing is where it ends.

**Dating and confounds.** An item can be filed up to four business days
after its event, so the filing date can fall outside the window in which
the price moved.
[`es_confound_screen()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_confound_screen.md)
counts, for each event, the event-driven items of the same firm whose
event falls within a window around it, dated by the cover page
(`dating = "event"`, the default) or by the filing
(`dating = "filing"`). Here is a simulated 8-K index for the 200 firms,
one row per item. In it, 20 announcements share their week with the
departure of an executive (Item 5.02), filed three or four trading days
after it happened.

``` r

set.seed(85)
day0 <- sim$events$event_date
common <- c(
  "1.01", "1.02", "2.01", "2.03", "2.05", "2.06", "4.02", "5.02", "5.07",
  "2.02", "7.01", "8.01", "9.01"
)
n_items <- 23000
idx8k <- data.frame(
  firm = sample(events$firm, n_items, replace = TRUE),
  report_date = sample(cal, n_items, replace = TRUE),
  item = sample(common, n_items, replace = TRUE, prob = c(6, 1, 1, 3, 1, 1, 0.5, 6, 3, 10, 9, 10, 14))
)
hit <- sample(n, 20)
idx8k <- rbind(idx8k, data.frame(
  firm = events$firm[hit], item = "5.02",
  report_date = cal[match(day0[hit], cal) + sample(0:1, 20, replace = TRUE)]
))
filing_lag <- c(sample(0:4, n_items, replace = TRUE), sample(3:4, 20, replace = TRUE))
idx8k$file_date <- cal[pmin(match(idx8k$report_date, cal) + filing_lag, length(cal))]
head(idx8k, 3)
#>   firm report_date item  file_date
#> 1 F137  2018-04-24 2.02 2018-04-24
#> 2 F019  2019-10-03 2.06 2019-10-09
#> 3 F087  2015-10-06 5.02 2015-10-09

ann <- data.frame(firm = events$firm, event_date = day0)
by_event <- es_confound_screen(ann, idx8k, window = c(-1, 1), calendar = cal)
by_filing <- es_confound_screen(ann, idx8k, window = c(-1, 1), dating = "filing", calendar = cal)
table(by_event = by_event$confound_n > 0, by_filing = by_filing$confound_n > 0)
#>         by_filing
#> by_event FALSE TRUE
#>    FALSE   165    2
#>    TRUE     29    4
```

Dated by the event, the screen flags 33 announcements: the 20 planted
departures and 13 others that fall within one trading day of another
event-driven item. Dated by filing, it flags 6 and finds none of the
planted departures, because their filings arrived after the window had
closed. With real data, the items and both dates come from the header of
each filing on EDGAR. Drop the flagged events or show that the results
hold without them, and
[`es_exclusion_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exclusion_sim.md)
shows what excluding confounded events does to bias and power.

**Controlling for what changed in the firm.**
[`es_event_count()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_count.md)
counts a firm’s event-driven and disclosure-driven items over the four
quarters to the end of each period. Bochkay et al. (2026) call the first
count Event8K and find that it moves with future changes in performance,
with investors’ uncertainty about that performance and with changes in
what the firm discloses. With the day before each announcement as the
period end, it counts the twelve months before the announcement:

``` r

ev8k <- es_event_count(idx8k,
  panel = data.frame(firm = events$firm, period_end = day0 - 1),
  start = as.Date("2015-01-01")
)
summary(ev8k[c("event_items", "disclosure_items")])
#>   event_items    disclosure_items
#>  Min.   : 0.00   Min.   : 3.000  
#>  1st Qu.: 5.00   1st Qu.: 7.000  
#>  Median : 7.00   Median : 9.000  
#>  Mean   : 7.17   Mean   : 9.045  
#>  3rd Qu.: 9.00   3rd Qu.:11.000  
#>  Max.   :16.00   Max.   :17.000
```

When a cross-sectional regression asks whether a feature of the
announcement, such as its tone or its timing, changes the reaction, the
count stands in for the changes in the firm’s economics that drive both.
Add it to `events` before
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
and it reaches
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
(section 9).

**The disclosure layer.** An event imposed on the firm is a clean
experiment only if the firm cannot choose whether the market hears of
it. Managers delay bad news until it crosses a threshold (Kothari, Shu
and Wysocki 2009) and release negative 8-K news after trading hours
(Segal and Segal 2016). Amir, Levi and Livne (2018) compare cyberattacks
that firms disclosed with attacks they withheld and outsiders later
revealed. In the month the attack was discovered, equity values fell by
about 3.6% after withheld attacks and 0.7% after disclosed ones,
consistent with managers withholding the more severe attacks. A study of
the attacks that firms disclosed measures the cost of the milder ones.

Here 500 firms suffer an attack. Its severity `x`, such as the number of
records stolen, is known for every attack once outsiders have revealed
the withheld ones, for example from a database of breaches. An attack
costs the firm 1.5% plus 1.5 percentage points per standard deviation of
severity, and firms disclose mild attacks more often than severe ones.
The event study sees only the attacks the firms disclosed.

``` r

set.seed(86)
attacks <- data.frame(id = 1:500, x = round(rnorm(500), 2))
attacks$cost <- -0.015 - 0.015 * attacks$x # two-day price reaction to the news
attacks$disclosed <- runif(500) < plogis(0.3 - 1.5 * attacks$x)
round(tapply(attacks$cost, attacks$disclosed, mean), 4)
#>   FALSE    TRUE 
#> -0.0231 -0.0090
csim <- es_simulate(
  n_events = sum(attacks$disclosed), abnormal = attacks$cost[attacks$disclosed],
  abnormal_window = c(0, 1), seed = 87
)
cyber <- cbind(csim$events[c("firm", "event_date")], attacks[attacks$disclosed, c("id", "x")])
fit_cyber <- es_fit(es_data(csim$returns, cyber, market = "mkt", quiet = TRUE), quiet = TRUE)
es_table(es_test(fit_cyber, test = c("t", "bmp"), window = c(0, 1)))
#>  Window N   CAAR (%) Median (%) % positive t        BMP t   
#>  (0,1)  281 -1.122   -1.151     37.0       -6.27*** -6.08***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Firms disclosed 281 of the 500 attacks. The disclosed attacks cost 0.9%
on average, the withheld ones 2.3%, and all attacks 1.5%, the same
pattern as in Amir, Levi and Livne (2018). The event study estimates a
two-day CAAR of -1.1%, within sampling error of what the disclosed
attacks cost. It answers the question it asks, the cost of an attack
that the firm disclosed. As an estimate of what an attack costs, it
falls short by about a quarter here, and by almost half on average over
the 200 samples below.

**Weighting by the chance of disclosure.** If the chance $`q`$ that a
firm discloses an attack depends only on what the researcher observes,
each disclosed attack stands in for $`1/q`$ attacks like it (Wooldridge
2007). A logit of disclosure on severity across all attacks estimates
$`q`$, and the mean of the disclosed CARs weighted by $`1/\hat q`$
estimates the average cost of all attacks:

``` r

car_cyber <- es_car(fit_cyber, window = c(0, 1))
q_hat <- fitted(glm(disclosed ~ x, binomial, attacks))
w_cyber <- 1 / q_hat[match(car_cyber$id, attacks$id)]
wmean <- function(car, w) {
  m <- sum(w * car) / sum(w)
  c(estimate = m, std_error = sqrt(sum(w^2 * (car - m)^2)) / sum(w))
}
round(rbind(
  "All attacks, true mean" = c(mean(attacks$cost), NA),
  "Disclosed, equal weights" = wmean(car_cyber$car, rep(1, nrow(car_cyber))),
  "Disclosed, weights 1/q" = wmean(car_cyber$car, w_cyber)
), 4)
#>                          estimate std_error
#> All attacks, true mean    -0.0152        NA
#> Disclosed, equal weights  -0.0112    0.0018
#> Disclosed, weights 1/q    -0.0161    0.0020
c(largest_weight = max(w_cyber), effective_n = sum(w_cyber)^2 / sum(w_cyber^2))
#> largest_weight    effective_n 
#>       9.150854     201.559070
```

Weighting moves the estimate from -1.1% to -1.6%, close to the true
-1.5%, for a slightly larger standard error. The largest weight is about
9, and the 281 disclosed attacks count as about 200 equally weighted
ones, so no small group of events dominates. The estimate rests on four
assumptions, and the paper should argue each of them:

1.  Every event is in the data, disclosed or not, with the variables
    that drive disclosure. In practice this needs a source that also
    records the events that outsiders revealed. Events that nobody
    revealed are missing from both groups, so the estimate describes
    revealed events.
2.  Given those variables, whether the firm discloses is unrelated to
    the cost of the event. Managers decide on what they know, so the
    variables must capture what they know about the severity.
3.  Every kind of event is sometimes disclosed ($`q > 0`$). Report the
    largest weight and the effective sample size,
    $`(\sum w)^2 / \sum w^2`$. A few very large weights mean that the
    disclosed events barely cover part of the population.
4.  Disclosure does not change the cost. If investors punish a firm less
    for an attack it reports itself, the weighted mean is the cost of
    attacks had they all been disclosed, not their cost when withheld.

The second assumption is the one most likely to fail. Here are 200
samples in which disclosure depends on severity alone, and 200 in which
managers also act on private information that raises both the cost and
the chance of withholding (the second stage only, with the noise of a
two-day CAR at 2% daily volatility):

``` r

set.seed(88)
mc_cyber <- function(private) {
  a <- data.frame(x = rnorm(500), u = rnorm(500))
  a$cost <- -0.015 - 0.015 * a$x - 0.015 * private * a$u
  a$disclosed <- runif(500) < plogis(0.3 - 1.5 * a$x - 1.5 * private * a$u)
  car <- a$cost[a$disclosed] + rnorm(sum(a$disclosed), 0, 0.028)
  w <- 1 / fitted(glm(disclosed ~ x, binomial, a))[a$disclosed]
  c(truth = mean(a$cost), wmean(car, rep(1, length(car))), wmean(car, w))
}
mc_table <- function(private, label) {
  r <- t(replicate(200, mc_cyber(private)))
  data.frame(
    disclosure = label, estimator = c("Equal weights", "Weights 1/q"),
    bias = round(c(mean(r[, 2] - r[, 1]), mean(r[, 4] - r[, 1])), 4),
    sd = round(c(sd(r[, 2]), sd(r[, 4])), 4),
    coverage = c(mean(abs(r[, 2] - r[, 1]) <= 1.96 * r[, 3]), mean(abs(r[, 4] - r[, 1]) <= 1.96 * r[, 5]))
  )
}
rbind(mc_table(0, "Severity only"), mc_table(1, "Private information"))
#>            disclosure     estimator    bias     sd coverage
#> 1       Severity only Equal weights  0.0070 0.0018    0.015
#> 2       Severity only   Weights 1/q -0.0003 0.0026    0.995
#> 3 Private information Equal weights  0.0121 0.0021    0.000
#> 4 Private information   Weights 1/q  0.0075 0.0025    0.130
```

When disclosure depends on severity alone, weighting removes the bias.
Its intervals cover the truth in more than 95% of samples because
estimating $`q`$ makes the weighted mean more precise than knowing $`q`$
would (Wooldridge 2007), so standard errors that treat $`\hat q`$ as
known, as here, are conservative. The equal-weighted mean falls short by
0.7 percentage points, almost half the cost, and its intervals almost
never cover the truth. When managers also act on private information,
weighting removes only about two fifths of the bias. If managers
withhold the worse news, both estimates understate the cost, and the
weighted one is then a lower bound on its size. Without a source that
records every event, describe the reaction to disclosed events as just
that, and compare it with the reaction when outsiders reveal an event,
as Amir, Levi and Livne (2018) do.

The two layers, the literature on each and checklists for coding events
are developed in three books that use this package: the event-study
chapter of [A Guide on Data
Analysis](https://mikenguyen13.github.io/data_analysis/sec-event-studies.html#sec-voluntary-involuntary-events),
the marketing-finance chapter of [Marketing
Research](https://mikenguyen13.github.io/marketing_research/21-marketing-finance.html#sec-mf-voluntary-involuntary),
and, for events in Vietnam, the event-study chapter of [Applying Tidy
Finance with Python to
Vietnam](https://mikenguyen13.github.io/tidy_finance_vn/60_event_studies.html#sec-event-voluntary).

## 4. Research design: windows

All windows count **trading days** relative to day 0.

**Estimation window.** Longer windows estimate the model more precisely
but risk structural change; 120 to 250 days is standard (MacKinlay 1997
uses 250, Brown and Warner 1985 use 239). Ending it well before the
event (here day -21) keeps pre-event leakage out of the benchmark. For
events that change risk (IPOs), a post-event window such as `c(21, 250)`
is allowed.

**Test window.** Power falls as the window widens, because each extra
day adds variance but no signal (Brown and Warner 1985). Use `(0, 0)` or
`(0, 1)` when the date is precise, `(-1, 1)` when news may arrive a day
early or late, and wider or separate pre- and post-event windows to
check leakage and drift. Picking the window that looks best on the same
events that then test it overstates significance, so
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md)
chooses it on half the events and tests it on the other half (Section
[10.1](#mechanisms)).
[`es_windows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_windows.md)
returns the standard set that fits inside the event window:

``` r

es_windows(d)
#> $`(-1,1)`
#> [1] -1  1
#> 
#> $`(0,1)`
#> [1] 0 1
#> 
#> $`(0,0)`
#> [1] 0 0
#> 
#> $`(-5,5)`
#> [1] -5  5
#> 
#> $`(-10,10)`
#> [1] -10  10
#> 
#> $`(-20,20)`
#> [1] -20  20
es_windows(c(-20, 20), set = "pre_post")
#> $`(-1,1)`
#> [1] -1  1
#> 
#> $`(0,1)`
#> [1] 0 1
#> 
#> $`(0,0)`
#> [1] 0 0
#> 
#> $`(-5,5)`
#> [1] -5  5
#> 
#> $`(-10,10)`
#> [1] -10  10
#> 
#> $`(-20,20)`
#> [1] -20  20
#> 
#> $`(-20,-2)`
#> [1] -20  -2
#> 
#> $`(-10,-2)`
#> [1] -10  -2
#> 
#> $`(2,10)`
#> [1]  2 10
#> 
#> $`(2,20)`
#> [1]  2 20
```

The design of this study, in trading days (the test windows are drawn on
their own scale):

``` r

tw <- es_windows(d)
spans <- data.frame(
  panel = rep(c("Estimation and event windows", "Test windows"), c(2, length(tw))),
  window = c("Estimation", "Event", paste0("CAR", names(tw))),
  from = c(d$spec$estimation_window[1], d$spec$event_window[1], sapply(tw, `[`, 1)),
  to = c(d$spec$estimation_window[2], d$spec$event_window[2], sapply(tw, `[`, 2))
)
spans$window <- factor(spans$window, levels = rev(spans$window))
ggplot(spans, aes(y = window)) +
  geom_vline(xintercept = 0, linetype = "dotted", colour = "grey40") +
  geom_segment(aes(x = from - 0.5, xend = to + 0.5, yend = window),
    linewidth = 4, colour = "#4C72B0"
  ) +
  facet_wrap(~panel, ncol = 1, scales = "free") +
  labs(x = "Trading days relative to day 0", y = NULL) +
  theme_minimal()
```

![Figure 3. Choosing the event window and the
measure.](figures/choose-window.svg)

Figure 3. Choosing the event window and the measure.

## 5. Normal-return models

``` r

es_list_models()
#> # A tibble: 29 × 5
#>    name            label                               requires source reference
#>    <chr>           <chr>                               <chr>    <chr>  <chr>    
#>  1 mean            Constant mean return                ""       built… MacKinla…
#>  2 market_adjusted Market-adjusted return              "market" built… Brown an…
#>  3 market          Market model                        "market" built… MacKinla…
#>  4 capm            CAPM (zero intercept, excess retur… "mktrf,… built… Sharpe (…
#>  5 ff3             Fama-French three-factor            "mktrf,… built… Fama and…
#>  6 carhart         Carhart four-factor                 "mktrf,… built… Carhart …
#>  7 ff5             Fama-French five-factor             "mktrf,… built… Fama and…
#>  8 ff6             Fama-French six-factor              "mktrf,… built… Fama and…
#>  9 q4              Hou-Xue-Zhang q-factor              "mktrf,… built… Hou, Xue…
#> 10 q5              Hou-Mo-Xue-Zhang q5                 "mktrf,… built… Hou, Mo,…
#> # ℹ 19 more rows
```

| model | expected return | when to use |
|----|----|----|
| `mean` | estimation-window mean | Benchmark; hard to beat in short daily windows (Brown and Warner 1985). |
| `market_adjusted` | market return | No clean estimation window; no beta adjustment. |
| `market` (default) | $`\alpha_i + \beta_i R_{mt}`$ | Standard for short windows (MacKinlay 1997). |
| `capm` | $`R_f + \beta_i(R_m - R_f)`$ | Imposes the CAPM restriction. |
| `ff3`, `carhart`, `ff5`, `ff6` | Fama-French factors (+ momentum, + RMW and CMA, + both) | Long windows; size, value or momentum tilted samples. |
| `q4`, `q5`, `sy4`, `dhs3`, `bs6` | q-factor, mispricing, behavioural and Barillas-Shanken factors | Long windows where the sample tilts toward an anomaly (investment, profitability, issuance, earnings drift). |
| `zoo` | market + principal components of many factors | Robustness across the factor zoo without overfitting the firm regression. |
| `control`, `did` | mean of control firms (+ pre-event gap) | Treatment as good as random across firms. |
| `synth`, `sdid`, `gsynth` | weighted control firms or latent factors | Treated firms differ from the market (section 11). |

![Figure 4. Choosing the normal-return model.](figures/choose-model.svg)

Figure 4. Choosing the normal-return model.

For OLS models the package uses the exact prediction-error variance
$`\sigma_i^2(1 + x_t'(X'X)^{-1}x_t)`$ (MacKinlay 1997, eq. 8). Over a
few days, models rarely change conclusions: daily variation in expected
returns is tiny relative to abnormal-return variance. Over long windows
they matter a great deal (section 13). Models that explain more return
variance give sharper tests:

``` r

fit <- es_fit(d, "market")
sapply(
  c(mean = "mean", market = "market", ff3 = "ff3"),
  function(m) median(es_fit(d, m)$params$sigma)
)
#>       mean     market        ff3 
#> 0.02312291 0.02063382 0.02052775
```

**Factor data from their authors.**
[`es_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factors.md)
downloads the factors of any named model from the French library,
global-q.org, Stambaugh’s and Daniel’s websites and AQR, in the role
names the models use, so several models compare on one
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).
The factor zoo has its own loaders:
[`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md)
(153 factors in more than 90 countries, daily) and
[`es_cz_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cz_factors.md)
(Chen-Zimmermann predictors, monthly). Fitting 150 factors to 250 days
of one firm’s returns would overfit, so
[`es_model_zoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_zoo.md)
regresses on the market and the first principal components of the zoo,
computed in each estimation window. The abnormal-return variance stays
the exact OLS formula.

``` r

fac <- es_factors(c("ff6", "q5", "sy4", "bs6"), cache = es_cache_dir())
zoo <- es_jkp_factors("usa", cache = es_cache_dir())
md <- merge(fac, zoo[names(zoo) != "mktrf"], by = "date")
zoo_roles <- setdiff(names(zoo), c("date", "mktrf"))
d_us <- es_data(my_returns, my_events,
  market_data = md, market = "market", rf = "rf",
  factors = c(es_factor_roles(c("ff6", "q5", "sy4", "bs6")), zoo_roles)
)
es_compare(d_us, models = list("market", "ff6", "q5", "sy4", "bs6", es_model_zoo(zoo_roles, k = "er")))
```

## 6. Statistical inference

### 6.1 Three problems a test must survive

1.  **Event-induced variance.** Events make returns more volatile, so
    the estimation-window variance understates event-window variance.
    Tests that rely only on it (Patell 1976) over-reject.
    Cross-sectional tests (`t`, `bmp`) re-estimate variance from the
    event-window cross-section (Boehmer, Musumeci and Poulsen 1991).
2.  **Cross-sectional correlation.** Events on the same date share
    shocks; the effective sample is smaller than $`N`$. BMP over-rejects
    badly even with small correlations; `kp` scales it by
    $`\sqrt{(1-\bar r)/(1+(N-1)\bar r)}`$ (Kolari and Pynnonen 2010).
    `crude`, rank tests, date clustering and calendar-time portfolios
    are other answers.
3.  **Non-normality.** Daily returns are fat-tailed and skewed. Rank
    (`corrado`, `grank`) and sign (`gen_sign`) tests are robust (Corrado
    1989; Cowan 1992; Kolari and Pynnonen 2011).

| test         | event-induced variance | cross-correlation |  non-normality  |
|--------------|:----------------------:|:-----------------:|:---------------:|
| `t`          |          yes           |        no         | moderate (CLT)  |
| `crude`      |           no           |        yes        |    moderate     |
| `patell`     |           no           |        no         |    moderate     |
| `bmp`        |          yes           |        no         |    moderate     |
| `kp`         |          yes           |        yes        |    moderate     |
| `corrado`    |           no           |        yes        |       yes       |
| `gen_sign`   |          yes           |        no         |       yes       |
| `grank`      |          yes           |        yes        |       yes       |
| `skew_adj_t` |          yes           |        no         | skewness (BHAR) |
| `cluster`    |          yes           |   yes (by date)   |    moderate     |

``` r

es_list_tests()
#> # A tibble: 28 × 6
#>    name       label                           measures source reference weighted
#>    <chr>      <chr>                           <chr>    <chr>  <chr>     <lgl>   
#>  1 t          Cross-sectional t               car, bh… built… Brown an… TRUE    
#>  2 crude      Crude dependence adjustment     car      built… Brown an… TRUE    
#>  3 patell     Patell standardised residual    car      built… Patell (… FALSE   
#>  4 cluster    Event-date clustered t          car, bh… built… Goldsmit… TRUE    
#>  5 bmp        Boehmer-Musumeci-Poulsen        car      built… Boehmer,… FALSE   
#>  6 kp         Kolari-Pynnonen adjusted BMP    car      built… Kolari a… FALSE   
#>  7 adj_patell Kolari-Pynnonen adjusted Patell car      built… Kolari a… FALSE   
#>  8 corrado    Corrado rank                    car      built… Corrado … FALSE   
#>  9 cz_sign    Corrado-Zivney sign             car      built… Corrado … FALSE   
#> 10 sign       Sign                            car, bh… built… Cowan (1… FALSE   
#> # ℹ 18 more rows
es_default_tests()
#> [1] "t"        "patell"   "bmp"      "kp"       "corrado"  "gen_sign" "grank"
```

Report at least one parametric and one nonparametric test that handle
the problems your sample has. Lead with `kp` or `cluster` when events
cluster in calendar time, and with `skew_adj_t` or calendar-time
portfolios for long-horizon BHARs.

[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
measures each problem on your sample. For the variance problems it
reports the rejection rate a nominal 5% test would have if it ignored
them, flags those that exceed 10%, and lists the tests no flagged
problem invalidates. Its thresholds are conventions;
[`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md)
(section 12.4) measures each test’s size on your own data.

``` r

es_diagnose(fit, window = c(-1, 1))
#> <es_diagnose> Market model, CAR (-1,1), 200 events, checked for 5% tests
#>   ok correlation      variance inflation                 0.993  size 4.9%
#>   ok kp_calibration   KP / actual variance factor        0.796  size 8.0%
#>   !! event_variance   SCAR variance ratio                1.616  size 12.3%
#>       CARs vary 1.62 times as much as the estimation window predicts; tests using the
#>       estimation-window variance reject a true null 12% of the time.
#>       Unreliable: patell, adj_patell, crude, corrado, cz_sign, date_portfolio, egls_z, lamb, sq
#>   ok autocorrelation  residual lag-1 autocorrelation    -0.008  size 4.9%
#>   ok skewness         skewness                           0.284
#>   ok tails            excess kurtosis                    1.210
#>   ok sample_size      events                               200
#>   ok event_dates      distinct event dates                 178
#>   ok thin_trading     share of zero returns              0.000
#> Tests robust to every flagged problem: t, cluster, bmp, kp, sign, gen_sign, grank, wilcoxon, skew_adj_t, hall, permutation, dutta, kp_overlap, pw, grank_z, egls, crs, pooled, fama_macbeth
#> Rules of thumb, not guarantees: es_placebo() measures each test's size on your data.
```

Figure 5 turns the diagnosis into a choice of tests; within each leaf
the first tests are parametric and those after “+” are rank or sign
tests.

![Figure 5. Choosing test statistics from
es_diagnose().](figures/choose-test.svg)

Figure 5. Choosing test statistics from
[`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md).

### 6.2 Evidence: size and power

`bw_results` holds a Brown and Warner (1985) simulation: 500 samples of
50 events in three scenarios. With 500 replications, rejection rates
between 3% and 7% are consistent with a correct 5% size.

``` r

bw_size <- as.data.frame(bw_results[
  bw_results$abnormal == 0,
  c("scenario", "test", "rejection_rate")
])
bw_size <- stats::reshape(bw_size,
  idvar = "test", timevar = "scenario",
  direction = "wide"
)
names(bw_size) <- sub("rejection_rate.", "", names(bw_size), fixed = TRUE)
bw_size
#>          test normal t4 + 2x event variance clustered, correlation 0.2
#> 1           t  0.040                  0.042                      0.576
#> 2      patell  0.046                  0.194                      0.540
#> 3         bmp  0.042                  0.050                      0.574
#> 4          kp  0.044                  0.046                      0.054
#> 5     corrado  0.042                  0.102                      0.044
#> 6    gen_sign  0.042                  0.060                      0.504
#> 7       grank  0.038                  0.062                      0.068
#> 8       crude  0.046                  0.178                      0.046
#> 9        sign  0.058                  0.074                      0.528
#> 10 skew_adj_t  0.048                  0.080                      0.590
```

Under event-induced variance and fat tails, Patell and crude
over-reject. With clustered, correlated events, every test that ignores
correlation rejects 50% to 60% of the time, while `kp`, `crude`,
`corrado` and `grank` stay near 5%.

The oldest remedy for correlated events is the portfolio approach: pool
the events that share a shock into one portfolio, whose
estimation-window variance then includes their covariance (Jaffe 1974;
Brown and Warner 1980).
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md)
turns an `es_data` object into such portfolios, which every model and
test accepts: one per event date (the default), one per value of any
event column, such as an industry or the id of a regulation that hit
several firms, one per firm for repeated events of the same firm, or a
single pooled portfolio (`by = NULL`). Each portfolio’s benchmark is the
same average of its members’ own market and factor returns. The price is
power, since a test now has one observation per portfolio:

``` r

d_ind <- es_portfolio(d, by = "industry")
d_ind$events[c("event_id", "n_members")]
#> # A tibble: 6 × 2
#>   event_id    n_members
#>   <chr>           <int>
#> 1 Energy             25
#> 2 Finance            30
#> 3 Health             29
#> 4 Industrials        35
#> 5 Retail             47
#> 6 Tech               34
es_test(es_fit(d_ind, "ff3"), test = c("t", "grank"), window = c(0, 1))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,1)      6 0.000637     0.249   0.813 ""    Cros… car                0
#> 2 grank (0,1)      6 0.000637     0.683   0.495 ""    Kola… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

Good and bad news cancel inside each industry, so the pooled reaction is
near zero here; section 7 splits the sample by the sign of the news.

``` r

ggplot(bw_results, aes(abnormal, rejection_rate, colour = test)) +
  geom_hline(yintercept = 0.05, linetype = "dashed", colour = "grey40") +
  geom_line() +
  geom_point() +
  facet_wrap(~scenario, ncol = 2) +
  labs(x = "Abnormal return on day 0", y = "Rejection rate (5% test)") +
  theme_minimal()
```

## 7. Main results

### 7.1 The average reaction

Good and bad earnings news cancel in the pooled mean, so the standard
first table splits by the sign of the surprise and tests the difference:

``` r

fit$events$news <- ifelse(fit$events$sue > 0, "Good news", "Bad news")
by_news <- es_split(fit,
  by = "news", test = c("t", "bmp", "corrado"),
  window = list(c(0, 1), c(-1, 1), c(-20, -2), c(2, 20)),
  compare = c("Good news", "Bad news")
)
es_table(by_news, test = c("t", "bmp", "corrado"))
#>  Group     Window   N   CAAR (%) Median (%) % positive t        BMP t   
#>  Bad news  (0,1)     97 -1.448   -1.527     29.9       -3.66*** -4.07***
#>  Bad news  (-1,1)    97 -1.550   -1.856     30.9       -3.44*** -3.90***
#>  Bad news  (-20,-2)  97 0.033    0.188      50.5       0.03     -0.24   
#>  Bad news  (2,20)    97 -0.243   -0.955     45.4       -0.26    -0.36   
#>  Good news (0,1)    103 1.601    1.855      69.9       4.60***  4.95*** 
#>  Good news (-1,1)   103 1.473    1.835      68.0       3.66***  4.02*** 
#>  Good news (-20,-2) 103 0.919    0.705      51.5       1.09     0.64    
#>  Good news (2,20)   103 1.036    0.904      58.3       1.34     1.26    
#>  Corrado z
#>  -5.00*** 
#>  -4.56*** 
#>  -0.23    
#>  -0.06    
#>  5.50***  
#>  4.10***  
#>  0.73     
#>  0.87     
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Good news earns about +1.5% over days (0, 1) and bad news about -1.5%,
as simulated; there is no reaction before the announcement and no drift
after.

``` r

autoplot(by_news)
```

**CAAR by news**  

### 7.2 Did the timing rule matter?

Without the after-close rule, late announcements are dated a day early
and the reaction is smeared over the wrong days:

``` r

d_naive <- es_data(returns, transform(events, announced = as.Date(stamp)),
  event_date = "announced", market = "mkt",
  estimation_window = c(-250, -21), event_window = c(-20, 20),
  quiet = TRUE
)
f_naive <- es_fit(d_naive, "market")
f_naive$events$news <- ifelse(f_naive$events$sue > 0, "Good news", "Bad news")
es_table(es_split(f_naive,
  by = "news", test = "t", window = list(c(0, 0), c(0, 1)),
  compare = c("Good news", "Bad news")
))
#>  Group     Window N   CAAR (%) Median (%) % positive t       
#>  Bad news  (0,0)   97 -0.628   -0.512     37.1       -2.57** 
#>  Bad news  (0,1)   97 -1.536   -1.531     27.8       -4.15***
#>  Good news (0,0)  103 0.374    0.371      56.3       1.64    
#>  Good news (0,1)  103 1.045    1.407      60.2       3.21*** 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

### 7.3 A single-signed subsample

Many analyses (bootstrap, placebo, model comparisons) need an effect
with one sign. We keep the good-news events:

``` r

d_good <- es_data(returns, events[events$sue > 0, ],
  event_date = "announced",
  after_close = "16:00", market = "mkt", rf = "rf",
  factors = c(smb = "smb", hml = "hml"),
  estimation_window = c(-250, -21), event_window = c(-20, 20),
  min_estimation = 120, quiet = TRUE
)
fit_good <- es_fit(d_good, "market")
es_table(es_test(fit_good,
  test = c("t", "bmp", "kp", "corrado", "grank"),
  window = es_windows(d_good)
))
#>  Window   N   CAAR (%) Median (%) % positive t       BMP t   KP t    Corrado z
#>  (-1,1)   103 1.473    1.835      68.0       3.66*** 4.02*** 4.33*** 4.10***  
#>  (0,1)    103 1.601    1.855      69.9       4.60*** 4.95*** 5.33*** 5.50***  
#>  (0,0)    103 0.892    0.960      68.9       3.92*** 4.05*** 4.36*** 4.35***  
#>  (-5,5)   103 2.584    2.368      66.0       3.98*** 3.99*** 4.29*** 3.56***  
#>  (-10,10) 103 2.195    2.887      62.1       2.80*** 2.68*** 2.88*** 1.84*    
#>  (-20,20) 103 3.429    2.380      60.2       2.77*** 2.49**  2.68*** 2.20**   
#>  GRANK t
#>  4.36***
#>  5.03***
#>  4.18***
#>  3.90***
#>  2.50** 
#>  2.22** 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

## 8. Economic magnitude: dollar value created and destroyed

A 1.5% return means little until you know how large the firms are.
Papers in finance, accounting and marketing translate abnormal returns
into **dollars of shareholder wealth**: Malatesta (1983) for mergers,
Moeller, Schlingemann and Stulz (2005) for the roughly \$240 billion
acquirers lost in 1998 to 2001, Karpoff, Lee and Martin (2008) for the
penalty from financial misreporting, Fisman (2001) and Acemoglu et
al. (2016) for political connections, and Kogan et al. (2017) for the
value of patents.

### 8.1 Per event and in total

[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md)
multiplies each event’s abnormal return by the firm’s market value just
before the window and aggregates the results. It uses the BHAR by
default, so a multi-day return compounds. Market value is measured on
the day before the window opens (`mcap_day`, here day -1). Set it
earlier, such as day -11, if news may leak, so the event itself does not
inflate the base. Pass market value as an event column, as here, or as a
daily `firm`/`date`/`mcap` table, from which the right day is picked.
Here `size` is log market value in millions of dollars:

``` r

fit$events$mcap <- exp(fit$events$size) * 1e6 # dollars, before the event
val <- es_value(fit,
  window = c(0, 1), mcap = "mcap", currency = "USD",
  by = "news"
)
val
#> <es_value> BHAR(0,1) x market value on day -1, in USD
#>  group     n   total  ci              mean   median top5 ew_ar  vw_ar 
#>  All       200 67.3M  [-9.07B,  9.2B]  336K   327K  37%  0.14%  0.01% 
#>  Bad news   97 -5.56B [-11.5B,  392M] -57.3M -13.5M 50%  -1.44% -1.40%
#>  Good news 103 5.62B  [-1.23B, 12.5B] 54.6M  15.6M  55%  1.62%  1.90% 
#>   95% t intervals, standard errors clustered by event.
head(val$events[c("firm", "sue", "mcap", "abnormal_return", "value")])
#> # A tibble: 6 × 5
#>   firm    sue        mcap abnormal_return      value
#>   <chr> <dbl>       <dbl>           <dbl>      <dbl>
#> 1 F001   0.98 1096633158.          0.0391  42873410.
#> 2 F002   0.47 2230542258.          0.0367  81765262.
#> 3 F003  -0.11  340358679.          0.0294  10008306.
#> 4 F004  -0.21 1495177189.         -0.0269 -40257186.
#> 5 F005   1.16 5064445835.          0.0348 176112187.
#> 6 F006   1.29  239846707.          0.0366   8783607.
```

Each row of the summary is a group (`All` plus each value of `by`). It
reports the total value created (+) or destroyed (-) with a t interval
from the clustered standard error, the mean and median per event, the
share of gross value from the five largest events (`top5`), and the
equal- and value-weighted abnormal returns. Good and bad news cancel in
the `All` row, which is why the split matters. `cluster = "date"`
clusters by event date when events share them.

### 8.2 Skewness and concentration

Dollar effects are extremely skewed: a few large firms dominate the
total. Report the median and the trimmed mean next to the total, and say
how much the largest events contribute. The plot ranks events by
absolute value and accumulates them:

``` r

autoplot(val)
```

**How much of the total comes from the largest events**  

``` r

glance(val)[c("group", "total", "median", "trimmed_mean", "share_positive", "top5_share")]
#> # A tibble: 3 × 6
#>   group            total     median trimmed_mean share_positive top5_share
#>   <chr>            <dbl>      <dbl>        <dbl>          <dbl>      <dbl>
#> 1 All          67273544.    326842.     1905060.          0.505      0.373
#> 2 Bad news  -5556062065. -13547819.   -32178147.          0.299      0.497
#> 3 Good news  5623335608.  15617456.    25528346.          0.699      0.554
```

### 8.3 Equal versus value weighting

The total divided by total market value is the **value-weighted**
abnormal return (`vw_return`): the reaction of the average dollar
invested, rather than of the average firm (`ew_return`). When small
firms react more, as here, the value-weighted figure is smaller in
absolute value. Report both.

[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
tests a weighted CAAR directly. `weights` names an event column, here
market value before the event, and `"per_firm"` counts each firm once,
so that serial announcers do not dominate the average. The t, crude and
event-date clustered tests accept weights. Rank, sign and standardised
tests refuse them, because they have no agreed weighted form.

``` r

cols <- c("test", "n", "estimate", "statistic", "p_value", "weights")
es_test(fit, test = c("t", "crude", "cluster"), window = c(0, 1), weights = "mcap")[cols]
#> # A tibble: 3 × 6
#>   test        n  estimate statistic p_value weights
#>   <chr>   <int>     <dbl>     <dbl>   <dbl> <chr>  
#> 1 t         200 0.0000383   0.00567   0.995 mcap   
#> 2 crude     200 0.0000383   0.00584   0.995 mcap   
#> 3 cluster   200 0.0000383   0.00564   0.996 mcap
es_test(fit, window = c(0, 1), weights = "per_firm")[cols]
#> # A tibble: 1 × 6
#>   test      n estimate statistic p_value weights 
#>   <chr> <int>    <dbl>     <dbl>   <dbl> <chr>   
#> 1 t       200  0.00122     0.432   0.666 per_firm
```

Weighting is a choice at almost every stage of a study, and a referee
may ask about any of them:

| Stage | Options | Where |
|----|----|----|
| Market index | value, equal, or capped value weights, on total or free-float market value | `es_market_return(weights = , cap = , float = )` |
| Average across events | equal, any event column, one weight per firm | `es_test(weights = )` |
|  | precision (inverse variance) | tests `"patell"`, `"bmp"`, `"pw"`, `"egls"` |
|  | dollar-weighted | [`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md) (`vw_return`) |
| Portfolio of events | fixed or buy-and-hold weights | `es_portfolio(weights = , rebalance = )` |
| Cross-sectional regression | OLS, inverse CAR variance, any event column, one weight per firm, GLS | `es_cross_section(weights = )`, [`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md) |
| Long horizon | equal or value, fixed, buy-and-hold or updated each period, OLS or WLS | `es_calendar_time(weights = , rebalance = , regression = )` |
| Control firms | equal, kernel, entropy balancing, synthetic control | `es_model_control(weights = )`, `es_model_did(weights = )`, [`es_model_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md), [`es_model_sdid()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md) |
| Staggered panels | sampling weights, covariates by outcome regression, IPW or doubly robust | `es_panel(weights = , covariates = , est_method = )` |
| Bootstrap | Rademacher, Webb or Mammen draws | `es_bootstrap(method = "wild", weights = )` |

### 8.4 Local currencies and constant prices

Outside the United States, market values come in local currency. A
single-country study can report in local currency (give `currency` and
nothing else). A cross-country study, or a reader who thinks in dollars,
needs one reporting currency.
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md)
converts each market value at the exchange rate **on its own
market-value date**, not today’s rate, so later currency moves do not
leak into the estimate. With a price index it also restates values in
constant prices.

Suppose the same firms were Vietnamese, with market values in dong and a
dong that weakens from 23,000 to 25,500 per dollar over the sample:

``` r

fit$events$mcap_vnd <- fit$events$mcap * 24000
fx_vnd <- data.frame(date = cal, rate = seq(23000, 25500, length.out = length(cal)))
cpi_us <- data.frame(date = seq(min(cal), max(cal) + 365, by = "month"))
cpi_us$index <- 100 * 1.03^(as.numeric(cpi_us$date - min(cal)) / 365.25)

val_vnd <- es_value(fit,
  window = c(0, 1), mcap = "mcap_vnd", currency = "VND",
  by = "news", seed = 1
)
val_usd <- es_value(fit,
  window = c(0, 1), mcap = "mcap_vnd", currency = "VND",
  to = "USD", fx = fx_vnd, by = "news", seed = 1
)
val_real <- es_value(fit,
  window = c(0, 1), mcap = "mcap_vnd", currency = "VND",
  to = "USD", fx = fx_vnd, deflator = cpi_us, by = "news", seed = 1
)
val_real
#> <es_value> BHAR(0,1) x market value on day -1, in USD at 2021-05-05 prices
#>  group     n   total  ci              mean   median top5 ew_ar  vw_ar 
#>  All       200 54.2M  [-9.68B, 9.79B]  271K   376K  37%  0.14%  0.01% 
#>  Bad news   97 -6.03B [-12.3B,  224M] -62.2M -14.7M 49%  -1.44% -1.44%
#>  Good news 103 6.09B  [-1.28B, 13.5B] 59.1M  15.6M  55%  1.62%  1.90% 
#>   95% t intervals, standard errors clustered by event.
head(val_real$events[c(
  "firm", "value_date", "mcap_local", "fx_rate", "price_factor",
  "mcap", "value"
)], 3)
#> # A tibble: 3 × 7
#>   firm  value_date mcap_local   fx_rate price_factor        mcap     value
#>   <chr> <date>          <dbl>     <dbl>        <dbl>       <dbl>     <dbl>
#> 1 F001  2017-07-17    2.63e13 0.0000414         1.12 1219417095. 47673708.
#> 2 F002  2016-07-04    5.35e13 0.0000422         1.16 2612703370. 95774189.
#> 3 F003  2019-01-30    8.17e12 0.0000402         1.07  351629438. 10339725.
```

Rates are quoted as local currency per unit of `to` by default (25,000
VND per USD); use `fx_quote = "target_per_local"` for quotes such as
1.08 USD per EUR. In a multi-country sample, name an event column in
`currency` and give `fx` a `currency` column; events already in the
reporting currency need no rate:

``` r

fit$events$ccy <- ifelse(seq_len(nrow(fit$events)) %% 2 == 0, "EUR", "USD")
fx_eur <- data.frame(date = min(cal), currency = "EUR", rate = 0.92)
es_value(fit,
  window = c(0, 1), mcap = "mcap", currency = "ccy", to = "USD",
  fx = fx_eur, seed = 1
)
#> <es_value> BHAR(0,1) x market value on day -1, in USD
#>  group n   total ci              mean  median top5 ew_ar vw_ar
#>  All   200  464M [-9.07B, 9.99B] 2.32M  335K  37%  0.14% 0.07%
#>   95% t intervals, standard errors clustered by event.
```

Which index? Deflate with the price index of the **reporting** currency
(US CPI for dollars), after conversion. The base date is the last index
date by default (`base_date` changes it); say which in the table note.

### 8.5 Reporting dollar effects

- Report medians, trimmed means and the top-five share next to totals.
- State the market-value date, the currency, the exchange-rate source
  and date convention, and the price base.
- Scale when firms differ widely: value per dollar of deal value (M&A),
  per dollar of assets, or per unit of the event’s size.
- A noisy short-window return times a large market value is a noisy
  dollar figure. Kogan et al. (2017) separate the part of each event’s
  return caused by the event from unrelated news on the same days (a
  signal-extraction step) before multiplying, so that one large,
  volatile firm does not dominate the aggregate.
- For mergers, combined acquirer-plus-target dollar gains measure
  synergy (Bradley, Desai and Kim 1988).

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns the
total and mean per group in the standard
`term`/`estimate`/`std.error`/`p.value` (broom) shape, so table packages
format it directly. With causalverse, one column per group, in a given
journal’s style:

``` r

tab <- tidy(val_real)
causalverse::journal_table(split(tab, tab$group),
  journal = "jfe",
  title = "Shareholder wealth effects of earnings news"
)
```

## 9. Heterogeneity: which firms react more?

### 9.1 Cross-sectional regressions

Regress each event’s CAR on firm and event characteristics. The slope on
SUE is the **earnings response coefficient** (simulated: 0.015). Each
column changes only the inference:

``` r

m1 <- es_cross_section(fit, car ~ sue, window = c(0, 1))
m2 <- es_cross_section(fit, car ~ sue * I(size < 6) + log(btm), window = c(0, 1))
m3 <- es_cross_section(fit, car ~ sue * I(size < 6) + log(btm),
  window = c(0, 1),
  weights = "wls"
)
m4 <- es_cross_section(fit, car ~ sue * I(size < 6) + log(btm),
  window = c(0, 1),
  se = "cluster", cluster = "date"
)
m5 <- es_cross_section(fit, car ~ sue * I(size < 6) + log(btm),
  window = c(0, 1),
  se = "cluster", cluster = c("date", "industry")
)
m6 <- es_cross_section(fit, car ~ sue * I(size < 6) + log(btm),
  window = c(0, 1),
  portfolio = TRUE
)
es_table(list(
  "(1) OLS" = m1, "(2) OLS" = m2, "(3) WLS" = m3,
  "(4) Date cluster" = m4, "(5) Two-way" = m5,
  "(6) Sefcik-Thompson" = m6
), stat = "std_error")
#>  Term                (1) OLS  (2) OLS  (3) WLS  (4) Date cluster (5) Two-way
#>  (Intercept)         0.001    0.000    -0.001   0.000            0.000      
#>                      (0.003)  (0.004)  (0.003)  (0.004)          (0.003)    
#>  sue                 0.015*** 0.013*** 0.016*** 0.013***         0.013**    
#>                      (0.003)  (0.003)  (0.002)  (0.003)          (0.004)    
#>  I(size < 6)TRUE              -0.003   0.001    -0.003           -0.003     
#>                               (0.007)  (0.005)  (0.006)          (0.007)    
#>  log(btm)                     -0.002   -0.002   -0.002           -0.002     
#>                               (0.005)  (0.004)  (0.006)          (0.002)    
#>  sue:I(size < 6)TRUE          0.009    0.004    0.009            0.009      
#>                               (0.006)  (0.005)  (0.006)          (0.005)    
#>  N                   200      200      200      200              200        
#>  R-squared           0.148    0.157    0.230    0.157            0.157      
#>  (6) Sefcik-Thompson
#>  0.000              
#>  (0.003)            
#>  0.013***           
#>  (0.002)            
#>  -0.003             
#>  (0.006)            
#>  -0.002             
#>  (0.004)            
#>  0.009              
#>  (0.005)            
#>  200                
#>  0.157              
#> Dependent variable: CAR. Values in parentheses: standard errors. Standard errors: HC3, cluster, portfolio. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

- **OLS with HC3** (the default) handles heteroskedasticity: CARs of
  volatile stocks are noisier (White 1980). HC3 keeps its size with few
  events (MacKinnon and White 1985; Long and Ervin 2000); `se = "HC1"`
  matches Stata’s `robust` but over-rejects in small samples.
- **WLS** weights each CAR by the inverse of its estimation-window
  variance, which is efficient (Karafiath 1994) but changes which firms
  the estimate speaks for.
- **Clustering** by event date, industry or both (Petersen 2009;
  Cameron, Gelbach and Miller 2011) handles shared shocks. Six
  industries are too few clusters to rely on.
- **Sefcik-Thompson** (1986) portfolios take each coefficient’s variance
  from the estimation-window returns of a portfolio of event firms,
  which is robust to heavy event clustering.

None of these choices helps when the event is itself a decision, such as
a dividend change, a buyback or a merger. Slopes on characteristics that
also drive the decision are then biased, whatever the standard errors
(Prabhala 1997). Section 11.6 shows why and how to correct them.

The scatter behind column (2): two-day CARs rise with SUE, more steeply
for small firms.

``` r

ggplot(m2$data, aes(sue, car, colour = ifelse(size < 6, "Small (size < 6)", "Large"))) +
  geom_hline(yintercept = 0, colour = "grey60") +
  geom_point(alpha = 0.5) +
  geom_smooth(method = "lm", formula = y ~ x, se = FALSE) +
  labs(x = "Standardised unexpected earnings (SUE)", y = "CAR(0, 1)", colour = NULL) +
  theme_minimal() +
  theme(legend.position = "bottom")
```

Columns (2), (4), (5) and (6) share one estimate and differ only in its
interval; WLS moves the estimate itself. A coefficient plot shows this
at a glance
([`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws one regression;
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) stacks
several):

``` r

specs <- list(
  "(2) OLS" = m2, "(3) WLS" = m3, "(4) Date cluster" = m4,
  "(5) Two-way" = m5, "(6) Sefcik-Thompson" = m6
)
coefs <- do.call(rbind, lapply(names(specs), function(s) cbind(spec = s, tidy(specs[[s]], conf.int = TRUE))))
coefs <- coefs[coefs$term %in% c("sue", "sue:I(size < 6)TRUE"), ]
coefs$spec <- factor(coefs$spec, levels = rev(names(specs)))
ggplot(coefs, aes(estimate, spec)) +
  geom_vline(xintercept = 0, linetype = "dashed", colour = "grey40") +
  geom_pointrange(aes(xmin = conf.low, xmax = conf.high), colour = "#4C72B0") +
  facet_wrap(~term, scales = "free_x") +
  labs(x = "Coefficient with 95% interval", y = NULL) +
  theme_minimal()
```

### 9.2 Sample splits

[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md)
tests each group and the difference between groups: Welch’s t on means,
the Wilcoxon rank-sum test and, across all groups, Kruskal-Wallis.
Numeric variables are cut into quantile groups (`Q1` is the lowest).
Splitting the good-news events by size terciles:

``` r

by_size <- es_split(fit_good,
  by = "size", groups = 3, test = c("t", "bmp"),
  window = list(c(0, 1))
)
by_size
#> <es_split> CAR by `size`: Q1 (35), Q2 (34), Q3 (34)
#>  Group Window N  CAAR (%) Median (%) % positive t       BMP t  
#>  Q1    (0,1)  35 1.28     1.86       71.4       2.10**  2.52** 
#>  Q2    (0,1)  34 1.95     2.14       64.7       2.89*** 2.72** 
#>  Q3    (0,1)  34 1.58     1.59       73.5       3.01*** 3.34***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided). 
#> Difference tests:
#>  window comparison difference welch_t p     wilcoxon_p kruskal_p welch_anova_p
#>  (0,1)  Q3 - Q1    0.0031     0.38    0.704 0.732      0.786     0.764
autoplot(by_size)
```

**CAAR by size**  

Report N, mean and median CAR and the share positive per group, with a
parametric and a rank-based difference test.

## 10. Mechanisms: why do prices react?

Heterogeneity says who reacts; mechanisms say why. Event studies have
four standard ways to probe the channel.

### 10.1 Timing: leakage and drift

If information leaks before the announcement, the CAR before day 0 is
positive for good news. If the market under-reacts, the CAR keeps
drifting after day 1 (post-earnings-announcement drift; Bernard and
Thomas 1989). Test pre- and post-event windows separately, rather than
inside one wide window:

``` r

es_table(es_test(fit_good,
  test = c("t", "bmp"),
  window = list(c(-20, -2), c(-10, -2), c(0, 1), c(2, 10), c(2, 20))
))
#>  Window   N   CAAR (%) Median (%) % positive t       BMP t  
#>  (-20,-2) 103 0.919    0.705      51.5       1.09    0.64   
#>  (-10,-2) 103 0.450    -0.452     46.6       0.74    0.39   
#>  (0,1)    103 1.601    1.855      69.9       4.60*** 4.95***
#>  (2,10)   103 0.271    0.358      54.4       0.50    0.55   
#>  (2,20)   103 1.036    0.904      58.3       1.34    1.26   
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Neither leakage nor drift appears, as simulated: the market absorbs the
news within two days.

A negative CAR before bad news need not be leakage either. When firms
can delay bad news, the market reads silence as bad news and the price
drifts down until the firm speaks (Back, Carlin, Kazempour and Xie
2026). Section 11.7 shows how to tell the two apart.

**How fast, and for how long?**
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md)
reads the speed of adjustment off the CAAR path. It reports the share of
the reaction that arrives after the first two days (the delayed response
ratio of DellaVigna and Pollet 2009), the half-life of a
partial-adjustment curve (Amihud and Mendelson 1987), and the last day
whose AAR lies outside a sup-t band. The band controls the familywise
error rate, so that day is a lower confidence bound on how long the
effect lasts. With mixed good and bad news, pass the surprise through
`surprise =` so the two do not cancel.

``` r

adj <- es_adjustment(fit_good, window = c(0, 20), n_boot = 499, seed = 1)
adj
#> <es_adjustment> Market model, window (0,20), 103 events (103 events), response = CAAR
#>   Total 0.02637 (t = 3.23); first 2 periods 0.01601, delayed ratio 0.393 [-0.254, 0.681]
#>   Partial adjustment: theta 0.600 [0.14, 0.931], half-life 1.36 periods [0.353, 9.64]
#>   50% of the response by period 1 [0, 5]
#>   90% of the response by period 17 [1, 20]
#>   Effect lasts at least through period 1 (95% sup-t band)
#>   Window chosen on half the events: (0,5); on the other half 0.01733 (t = 2.39, p = 0.021)
autoplot(adj)
```

**Cumulative response and partial adjustment fit**  
Dashed: fitted A(1 - theta^k). Band: pointwise interval

### 10.2 Information versus disagreement: volume and volatility

Prices respond to the *average* revision in beliefs; trading volume and
volatility respond to *any* revision, including disagreement among
investors (Beaver 1968; Kim and Verrecchia 1991). An announcement that
moves volume but not prices still carried information.

**Abnormal volume.** Daily volume is skewed, so the standard measure is
log turnover $`v_{it} = \log(TO_{it} + 0.000255)`$, with normal volume
from the estimation window (Ajinkya and Jain 1989; Campbell and Wasley
1996). `model = "market"` removes market-wide volume waves:

``` r

av_mean <- es_volume(d, model = "mean")
av_mkt <- es_volume(d, model = "market")
es_table(
  es_compare(list(Mean = av_mean, Market = av_mkt),
    test = c("t", "bmp", "corrado"),
    windows = list(c(0, 0), c(0, 1), c(-20, -2), c(2, 20))
  ),
  percent = FALSE
)
#>  Model  Window   N   CAAR   Median % positive t        BMP t    Corrado z
#>  Mean   (0,0)    200 0.596  0.598  90.0       18.83*** 18.95*** 9.95***  
#>  Mean   (0,1)    200 1.105  1.130  96.0       25.66*** 25.77*** 13.44*** 
#>  Mean   (-20,-2) 200 -0.043 -0.101 47.0       -0.38    -0.49    -0.64    
#>  Mean   (2,20)   200 0.085  -0.090 48.5       0.64     0.69     0.32     
#>  Market (0,0)    200 0.589  0.572  92.5       20.06*** 20.20*** 10.15*** 
#>  Market (0,1)    200 1.096  1.061  97.0       27.35*** 27.42*** 13.67*** 
#>  Market (-20,-2) 200 -0.088 -0.147 43.5       -0.82    -0.95    -0.87    
#>  Market (2,20)   200 0.017  -0.246 46.0       0.14     0.12     -0.18    
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

The two-day “CAAR” is cumulative abnormal *log* turnover, about 1.2 here
(0.6 a day): turnover runs about $`e^{0.6} - 1 \approx 80\%`$ above
normal.

``` r

autoplot(av_mkt)
```

**Cumulative average abnormal return**  
Market model (log turnover); N = 200; 95% pointwise confidence band

**Abnormal volatility.**
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md)
reports three measures: Beaver’s $`U_{it} = SAR_{it}^2`$ (mean about 1
with no effect; Beaver 1968; Landsman and Maydew 2002), the variance
ratio per event with an F test, and the cross-sectional variance of
standardised CARs (the event-induced variance BMP corrects for).

``` r

vol <- es_volatility(fit, window = c(0, 1))
vol
#> <es_volatility> Market model, window (0,1), 200 events
#>   Variance ratio (event / estimation): mean 1.23, median 0.49; 8% of events significant at 5%
#>   Abnormal Beaver U over the window: 0.545 (t = 5.09, p = <0.001)
#>   Cross-sectional variance of SCAR (BMP variance ratio): 1.88
```

``` r

autoplot(vol)
```

**Abnormal volatility around the event**  
Dashed line: expected value with no volatility effect

Return variance rises around the announcement, partly the simulated 1.5x
and partly the spread between good- and bad-news reactions. This is why
section 6 prefers `bmp`, `t` and rank tests to `patell` here.

### 10.3 Channel tests

A mechanism makes a prediction about *where* the effect should be
larger. If the reaction reflects how much new information the
announcement carries, it should be stronger where the information
environment is poorer (small firms, few analysts, little media
coverage). The test is an interaction between the treatment intensity
(SUE) and a proxy for the channel, with inference that respects
clustering:

``` r

fit$events$small <- fit$events$size < 6
ch <- es_cross_section(fit, car ~ sue * small,
  window = c(0, 1),
  se = "cluster", cluster = "date"
)
ch
#> <es_cross_section> CAR(0,1) on 200 events: OLS, cluster standard errors (by date)
#>  term          estimate std_error t     p_value sig
#>  (Intercept)   0.00125  0.00301   0.42  0.678      
#>  sue           0.01335  0.00305   4.37  <0.001  ***
#>  smallTRUE     -0.00259 0.00629   -0.41 0.681      
#>  sue:smallTRUE 0.00886  0.00557   1.59  0.113      
#>   R-squared 0.156, adjusted 0.143; largest VIF 1.2 (sue:smallTRUE)
```

``` r

autoplot(ch)
```

**Cross-sectional regression of CAR(0,1)**  
N = 200; OLS, cluster standard errors; 95% confidence intervals

The interaction `sue:smallTRUE` is the difference in response
coefficients (simulated: 0.0045). Here it has the right sign but is
imprecise: 200 events cannot pin down a modest difference in slopes. A
paper would report this as suggestive and show the power calculation
(section 12.6). Good channel tests use a proxy measured **before** the
event, predict a sign in advance, and show that a placebo channel (a
characteristic the mechanism says should not matter, here
book-to-market) has no effect.

### 10.4 Placebo outcomes and placebo events

If the mechanism is right, outcomes it should not affect do not move,
and random dates for the same firms show no effect. Section 12.4 runs
placebo event dates; section 11 uses placebo firms for inference.

### 10.5 Liquidity, flows and other outcomes

Returns answer *whether* news mattered. Other outcomes tell you *how*
the market handled it. Spreads and price impact show adverse selection
(Lee, Mucklow and Ready 1993). Order imbalance and investor-group flows
show who traded. Implied volatility shows what was expected. Analyst
revisions show how the information environment changed.
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md)
runs the same windows, tests and plots on any firm-day outcome. The
transform does most of the work, because these outcomes are skewed
(`"log"`), signed (`"asinh"`) or persistent (`"diff"`).

Suppose spreads widen by a quarter on the announcement days:

``` r

set.seed(7)
returns$spread <- exp(log(0.004) + rnorm(nrow(returns), 0, 0.15))
hit <- d$panel[d$panel$event_time %in% 0:1, c("firm", "date")]
on <- paste(returns$firm, returns$date) %in% paste(hit$firm, hit$date)
returns$spread[on] <- returns$spread[on] * 1.25
sp <- es_outcome(d, "spread", data = returns, transform = "log", model = "market")
es_test(sp, test = c("t", "corrado"), window = list(c(0, 1), c(2, 10)))
#> # A tibble: 4 × 16
#>   test    window     n estimate statistic  p_value stars label           measure
#>   <chr>   <chr>  <int>    <dbl>     <dbl>    <dbl> <chr> <chr>           <chr>  
#> 1 t       (0,1)    200   0.434      26.2  1.60e-66 "***" Cross-sectiona… car    
#> 2 corrado (0,1)    200   0.434      13.4  5.14e-41 "***" Corrado rank    car    
#> 3 t       (2,10)   200  -0.0467     -1.52 1.31e- 1 ""    Cross-sectiona… car    
#> 4 corrado (2,10)   200  -0.0467     -1.13 2.59e- 1 ""    Corrado rank    car    
#> # ℹ 7 more variables: window_start <int>, window_end <int>, df <dbl>,
#> #   distribution <chr>, alternative <chr>, median <dbl>, pct_positive <dbl>
```

The two-day estimate is the cumulative abnormal log spread, about
$`2 \log 1.25 \approx 0.45`$, and there is no effect afterwards. Real
spreads come from the builders below. Each returns one row per firm and
day, ready for
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md):

| Outcome | Builder | Transform, model |
|:---|:---|:---|
| Quoted, Corwin-Schultz, Abdi-Ranaldo and Roll spreads, Amihud, zero returns | [`es_liquidity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_liquidity.md) (daily data) | `"log"`, `"mean"` or `"market"` |
| Effective and realized spreads, price impact, depth, order imbalance, retail imbalance, Kyle’s lambda | [`es_microstructure()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_microstructure.md) (trades and quotes) | spreads `"log"`; imbalances `"none"` |
| Probability of informed trading, pre versus post | `es_pin(by = )` | compare periods |
| Foreign, insider or institutional net buying; fund flows | [`es_flows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_flows.md) | `"none"` or `"asinh"`, `"mean"` |
| Analyst coverage, dispersion, revisions | [`es_consensus()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_consensus.md) | counts `"log"` with `constant = 1` |
| Implied volatility, expected announcement move | your IV column; [`es_implied_move()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_implied_move.md) | `"log"` |
| CDS and yield spreads | [`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md) or `transform = "diff"` | `"market_adjusted"` on an index |
| Bond returns against rating-maturity portfolios | [`es_bond_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bond_returns.md) | `"zero"` on `abnormal` |

Three designs do not fit the firm-day mold. **Accounting performance**
(ROA, margins, investment) is annual or quarterly, persistent and
mean-reverting.
[`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md)
compares each firm with controls matched on pre-event performance and
industry and tests medians (Barber and Lyon 1996). **Related firms**
(rivals, suppliers, customers) are tested as one portfolio per event
built by
[`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md),
which keeps their common shocks out of the test statistics (Lang and
Stulz 1992). **Market-wide events** (central bank meetings, macro
releases) leave no unaffected firms to compare with.
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md)
regresses index returns or yield changes on event-day dummies and, given
news surprises, on the surprise (Savor and Wilson 2013; Kuttner 2001).

## 11. Identification: wrong factor models and chosen events

### 11.1 The problem

Goldsmith-Pinkham and Lyu (2025) show that factor-model abnormal returns
are biased when an omitted factor (i) moves on event dates and (ii) is
loaded on differently by treated firms. The bias grows with the factor’s
move, compounds over long windows, and does **not** shrink with more
events when event timing or the choice of treated firms is related to
the omitted factor (industry waves, crisis days, macro announcements).
Their remedy is to build the counterfactual from the realised returns of
**control firms**:

| eventstudyfin | estimator | counterfactual for firm $`i`$ on day $`t`$ |
|----|----|----|
| `"market"`, `"ff3"`, … | factor-model abnormal return | $`\hat\alpha_i + \hat\beta_i' F_t`$ |
| `"control"` | difference in means | mean return of the controls |
| `"did"` | difference in differences | controls’ mean + pre-event gap $`\hat\alpha_i`$ |
| `"synth"` | synthetic control | $`\sum_j w_j R_{jt}`$, $`w_j \ge 0`$, no intercept, no adding up |
| `"sdid"` | synthetic DiD (Arkhangelsky et al. 2021) | simplex weights + intercept, ridge, time weights |
| `"gsynth"` | generalized synthetic control (Xu 2017) | $`\hat\alpha_i + \hat\lambda_i' \hat F_t`$, $`\hat F`$ from PCA of controls |
| [`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md) | cohort ATT path $`\theta_k = \sum_s (N_s/N) \tau(s, s+k)`$ | any of the above |

A firm is a **clean control** for an event if it has no event of its own
from the start of the estimation window to the end of the event window
and a return on every one of those days. Control-firm models therefore
need the whole universe (or an industry, or a matched sample) in
`returns`, not only event firms. Restrict the pool, or give each event
its own matched set, with `controls = data.frame(event_id, firm)`.

### 11.2 A market where factor models fail

[`es_simulate_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate_panel.md)
draws firms that load on the market, SMB, HML **and two latent factors
the analyst never sees**. Firms with high loadings on the first latent
factor are more likely to be treated, and on the event date that factor
moves by two standard deviations. The true effect is 3% on day 0.

``` r

psim <- es_simulate_panel(
  n_firms = 300, share_treated = 0.1, effect = 0.03,
  selection = "loading", factor_shock = 2, seed = 7
)
d_panel <- es_data(psim$returns, psim$events,
  market = "mkt", rf = "rf",
  factors = c(smb = "smb", hml = "hml"),
  event_window = c(-5, 10), quiet = TRUE
)
causal_models <- c("market", "ff3", "control", "did", "synth", "sdid", "gsynth")
est <- do.call(rbind, lapply(causal_models, function(m) {
  tt <- es_test(es_fit(d_panel, m, quiet = TRUE), test = "t", window = c(0, 0))
  data.frame(
    model = m, estimate = tt$estimate, bias = tt$estimate - 0.03,
    t = tt$statistic
  )
}))
est
#>     model   estimate          bias         t
#> 1  market 0.05647141  0.0264714108 13.483926
#> 2     ff3 0.05669108  0.0266910807 13.612963
#> 3 control 0.05758675  0.0275867532 14.144693
#> 4     did 0.05860335  0.0286033497 13.868735
#> 5   synth 0.02966029 -0.0003397054  8.532883
#> 6    sdid 0.04028232  0.0102823202 10.174806
#> 7  gsynth 0.02897189 -0.0010281146  7.473379
```

``` r

est$model <- factor(est$model, levels = rev(causal_models))
ggplot(est, aes(estimate, model)) +
  geom_vline(xintercept = 0.03, colour = "#C44E52", linewidth = 0.9) +
  geom_pointrange(aes(
    xmin = estimate - 1.96 * estimate / t,
    xmax = estimate + 1.96 * estimate / t
  ), colour = "#4C72B0") +
  labs(x = "Day-0 estimate with 95% t interval (red: true effect)", y = NULL) +
  theme_minimal()
```

The factor models and plain control comparisons absorb the latent
factor’s move into the “abnormal” return and overstate the effect. The
synthetic control and generalized synthetic control pick controls (or
factors) that share the treated firms’ exposure and land near the truth.
Every t statistic is large: a significance test answers “is the abnormal
return non-zero?”, not “is the model right?”. Synthetic DiD sits in
between, because its simplex weights cannot scale up to treated firms
whose latent loadings exceed most controls’.

### 11.3 ATT with placebo inference

[`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md)
groups treated firms by event date into cohorts, forms one portfolio per
cohort, fits the model once per cohort and averages across cohorts.
Placebo inference assigns each event date to untreated firms, re-runs
the whole estimator, and uses the spread of placebo estimates as the
standard error (Arkhangelsky et al. 2021, Algorithm 4).

``` r

att <- es_att(d_panel, model = "synth", window = c(0, 5), n_placebo = 50, seed = 1)
att
#> <es_att> Synthetic control (w >= 0), cohort level: 30 events in 1 cohort
#>   CATT(0,5) = 0.02480 (SE 0.01107, p = 0.0251; 95% CI 0.00310 to 0.04650)
#>   Inference: placebo (50 draws, placebo p = 0.040)
#>   Next: tidy(att), tidy(att, "path"), autoplot(att)
autoplot(att)
```

**Synthetic control (w \>= 0) (cohort level)**  
placebo inference

With several event dates, `inference = "cluster"` clusters by event date
instead, and `test = "cluster"` does the same for any model in
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md):

``` r

psim3 <- es_simulate_panel(n_firms = 300, n_cohorts = 4, seed = 11)
d_panel3 <- es_data(psim3$returns, psim3$events,
  market = "mkt",
  event_window = c(-5, 10), quiet = TRUE
)
es_test(es_fit(d_panel3, "gsynth", quiet = TRUE),
  test = c("t", "cluster"),
  window = c(0, 0)
)
#> # A tibble: 2 × 16
#>   test    window     n estimate statistic  p_value stars label           measure
#>   <chr>   <chr>  <int>    <dbl>     <dbl>    <dbl> <chr> <chr>           <chr>  
#> 1 t       (0,0)     30   0.0309      9.31 3.23e-10 ***   Cross-sectiona… car    
#> 2 cluster (0,0)     30   0.0309     14.0  7.91e- 4 ***   Event-date clu… car    
#> # ℹ 7 more variables: window_start <int>, window_end <int>, df <dbl>,
#> #   distribution <chr>, alternative <chr>, median <dbl>, pct_positive <dbl>
```

Placebo and clustered inference both need many treated firms or event
dates. With one event date, or one firm,
[`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md)
gives an exact test (Chernozhukov, Wuthrich and Zhu 2021): it refits the
control model with the hypothesised effect removed from the event days
and compares the event-day residuals with their values under every
cyclic shift in time. Inverting the test over a grid of effects gives a
confidence interval. Here the 30 treated firms share one event date and
form one portfolio:

``` r

conf <- do.call(rbind, lapply(c("synth", "did"), function(m) {
  theta <- seq(-0.02, 0.12, by = 0.005)
  cbind(model = m, es_conformal(d_panel, model = m, window = c(0, 0), theta = theta)$tests)
}))
conf[, c("model", "estimate", "p_value", "conf_low", "conf_high")]
#>   model   estimate     p_value conf_low conf_high
#> 1 synth 0.02562876 0.004149378     0.02     0.035
#> 2   did 0.05860335 0.004149378     0.03     0.085
```

Both reject a zero effect. The synthetic control’s interval sits around
the true 3%, while difference in differences, which ignores the latent
factor, estimates about twice the truth and its interval barely reaches
it. The test is exact for whatever counterfactual the model gives, so a
biased model gives an exact test of the wrong null. It also assumes the
residuals are exchangeable over time, so an event that only raises
volatility can reject too. `autoplot(x, "residuals")` helps check.

### 11.4 Monte Carlo: bias, RMSE and coverage

`causal_sim_results` holds 50 replications of 500 firms in two
scenarios: **misspecified** (selection on the latent loading and a
two-standard- deviation latent move on the event date) and **well
specified** (random treatment, no latent move). Regenerate it with
`data-raw/causal_sim.R`, or run
[`es_causal_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_causal_sim.md)
with your own settings.

``` r

res <- causal_sim_results
res$model <- factor(res$model, levels = causal_models)
res[
  order(res$scenario, res$inference, res$model),
  c("scenario", "inference", "model", "bias", "rmse", "coverage")
]
#> # A tibble: 28 × 6
#>    scenario     inference model        bias    rmse coverage
#>    <chr>        <chr>     <fct>       <dbl>   <dbl>    <dbl>
#>  1 misspecified placebo   market   0.0244   0.0248      0   
#>  2 misspecified placebo   ff3      0.0241   0.0245      0   
#>  3 misspecified placebo   control  0.0268   0.0271      0   
#>  4 misspecified placebo   did      0.0269   0.0272      0   
#>  5 misspecified placebo   synth    0.000650 0.00441     0.84
#>  6 misspecified placebo   sdid     0.00614  0.00727     0.46
#>  7 misspecified placebo   gsynth  -0.000337 0.00338     0.94
#>  8 misspecified t         market   0.0236   0.0239      0   
#>  9 misspecified t         ff3      0.0236   0.0239      0   
#> 10 misspecified t         control  0.0269   0.0272      0   
#> # ℹ 18 more rows
```

``` r

ggplot(res[res$inference == "placebo", ], aes(model, bias, fill = scenario)) +
  geom_col(position = "dodge") +
  geom_hline(yintercept = 0) +
  labs(x = NULL, y = "Bias of the day-0 ATT (true effect 0.03)", fill = NULL) +
  theme_minimal() +
  theme(legend.position = "bottom")
```

When the factor model is right, every estimator is nearly unbiased. When
it is wrong, only the synthetic and generalized synthetic controls
remove most of the bias. Per-event t intervals under-cover when all
events share one date, because the cross-section is not a sample of
independent observations; placebo intervals do better, but no standard
error repairs a biased point estimate.

### 11.5 Buy-and-hold returns are hard to interpret causally

A single stock is far more volatile than a diversified index, so its
compounded return differs from the index’s even with no effect at all
(Goldsmith-Pinkham and Lyu 2025, Lemma 1). With no effect and a one-year
window:

``` r

nul <- es_simulate_panel(
  n_firms = 200, effect = 0, selection = "random",
  factor_shock = 0, post_days = 260, seed = 5
)
d_nul <- es_data(nul$returns, nul$events,
  market = "mkt",
  event_window = c(-5, 250), quiet = TRUE
)
f_nul <- es_fit(d_nul, "market")
bh <- es_bhar(f_nul, window = c(0, 250), benchmark = "market")
ca <- es_car(f_nul, window = c(0, 250))
data.frame(
  measure = c("BHAR vs market", "CAR (market model)"),
  mean = c(mean(bh$bhar), mean(ca$car)),
  median = c(median(bh$bhar), median(ca$car)),
  skewness = c(mean(scale(bh$bhar)^3), mean(scale(ca$car)^3))
)
#>              measure         mean     median  skewness
#> 1     BHAR vs market -0.008227911 -0.1392017 1.1027099
#> 2 CAR (market model) -0.006978466 -0.1520011 0.5861052
```

``` r

ggplot(
  rbind(
    data.frame(measure = "BHAR vs market", value = bh$bhar),
    data.frame(measure = "CAR (market model)", value = ca$car)
  ),
  aes(value, fill = measure)
) +
  geom_density(alpha = 0.5, colour = NA) +
  geom_vline(xintercept = 0, linetype = "dashed", colour = "grey40") +
  scale_fill_manual(values = c("#C44E52", "#4C72B0")) +
  labs(x = "One-year abnormal return, no true effect", y = "Density", fill = NULL) +
  theme_minimal() +
  theme(legend.position = "bottom")
```

### 11.6 Firms that choose whether to announce

Dividend changes, buybacks, equity issues and mergers happen because
managers choose them, often on information the market does not have. The
price then reacts to what the choice reveals. Prabhala (1997) shows that
the average reaction and its tests (sections 6 and 7) stay valid: they
measure how much the firms that chose to announce gained. The
cross-sectional regressions of section 9 do not. If firm $`i`$ announces
when $`W_i'\delta + \eta_i > 0`$, with $`\eta_i`$ news only the manager
knows, then

``` math
E[CAR_i \mid \text{announce}, X_i] = X_i'\gamma + \pi\,\lambda(W_i'\delta),
```

where $`\lambda`$ is the inverse Mills ratio and $`\pi`$ the part of the
reaction that comes from the private news. A regression of CARs on
$`X_i`$ leaves $`\lambda`$ out, and $`\lambda`$ moves with $`X_i`$
whenever $`X_i`$ also drives the decision. The conditional models of
Acharya (1988, 1993) and Eckbo, Maksimovic and Williams (1990), and the
two-step estimator of Heckman (1979), put it back. Li and Prabhala
(2007) survey them.

These models need two things an event study does not usually collect.
The first is the firm-periods in which the firm could have announced and
did not. The second is at least one variable that moves the decision but
not the reaction, the exclusion restriction. Without one, $`\lambda`$ is
identified only by the curvature of the probit, it is nearly collinear
with $`X_i`$, and the estimates fall apart (Lennox, Francis and Wang
2012). Matching announcers to non-announcers on observables (MatchIt,
WeightIt) does not help, because the bias comes from the news the
observables leave out.

Here 1,500 firm-years could raise the dividend. A firm raises it when
free cash flow (`fcf`), a variable `z` and its private news are high
enough. The two-day reaction rises by 1 percentage point per standard
deviation of `fcf` and also reflects the private news. By construction
`z` moves the decision only. In real data that exclusion has to be
argued, not assumed.

``` r

set.seed(31)
n_fy <- 1500
fy <- data.frame(id = seq_len(n_fy), fcf = round(rnorm(n_fy), 2), z = round(rnorm(n_fy), 2))
eta <- rnorm(n_fy) # private news, seen by the market only through the decision
fy$raise <- 0.6 * fy$fcf + 0.8 * fy$z + eta > 0.6
reaction <- 0.002 + 0.01 * fy$fcf + 0.015 * eta
dsim <- es_simulate(
  n_events = sum(fy$raise), abnormal = reaction[fy$raise],
  abnormal_window = c(0, 1), seed = 32
)
raises <- cbind(dsim$events[c("firm", "event_date")], fy[fy$raise, c("id", "fcf")])
fit_div <- es_fit(es_data(dsim$returns, raises, market = "mkt", quiet = TRUE), quiet = TRUE)
es_table(es_test(fit_div, test = c("t", "bmp"), window = c(0, 1)))
#>  Window N   CAAR (%) Median (%) % positive t        BMP t   
#>  (0,1)  493 1.734    1.707      71.6       11.74*** 12.76***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

A third of the firm-years raise the dividend, and their average reaction
is large and significant. That answer is correct for the question it
asks. The slope on `fcf` is not.
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
keeps every column of the event table, so the CARs merge back onto the
firm-year panel by `id`, and sampleSelection (Toomet and Henningsen
2008) estimates the conditional model:

``` r

ols_div <- es_cross_section(fit_div, car ~ fcf, window = c(0, 1))
cars <- es_car(fit_div, window = c(0, 1))
fy$car <- cars$car[match(fy$id, cars$id)] # NA in years without a raise
heck_z <- sampleSelection::selection(raise ~ fcf + z, car ~ fcf, data = fy, method = "2step")
heck_0 <- sampleSelection::selection(raise ~ fcf, car ~ fcf, data = fy, method = "2step")
fcf_slope <- function(h) {
  c(coef(h, part = "outcome")["fcf"], sqrt(diag(vcov(h, part = "outcome")))["fcf"])
}
round(rbind(
  "OLS on the raisers" = unlist(ols_div$coef[2, c("estimate", "std_error")]),
  "Heckman, z excluded" = fcf_slope(heck_z),
  "Heckman, no exclusion" = fcf_slope(heck_0)
), 4)
#>                       estimate std_error
#> OLS on the raisers      0.0064    0.0015
#> Heckman, z excluded     0.0106    0.0019
#> Heckman, no exclusion   0.0094    0.0175
```

The regression on the raisers finds about two thirds of the true slope
of 0.01. Firms with low free cash flow raise only when their private
news is very good, so their reactions are high, which flattens the line.
The two-step estimator with `z` excluded recovers the slope. Without the
exclusion restriction its standard error is many times larger and the
estimate says nothing. One sample can mislead, so here are 100 more (the
second stage only, with the noise of a two-day CAR at 2% daily
volatility):

``` r

set.seed(5)
sel_mc <- t(replicate(100, {
  d <- data.frame(fcf = rnorm(n_fy), z = rnorm(n_fy), eta = rnorm(n_fy))
  d$raise <- 0.6 * d$fcf + 0.8 * d$z + d$eta > 0.6
  d$car <- ifelse(d$raise, 0.002 + 0.01 * d$fcf + 0.015 * d$eta + rnorm(n_fy, 0, 0.028), NA)
  ols <- lm(car ~ fcf, d)
  c(c(coef(ols)[[2]], sqrt(vcov(ols)[2, 2])), fcf_slope(sampleSelection::selection(
    raise ~ fcf + z, car ~ fcf, data = d, method = "2step"
  )))
}))
data.frame(
  estimator = c("OLS on the raisers", "Heckman, z excluded"),
  bias = round(colMeans(sel_mc[, c(1, 3)]) - 0.01, 4),
  sd = round(apply(sel_mc[, c(1, 3)], 2, sd), 4),
  coverage = colMeans(abs(sel_mc[, c(1, 3)] - 0.01) <= 1.96 * sel_mc[, c(2, 4)]),
  row.names = NULL
)
#>             estimator    bias     sd coverage
#> 1  OLS on the raisers -0.0036 0.0015     0.30
#> 2 Heckman, z excluded  0.0000 0.0018     0.93
```

The bias of OLS is about a third of the effect and its 95% intervals
cover the truth in a minority of samples. The two-step estimator is
unbiased and covers at close to the nominal rate. How large the bias is
depends on how strongly $`X_i`$ drives the decision. With a real
exclusion restriction, report the first-stage probit, the case for the
restriction and the correlation between $`\lambda`$ and $`X_i`$.
`method = "ml"` gives the maximum likelihood estimates. Without one,
describe the OLS slope as an association among the firms that chose to
announce.

### 11.7 Firms that choose when to announce

Earnings must be announced, but the firm picks the day. Givoly and
Palmon (1982), Chambers and Penman (1984) and Bagnoli, Kross and Watts
(2002) find that firms with bad news announce later than expected.
DellaVigna and Pollet (2009), deHaan, Shevlin and Thornock (2015) and
Michaely, Rubin and Vedrashko (2016) find that bad news is moved to
Fridays and after the close. Johnson and So (2018) show that a date
later than expected predicts low returns.

Back, Carlin, Kazempour and Xie (2026) work out what this does to
returns. While a firm that could announce stays silent, the market grows
more pessimistic and the price drifts down. At the announcement it
jumps, upward on average. Betas rise before the announcement, so a beta
estimated from earlier returns is too low, and part of the announcement
return is compensation for risk rather than news. The effects are
stronger when firms with correlated news all have discretion over
timing.

For an event study this means three things. A negative CAR before the
announcement can be silence rather than leakage (section 10.1). A window
around the actual date misses the news priced during the silence. And
the beta in the event window is not the beta in the estimation window.

[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
builds such a market. Here each of 300 firms has an expected
announcement date, and firms whose news (`sue`) is below -0.5 delay by 5
to 15 trading days (`delay`). While they are silent, the price moves by
the mean news of late firms and the beta rises by 0.5 (`beta_shift`). At
the announcement the price moves by the rest of the news, so the total
reaction is 1.5% per unit of SUE for every firm, as in section 3. With
real data the expected date comes from the firm’s own history, such as
the date of the same fiscal quarter a year earlier, or from a date
announced in advance.

``` r

set.seed(41)
n_ea <- 300
sue_t <- round(rnorm(n_ea), 2)
tsim <- es_simulate(
  n_events = n_ea, abnormal = 0.015 * sue_t, abnormal_window = c(0, 1),
  delay = ifelse(sue_t < -0.5, sample(5:15, n_ea, replace = TRUE), 0),
  beta_shift = 0.5, post_days = 60, seed = 42
)
timing <- transform(tsim$events, sue = sue_t)
fit_timing <- function(date) {
  d <- es_data(tsim$returns, transform(timing, event_date = timing[[date]]),
    market = "mkt", rf = "rf",
    estimation_window = c(-250, -21), event_window = c(-20, 20), quiet = TRUE
  )
  es_fit(d, quiet = TRUE)
}
f_act <- fit_timing("event_date")
f_exp <- fit_timing("expected_date")
f_act$events$timing <- ifelse(f_act$events$delay > 0, "Late", "On time")
es_table(es_split(f_act, by = "timing", test = "t", window = list(c(-20, -2), c(0, 1))))
#>  Group   Window   N   CAAR (%) Median (%) % positive t      
#>  Late    (-20,-2)  93 -1.575   -0.924     44.1       -1.76* 
#>  Late    (0,1)     93 -0.097   0.142      53.8       -0.27  
#>  On time (-20,-2) 207 1.120    0.963      53.6       1.78*  
#>  On time (0,1)    207 0.531    0.493      57.0       2.67***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Measured from the actual date, late announcers lose about 1.6% before
day 0, and their reaction on days 0 and 1 is close to zero. Read
naively, the loss is leaked bad news. Here it is the market reading the
silence. (The on-time firms’ pre-event CAR is sampling noise, since the
simulation puts nothing there.) The earnings response coefficient from
the usual window is too small, because late firms’ news is partly priced
before day 0. Measuring each reaction from the expected date to the day
after the announcement captures all of it. `as_tibble()` gives the
abnormal returns by event day, and
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
takes any table of event-level CARs:

``` r

ar_exp <- tibble::as_tibble(f_exp)
ar_exp$delay <- f_exp$events$delay[match(ar_exp$event_id, f_exp$events$event_id)]
span <- ar_exp[ar_exp$event_time >= 0 & ar_exp$event_time <= ar_exp$delay + 1, ]
car_span <- aggregate(cbind(car = ar) ~ event_id, span, sum)
car_span$sue <- f_exp$events$sue[match(car_span$event_id, f_exp$events$event_id)]
es_table(list(
  "Actual date, (0, 1)" = es_cross_section(f_act, car ~ sue, window = c(0, 1)),
  "Expected date to day +1" = es_cross_section(car_span, car ~ sue)
), stat = "std_error")
#>  Term        Actual date, (0, 1) Expected date to day +1
#>  (Intercept) 0.003*              -0.005*                
#>              (0.002)             (0.003)                
#>  sue         0.008***            0.017***               
#>              (0.002)             (0.003)                
#>  N           300                 300                    
#>  R-squared   0.079               0.128                  
#> Dependent variable: CAR. Values in parentheses: standard errors. Standard errors: HC3. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

A beta that rises during the silence shows up in a regression of daily
returns on the market with a shift on silent days, the approach of Ball
and Kothari (1991) and Patton and Verardo (2012). The abnormal-return
panel has each day’s return and market return, ready for fixest:

``` r

ar_act <- tibble::as_tibble(f_act)
ar_act$delay <- f_act$events$delay[match(ar_act$event_id, f_act$events$event_id)]
ar_act$silent <- ar_act$event_time >= -ar_act$delay & ar_act$event_time < 0
fixest::feols(ret ~ market + market:silent | event_id, ar_act, cluster = ~event_id)
#> OLS estimation, Dep. Var.: ret
#> Observations: 12,300
#> Fixed-effects: event_id: 300
#> Standard-errors: Clustered (event_id) 
#>                   Estimate Std. Error  t value   Pr(>|t|)    
#> market            1.029166   0.026494 38.84479  < 2.2e-16 ***
#> market:silentTRUE 0.403681   0.068608  5.88387 1.0732e-08 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> RMSE: 0.019751     Adj. R2: 0.215359
#>                  Within R2: 0.216539
```

The shift is near the simulated 0.5. Neither a post-event estimation
window nor
[`es_model_rolling()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)
removes it, because it lasts only as long as the silence. In this
simulation the market premium is small, so the low beta adds noise but
little bias. Back, Carlin, Kazempour and Xie (2026) show that with betas
estimated from past returns, average announcement returns can look too
large relative to market risk, and Savor and Wilson (2016) find that
firms announcing earnings carry more market risk. Report the shift next
to the CARs. When firms with correlated news have discretion, their
announcements cluster in calendar time (Acharya, DeMarzo and Kremer
2011), so use date-clustered or placebo inference (sections 6 and 11.3).

### 11.8 Practical guidance

- Put the **whole universe** in `returns`.
- Report a factor-model CAR **and** a control-firm estimate; a large gap
  is evidence the factor model misses something correlated with the
  events.
- Prefer `synth` or `gsynth` when treated firms differ from the market
  or events cluster on volatile days; `did` or `control` when treatment
  is plausibly random.
- With shared event dates, use placebo or date-clustered inference.
- With one treated firm or one event date, use
  [`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md).
- Avoid BHARs for causal claims, or benchmark them against control firms
  with skewness-robust tests.
- When firms choose whether to announce, keep the average CAR but
  estimate CAR regressions with a selection model on the firm-periods
  without an event, and state the exclusion restriction.
- When firms choose when to announce, test pre-event windows, measure
  the reaction from the expected date as well as the actual one, and
  check the beta for a shift before the announcement.

## 12. Robustness

| Referee question | Tool |
|----|----|
| Does the model, test or window matter? | [`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md) |
| Do estimation-window choices matter? | [`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md) |
| Does inference rely on normality, or ignore same-day events? | [`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md), `cluster = "date"` |
| Would random dates also “find” an effect? | [`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md) |
| Is it driven by outliers? | `es_test(winsorize = , trim = )` |
| Do the tests have size and power here? | `es_placebo(abnormal = )`, [`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md) |
| All of the above at once | [`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md) |

### 12.0 The whole battery in one call

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the study under every alternative in the table and counts the
specifications that keep the baseline’s sign and significance. Each
check below can also be run on its own with more control. A check that
fails is skipped with its reason, so the battery always finishes.

``` r

rob <- es_robustness(d_good, n_boot = 499, n_sims = 20, seed = 5, quiet = TRUE)
rob
#> <es_robustness> baseline CAAR(-1,1) = 0.0147 (market, t test, p = <0.001), 103 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      7     7/7       7/7        
#>  models     6     6/6       6/6        
#>  windows    6     6/6       6/6        
#>  estimation 9     9/9       9/9        
#>  bootstrap  2     2/2       2/2        
#>  placebo    7     7/7       7/7        
#>   Diagnostics flag `event_variance`. Tests robust to them: `t`, `cluster`, `bmp`, `kp`, `sign`, `gen_sign`, `grank`, `wilcoxon`, `skew_adj_t`, `hall` (+9 more)
#>   Minimum detectable CAR(-1,1): 0.0114 (power 80%, alpha 0.05)
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
autoplot(rob)
```

**Specification curve**  
Dashed line: baseline estimate

`tidy(rob)` returns every specification, and `es_report(rob)` writes the
full report with the battery in its robustness section. The placebo
check takes most of the time. While iterating, leave it out with
`checks = c("tests", "models", "windows", "estimation", "bootstrap", "diagnose", "mde")`.

### 12.1 Models x tests x windows

[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md)
fits several models on the **same events** (events not fitted by every
model are dropped and listed in `$events`) and runs several tests over
several windows:

``` r

cmp_good <- es_compare(d_good,
  models = c("mean", "market_adjusted", "market", "ff3"),
  test = c("t", "patell", "bmp", "kp", "corrado", "grank"),
  windows = list(c(0, 1), c(-1, 1), c(-5, 5))
)
es_table(cmp_good, test = c("t", "bmp", "corrado"))
#>  Model           Window N   CAAR (%) Median (%) % positive t       BMP t  
#>  mean            (0,1)  103 1.421    1.964      66.0       3.55*** 3.81***
#>  mean            (-1,1) 103 1.235    2.136      62.1       2.72*** 3.02***
#>  mean            (-5,5) 103 1.970    1.748      58.3       2.67*** 2.66***
#>  market_adjusted (0,1)  103 1.523    1.630      70.9       4.39*** 4.65***
#>  market_adjusted (-1,1) 103 1.410    1.537      68.0       3.49*** 3.82***
#>  market_adjusted (-5,5) 103 2.419    1.551      59.2       3.77*** 3.78***
#>  market          (0,1)  103 1.601    1.855      69.9       4.60*** 4.95***
#>  market          (-1,1) 103 1.473    1.835      68.0       3.66*** 4.02***
#>  market          (-5,5) 103 2.584    2.368      66.0       3.98*** 3.99***
#>  ff3             (0,1)  103 1.562    1.836      70.9       4.41*** 4.87***
#>  ff3             (-1,1) 103 1.440    1.959      68.9       3.53*** 3.98***
#>  ff3             (-5,5) 103 2.610    2.164      65.0       4.01*** 4.07***
#>  Corrado z
#>  4.64***  
#>  3.18***  
#>  2.35**   
#>  5.22***  
#>  3.98***  
#>  3.35***  
#>  5.50***  
#>  4.10***  
#>  3.56***  
#>  5.45***  
#>  4.14***  
#>  3.80***  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

``` r

autoplot(cmp_good)
```

**CAAR by model and window**  

Every model, test and window in one grid shows where the evidence is
fragile:

``` r

r <- tidy(cmp_good)
r$window <- factor(r$window, levels = unique(r$window))
r$evidence <- cut(r$p.value, c(0, 0.01, 0.05, 0.1, 1),
  include.lowest = TRUE,
  labels = c("p < 0.01", "p < 0.05", "p < 0.10", "not significant")
)
ggplot(r, aes(test, model, fill = evidence)) +
  geom_tile(colour = "white", show.legend = TRUE) +
  facet_wrap(~window) +
  scale_fill_manual(values = c("#2E4A7D", "#4C72B0", "#9DB4DA", "grey90"), drop = FALSE) +
  labs(x = NULL, y = NULL, fill = NULL) +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
```

Here only `kp` under the constant-mean model fails, and the rank tests
weaken under that model in the 11-day window. Models agree over short
windows and diverge as the window grows. If parametric tests reject and
rank tests do not, a handful of events may drive the mean.
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md)
also accepts a named list of fits, so any alternative choice (log
returns, another estimation window) goes in the same table:

``` r

alt <- list(
  "Baseline" = fit_good,
  "Log returns" = es_fit(es_data(returns, events[events$sue > 0, ],
    event_date = "announced", after_close = "16:00",
    market = "mkt", return_type = "log",
    estimation_window = c(-250, -21),
    event_window = c(-20, 20), quiet = TRUE
  )),
  "Excess returns" = es_fit(es_data(returns, events[events$sue > 0, ],
    event_date = "announced", after_close = "16:00",
    market = "mkt", rf = "rf", excess = TRUE,
    estimation_window = c(-250, -21),
    event_window = c(-20, 20), quiet = TRUE
  ))
)
es_table(es_compare(alt, test = c("t", "bmp"), windows = list(c(0, 1))))
#>  Model          Window N   CAAR (%) Median (%) % positive t       BMP t  
#>  Baseline       (0,1)  103 1.601    1.855      69.9       4.60*** 4.95***
#>  Log returns    (0,1)  103 1.580    1.847      69.9       4.57*** 4.90***
#>  Excess returns (0,1)  103 1.601    1.855      69.9       4.60*** 4.95***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

### 12.2 Estimation-window sensitivity

``` r

sens <- es_sensitivity(d_good,
  lengths = c(60, 120, 200), gaps = c(0, 20),
  test = c("t", "bmp"), windows = list(c(0, 1))
)
es_table(sens)
#>  Model         Window N   CAAR (%) Median (%) % positive t       BMP t  
#>  L=60, gap=0   (0,1)  103 1.692    1.805      73.8       4.86*** 5.21***
#>  L=120, gap=0  (0,1)  103 1.596    1.907      70.9       4.58*** 4.87***
#>  L=200, gap=0  (0,1)  103 1.590    1.807      69.9       4.57*** 4.87***
#>  L=60, gap=20  (0,1)  103 1.641    1.783      70.9       4.70*** 5.04***
#>  L=120, gap=20 (0,1)  103 1.609    1.859      70.9       4.62*** 4.88***
#>  L=200, gap=20 (0,1)  103 1.608    1.849      69.9       4.61*** 4.95***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

``` r

s <- tidy(sens, conf.int = TRUE)
s <- s[s$test == "t", ]
ggplot(s, aes(estimate, factor(model, levels = rev(unique(model))))) +
  geom_vline(xintercept = 0, linetype = "dashed", colour = "grey40") +
  geom_pointrange(aes(xmin = conf.low, xmax = conf.high), colour = "#4C72B0") +
  labs(x = "CAAR(0, 1) with 95% interval", y = "Estimation window") +
  theme_minimal()
```

### 12.3 Bootstrap inference

The default bootstrap-t resamples events and compares $`t`$ with the
re-centred $`t^*`$ (Efron and Tibshirani 1993). Resample whole dates
(`cluster = "date"`) when events share dates (Cameron, Gelbach and
Miller 2008).

``` r

b <- es_bootstrap(fit_good,
  window = list(c(0, 1), c(-1, 1), c(-5, 5)),
  n_boot = 999, seed = 1
)
b
#> <es_bootstrap> Bootstrap-t of the mean CAR, 999 draws, resampling events
#>  window n   clusters estimate statistic p_boot ci                
#>  (0,1)  103 103      0.01601  4.60      0.001  [0.00912, 0.02321]
#>  (-1,1) 103 103      0.01473  3.66      0.001  [0.00679, 0.02241]
#>  (-5,5) 103 103      0.02584  3.98      0.001  [0.01322, 0.03906]
es_bootstrap(fit_good, window = c(0, 1), cluster = "date", n_boot = 999, seed = 1)
#> <es_bootstrap> Bootstrap-t of the mean CAR, 999 draws, resampling dates
#>  window n   clusters estimate statistic p_boot ci                
#>  (0,1)  103 96       0.01601  4.53      0.002  [0.00844, 0.02295]
```

``` r

autoplot(b)
```

**Bootstrap distribution**  
Red line: observed value

### 12.4 Placebo event dates

Random dates for the same firms, the Brown and Warner (1985) experiment
run on **your** firms and period. With no effect, a well-sized test
rejects about 5% of the time; `empirical_p` is the share of placebo
samples at least as extreme as the real one.

``` r

pl <- es_placebo(d_good,
  n_sims = 20, abnormal = c(0, 0.01),
  test = c("t", "bmp", "corrado"), window = c(0, 1), seed = 5
)
pl
#> <es_placebo> 20 placebo samples (same firms, random dates) x 103 events, model `market`, window (0,1), alpha = 0.05
#> Rejection rates (size at AR=0, power otherwise):
#>     test  AR=0 AR=0.01
#>        t 0.050   0.850
#>      bmp 0.050   0.950
#>  corrado 0.000   0.950
#> Actual events, with empirical p-values from the placebo distribution:
#>  test    window statistic p_value empirical_p
#>  t       (0,1)  4.60      <0.001  0.048      
#>  bmp     (0,1)  4.95      <0.001  0.048      
#>  corrado (0,1)  5.50      <0.001  0.048
autoplot(pl)
```

**Size and power (Brown-Warner simulation)**  
20 replications of 103 events; dashed line = nominal size

With 20 samples, 10% is within noise of 5% (`pl$summary$mc_se`) and the
smallest possible empirical p-value is 1/21. Use several hundred in a
paper.

### 12.5 Outliers

``` r

rbind(
  cbind(treatment = "none", es_test(fit_good, test = "t", window = c(0, 1))),
  cbind(treatment = "winsorized 1%", es_test(fit_good,
    test = "t", window = c(0, 1),
    winsorize = 0.01
  )),
  cbind(treatment = "trimmed 5%", es_test(fit_good,
    test = "t", window = c(0, 1),
    trim = 0.05
  ))
)[c("treatment", "n", "estimate", "statistic", "p_value")]
#>       treatment   n   estimate statistic      p_value
#> 1          none 103 0.01601115  4.604305 1.196854e-05
#> 2 winsorized 1% 103 0.01604881  4.732319 7.165972e-06
#> 3    trimmed 5%  91 0.01618599  5.616528 2.145952e-07
```

Always report the untreated result: a finding that needs winsorizing to
appear is driven by a few events.

### 12.6 Power: how many events do you need?

[`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md)
simulates rejection rates for several sample sizes and effect sizes; use
it when planning a study, and to judge whether an insignificant
interaction (section 10.3) is evidence of no effect or of too little
data.

``` r

pw <- es_power(
  n_events = c(20, 50, 100), abnormal = c(0, 0.005, 0.01),
  n_sims = 20, test = c("t", "bmp"), seed = 3
)
pw
#> <es_power> 20 replications per cell; rejection rates (size at AR=0)
#>  n_events test  AR=0 AR=0.005 AR=0.01
#>        20    t 0.150    0.250   0.600
#>        20  bmp 0.100    0.250   0.650
#>        50    t 0.050    0.350   1.000
#>        50  bmp 0.000    0.450   1.000
#>       100    t 0.000    0.750   1.000
#>       100  bmp 0.000    0.850   1.000
autoplot(pw)
```

**Power and size by sample size**  
Dashed line: nominal size

Twenty replications per cell keep this guide fast; use 500 or more.

## 13. Long horizons: BHAR versus calendar time

Over months, small errors in expected returns compound, BHARs are skewed
and holding periods overlap in calendar time (Barber and Lyon 1997; Fama
1998; Kothari and Warner 2007). We simulate 80 events with a 10%
abnormal return spread over the following year (about 4 basis points a
day):

``` r

lsim <- es_simulate(
  n_events = 80, abnormal = 0.10, abnormal_window = c(1, 250),
  pre_days = 260, post_days = 260, seed = 4
)
d_long <- es_data(lsim$returns, lsim$events,
  market = "mkt", rf = "rf",
  factors = c(smb = "smb", hml = "hml"),
  estimation_window = c(-260, -21), event_window = c(-20, 250),
  quiet = TRUE
)
fit_long <- es_fit(d_long, "market")
```

### 13.1 Event time: BHAR

``` r

summary(es_bhar(fit_long, window = c(1, 250), benchmark = "market")$bhar)
#>      Min.   1st Qu.    Median      Mean   3rd Qu.      Max. 
#> -0.643679 -0.242847  0.001049  0.077223  0.309505  1.600550
es_test(fit_long,
  test = c("t", "skew_adj_t"), window = list(c(1, 125), c(1, 250)),
  measure = "bhar", benchmark = "market"
)[c(
  "test", "window", "estimate",
  "statistic", "p_value"
)]
#> # A tibble: 4 × 5
#>   test       window  estimate statistic p_value
#>   <chr>      <chr>      <dbl>     <dbl>   <dbl>
#> 1 t          (1,125)   0.0237     0.735  0.465 
#> 2 skew_adj_t (1,125)   0.0237     0.775  0.439 
#> 3 t          (1,250)   0.0772     1.64   0.105 
#> 4 skew_adj_t (1,250)   0.0772     1.79   0.0742
es_bootstrap(fit_long,
  window = c(1, 250), measure = "bhar", method = "skew_adj",
  benchmark = "market", n_boot = 999, seed = 1
)
#> <es_bootstrap> Skewness-adjusted bootstrap of the mean BHAR, 999 draws, resampling events
#>  window  n  clusters estimate statistic p_boot ci      
#>  (1,250) 80 80       0.07722  1.79      0.098  [NA, NA]
```

The skewness-adjusted t and its bootstrap (Lyon, Barber and Tsai 1999)
correct for the right skew of BHARs.

### 13.2 Calendar time

Each day, all firms inside their holding period form one portfolio; the
intercept of its factor regression is the average daily abnormal return,
robust to cross-correlation by construction (Jaffe 1974; Mitchell and
Stafford 2000). Report value-weighted results too (Fama 1998), and use
Newey-West errors when holding periods overlap. One regression also
holds the portfolio’s factor loadings fixed while its members change;
`loadings = "firm"` nets out each member’s own pre-event loadings
instead, the calendar-time abnormal return of Lyon, Barber and Tsai
(1999):

``` r

d_long$events$mcap <- exp(d_long$events$size) # size is log market cap here
ct <- list(
  "EW, OLS" = es_calendar_time(d_long, window = c(1, 250), model = "ff3"),
  "EW, Newey-West" = es_calendar_time(d_long,
    window = c(1, 250), model = "ff3",
    se = "HAC"
  ),
  "EW, firm loadings" = es_calendar_time(d_long,
    window = c(1, 250), model = "ff3",
    loadings = "firm"
  ),
  "VW, OLS" = es_calendar_time(d_long,
    window = c(1, 250), model = "ff3",
    weights = "mcap"
  ),
  "VW, Newey-West" = es_calendar_time(d_long,
    window = c(1, 250), model = "ff3",
    weights = "mcap", se = "HAC"
  )
)
do.call(rbind, lapply(names(ct), function(s) {
  cbind(spec = s, glance(ct[[s]])[c("alpha", "alpha_statistic", "alpha_p_value")])
}))
#>                spec        alpha alpha_statistic alpha_p_value
#> 1           EW, OLS 0.0005585684        2.167987    0.03052577
#> 2    EW, Newey-West 0.0005585684        1.904024    0.05735319
#> 3 EW, firm loadings 0.0005121427        1.999193    0.04600586
#> 4           VW, OLS 0.0006785360        1.208636    0.22724688
#> 5    VW, Newey-West 0.0006785360        1.167337    0.24350691
```

The simulated effect is 0.0004 a day. With 80 events a year-long effect
is hard to detect, which is typical. Calendar time also keeps events
without an estimation window (IPOs), because it needs no firm-level
benchmark.

The portfolio’s cumulative abnormal return (alpha plus the daily
residual) drifts at the slope alpha. The first weeks hold only a few
firms, so the path is noisiest there; `min_firms` drops such thin days.
The noise around the dashed line is why the alpha is imprecise:

``` r

autoplot(ct[["EW, OLS"]])
```

**Calendar-time portfolio**  
Fama-French three-factor, equal-weighted; daily alpha 0.00056 (t = 2.17)

Dashed: alpha x portfolio days

|  | BHAR | Calendar time |
|----|----|----|
| Measures | investor experience, compounding | average daily abnormal return |
| Skewness | severe; skew-adjusted or bootstrap tests | mild |
| Cross-correlation | ignored by event-time tests | handled by construction |
| Weighting | equal by event | equal or value; report both |
| Bad-model problem | benchmark errors compound | misspecification still biases alpha |

## 14. Reporting

### 14.1 Tables

[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
returns a data frame of formatted cells (rename or drop columns freely),
or renders it with `format = "markdown"`, `"latex"` (booktabs, for
`\input{}`) or `"gt"` (then
[`gt::gtsave()`](https://gt.rstudio.com/reference/gtsave.html) to Word,
HTML, PNG or PDF).

``` r

main <- es_test(fit_good,
  test = c("t", "bmp", "kp", "corrado", "gen_sign"),
  window = es_windows(d_good)
)
es_table(main, test = c("bmp", "corrado"), stat = "both", digits = 2)
#>  Window   N   CAAR (%) Median (%) % positive BMP t            Corrado z       
#>  (-1,1)   103 1.47     1.83       68.0       4.02*** (<0.001) 4.10*** (<0.001)
#>  (0,1)    103 1.60     1.86       69.9       4.95*** (<0.001) 5.50*** (<0.001)
#>  (0,0)    103 0.89     0.96       68.9       4.05*** (<0.001) 4.35*** (<0.001)
#>  (-5,5)   103 2.58     2.37       66.0       3.99*** (<0.001) 3.56*** (<0.001)
#>  (-10,10) 103 2.19     2.89       62.1       2.68*** (0.009)  1.84* (0.066)   
#>  (-20,20) 103 3.43     2.38       60.2       2.49** (0.015)   2.20** (0.028)  
#> N = number of events. Cells are test statistics, p-values in parentheses. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

``` r

es_table(main,
  test = c("t", "bmp", "corrado"), format = "markdown",
  caption = "Table 2. Cumulative abnormal returns, good-news announcements"
)
```

| Window   |   N | CAAR (%) | Median (%) | % positive |          t |      BMP t |  Corrado z |
|:---------|----:|---------:|-----------:|-----------:|-----------:|-----------:|-----------:|
| (-1,1)   | 103 |    1.473 |      1.835 |       68.0 | 3.66\*\*\* | 4.02\*\*\* | 4.10\*\*\* |
| (0,1)    | 103 |    1.601 |      1.855 |       69.9 | 4.60\*\*\* | 4.95\*\*\* | 5.50\*\*\* |
| (0,0)    | 103 |    0.892 |      0.960 |       68.9 | 3.92\*\*\* | 4.05\*\*\* | 4.35\*\*\* |
| (-5,5)   | 103 |    2.584 |      2.368 |       66.0 | 3.98\*\*\* | 3.99\*\*\* | 3.56\*\*\* |
| (-10,10) | 103 |    2.195 |      2.887 |       62.1 | 2.80\*\*\* | 2.68\*\*\* |     1.84\* |
| (-20,20) | 103 |    3.429 |      2.380 |       60.2 | 2.77\*\*\* |   2.49\*\* |   2.20\*\* |

Table 2. Cumulative abnormal returns, good-news announcements {.table}

N = number of events. Cells are test statistics. Stars: \* p \< 0.10,
\*\* p \< 0.05, \*\*\* p \< 0.01 (two-sided).

``` r

latex <- es_table(main,
  test = c("t", "bmp", "corrado"), format = "latex",
  caption = "Cumulative abnormal returns"
)
cat(latex, sep = "\n")
#> \begin{table}
#> 
#> \caption{\label{tab:unnamed-chunk-83}Cumulative abnormal returns}
#> \centering
#> \begin{tabular}[t]{lrrrrrrr}
#> \toprule
#> Window & N & CAAR (\%) & Median (\%) & \% positive & t & BMP t & Corrado z\\
#> \midrule
#> (-1,1) & 103 & 1.473 & 1.835 & 68.0 & 3.66*** & 4.02*** & 4.10***\\
#> (0,1) & 103 & 1.601 & 1.855 & 69.9 & 4.60*** & 4.95*** & 5.50***\\
#> (0,0) & 103 & 0.892 & 0.960 & 68.9 & 3.92*** & 4.05*** & 4.35***\\
#> (-5,5) & 103 & 2.584 & 2.368 & 66.0 & 3.98*** & 3.99*** & 3.56***\\
#> (-10,10) & 103 & 2.195 & 2.887 & 62.1 & 2.80*** & 2.68*** & 1.84*\\
#> \addlinespace
#> (-20,20) & 103 & 3.429 & 2.380 & 60.2 & 2.77*** & 2.49** & 2.20**\\
#> \bottomrule
#> \end{tabular}
#> \end{table}
#> \par\footnotesize N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

``` r

es_table(main,
  test = c("t", "bmp", "corrado"), format = "gt",
  caption = "Cumulative abnormal returns"
)
```

| Cumulative abnormal returns |  |  |  |  |  |  |  |
|----|----|----|----|----|----|----|----|
| Window | N | CAAR (%) | Median (%) | % positive | t | BMP t | Corrado z |
| (-1,1) | 103 | 1.473 | 1.835 | 68.0 | 3.66\*\*\* | 4.02\*\*\* | 4.10\*\*\* |
| (0,1) | 103 | 1.601 | 1.855 | 69.9 | 4.60\*\*\* | 4.95\*\*\* | 5.50\*\*\* |
| (0,0) | 103 | 0.892 | 0.960 | 68.9 | 3.92\*\*\* | 4.05\*\*\* | 4.35\*\*\* |
| (-5,5) | 103 | 2.584 | 2.368 | 66.0 | 3.98\*\*\* | 3.99\*\*\* | 3.56\*\*\* |
| (-10,10) | 103 | 2.195 | 2.887 | 62.1 | 2.80\*\*\* | 2.68\*\*\* | 1.84\* |
| (-20,20) | 103 | 3.429 | 2.380 | 60.2 | 2.77\*\*\* | 2.49\*\* | 2.20\*\* |
| N = number of events. Cells are test statistics. Stars: \* p \< 0.10, \*\* p \< 0.05, \*\*\* p \< 0.01 (two-sided). |  |  |  |  |  |  |  |

``` r

writeLines(es_table(main, format = "latex"), "tables/table2.tex")
gt::gtsave(es_table(main, format = "gt"), "tables/table2.docx")
```

### 14.2 Figures

[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
returns a ggplot, so the usual layers restyle it; for full control, plot
the tidy data from
[`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md).

``` r

autoplot(fit_good) +
  scale_y_continuous(labels = function(x) paste0(100 * x, "%")) +
  labs(
    title = NULL, subtitle = NULL,
    x = "Trading days relative to the announcement",
    y = "Cumulative average abnormal return"
  ) +
  theme_classic(base_size = 11)
```

``` r

ggplot(es_aar(fit_good), aes(event_time, aar)) +
  geom_col(fill = "grey60") +
  geom_errorbar(aes(ymin = conf_low, ymax = conf_high), width = 0.3) +
  labs(x = "Day", y = "AAR") +
  theme_classic()
```

``` r

autoplot(fit_good, type = "car_dist", car_window = c(0, 1))
```

**Distribution of cumulative abnormal returns**  
Market model; N = 103, mean = 0.0160, median = 0.0186

Every result object has a default figure:

| Question | Figure | Call |
|----|----|----|
| Is there an effect? | CAAR path with band; AAR bars; CAR histogram | `autoplot(fit, type = "caar")`, `"aar"`, `"car_dist"` |
|  | CAAR paths by group | `autoplot(es_split(...))` |
| How large? | cumulative dollar value, largest events first | `autoplot(es_value(...))` |
| For whom? | coefficients with intervals | `autoplot(es_cross_section(...))` |
| Why? | abnormal log turnover; Beaver’s U | `autoplot(es_volume(...))`, `autoplot(es_volatility(...))` |
| Is it causal? | ATT path with confidence band | `autoplot(es_att(...))` |
| Is it robust? | CAAR by model and window; bootstrap t; placebo rejection rates; power curves | [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) of [`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md), [`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md), [`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md), [`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md) |
| Which test? | size and power by scenario | `autoplot(es_brown_warner(...))` |
| Long horizon | calendar-time portfolio drift | `autoplot(es_calendar_time(...))` |

[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
sets no theme of its own, so
[`theme_set()`](https://ggplot2.tidyverse.org/reference/get_theme.html)
and `+ theme_*()` apply as with any ggplot, and
`ggplot(fit, aes(event_time, caar))` plots the AAR/CAAR table directly.

### 14.3 Working with other packages

Every [`tidy()`](https://generics.r-lib.org/reference/tidy.html) follows
broom (`term`, `estimate`, `std.error`, `statistic`, `p.value`, and
`conf.low`/`conf.high` with `conf.int = TRUE`), every
[`glance()`](https://generics.r-lib.org/reference/glance.html) has
`nobs`, and the regressions support
[`coef()`](https://rdrr.io/r/stats/coef.html),
[`vcov()`](https://rdrr.io/r/stats/vcov.html),
[`confint()`](https://rdrr.io/r/stats/confint.html),
[`residuals()`](https://rdrr.io/r/stats/residuals.html) and
[`augment()`](https://generics.r-lib.org/reference/augment.html). So
regression-table and inference packages work without adapters:

``` r

modelsummary::modelsummary(list("OLS" = m2, "Date cluster" = m4),
  coef_omit = "Intercept", gof_map = c("nobs", "r.squared"),
  output = "markdown"
)
#> Warning: Could not access test statistic of model parameters.
#> Warning: Could not access test statistic of model parameters.
```

|                        | OLS     | Date cluster |
|------------------------|---------|--------------|
| sue                    | 0.013   | 0.013        |
|                        | (0.003) | (0.003)      |
| I(size \< 6)TRUE       | -0.003  | -0.003       |
|                        | (0.007) | (0.006)      |
| log(btm)               | -0.002  | -0.002       |
|                        | (0.005) | (0.006)      |
| sue × I(size \< 6)TRUE | 0.009   | 0.009        |
|                        | (0.006) | (0.006)      |
| Num.Obs.               | 200     | 200          |
| R2                     | 0.157   | 0.157        |

``` r

lmtest::coeftest(m2) # same as tidy(m2): HC3 by default
#> 
#> t test of coefficients:
#> 
#>                        Estimate  Std. Error t value  Pr(>|t|)    
#> (Intercept)          0.00032762  0.00431658  0.0759    0.9396    
#> sue                  0.01334872  0.00313618  4.2564 3.226e-05 ***
#> I(size < 6)TRUE     -0.00266417  0.00652964 -0.4080    0.6837    
#> log(btm)            -0.00186560  0.00543687 -0.3431    0.7319    
#> sue:I(size < 6)TRUE  0.00864965  0.00584772  1.4791    0.1407    
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
head(augment(m2)[c("event_id", "car", ".fitted", ".resid")], 3)
#> # A tibble: 3 × 4
#>   event_id           car  .fitted .resid
#>   <chr>            <dbl>    <dbl>  <dbl>
#> 1 F001_2017-07-18 0.0387  0.0125  0.0262
#> 2 F002_2016-07-05 0.0363  0.00680 0.0295
#> 3 F003_2019-01-31 0.0289 -0.00401 0.0329
```

Results are tibbles, so dplyr verbs apply to
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md),
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
and `tibble::as_tibble(fit)` (the abnormal-return panel). Column
arguments of
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
take bare names as well as strings:
`es_data(crsp, events, firm = permno, market = vwretd)`.

Each journal has its own rules for tables and figures: whether stars are
allowed and at which levels, what goes in parentheses, how captions and
notes read, fonts and line weights.
[causalverse](https://github.com/mikenguyen13/causalverse) applies them.
Cross-sectional regressions go into `journal_table()` as models, other
results through
[`tidy()`](https://generics.r-lib.org/reference/tidy.html), and every
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
takes `theme_journal()` because it sets no theme of its own:

``` r

library(causalverse)
journal_table(list("OLS" = m2, "Date cluster" = m4),
  journal = "jf", title = "CARs and earnings surprises"
)
journal_table(tidy(fit_good), journal = "aer")
p <- autoplot(fit_good) + theme_journal("jf")
journal_check(p, "jf", width = 6.5) # problems the journal would flag
export_tab(list("OLS" = m2), "table_car", journal = "jf") # .tex, .docx, ...
export_fig(p, "figure_caar", journal = "jf")
```

`journal_list()` shows the journals it covers.

### 14.4 The methods paragraph

Filled in from the objects above: *We study 200 earnings announcements.
Announcements after 16:00 are assigned to the next trading day. Normal
returns come from the market model estimated over trading days -250 to
-21 (at least 120 returns). We report the cross-sectional t, BMP and
Kolari-Pynnonen tests and the generalized rank test, convert abnormal
returns into dollar changes in market value using pre-event market
capitalisation, and regress two-day CARs on SUE with
heteroskedasticity-robust and date-clustered standard errors.*

### 14.5 Checklist

1.  Return definition, timing rule, estimation window, model and every
    sample screen with its count (Table 1,
    [`es_attrition()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_attrition.md)).
2.  N, mean and median CAR, share positive, with a parametric and a
    nonparametric test that
    [`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
    does not flag, over a short main window and pre/post windows.
3.  The CAAR figure with its confidence band.
4.  The economic magnitude in percent **and** dollars, with medians and
    value-weighted figures next to totals.
5.  Heterogeneity: cross-sectional regressions with stated standard
    errors, and sample splits with difference tests.
6.  Mechanisms: timing, volume and volatility, and pre-registered
    channel tests with a placebo channel.
7.  Identification: a control-firm estimate next to the factor-model CAR
    when treated firms or event dates are not random, and a selection
    model or an expected-date window when firms choose whether or when
    to announce.
8.  Robustness in an appendix: models, tests, windows, estimation
    windows, bootstrap, placebo dates, outliers, power.

## Appendix A. Data sources

Each source returns tables in the shape of
[`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md),
so the event study code is identical whatever the source. Sources are
named after the data provider
([`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md),
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md),
[`es_source_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md),
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md));
the rules of the market the data come from are in an exchange profile.

### A.1 Exchanges

An exchange profile holds the conventions an event study depends on,
keyed by the exchange’s ISO 10383 market identifier code (MIC): country,
currency, time zone, trading hours, settlement cycle, dated daily price
limits, main indices and Yahoo Finance tickers. Look one up by MIC or
acronym, or list them by country:

``` r

es_exchange("HOSE")
#> <es_exchange> XSTC (HOSE): Ho Chi Minh City Stock Exchange
#>   VN, VND, Asia/Ho_Chi_Minh, 09:15-14:45 local
#>   Settlement T+2; price limit 7%
#>   Index: VN-Index (symbols VNINDEX, VN30)
#>   Yahoo: suffix ".VN"
es_exchanges(country = c("US", "VN"))[c("mic", "acronym", "tz", "close", "settlement", "limit", "index")]
#> # A tibble: 5 × 7
#>   mic   acronym tz               close settlement limit index           
#>   <chr> <chr>   <chr>            <chr>      <int> <dbl> <chr>           
#> 1 XNAS  Nasdaq  America/New_York 16:00          1 NA    NASDAQ Composite
#> 2 XNYS  NYSE    America/New_York 16:00          1 NA    S&P 500         
#> 3 HSTC  HNX     Asia/Ho_Chi_Minh 14:45          2  0.1  HNX-Index       
#> 4 XHNX  UPCoM   Asia/Ho_Chi_Minh 15:00          2  0.15 UPCoM-Index     
#> 5 XSTC  HOSE    Asia/Ho_Chi_Minh 14:45          2  0.07 VN-Index
```

Functions that need a market rule take `exchange` and read it from the
profile, so the same code runs on any exchange:
[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
uses the price limit in force on each date,
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
the index and ticker suffix, and
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
the market index and the index symbols to keep out of stock returns.
Each built-in value cites its source (`es_exchange("HOSE")$sources`),
and values that could not be verified are `NA`. Rules change, so check
them against your sample period; Appendix C shows how to correct or add
an exchange.

Yahoo Finance covers most exchanges, so a first pass needs no account
anywhere; the exchange supplies the local index and ticker suffix
(survivorship-biased, so not for publication):

``` r

jp <- data.frame(firm = c("7203", "6758"), event_date = as.Date(c("2024-05-08", "2024-05-14")))
d_jp <- es_data(events = jp, source = es_source_yahoo(exchange = "XTKS"))
```

### A.2 United States

These need a network connection or a subscription and are not run here.

``` r

# Factors from the Kenneth French data library (via frenchdata), in decimals
ff <- es_french_factors(c("ff5_daily", "mom_daily"), cache = es_cache_dir())

# CRSP through WRDS: you open the connection, so credentials stay with you
con <- DBI::dbConnect(RPostgres::Postgres(),
  host = "wrds-pgdata.wharton.upenn.edu", port = 9737,
  dbname = "wrds", sslmode = "require",
  user = Sys.getenv("WRDS_USER")
)
us_events <- data.frame(
  firm = c(14593, 10107), # PERMNOs
  event_date = as.Date(c("2023-08-03", "2023-07-25"))
)
d_crsp <- es_data(events = us_events, source = es_source_crsp(con, factors = ff))
es_test(es_fit(d_crsp, model = "carhart"), window = c(-1, 1))

# Earnings announcements from IBES, timed in US Eastern time: those after
# the 16:00 close move to the next trading day
earn <- es_events_ibes(con, "2023-01-01", "2023-12-31", permno = c(14593, 10107))
d_earn <- es_data(events = earn, source = es_source_crsp(con), after_close = "16:00")
es_test(es_fit(d_earn), window = list(c(0, 1), c(-1, 1)))

# Yahoo Finance (via quantmod), for teaching; survivorship-biased
yh_events <- data.frame(
  firm = c("AAPL", "MSFT"),
  event_date = as.Date(c("2023-08-03", "2023-07-25"))
)
es_test(es_fit(es_data(events = yh_events, source = es_source_yahoo())),
  window = c(-1, 1)
)
```

The CRSP adapter reads the legacy tables by default (`crsp.dsf`,
`crsp.dsi` with `vwretd` as the market, `crsp.dsedelist`,
`crsp.dsenames`) and compounds delisting returns into the last return
(Shumway 1997). With `format = "ciz"` it reads the flat file format 2.0
that replaced them (`crsp.dsf_v2`, `crsp.stksecurityinfohist`), whose
returns already include delisting returns; the market then comes from
`factors`. `frequency = "monthly"` switches to the monthly files. By
default an event is kept only if the security is ordinary common stock
of a US company on NYSE, AMEX or NASDAQ at the event date, the usual
sample screen; dropped events are counted in a message, and
`common_stock = FALSE, exchanges = NULL` turns the screen off. Both
[`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md)
and
[`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
take `cache = es_cache_dir()` to keep downloads between sessions. For
control-firm estimators, include the whole CRSP common-stock universe.

Earnings announcements are the most studied events.
[`es_events_ibes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md)
returns IBES announcement dates with times, linked to PERMNOs through
the WRDS IBES-CRSP link in force on the date;
[`es_events_compustat()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md)
returns the Compustat report date `rdq`, linked through the
CRSP-Compustat link table. A release after the close is news for the
next session, so `after_close = "16:00"` moves it to the next trading
day. IBES and Compustat disagree on some dates; DellaVigna and Pollet
(2009) take the earlier of the two, and a `(0, 1)` window absorbs an
announcement dated a day early.

### A.3 Vietnam

Vietnamese vendors deliver a daily price table with an adjustment factor
and a corporate-event table, the layout
[`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
reads for any country. `es_example_files("VN")` writes **synthetic**
files in that layout, so this runs offline. With your own data, point
[`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
at your files,
[`es_source_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
at S3-compatible storage (credentials from the `AWS_*` environment
variables) or
[`es_source_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
at the DataCore API (free key in `DATACORE_API_KEY`), and map column
names with
[`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md)
if they differ. `exchange = "HOSE"` makes the VN-Index the market and
keeps the Vietnamese indices out of the stock returns.

``` r

vn_dir <- es_example_files("VN", n_firms = 60)
vn_src <- es_source_files(vn_dir, exchange = "HOSE", event_codes = "DIV")
head(es_read(vn_src, "prices"), 3)
#>   symbol       date close_price adj_ratio unit
#> 1    S01 2021-01-04       40.37         2 1000
#> 2    S01 2021-01-05       40.46         2 1000
#> 3    S01 2021-01-06       38.63         2 1000
vn_d <- es_data(
  source = vn_src,
  estimation_window = c(-120, -11), event_window = c(-5, 10),
  min_estimation = 60, quiet = TRUE
)
vn_d
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            60 usable of 60 (60 firms)
#>   Estimation window: (-120,-11), min 60 obs
#>   Event window:      (-5,10)
#>   Returns:           simple
#>   Roles available:   market
#>   Trading calendar:  503 days, 2022-01-12 to 2023-12-29
vn_fit <- es_fit(vn_d, model = "market")
es_test(vn_fit, test = c("t", "bmp", "grank"), window = list(c(0, 0), c(0, 3)))
#> # A tibble: 6 × 16
#>   test  window     n estimate statistic  p_value stars label             measure
#>   <chr> <chr>  <int>    <dbl>     <dbl>    <dbl> <chr> <chr>             <chr>  
#> 1 t     (0,0)     60   0.0306     13.4  1.66e-19 ***   Cross-sectional t car    
#> 2 bmp   (0,0)     60   0.0306     13.6  7.25e-20 ***   Boehmer-Musumeci… car    
#> 3 grank (0,0)     60   0.0306     10.7  1.35e-18 ***   Kolari-Pynnonen … car    
#> 4 t     (0,3)     60   0.0321      6.05 1.07e- 7 ***   Cross-sectional t car    
#> 5 bmp   (0,3)     60   0.0321      6.16 6.96e- 8 ***   Boehmer-Musumeci… car    
#> 6 grank (0,3)     60   0.0321      5.51 2.43e- 7 ***   Kolari-Pynnonen … car    
#> # ℹ 7 more variables: window_start <int>, window_end <int>, df <dbl>,
#> #   distribution <chr>, alternative <chr>, median <dbl>, pct_positive <dbl>
```

Market features to handle:

- **Index and calendar.** The VN-Index (`"VNINDEX"`) is the default
  market; event time counts the index’s trading days, so Tet drops out.
- **Price limits.** Daily moves are capped at +/-7% (HOSE), +/-10% (HNX)
  and +/-15% (UPCoM); a large reaction spreads over several days, so
  test `(0, 3)` as well as day 0, and count the events that closed at
  the limit with
  [`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
  (below).
- **Thin trading.** Missing returns stay missing and never shift the
  event clock; allow some with `max_missing_event` and fill them with
  the benchmark in BHARs (`es_bhar(missing = "benchmark")`).
- **Ex-dates.** T+2 settlement matters for ex-dividend studies: use
  `ex_date` as the event date.

**Risk-free rate.** A one-year government yield converted to a daily
rate, with about 250 trading days a year:

``` r

rf_vn <- es_rf_from_yield(es_read(vn_src, "yields"), yield = "yield_1y", periods = 250)
```

**Market capitalisation, a value-weighted market and price-limit hits.**
Market capitalisation is the adjusted close times shares outstanding
(split-adjusted to the latest count).
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md)
turns it into a value-weighted market of the sample’s own stocks,
weighted by the previous day’s capitalisation, an alternative to the
VN-Index
(`es_source_files(vn_dir, exchange = "HOSE", market = mkt_vw[c("date", "market")])`);
[`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
flags the days a stock closed at the limit its exchange had in force
that day.

``` r

listings <- es_read(vn_src, "listings")
daily <- es_prices(vn_src)
daily$mktcap <- daily$adj_close *
  as.numeric(listings$shares[match(daily$firm, listings$symbol)])
mkt_vw <- es_market_return(daily)

hits <- es_limit_hits(daily, setNames(listings$exchange, listings$symbol))
day0 <- merge(vn_d$events[c("firm", "event_date")], hits,
  by.x = c("firm", "event_date"), by.y = c("firm", "date")
)
c(events = nrow(day0), limit_up_on_day_0 = sum(day0$limit_up))
#>            events limit_up_on_day_0 
#>                60                 2
```

**Local factors.** US factors do not price Vietnamese stocks.
[`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md)
builds Fama-French factors from local data: 2 x 3 sorts, value-weighted
with lagged market capitalisation, formed each July from end-of-June
size and fiscal-year t-1 accounts over December market equity, with HOSE
breakpoints (the analogue of NYSE breakpoints).

``` r

month_end_cap <- function(month) {
  x <- daily[format(daily$date, "%m") == month, ]
  x <- x[order(x$firm, x$date), ]
  x <- x[!duplicated(paste(x$firm, format(x$date, "%Y")), fromLast = TRUE), ]
  data.frame(firm = x$firm, year = as.integer(format(x$date, "%Y")), mktcap = x$mktcap)
}
june <- month_end_cap("06")
dec <- month_end_cap("12")
fund <- es_read(vn_src, "fundamentals")
fund[c("fiscal_year", "book_equity", "op", "inv")] <-
  lapply(fund[c("fiscal_year", "book_equity", "op", "inv")], as.numeric)

chars <- data.frame(firm = june$firm, year = june$year, size = june$mktcap)
chars <- merge(chars, data.frame(firm = dec$firm, year = dec$year + 1, me = dec$mktcap))
chars <- merge(chars, data.frame(
  firm = fund$symbol, year = fund$fiscal_year + 1,
  be = fund$book_equity, op = fund$op, inv = fund$inv
))
chars$bm <- chars$be / chars$me
chars$formation_date <- as.Date(paste0(chars$year, "-07-01"))
chars$is_hose <- listings$exchange[match(chars$firm, listings$symbol)] == "HOSE"

factors_vn <- es_build_factors(daily, chars,
  rf = rf_vn, bm = "bm", op = "op",
  inv = "inv", sort = "dependent",
  breakpoint_universe = "is_hose"
)
vn_d5 <- es_data(
  source = es_source_files(vn_dir,
    exchange = "HOSE", event_codes = "DIV",
    factors = factors_vn[c(
      "date", "rf", "mktrf", "smb",
      "hml", "rmw", "cma"
    )]
  ),
  estimation_window = c(-120, -11), event_window = c(-5, 10),
  min_estimation = 60, quiet = TRUE
)
es_test(es_fit(vn_d5, model = "ff5"), test = c("t", "bmp"), window = c(0, 3))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (0,3)     60   0.0295      5.57 6.66e-7 ***   Cros… car                0
#> 2 bmp   (0,3)     60   0.0295      5.60 5.96e-7 ***   Boeh… car                0
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

Sixty synthetic firms show the mechanics; real studies use hundreds.

### A.4 Multi-country samples

A sample of firms listed on several exchanges needs four decisions (Park
2004; Campbell, Cowan and Salotti 2010):

- **Local indices.** `market_by` names, per event, the role that is its
  home index (`"market"` for the main one); `model = "market"` is then
  the local market model.
- **Local calendars.** With `market_by`, each event counts the trading
  days of its own index, so a Tokyo holiday is neither an event day nor
  a missing return for a Tokyo firm. Pass `calendar` as a list named by
  the index values to use official exchange calendars instead.
- **Currency.** Local returns against local indices keep exchange-rate
  noise out of abnormal returns. For results in one currency, convert
  firm and index returns first with
  [`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md).
- **Closing times.** Tokyo closes before New York on the same date, so
  the world index’s day-t return reaches Tokyo prices on day t+1.
  [`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md)
  adds the previous session’s return, and the world market model
  (`model = "world"`, or
  [`es_model_world()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_world.md)
  with extra roles) uses it next to the local index.

``` r

set.seed(21)
days <- seq(as.Date("2022-01-03"), by = "day", length.out = 600)
days <- days[as.POSIXlt(days)$wday %in% 1:5]
n_days <- length(days)
md <- data.frame(date = days, world = rnorm(n_days, 0, 0.01))
md$us <- 0.9 * md$world + rnorm(n_days, 0, 0.005)
# Tokyo closes before New York: yesterday's world news shows up today
md$jp <- 0.6 * c(0, head(md$world, -1)) + rnorm(n_days, 0, 0.008)
md$jp[sort(sample(n_days, 12))] <- NA # Tokyo holidays
md <- es_lag_returns(md, "world")

mc_events <- data.frame(
  firm = c(sprintf("US%02d", 1:20), sprintf("JP%02d", 1:20)),
  event_date = sample(days[250:400], 40),
  home = rep(c("market", "jp"), each = 20)
)
mc_returns <- do.call(rbind, lapply(seq_len(nrow(mc_events)), function(i) {
  m <- if (mc_events$home[i] == "jp") md$jp else md$us
  ret <- m + rnorm(n_days, 0, 0.015) + 0.02 * (days == mc_events$event_date[i])
  data.frame(firm = mc_events$firm[i], date = days, ret = ret)[!is.na(m), ]
}))

d_mc <- es_data(mc_returns, mc_events,
  market_data = md, market = "us",
  factors = c(jp = "jp", world = "world", world_lag1 = "world_lag1"),
  market_by = "home", estimation_window = c(-200, -11), quiet = TRUE
)
fit_local <- es_fit(d_mc, model = "market")
fit_world <- es_fit(d_mc, model = es_model_world(extra = "world_lag1"))
res <- rbind(
  es_test(fit_local, test = "t", window = c(0, 0)),
  es_test(fit_world, test = "t", window = c(0, 0))
)
cbind(model = c("local market", "world market"), res[c("n", "estimate", "statistic")])
#>          model  n   estimate statistic
#> 1 local market 40 0.01908719  8.026909
#> 2 world market 40 0.01900302  8.065408
```

Both models recover the 2% reaction here, because each firm loads only
on its home index. The world model earns its place when firms also price
global or currency news that their local index misses.

**Factors for any country.** Three free libraries build factors the same
way in every country, and each has an adapter that returns a date-level
table for `market_data`. Their returns are in US dollars, so pair them
with dollar stock returns from
[`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md).
These need a network connection and are not run here:

``` r

# Kenneth French: US, developed, developed ex US, Europe, Japan,
# Asia Pacific ex Japan, North America (daily), emerging (monthly)
jp_ff <- es_french_factors(c("ff5_daily", "mom_daily"), region = "Japan", cache = es_cache_dir())

# Jensen, Kelly and Pedersen: the market, 153 factors and 13 themes for
# more than 90 countries; value weights for a market model's market
home <- es_jkp_factors(c("jpn", "deu", "usa"), "mkt", weighting = "vw", cache = es_cache_dir())
themes <- es_jkp_factors("world", c("mkt", "all_themes"), cache = es_cache_dir())

# AQR: betting against beta, quality minus junk and HML Devil, with
# market, size, value and momentum, for 24 countries and five aggregates
aqr <- es_aqr_factors("qmj_daily", c("JPN", "Global"), cache = es_cache_dir())
```

With several countries, columns are named by country (`jpn_mktrf`), so
`market_by` can give each event its own country’s market. The case study
“Global: automakers and the 2025 US auto tariff” runs all of them on one
sample, with prices from Yahoo through quantmod and tidyfinance and
exchange rates from FRED.

### A.5 Bonds and credit default swaps

Credit markets react to the same news as stocks, often first. The
outcome is a *change* in a spread or yield rather than a return: a
downgrade widens a firm’s CDS spread.
[`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)
turns spread levels into changes between consecutive quotes, in
decimals, and the pipeline runs unchanged. With the change in a CDS
index as the market, the market-adjusted model gives the abnormal spread
change (Hull, Predescu and White 2004; Norden and Weber 2004), and a CAR
is the cumulative abnormal change; multiply by 10,000 for basis points.
Changes add up but do not compound, so report CARs rather than BHARs.

``` r

set.seed(31)
days <- seq(as.Date("2022-01-03"), by = "day", length.out = 400)
cds_index <- data.frame(date = days, index = 80 + cumsum(rnorm(400, 0, 1)))
names_cds <- sprintf("C%02d", 1:25)
event_day <- sample(250:350, 25)
cds <- do.call(rbind, lapply(seq_along(names_cds), function(i) {
  widen <- 20 * (seq_along(days) == event_day[i]) # 20 bp on the news
  chg <- diff(c(80, cds_index$index)) + rnorm(400, 0, 3) + widen
  data.frame(firm = names_cds[i], date = days, spread = 200 + cumsum(chg))
}))

d_cds <- es_data(es_spread_changes(cds), data.frame(firm = names_cds, event_date = days[event_day]),
  ret = "spread_change", market = "index_change",
  market_data = es_spread_changes(cds_index, cols = "index", firm = NULL),
  estimation_window = c(-200, -11), event_window = c(-5, 5), quiet = TRUE
)
#> Warning in es_data(es_spread_changes(cds), data.frame(firm = names_cds, : The trading calendar has dates on all seven days of the week in `2022`, so weekends were probably filled in and count as trading days.
#> i Fix: Drop the filled-in rows from the market data, or pass `calendar =` with the exchange's trading days.
cds_test <- es_test(es_fit(d_cds, model = "market_adjusted"),
  test = c("t", "grank"),
  window = list(c(0, 0), c(-5, -1))
)
transform(cds_test[c("test", "window", "statistic", "p_value")],
  abnormal_bp = round(cds_test$estimate * 1e4, 1)
)
#>    test  window  statistic      p_value abnormal_bp
#> 1     t   (0,0) 63.7072918 2.752720e-28        20.5
#> 2 grank   (0,0)  8.0902595 7.038438e-14        20.5
#> 3     t (-5,-1) -0.8978673 3.781757e-01        -1.1
#> 4 grank (-5,-1) -0.6401323 5.228619e-01        -1.1
```

Bond *returns* work like stock returns once built from dirty prices
(clean price plus accrued interest) with coupons as dividends,
`es_returns_from_prices(price = "dirty", dividend = "coupon")`.
Bessembinder, Kahle, Maxwell and Xu (2009) show that bond tests gain
power when each bond is measured against a portfolio of bonds with the
same rating and maturity, aggregated to the issuer.
[`es_bond_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bond_returns.md)
builds those returns and benchmarks from bond prices. Test its
`abnormal` column with `es_outcome(model = "zero")` (section 10.5).

## Appendix B. How the package is validated

Four independent layers run in the test suite (`tests/testthat/`):

1.  **Hand computations.** Every model and statistic is recomputed from
    scratch in base R: models against
    [`lm()`](https://rdrr.io/r/stats/lm.html), prediction-error variance
    against `predict(lm, se.fit = TRUE)` (MacKinlay 1997, eqs. 8 and
    13), the cross-sectional t against
    [`t.test()`](https://rdrr.io/r/stats/t.test.html), every other test
    against its published formula, and the calendar-time alpha against
    [`lm()`](https://rdrr.io/r/stats/lm.html) on the hand-built
    portfolio.
2.  **Reference implementations.** Against the archived **estudy2**
    (0.9.3) on a clustered sample, market-model parameters and the daily
    t, Brown-Warner, BMP, sign, generalized sign, Corrado and
    Lamb (1995) statistics agree exactly. Two documented convention
    differences remain: Patell differs by $`\sqrt{(M-1)/(M-2)}`$
    (estudy2 uses [`sd()`](https://rdrr.io/r/stats/sd.html); this
    package uses the regression standard error, as in Patell 1976), and
    the CAR rank test ranks over the whole event window (Corrado 1989;
    Cowan 1992) rather than the CAR window only. Against **erer** (4.0)
    on staggered event dates, market-model parameters, daily abnormal
    returns and CARs agree to $`10^{-12}`$; its CAR standard error
    $`\sqrt{L}\,\hat\sigma`$ leaves out the estimation-error term of
    MacKinlay’s (1997) eq. 13, and rebuilt that way its firm t and
    pooled z agree too.
3.  **Control-firm estimators.** `synth` matches `nnls` to $`10^{-6}`$,
    `sdid` matches
    [`synthdid::synthdid_estimate()`](https://rdrr.io/pkg/synthdid/man/synthdid_estimate.html)
    to $`10^{-5}`$, and `gsynth` matches
    [`gsynth::gsynth()`](https://rdrr.io/pkg/gsynth/man/gsynth.html) to
    $`10^{-8}`$ for a single treated firm.
4.  **Published tables.** The two-day changes in constant-maturity
    Treasury yields on the five QE1 announcement dates in Krishnamurthy
    and Vissing-Jorgensen (2011, Table 1), rebuilt from FRED yields with
    [`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md),
    `es_outcome(model = "zero")` and
    [`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
    match all 25 published cells and the totals.

Size and power are in section 6.2 (`bw_results`) and bias and coverage
in section 11.4 (`causal_sim_results`). The suite reruns smaller
versions on every build: under clustering with correlation 0.2, `kp`,
`crude`, `corrado` and `grank` must reject at most 11% and BMP more than
15%.

## Appendix C. Extending the package

Models and tests are plain R objects; built-ins are made the same way as
yours.
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
maps columns to **roles** (`market`, `rf`, derived `mktrf`, and factor
names), and models refer to roles, never column names.

``` r

d_ext <- es_data(sim_returns, sim_events,
  market = "mkt", rf = "rf",
  factors = c(smb = "smb", hml = "hml"), quiet = TRUE
)
```

**An OLS factor model** in one line (the exact prediction-error variance
is handled for you):

``` r

two_factor <- es_linear_model("mkt_smb",
  regressors = c("market", "smb"),
  label = "Market + size"
)
head(es_fit(d_ext, model = two_factor)$params, 3)
#> # A tibble: 3 × 8
#>   event_id        firm  n_estimation    df  sigma     alpha beta_market beta_smb
#>   <chr>           <chr>        <int> <int>  <dbl>     <dbl>       <dbl>    <dbl>
#> 1 F001_2016-11-25 F001           240   237 0.0156 -0.00311        0.649  -0.463 
#> 2 F002_2016-02-05 F002           240   237 0.0276 -0.00275        0.965  -0.218 
#> 3 F003_2016-06-21 F003           240   237 0.0140  0.000527       1.30   -0.0547
```

**Any other model**, with a `fit` function (estimation rows in; `coef`,
`sigma`, `df`, `residuals` out) and a `predict` function. A robust
market model by least absolute deviations:

``` r

lad_market <- es_model(
  "lad_market",
  fit = function(data) {
    X <- cbind(1, data$market)
    b <- qr.coef(qr(X), data$ret)
    for (i in 1:50) {
      w <- 1 / pmax(abs(data$ret - X %*% b), 1e-6)
      b <- qr.coef(qr(X * sqrt(w[, 1])), data$ret * sqrt(w[, 1]))
    }
    e <- as.vector(data$ret - X %*% b)
    df <- nrow(X) - 2
    list(
      coef = c(alpha = b[1], beta = b[2]), sigma = sqrt(sum(e^2) / df),
      df = df, residuals = e
    )
  },
  predict = function(fitted, newdata) {
    fitted$coef[["alpha"]] + fitted$coef[["beta"]] * newdata$market
  },
  requires = "market", label = "Market model (LAD)"
)
es_test(es_fit(d_ext, lad_market), test = c("t", "bmp"))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (-1,1)    40   0.0185      3.09 0.00368 ***   Cros… car               -1
#> 2 bmp   (-1,1)    40   0.0185      3.39 0.00159 ***   Boeh… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

**A new test**: a function of a context object
([`?es_test_method`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_method.md))
returning a statistic and its null distribution:

``` r

wilcoxon <- es_test_method(
  "wilcoxon",
  function(ctx) {
    x <- ctx$values
    n <- length(x)
    w <- sum(rank(abs(x))[x > 0])
    z <- (w - n * (n + 1) / 4) / sqrt(n * (n + 1) * (2 * n + 1) / 24)
    list(statistic = z, distribution = "normal")
  },
  measures = c("car", "bhar"), label = "Wilcoxon signed-rank"
)
es_test(es_fit(d_ext), test = list(wilcoxon, "t", "bmp"))
#> # A tibble: 3 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 wilc… (-1,1)    40   0.0186      3.08 0.00208 ***   Wilc… car               -1
#> 2 t     (-1,1)    40   0.0186      3.14 0.00322 ***   Cros… car               -1
#> 3 bmp   (-1,1)    40   0.0186      3.46 0.00133 ***   Boeh… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

[`es_register_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_register_model.md)
and
[`es_register_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_register_model.md)
make them available by name for the session;
[`es_unregister()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_register_model.md)
removes them.

**A data adapter** is an
[`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md):
a `fetch(events = NULL, ...)` function returning `returns`, `events` and
optionally `market_data` in contract shape. The contract is versioned
([`es_contract_version()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md)),
and
[`es_validate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_validate.md)
checks each table with the same errors the engine raises:

``` r

es_contract()
#> # A tibble: 17 × 5
#>    table       column     type      required description                        
#>    <chr>       <chr>      <chr>     <lgl>    <chr>                              
#>  1 returns     firm       character TRUE     Security identifier.               
#>  2 returns     date       Date      TRUE     Trading date.                      
#>  3 returns     ret        double    TRUE     Simple return in decimals (0.01 = …
#>  4 events      firm       character TRUE     Security identifier matching retur…
#>  5 events      event_date Date      TRUE     Event (announcement) date; rolled …
#>  6 events      event_id   character FALSE    Unique event id; default '<firm>_<…
#>  7 events      <other>    any       FALSE    Event covariates, passed through t…
#>  8 market_data date       Date      TRUE     Trading date (defines the trading …
#>  9 market_data market     double    FALSE    Total market return (role `market`…
#> 10 market_data rf         double    FALSE    Risk-free rate per period (role `r…
#> 11 market_data mktrf      double    FALSE    Market excess return; derived as m…
#> 12 market_data smb        double    FALSE    Size factor.                       
#> 13 market_data hml        double    FALSE    Value factor.                      
#> 14 market_data rmw        double    FALSE    Profitability factor.              
#> 15 market_data cma        double    FALSE    Investment factor.                 
#> 16 market_data umd        double    FALSE    Momentum factor.                   
#> 17 market_data <other>    double    FALSE    Any other factor; its column name …
es_validate(data.frame(firm = "A", date = Sys.Date(), ret = 3.2), "returns")
#> Error in `es_validate()`:
#> ! Column `ret` (`ret`) looks like it is in percent (99th percentile of |x| is above 1, i.e. above 100%).
#> i Fix: eventstudyfin expects simple returns in decimal units (0.01 = 1%). Divide by 100 first.
```

[`es_check_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_source.md)
runs an adapter through every contract check at once, from `fetch()` to
a working
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
and reports each as pass, fail or skip. Put
`es_check_source(my_source, strict = TRUE)` in the adapter package’s
tests, with a fixture file or a mocked connection, so a change on either
side shows up as a failing check:

``` r

src <- es_source("demo", fetch = function(events = NULL, ...) {
  list(
    returns = sim_returns[c("firm", "date", "ret")],
    events = if (is.null(events)) sim_events else events,
    market_data = data.frame(date = sim_factors$date, market = sim_factors$mkt)
  )
})
es_check_source(src)
#> <es_source_check> 12 passed, 0 failed, 0 skipped
#>   [ok  ] is an es_source with a compatible contract
#>   [ok  ] fetch() runs
#>   [ok  ] returns a list with `returns` and `events`
#>   [ok  ] `returns` meets the contract
#>   [ok  ] `events` meets the contract
#>   [ok  ] `market_data` meets the contract
#>   [ok  ] ids are character and dates are Date
#>   [ok  ] every event firm has returns
#>   [ok  ] event dates fall inside the return history
#>   [ok  ] `market_data` has `market` covering the return dates
#>   [ok  ] honours the `events` it is given
#>   [ok  ] es_data(source = ) builds
```

**A new country or data provider** plugs in at three points, each with a
constructor, a registry and a conformance check, the same pattern as
models and tests:

1.  *Data.* A vendor that delivers a price table and an event table
    needs only a `read(table)` function passed to
    [`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md),
    with
    [`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md)
    naming its columns; any other shape is an
    [`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
    as above. Check either with
    [`es_check_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_source.md).
2.  *Market rules.*
    [`es_exchange_profile()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md)
    describes an exchange, keyed by its ISO 10383 MIC, with ISO country
    and currency codes, an IANA time zone and a source URL for every
    rule;
    [`es_check_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md)
    checks it and
    [`es_register_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md)
    makes it available by MIC and acronym. To add an exchange to the
    package, add a row with its sources to `data-raw/exchanges/` and
    open a pull request.
3.  *Events.* Map the vendor’s event codes to the standard types of
    [`es_event_types()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_types.md)
    (the `event_types` argument of
    [`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)),
    so that `event_type == "dividend_cash"` means the same in Hanoi and
    New York.

``` r

bvc <- es_exchange_profile(
  mic = "XBOG", name = "Bolsa de Valores de Colombia", country = "CO",
  currency = "COP", tz = "America/Bogota", acronym = "BVC",
  sources = c(identity = "https://www.iso20022.org/market-identifier-codes")
)
es_check_exchange(bvc)
#> <es_source_check> 16 passed, 0 failed, 0 skipped
#>   [ok  ] is an es_exchange
#>   [ok  ] MIC is four letters or digits (ISO 10383)
#>   [ok  ] country is ISO 3166-1 alpha-2
#>   [ok  ] currency is ISO 4217
#>   [ok  ] time zone is an IANA name
#>   [ok  ] open and close are HH:MM
#>   [ok  ] settlement is dated, T+n with n >= 0
#>   [ok  ] limit type is none, flat, tiered or NA
#>   [ok  ] flat limits are dated and between 0 and 1
#>   [ok  ] identity cites a source
#>   [ok  ] hours cite a source
#>   [ok  ] settlement cites a source
#>   [ok  ] limits cite a source
#>   [ok  ] index cites a source
#>   [ok  ] index symbols cite a source
#>   [ok  ] Yahoo tickers cite a source
```

Paid or heavy data clients can live in a small add-on package that calls
[`es_register_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
and
[`es_register_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md)
in its `.onLoad()`, so the core package stays light.

**Errors** have class `eventstudyfin_error` plus a specific subclass, so
pipelines can react to them:

``` r

tryCatch(es_fit(d_ext, "ff5"),
  eventstudyfin_error_missing_role = function(e) e$missing_roles
)
#> [1] "rmw" "cma"
```

Result objects are documented S3 classes with stable fields
([`?es_classes`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md));
output columns are only ever added within a major version.

## References

Acemoglu, D., Johnson, S., Kermani, A., Kwak, J., and Mitton, T. (2016).
The value of connections in turbulent times: Evidence from the United
States. *Journal of Financial Economics*, 121(2), 368-391.

Acharya, S. (1988). A generalized econometric model and tests of a
signalling hypothesis with two discrete signals. *Journal of Finance*,
43(2), 413-429.

Acharya, S. (1993). Value of latent information: Alternative event study
methods. *Journal of Finance*, 48(1), 363-385.

Acharya, V. V., DeMarzo, P., and Kremer, I. (2011). Endogenous
information flows and the clustering of announcements. *American
Economic Review*, 101(7), 2955-2979.

Ajinkya, B. B., and Jain, P. C. (1989). The behavior of daily stock
market trading volume. *Journal of Accounting and Economics*, 11(4),
331-359.

Amir, E., Levi, S., and Livne, T. (2018). Do firms underreport
information on cyber-attacks? Evidence from capital markets. *Review of
Accounting Studies*, 23(3), 1177-1206.

Arkhangelsky, D., Athey, S., Hirshberg, D. A., Imbens, G. W., and Wager,
S. (2021). Synthetic difference-in-differences. *American Economic
Review*, 111(12), 4088-4118.

Back, K., Carlin, B. I., Kazempour, S. M., and Xie, C. L. (2026).
Discretionary announcement timing and stock returns. *Journal of
Finance*, 81(6), 3845-3906.

Bagnoli, M., Kross, W., and Watts, S. G. (2002). The information in
management’s expected earnings report date: A day late, a penny short.
*Journal of Accounting Research*, 40(5), 1275-1296.

Ball, R., and Brown, P. (1968). An empirical evaluation of accounting
income numbers. *Journal of Accounting Research*, 6(2), 159-178.

Ball, R., and Kothari, S. P. (1991). Security returns around earnings
announcements. *The Accounting Review*, 66(4), 718-738.

Barber, B. M., and Lyon, J. D. (1996). Detecting abnormal operating
performance: The empirical power and specification of test statistics.
*Journal of Financial Economics*, 41(3), 359-399.

Barber, B. M., and Lyon, J. D. (1997). Detecting long-run abnormal stock
returns. *Journal of Financial Economics*, 43(3), 341-372.

Beaver, W. H. (1968). The information content of annual earnings
announcements. *Journal of Accounting Research*, 6, 67-92.

Bernard, V. L., and Thomas, J. K. (1989). Post-earnings-announcement
drift: Delayed price response or risk premium? *Journal of Accounting
Research*, 27, 1-36.

Bessembinder, H., Kahle, K. M., Maxwell, W. F., and Xu, D. (2009).
Measuring abnormal bond performance. *Review of Financial Studies*,
22(10), 4219-4258.

Boehmer, E., Musumeci, J., and Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.

Bochkay, K., Chychyla, R., Joffre, A., and Krupa, J. (2026). Capturing
firm economic events. *Management Science*, advance online publication.

Bradley, M., Desai, A., and Kim, E. H. (1988). Synergistic gains from
corporate acquisitions and their division between the stockholders of
target and acquiring firms. *Journal of Financial Economics*, 21(1),
3-40.

Brown, S. J., and Warner, J. B. (1980). Measuring security price
performance. *Journal of Financial Economics*, 8(3), 205-258.

Brown, S. J., and Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Cameron, A. C., Gelbach, J. B., and Miller, D. L. (2008).
Bootstrap-based improvements for inference with clustered errors.
*Review of Economics and Statistics*, 90(3), 414-427.

Cameron, A. C., Gelbach, J. B., and Miller, D. L. (2011). Robust
inference with multiway clustering. *Journal of Business & Economic
Statistics*, 29(2), 238-249.

Campbell, C. J., Cowan, A. R., and Salotti, V. (2010). Multi-country
event-study methods. *Journal of Banking and Finance*, 34(12),
3078-3090.

Campbell, C. J., and Wasley, C. E. (1996). Measuring abnormal daily
trading volume for samples of NYSE/ASE and NASDAQ securities using
parametric and nonparametric test statistics. *Review of Quantitative
Finance and Accounting*, 6(3), 309-326.

Chambers, A. E., and Penman, S. H. (1984). Timeliness of reporting and
the stock price reaction to earnings announcements. *Journal of
Accounting Research*, 22(1), 21-47.

Chernozhukov, V., Wuthrich, K., and Zhu, Y. (2021). An exact and robust
conformal inference method for counterfactual and synthetic controls.
*Journal of the American Statistical Association*, 116(536), 1849-1864.

Corrado, C. J. (1989). A nonparametric test for abnormal security-price
performance in event studies. *Journal of Financial Economics*, 23(2),
385-395.

Cowan, A. R. (1992). Nonparametric event study tests. *Review of
Quantitative Finance and Accounting*, 2(4), 343-358.

deHaan, E., Shevlin, T. J., and Thornock, J. R. (2015). Market
(in)attention and the strategic scheduling and timing of earnings
announcements. *Journal of Accounting and Economics*, 60(1), 36-55.

DellaVigna, S., and Pollet, J. M. (2009). Investor inattention and
Friday earnings announcements. *Journal of Finance*, 64(2), 709-749.

Eckbo, B. E., Maksimovic, V., and Williams, J. R. (1990). Consistent
estimation of cross-sectional models in event studies. *Review of
Financial Studies*, 3(3), 343-365.

Efron, B., and Tibshirani, R. J. (1993). *An Introduction to the
Bootstrap*. Chapman & Hall.

Fama, E. F. (1998). Market efficiency, long-term returns, and behavioral
finance. *Journal of Financial Economics*, 49(3), 283-306.

Fama, E. F., Fisher, L., Jensen, M. C., and Roll, R. (1969). The
adjustment of stock prices to new information. *International Economic
Review*, 10(1), 1-21.

Fama, E. F., and French, K. R. (1993). Common risk factors in the
returns on stocks and bonds. *Journal of Financial Economics*, 33(1),
3-56.

Fama, E. F., and French, K. R. (2015). A five-factor asset pricing
model. *Journal of Financial Economics*, 116(1), 1-22.

Fisman, R. (2001). Estimating the value of political connections.
*American Economic Review*, 91(4), 1095-1102.

Givoly, D., and Palmon, D. (1982). Timeliness of annual earnings
announcements: Some empirical evidence. *The Accounting Review*, 57(3),
486-508.

Goldsmith-Pinkham, P., and Lyu, T. (2025). Causal inference in financial
event studies. arXiv:2511.15123.

Heckman, J. J. (1979). Sample selection bias as a specification error.
*Econometrica*, 47(1), 153-161.

Hull, J., Predescu, M., and White, A. (2004). The relationship between
credit default swap spreads, bond yields, and credit rating
announcements. *Journal of Banking and Finance*, 28(11), 2789-2811.

Jaffe, J. F. (1974). Special information and insider trading. *Journal
of Business*, 47(3), 410-428.

Johnson, T. L., and So, E. C. (2018). Time will tell: Information in the
timing of scheduled earnings news. *Journal of Financial and
Quantitative Analysis*, 53(6), 2431-2464.

Karafiath, I. (1994). On the efficiency of least squares regression with
security abnormal returns as the dependent variable. *Journal of
Financial and Quantitative Analysis*, 29(2), 279-300.

Karpoff, J. M., Lee, D. S., and Martin, G. S. (2008). The cost to firms
of cooking the books. *Journal of Financial and Quantitative Analysis*,
43(3), 581-611.

Kim, O., and Verrecchia, R. E. (1991). Trading volume and price
reactions to public announcements. *Journal of Accounting Research*,
29(2), 302-321.

Kogan, L., Papanikolaou, D., Seru, A., and Stoffman, N. (2017).
Technological innovation, resource allocation, and growth. *Quarterly
Journal of Economics*, 132(2), 665-712.

Kolari, J. W., and Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Kolari, J. W., and Pynnonen, S. (2011). Nonparametric rank tests for
event studies. *Journal of Empirical Finance*, 18(5), 953-971.

Krishnamurthy, A., and Vissing-Jorgensen, A. (2011). The effects of
quantitative easing on interest rates: Channels and implications for
policy. *Brookings Papers on Economic Activity*, Fall, 215-287.

Kothari, S. P., Shu, S., and Wysocki, P. D. (2009). Do managers withhold
bad news? *Journal of Accounting Research*, 47(1), 241-276.

Kothari, S. P., and Warner, J. B. (2007). Econometrics of event studies.
In B. E. Eckbo (Ed.), *Handbook of Corporate Finance*, Vol. 1, 3-36.

Kuttner, K. N. (2001). Monetary policy surprises and interest rates:
Evidence from the Fed funds futures market. *Journal of Monetary
Economics*, 47(3), 523-544.

Landsman, W. R., and Maydew, E. L. (2002). Has the information content
of quarterly earnings announcements declined in the past three decades?
*Journal of Accounting Research*, 40(3), 797-808.

Lang, L. H. P., and Stulz, R. M. (1992). Contagion and competitive
intra-industry effects of bankruptcy announcements. *Journal of
Financial Economics*, 32(1), 45-60.

Lee, C. M. C., Mucklow, B., and Ready, M. J. (1993). Spreads, depths,
and the impact of earnings information: An intraday analysis. *Review of
Financial Studies*, 6(2), 345-374.

Lennox, C. S., Francis, J. R., and Wang, Z. T. (2012). Selection models
in accounting research. *The Accounting Review*, 87(2), 589-616.

Lesmond, D. A., Ogden, J. P., and Trzcinka, C. A. (1999). A new estimate
of transaction costs. *Review of Financial Studies*, 12(5), 1113-1141.

Lamb, R. P. (1995). An exposure-based analysis of property-liability
insurer stock values around Hurricane Andrew. *Journal of Risk and
Insurance*, 62(1), 111-123.

Li, K., and Prabhala, N. R. (2007). Self-selection models in corporate
finance. In B. E. Eckbo (Ed.), *Handbook of Empirical Corporate
Finance*, Vol. 1 (pp. 37-86). Elsevier.

Lyon, J. D., Barber, B. M., and Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

MacKinnon, J. G., and White, H. (1985). Some
heteroskedasticity-consistent covariance matrix estimators with improved
finite sample properties. *Journal of Econometrics*, 29(3), 305-325.

Malatesta, P. H. (1983). The wealth effect of merger activity and the
objective functions of merging firms. *Journal of Financial Economics*,
11(1-4), 155-181.

Michaely, R., Rubin, A., and Vedrashko, A. (2016). Further evidence on
the strategic timing of earnings news: Joint analysis of weekdays and
times of day. *Journal of Accounting and Economics*, 62(1), 24-45.

Mitchell, M. L., and Stafford, E. (2000). Managerial decisions and
long-term stock price performance. *Journal of Business*, 73(3),
287-329.

Moeller, S. B., Schlingemann, F. P., and Stulz, R. M. (2004). Firm size
and the gains from acquisitions. *Journal of Financial Economics*,
73(2), 201-228.

Moeller, S. B., Schlingemann, F. P., and Stulz, R. M. (2005). Wealth
destruction on a massive scale? A study of acquiring-firm returns in the
recent merger wave. *Journal of Finance*, 60(2), 757-782.

Norden, L., and Weber, M. (2004). Informational efficiency of credit
default swap and stock markets: The impact of credit rating
announcements. *Journal of Banking and Finance*, 28(11), 2813-2843.

Park, N. K. (2004). A guide to using event study methods in
multi-country settings. *Strategic Management Journal*, 25(7), 655-668.

Patell, J. M. (1976). Corporate forecasts of earnings per share and
stock price behavior. *Journal of Accounting Research*, 14(2), 246-276.

Patton, A. J., and Verardo, M. (2012). Does beta move with news?
Firm-specific information flows and learning about profitability.
*Review of Financial Studies*, 25(9), 2789-2839.

Petersen, M. A. (2009). Estimating standard errors in finance panel data
sets. *Review of Financial Studies*, 22(1), 435-480.

Prabhala, N. R. (1997). Conditional methods in event studies and an
equilibrium justification for standard event-study procedures. *Review
of Financial Studies*, 10(1), 1-38.

Savor, P., and Wilson, M. (2013). How much do investors care about
macroeconomic risk? Evidence from scheduled economic announcements.
*Journal of Financial and Quantitative Analysis*, 48(2), 343-375.

Savor, P., and Wilson, M. (2016). Earnings announcements and systematic
risk. *Journal of Finance*, 71(1), 83-138.

Scholes, M., and Williams, J. (1977). Estimating betas from
nonsynchronous data. *Journal of Financial Economics*, 5(3), 309-327.

Sefcik, S. E., and Thompson, R. (1986). An approach to statistical
inference in cross-sectional models with security abnormal returns as
dependent variable. *Journal of Accounting Research*, 24(2), 316-334.

Segal, B., and Segal, D. (2016). Are managers strategic in reporting
non-earnings news? Evidence on timing and news bundling. *Review of
Accounting Studies*, 21(4), 1203-1244.

Shumway, T. (1997). The delisting bias in CRSP data. *Journal of
Finance*, 52(1), 327-340.

Toomet, O., and Henningsen, A. (2008). Sample selection models in R:
Package sampleSelection. *Journal of Statistical Software*, 27(7).

White, H. (1980). A heteroskedasticity-consistent covariance matrix
estimator and a direct test for heteroskedasticity. *Econometrica*,
48(4), 817-838.

Wooldridge, J. M. (2007). Inverse probability weighted estimation for
general missing data problems. *Journal of Econometrics*, 141(2),
1281-1301.

Xu, Y. (2017). Generalized synthetic control method: Causal inference
with interactive fixed effects models. *Political Analysis*, 25(1),
57-76.
