# US event study: FOMC announcements and industry returns

**Abstract.** When the Federal Reserve tightens by surprise, industries
whose demand or balance sheets depend on credit fall more than their
market betas imply, and defensive industries fall less. Over the 139
FOMC announcements from June 1989 to December 2002, a portfolio long
housing, durable goods and financial industries and short food, drink,
tobacco, drugs and utilities loses 4.5% beyond its beta per percentage
point of surprise tightening (t = -3.0, permutation p \< 0.001). High
tech reacts most of all, but only as much as its beta implies, so the
duration of cash flows adds nothing measurable beyond beta. Outside the
paper’s sample the gap keeps its sign but is not significant, because
those samples have fewer meetings or smaller surprises. The case study
first redoes the daily event study of Bernanke and Kuttner (2005), who
find that a surprise 25-basis-point cut raises the CRSP value-weighted
index by about one percent on the day, with data anyone can download:
FOMC announcement dates and monetary policy surprises from the Federal
Reserve Bank of San Francisco, and daily market and industry returns
from Kenneth French’s data library. Here the same cut is worth 1.6%.
Along the way it shows inference when every industry shares the same
event dates.

``` r

library(eventstudyfin)
library(ggplot2)
theme_set(theme_minimal(base_size = 11))
```

## 1. The paper

Bernanke and Kuttner (2005) regress the one-day return of the CRSP
value-weighted index on the expected and the surprise components of
changes in the federal funds rate target. The surprise comes from
federal funds futures (Kuttner 2001). The sample is every FOMC meeting
and every target change from June 1989 to December 2002, 131 days after
dropping 17 September 2001, when markets reopened after the September 11
attacks. Their Table 2 reports, in percent per percentage point of
surprise, with heteroskedasticity-consistent t statistics:

| Sample               | Surprise coefficient | \|t\| | R-squared |   N |
|----------------------|---------------------:|------:|----------:|----:|
| All events           |                -4.68 |  3.03 |     0.171 | 131 |
| Without six outliers |                -2.55 |  2.79 |     0.049 | 125 |

The six outliers are days with large influence on the estimate: 21
August 1991 (the failed coup in Moscow), 2 July 1992, 15 October 1998,
and 3 January, 20 March and 18 April 2001. (The working paper’s list
prints 8 August 1991, but its text describes 21 August, the day the coup
collapsed; we use 21 August.) For ten industry portfolios they find that
high-tech and telecommunications stocks respond about half again as much
as the market, energy and utilities about half as much, and that market
betas account for most of the differences. Their industry results use
monthly returns; ours use the same daily design as the market
regression.

## 2. Data

All three sources are free and need no account:

- **Monetary policy surprises** of Bauer and Swanson (2023), updated to
  December 2023 by the Federal Reserve Bank of San Francisco
  (<https://www.frbsf.org/research-and-insights/data-and-indicators/monetary-policy-surprises/>).
  The surprise `mps` is the first principal component of 30-minute
  changes in the next four quarterly Eurodollar futures rates (SOFR
  futures from
  2023. around each FOMC announcement, scaled to move the fourth
        contract one for one and measured in percentage points.
        `mps_orth` is the part of it that macroeconomic and financial
        news before the announcement cannot predict. Each announcement
        comes with its clock time.
- **Market returns**: the Fama-French market factor plus the risk-free
  rate, the value-weighted return of the common stocks of US companies
  listed on NYSE, AMEX and NASDAQ in CRSP, from the Kenneth French data
  library
  (<https://mba.tuck.dartmouth.edu/pages/faculty/ken.french/data_library.html>)
  through
  [`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md).
- **Industry returns**: the library’s daily value-weighted 10 and 49
  industry portfolios.

This differs from the paper in three ways. The surprise measures the
revision of expected policy over the next year rather than in the
current month, so its coefficients need not equal Kuttner’s. The events
are the FOMC announcements of the San Francisco Fed file, not the union
of meetings and target changes. And the market is the Fama-French market
rather than the CRSP value-weighted index.

The script `data-raw/case_fomc.R` downloads everything and saves the
file this article reads:

``` r

# Data for vignettes/articles/fomc-industries.Rmd: FOMC announcements with
# their monetary policy surprises, the US stock market and industry
# portfolios. Every source is free and needs no account:
#
# * Monetary policy surprises of Bauer and Swanson (2023), updated to
#   December 2023 by the Federal Reserve Bank of San Francisco.
#   https://www.frbsf.org/research-and-insights/data-and-indicators/monetary-policy-surprises/
# * Kenneth French Data Library: daily Fama-French factors and daily
#   value-weighted 10 and 49 industry portfolios.
#   https://mba.tuck.dartmouth.edu/pages/faculty/ken.french/data_library.html
#
# Run from the package root:
#   Rscript data-raw/case_fomc.R
pkgload::load_all(".")

from <- as.Date("1987-01-01") # a year of estimation data before the first event
to <- as.Date("2023-12-31") # the surprises end in December 2023

url <- "https://www.frbsf.org/wp-content/uploads/monetary-policy-surprises-data.xlsx"
xlsx <- tempfile(fileext = ".xlsx")
utils::download.file(url, xlsx, mode = "wb", quiet = TRUE)
raw <- readxl::read_excel(xlsx, sheet = "FOMC (update 2023)")
fomc <- data.frame(
  date = as.Date(raw$Date, origin = "1899-12-30"), # Excel serial dates
  time = raw$Time,
  unscheduled = raw$Unscheduled == 1,
  mps = as.numeric(raw$MPS),
  mps_orth = suppressWarnings(as.numeric(raw$MPS_ORTH)) # text "NA" from March 2020 on
)
# Before 1992 a few days carry two announcements (a discount rate change in
# the morning, an open market operation at 11:30). One daily return cannot
# tell them apart, so their surprises add up; the first one's time is kept.
sums <- rowsum(fomc[c("mps", "mps_orth")], format(fomc$date))
fomc <- fomc[!duplicated(fomc$date), ]
fomc[c("mps", "mps_orth")] <- sums[format(fomc$date), ]
rownames(fomc) <- NULL

market <- es_french_factors("ff3_daily")
market <- as.data.frame(market[market$date >= from & market$date <= to, c("date", "market", "rf")])

# French files quote percent with two decimals, so integer hundredths of a
# percent hold them exactly and compress well.
industries <- function(name) {
  x <- as.data.frame(frenchdata::download_french_data(name)$subsets$data[[1]])
  date <- as.Date(as.character(x$date), "%Y%m%d")
  keep <- date >= from & date <= to
  m <- as.matrix(x[keep, -1])
  m[m <= -99.99] <- NA # the library's missing-value code
  m <- round(100 * m)
  storage.mode(m) <- "integer"
  rownames(m) <- format(date[keep])
  m
}

saveRDS(
  list(
    fomc = fomc, market = market,
    ind10 = industries("10 Industry Portfolios [Daily]"),
    ind49 = industries("49 Industry Portfolios [Daily]")
  ),
  "vignettes/articles/data/fomc.rds",
  compress = "xz"
)
```

``` r

x <- readRDS("data/fomc.rds")
str(x$fomc)
#> 'data.frame':    354 obs. of  5 variables:
#>  $ date       : Date, format: "1988-02-04" "1988-02-05" ...
#>  $ time       : chr  "11:30am" "11:30am" "11:30am" "11:30am" ...
#>  $ unscheduled: logi  TRUE TRUE FALSE FALSE TRUE TRUE ...
#>  $ mps        : num  -0.00869 0.01141 0.0093 0.01309 0.03036 ...
#>  $ mps_orth   : num  -3.87e-02 2.54e-03 -8.52e-05 -4.21e-02 -5.19e-03 ...
```

A daily return cannot see when a surprise arrives during the day, so the
announcement time decides the event day: an announcement after the 16:00
close is news for the next session (`after_close`), and one on a
weekend, such as the emergency cut of Sunday 15 March 2020, for the next
trading day. The surprise of 17 September 2001 is missing, which drops
that day as the paper did.

``` r

fomc <- x$fomc[!is.na(x$fomc$mps), ]
fomc$announced <- as.POSIXct(paste(fomc$date, fomc$time),
  format = "%Y-%m-%d %I:%M%p", tz = "America/New_York"
)
range(fomc$date)
#> [1] "1988-02-04" "2023-12-13"
```

The industry files hold returns in hundredths of a percent, so `long()`
turns them into the long format
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
takes. `study()` pairs every “firm” with every announcement between two
dates and builds the event study data: one row per firm and
announcement, with a 240-day estimation window that ends ten days before
the event.

``` r

long <- function(m) {
  data.frame(
    firm = rep(colnames(m), each = nrow(m)), date = as.Date(rownames(m)),
    ret = as.vector(m) / 1e4
  )
}
study <- function(returns, from = "1988-01-01", to = "2023-12-31") {
  ev <- fomc[fomc$date >= as.Date(from) & fomc$date <= as.Date(to), ]
  ev <- merge(data.frame(firm = unique(returns$firm)), ev, by = NULL)
  es_data(returns, ev,
    market_data = x$market, market = "market", rf = "rf",
    event_date = "announced", after_close = "16:00",
    event_window = c(-1, 1), quiet = TRUE
  )
}
market <- data.frame(firm = "Market", date = x$market$date, ret = x$market$market)
```

## 3. The market’s reaction

The market itself is the only “firm” here, so a market model would
explain its return perfectly. The constant-mean model is the right
benchmark: the abnormal return is the day’s return minus its mean over
the estimation window, and the regression of day-0 abnormal returns on
the surprise is the paper’s regression up to the intercept.

``` r

bk <- c("1989-06-01", "2002-12-31")
fit_bk <- es_fit(study(market, bk[1], bk[2]), model = "mean")
day0 <- es_car(fit_bk, c(0, 0))
nrow(day0)
#> [1] 139
outliers <- as.Date(c(
  "1991-08-21", "1992-07-02", "1998-10-15", "2001-01-03", "2001-03-20", "2001-04-18"
))
mkt_cs <- list(
  "All events" = es_cross_section(day0, I(100 * car) ~ mps),
  "Without outliers" = es_cross_section(day0[!day0$date %in% outliers, ], I(100 * car) ~ mps),
  "Orthogonalized" = es_cross_section(day0, I(100 * car) ~ mps_orth)
)
es_table(mkt_cs)
#>  Term        All events Without outliers Orthogonalized
#>  (Intercept) 0.206**    0.161**          0.214***      
#>              (2.58)     (2.25)           (2.65)        
#>  mps         -6.310***  -3.435***                      
#>              (-3.34)    (-2.80)                        
#>  mps_orth                                -7.432***     
#>                                          (-3.70)       
#>  N           139        133              139           
#>  R-squared   0.166      0.065            0.180         
#> Dependent variable: CAR. Values in parentheses: t statistics. Standard errors: HC3. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

`I(100 * car)` puts the abnormal return in percent, so the coefficients
read as the paper’s. Standard errors are HC3, a small-sample refinement
of the heteroskedasticity-consistent errors the paper uses.

Over the paper’s sample a one-percentage-point surprise tightening
lowers the market by 6.31% on the day (t = -3.34), against 4.68% in the
paper, and the surprise explains 17% of the variance of event-day
returns, against 17%. A surprise 25-basis-point cut is worth 1.6% on the
day. Without the six outliers the coefficient shrinks to -3.43 (paper:
-2.55) and stays significant. For the same surprise measured over 30
minutes, Bauer and Swanson (2023, Table 3) report a response of -5.39%
in S&P 500 futures over 1988-2019: a daily return adds the rest of the
day’s news, which widens the standard error but should not move the
slope much. The orthogonalized surprise gives a similar answer, so the
result does not come from the part of the surprise that earlier news
predicts.

``` r

lab <- day0[day0$date %in% outliers, ]
lab$text <- sub("^0", "", format(lab$date, "%d %b %Y"))
lab$vjust <- ifelse(lab$date %in% as.Date(c("1998-10-15", "1992-07-02")), 1.6, -0.6) # avoid overlaps
ggplot(day0, aes(mps * 100, car * 100)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_smooth(method = "lm", formula = y ~ x, colour = "#1d5f99", fill = "#1d5f99", alpha = 0.15) +
  geom_point(colour = "grey30", size = 1.4) +
  geom_point(data = lab, colour = "#9e2a2b", size = 1.8) +
  geom_text(data = lab, aes(label = text, vjust = vjust), size = 3, hjust = -0.1, colour = "#9e2a2b") +
  labs(
    x = "Monetary policy surprise (basis points)", y = "Market abnormal return on the day (%)",
    title = "FOMC days, June 1989 to December 2002"
  )
```

**FOMC days, June 1989 to December 2002**  

As in the paper’s Figure 1, the slope is visible to the eye, and the
largest gains come from the intermeeting cuts of October 1998, January
2001 and April 2001.

## 4. Every industry shares the date

The industry analysis treats each of the ten industry portfolios as a
firm, so each FOMC day is ten events with the same event date. Their
abnormal returns share that day’s market-wide news, so they are
correlated, and tests that treat the 1390 events as independent
overstate significance. Here the constant-mean model asks whether stocks
earn unusual returns on FOMC days on average, the question behind Lucca
and Moench’s (2015) pre-announcement drift:

``` r

d10 <- study(long(x$ind10), bk[1], bk[2])
fit10_mean <- es_fit(d10, model = "mean")
tests <- c("t", "bmp", "kp", "kp_overlap", "cluster", "date_portfolio")
fomc_days <- es_test(fit10_mean, test = tests, window = c(0, 0))
es_table(fomc_days)
#>  Window N    CAAR (%) Median (%) % positive t       BMP t   KP t kp_overlap t
#>  (0,0)  1390 0.217    0.182      57.8       6.20*** 7.59*** 0.69 3.01***     
#>  Clustered t date_portfolio z
#>  2.79***     3.37***         
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

All six tests share one estimate: on an announcement day the average
industry earns 0.22% more than its usual daily return. The
cross-sectional t and BMP tests count every industry-day as independent.
The Kolari-Pynnonen adjustment assumes every pair of events is as
correlated as their estimation-window residuals, which is right for
events on one date but far too strong here: two events on different FOMC
days have overlapping estimation windows, and so correlated residuals,
yet event-day returns weeks apart. The overlap-weighted version (Kolari,
Pape and Pynnonen 2018) counts only pairs that share event days, and the
event-date clustered t and the date-portfolio test treat each date as
one observation. These three agree that the effect is about half as
significant as the naive tests say.
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md)
makes the same point by collapsing the events into one portfolio per
date:

``` r

fit_dates <- es_fit(es_portfolio(d10, by = "event_date"), model = "mean")
es_table(es_test(fit_dates, test = c("t", "bmp"), window = c(0, 0)))
#>  Window N   CAAR (%) Median (%) % positive t       BMP t  
#>  (0,0)  139 0.217    0.094      59.0       2.79*** 3.02***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

[`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
reruns the FOMC-day result, the constant-mean model’s average day-0
abnormal return of the ten industries over the paper’s sample with the
event-date clustered t test, under every standard alternative. The
placebo check is left out: each pseudo-sample rebuilds all 1390 events,
and even 30 of them would take longer than the rest of this article. The
other checks take a few minutes:

``` r

rob <- es_robustness(d10,
  model = "mean", test = "cluster", window = c(0, 0), seed = 1, quiet = TRUE,
  checks = c("tests", "models", "windows", "estimation", "bootstrap", "diagnose", "mde")
)
rob
#> <es_robustness> baseline CAAR(0,0) = 0.0022 (mean, cluster test, p = 0.006), 1390 events
#>   Specifications with the baseline's sign, and also significant at 0.05:
#>  check      specs same_sign significant
#>  tests      8     8/8       7/8        
#>  models     5     1/5       1/5        
#>  windows    3     3/3       3/3        
#>  estimation 9     9/9       9/9        
#>  bootstrap  2     2/2       2/2        
#>   Diagnostics flag `correlation`, `kp_calibration`, `skewness`, `tails`. Tests robust to them: `corrado`, `cz_sign`, `grank`, `sq`, `grank_z`
#>   Minimum detectable CAR(0,0): 0.0010 (power 80%, alpha 0.05)
#>   Every specification: tidy(x). Curve: autoplot(x). Report: es_report(x)
```

The FOMC-day gain keeps its sign and significance under every test of
the battery except the full Kolari-Pynnonen adjustment, which is too
strong here for the reason given above. The diagnostics flag skewed and
fat-tailed abnormal returns and recommend rank tests, and the Corrado
and generalized rank tests reject too (p = 0.0028 and 0.0034). Every
window, every estimation window and both bootstraps, including the wild
bootstrap clustered by announcement date, keep the sign and the
significance.

The model check is the exception, and it is not a failure. Every model
that subtracts the market’s return, from market-adjusted returns to the
CAPM, puts the average abnormal return between -0.046% and -0.012%, with
no p-value below 0.08. The gain on FOMC days is a gain of the whole
market, so a benchmark that contains the market’s own return on the day
removes the effect being measured. What is left is each industry’s
departure from its beta, the subject of the next section.

In the specification curve the 4 models that subtract the market are the
only estimates near zero, and every other specification lies at or above
the baseline:

``` r

autoplot(rob) +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(y = "Average day-0 abnormal return", title = "FOMC-day abnormal return of ten industries, 1989-2002")
```

**FOMC-day abnormal return of ten industries, 1989-2002**  
Dashed line: baseline estimate

## 5. Which industries react more?

The same clustering matters for the cross-sectional regression. Each
industry gets its own intercept and its own slope on the surprise, with
standard errors clustered by event date, so the joint tests below
account for the correlation across industries. With the constant-mean
model the slope is the industry’s total response; with the market model
it is the response beyond what the industry’s beta and the market’s own
response imply, the comparison in the paper’s Figure 5.

``` r

fit10_mkt <- es_fit(d10, model = "market")
industry_cs <- function(fit) {
  es_cross_section(fit, I(100 * car) ~ 0 + firm + firm:mps,
    window = c(0, 0), se = "cluster", cluster = "date"
  )
}
cs_raw <- industry_cs(fit10_mean)
cs_beyond <- industry_cs(fit10_mkt)
slopes <- function(cs) {
  k <- grepl(":mps$", cs$coef$term)
  data.frame(
    industry = sub("^firm(.*):mps$", "\\1", cs$coef$term[k]),
    estimate = cs$coef$estimate[k], se = cs$coef$std_error[k]
  )
}
beta <- tapply(fit10_mkt$params$beta_market, fit10_mkt$params$firm, mean)
ind <- merge(slopes(cs_raw), slopes(cs_beyond), by = "industry", suffixes = c("", "_beyond"))
ind$beta <- beta[ind$industry]
ind$capm <- ind$beta * b$estimate[2] # the paper's equation (9)
ind <- ind[order(ind$estimate), c("industry", "beta", "capm", "estimate", "se", "estimate_beyond", "se_beyond")]
print(ind, digits = 2, row.names = FALSE)
#>  industry beta capm estimate  se estimate_beyond se_beyond
#>     HiTec 1.41 -8.9   -11.12 4.4           -1.09      1.62
#>     Durbl 0.98 -6.2    -9.37 2.1           -3.85      1.42
#>     Other 0.97 -6.1    -7.12 2.0           -1.13      0.54
#>     Shops 1.04 -6.6    -6.95 2.1           -1.16      1.23
#>     Telcm 0.98 -6.2    -6.83 1.7           -1.10      1.27
#>     Manuf 0.92 -5.8    -5.25 1.4           -0.15      0.50
#>      Hlth 1.01 -6.4    -1.96 1.8            3.00      1.20
#>     NoDur 0.86 -5.4    -1.88 1.2            1.99      0.91
#>     Enrgy 0.63 -4.0    -1.58 1.6            0.93      1.28
#>     Utils 0.48 -3.0    -0.54 1.6            1.36      1.40
```

`capm` is the response the industry’s beta predicts, beta times the
market’s own response of -6.31; `estimate` is the industry’s total
response, and `estimate_beyond` the part its beta does not explain.

Two joint questions need the full covariance matrix of the slopes, which
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
returns as `vcov`: do all industries respond alike, and do any respond
beyond their beta?

``` r

wald <- function(cs, R) {
  d <- R %*% cs$coef$estimate
  w <- drop(crossprod(d, solve(R %*% cs$vcov %*% t(R), d)))
  c(chisq = w, df = nrow(R), p_value = stats::pchisq(w, nrow(R), lower.tail = FALSE))
}
S <- diag(nrow(cs_raw$coef))[grep(":mps$", cs_raw$coef$term), ] # selects the ten slopes
w_equal <- wald(cs_raw, S[-1, ] - S[rep(1, 9), ]) # all slopes equal
w_zero <- wald(cs_beyond, S) # no response beyond beta
rbind(equal = w_equal, beyond_beta = w_zero)
#>                chisq df     p_value
#> equal       23.39806  9 0.005361597
#> beyond_beta 24.91785 10 0.005503409
```

High tech and durables react most and utilities, energy, health care and
nondurables least, close to the ordering the paper reports for monthly
returns, except that telecommunications moves with the market rather
than more than it. The test of equal responses gives chi-squared 23.4 on
9 degrees of freedom (p = 0.0054); the paper’s monthly data could not
reject equality. The responses beyond beta give chi-squared 24.9 (p =
0.0055): betas explain most of the pattern, and the figure shows which
industries depart from it.

``` r

ggplot(ind, aes(capm, estimate)) +
  geom_abline(colour = "grey60", linetype = 2) +
  geom_errorbar(aes(ymin = estimate - 1.28 * se, ymax = estimate + 1.28 * se),
    width = 0, colour = "grey60"
  ) +
  geom_point(colour = "#1d5f99", size = 2) +
  geom_text(aes(label = industry, vjust = ifelse(industry == "Other", 1.6, -0.5)),
    size = 3, hjust = -0.2
  ) +
  labs(
    x = "Response implied by the industry's beta (% per point of surprise)",
    y = "Estimated response (% per point of surprise)",
    title = "Industry responses to a surprise tightening",
    subtitle = "Day-0 returns, 1989-2002; bars are 80% intervals clustered by date; dashed: 45-degree line"
  )
```

**Industry responses to a surprise tightening**  
Day-0 returns, 1989-2002; bars are 80% intervals clustered by date;
dashed: 45-degree line

Points on the dashed line respond as their beta predicts. Health care
and nondurables sit well above it, defensive industries that fall less
than their betas imply, and durables below it.

The 49-industry portfolios show the same split in finer detail. Fitting
the market model to 6811 industry-days takes a minute or two:

``` r

fit49 <- es_fit(study(long(x$ind49), bk[1], bk[2]), model = "market")
s49 <- slopes(industry_cs(fit49))
ggplot(s49, aes(estimate, reorder(industry, estimate))) +
  geom_vline(xintercept = 0, colour = "grey60") +
  geom_pointrange(aes(xmin = estimate - 1.96 * se, xmax = estimate + 1.96 * se),
    colour = "#1d5f99", size = 0.2
  ) +
  labs(
    x = "Response beyond beta (% per point of surprise)", y = NULL,
    title = "49 industries, day-0 market-model abnormal returns, 1989-2002",
    subtitle = "95% intervals clustered by date"
  )
```

**49 industries, day-0 market-model abnormal returns, 1989-2002**  
95% intervals clustered by date

Of the 49 responses beyond beta, 12 are significant at 5%, where chance
alone would give two or three. Gold mining, whose shares track the price
of gold more than the stock market, falls most when policy tightens;
banks and other financial firms also fall more than their betas imply.
Food, drugs, tobacco and defence, industries whose earnings depend
little on the cycle, rise relative to their betas.

## 6. Why some industries react more

Section 5 measured how much each industry moves. Theory says why some
should move more than others, and each reason names industries. A
surprise tightening raises the cost of credit, and spending on houses,
cars and other durable goods is the spending most often paid for with
credit, so demand for them falls most (Bernanke and Kuttner 2005,
Ehrmann and Fratzscher 2004). Banks and other financial firms fund
long-term assets with short-term debt, so their values fall when rates
rise unexpectedly (English, Van den Heuvel and Zakrajsek 2018). A stock
whose cash flows lie far in the future, as in technology, loses more
value when discount rates rise. Food, drink, tobacco, drugs and
utilities sell goods whose demand depends little on credit or the cycle,
so they should lose least.

Each channel becomes a group of the 49 industries, fixed before
estimating anything in this section:

| Channel              | Industries                     | Prediction beyond beta |
|----------------------|--------------------------------|------------------------|
| Housing and durables | Autos, BldMt, Cnstr, RlEst     | falls                  |
| Finance              | Banks, Fin                     | falls                  |
| Long duration        | Hardw, Softw, Chips            | falls                  |
| Defensive            | Food, Beer, Smoke, Drugs, Util | rises                  |

Insurers are left out, because higher rates can help an insurer whose
guaranteed policies run longer than its assets. The figure of section 5
already showed banks, food, drugs and tobacco near the ends of the
ranking, so the meetings of 1989 to 2002 are not a clean test of these
groups. The meetings outside the paper’s sample are.

Each group becomes one equally weighted portfolio, and a gap portfolio
holds the housing and finance industries long and the defensive
industries short. A portfolio has one return per day, so each meeting is
one observation and the shared event date needs no correction. The
market model removes each portfolio’s beta, so the slope on the surprise
is the response beyond beta, as in section 5. One fit covers every
meeting from 1988 to 2023 except the two emergency cuts of March 2020
that section 7 discusses:

``` r

chan_sets <- list(
  Housing = c("Autos", "BldMt", "Cnstr", "RlEst"), Finance = c("Banks", "Fin"),
  Duration = c("Hardw", "Softw", "Chips"), Defensive = c("Food", "Beer", "Smoke", "Drugs", "Util")
)
chan_ret <- sapply(chan_sets, function(k) rowMeans(x$ind49[, k]))
chan_ret <- cbind(chan_ret, Gap = rowMeans(x$ind49[, unlist(chan_sets[1:2])]) - chan_ret[, "Defensive"])
fit_chan <- es_fit(study(long(chan_ret)), model = "market")
chan0 <- es_car(fit_chan, c(0, 0))
chan0 <- chan0[!chan0$date %in% as.Date(c("2020-03-03", "2020-03-15")), ]
chan0$era <- ifelse(chan0$date >= as.Date("2008-12-16"), "From 12/2008",
  ifelse(chan0$date >= as.Date(bk[1]) & chan0$date <= as.Date(bk[2]), "1989-2002", "1988-89 and 2003-08")
)
chan0$era <- factor(chan0$era, c("1989-2002", "1988-89 and 2003-08", "From 12/2008"))
chan_est <- do.call(rbind, lapply(split(chan0, chan0$era), function(k) {
  cbind(era = k$era[1], meetings = length(unique(k$date)), slopes(industry_cs(k)))
}))
chan_est$t <- chan_est$estimate / chan_est$se
print(chan_est, digits = 2, row.names = FALSE)
#>                  era meetings  industry estimate   se     t
#>            1989-2002      139 Defensive     2.79 1.16  2.41
#>            1989-2002      139  Duration    -1.52 1.91 -0.80
#>            1989-2002      139   Finance    -2.84 1.02 -2.80
#>            1989-2002      139       Gap    -4.52 1.49 -3.04
#>            1989-2002      139   Housing    -1.17 0.60 -1.94
#>  1988-89 and 2003-08       87 Defensive     0.82 1.12  0.73
#>  1988-89 and 2003-08       87  Duration     0.98 1.35  0.72
#>  1988-89 and 2003-08       87   Finance    -1.92 2.13 -0.90
#>  1988-89 and 2003-08       87       Gap    -2.95 2.72 -1.09
#>  1988-89 and 2003-08       87   Housing    -2.23 1.89 -1.18
#>         From 12/2008      125 Defensive     0.44 1.38  0.32
#>         From 12/2008      125  Duration     0.83 0.97  0.85
#>         From 12/2008      125   Finance    -0.38 2.76 -0.14
#>         From 12/2008      125       Gap    -1.94 2.42 -0.80
#>         From 12/2008      125   Housing    -2.05 1.27 -1.62
```

`industry_cs()` and `slopes()` are the helpers of section 5, here
applied to a data frame of CARs rather than a fit. With one portfolio
per channel the date clusters hold five observations each.

From 1989 to 2002 housing, finance and the defensive industries move as
predicted. Per percentage point of surprise tightening, housing and
durables lose 1.2% beyond their beta (t = -1.9), finance loses 2.8% (t =
-2.8), and the defensive industries gain 2.8% (t = 2.4). The gap
portfolio loses 4.5% (t = -3.0). Duration is the exception. High tech
reacts most of the ten industries in section 5, and the computer,
software and chip portfolio has the largest beta of the five, 1.48.
Beyond that beta it moves -1.5% (t = -0.8). Whatever higher discount
rates do to long-duration stocks on FOMC days, their beta from ordinary
days already captures it.

A t statistic over 139 meetings still leans on normal tails, and section
3 showed that a few meetings carry much of the market’s slope. A
permutation test does not need either. Shuffling the surprises across
the meetings of 1989 to 2002 breaks any link between surprise and
return, and the share of 9,999 shuffles that give a slope at least as
steep as the gap portfolio’s is its p-value:

``` r

gap_bk <- chan0[chan0$era == "1989-2002" & chan0$firm == "Gap", ]
gap_slope <- coef(lm(car ~ mps, gap_bk))[["mps"]]
set.seed(1)
perm_gap <- replicate(9999, coef(lm(gap_bk$car ~ sample(gap_bk$mps)))[[2]])
perm_p <- (1 + sum(abs(perm_gap) >= abs(gap_slope))) / (1 + length(perm_gap))
perm_p
#> [1] 8e-04
```

Only 7 of the 9,999 shuffles match it. The figure adds the meetings the
groups could not have been chosen on:

``` r

ggplot(chan_est, aes(estimate, factor(industry, rev(colnames(chan_ret))), colour = era)) +
  geom_vline(xintercept = 0, colour = "grey60") +
  geom_pointrange(aes(xmin = estimate - 1.96 * se, xmax = estimate + 1.96 * se),
    position = position_dodge(width = 0.6), size = 0.3
  ) +
  scale_colour_manual(values = c("#1d5f99", "#d08c00", "#9e2a2b")) +
  labs(
    x = "Response beyond beta (% per point of surprise)", y = NULL, colour = NULL,
    title = "Channel portfolios on FOMC days",
    subtitle = "Day-0 market-model abnormal returns, 95% intervals clustered by date"
  ) +
  theme(legend.position = "bottom")
```

**Channel portfolios on FOMC days**  
Day-0 market-model abnormal returns, 95% intervals clustered by date

Outside the paper’s sample the evidence is weaker. In 1988-89 and
2003-08, 87 meetings before the lower bound, the gap portfolio’s slope
is -3.0 (t = -1.1), and from December 2008 it is -1.9 (t = -0.8).
Housing, finance and defensive keep the sign of 1989-2002 in 6 of their
6 later estimates, and none is significant. Duration turns positive. The
later samples have little power. They hold fewer meetings, or smaller
surprises: the standard deviation of the surprise is 7.0 basis points in
1989-2002, 5.3 in 1988-89 and 2003-08 and 4.4 from December 2008, and a
daily return buries a small surprise in the rest of the day’s news
(section 7). These samples do not contradict the channels, and they do
not confirm them. Intraday returns of the industry portfolios over the
30 minutes around each announcement would.

The channels that work beyond beta are the ones that run through credit:
the demand for houses, cars and other durable goods, and the balance
sheets of banks and other financial firms. They explain why the
industries of section 5 depart from their betas, in the direction theory
predicts and with a p-value that does not depend on treating industries
on one date as independent.

## 7. Beyond the paper’s sample

The surprises run to December 2023. Over all 36 years the slope is much
weaker:

``` r

fit_all <- es_fit(study(market), model = "mean")
all0 <- es_car(fit_all, c(0, 0))
r <- es_cross_section(all0, I(100 * car) ~ mps)$residuals
head(all0[order(-abs(r)), c("date", "time", "unscheduled", "mps", "car")], 5)
#> # A tibble: 5 × 5
#>   date       time   unscheduled     mps     car
#>   <date>     <chr>  <lgl>         <dbl>   <dbl>
#> 1 2020-03-15 5:00pm TRUE        -0.213  -0.120 
#> 2 2001-01-03 1:13pm TRUE        -0.127   0.0545
#> 3 2011-08-09 2:15pm FALSE       -0.0115  0.0487
#> 4 2008-12-16 2:15pm FALSE       -0.250   0.0535
#> 5 2008-03-18 2:15pm FALSE        0.0331  0.0415
```

The largest residual by far is the emergency cut announced on Sunday 15
March 2020: a surprise easing of about 21 basis points, followed by a
12% fall in the market on Monday. With the cut of 3 March 2020 it pulls
the slope towards zero; on both days the Fed eased into news about the
pandemic that moved stocks far more than the policy surprise did. The
table drops those two days, keeps scheduled announcements only (both
cuts were unscheduled), uses the orthogonalized surprise (which the file
leaves undefined from March 2020 on) and splits the sample when the
federal funds rate reached its lower bound in December 2008, again
without the two March 2020 days:

``` r

march_2020 <- as.Date(c("2020-03-03", "2020-03-15"))
zlb <- as.Date("2008-12-16") # the funds rate target reaches 0-0.25%
full_cs <- list(
  "All" = es_cross_section(all0, I(100 * car) ~ mps),
  "No 3/2020" = es_cross_section(all0[!all0$date %in% march_2020, ], I(100 * car) ~ mps),
  "Scheduled" = es_cross_section(all0[!all0$unscheduled, ], I(100 * car) ~ mps),
  "Orth." = es_cross_section(all0, I(100 * car) ~ mps_orth),
  "To 12/2008" = es_cross_section(all0[all0$date < zlb, ], I(100 * car) ~ mps),
  "From 12/2008" = es_cross_section(
    all0[all0$date >= zlb & !all0$date %in% march_2020, ], I(100 * car) ~ mps
  )
)
es_table(full_cs)
#>  Term        All      No 3/2020 Scheduled Orth.     To 12/2008 From 12/2008
#>  (Intercept) 0.195*** 0.245***  0.236***  0.238***  0.242***   0.252*      
#>              (2.71)   (4.07)    (3.56)    (3.91)    (3.59)     (1.94)      
#>  mps         -3.349   -6.126*** -5.130**            -6.059***  -6.407      
#>              (-1.16)  (-3.89)   (-2.47)             (-3.93)    (-1.06)     
#>  mps_orth                                 -5.758***                        
#>                                           (-3.41)                          
#>  N           353      351       292       341       226        125         
#>  R-squared   0.022    0.093     0.053     0.069     0.131      0.045       
#> Dependent variable: CAR. Values in parentheses: t statistics. Standard errors: HC3. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

``` r

sl <- do.call(rbind, lapply(names(full_cs), function(n) {
  data.frame(sample = n, estimate = full_cs[[n]]$coef$estimate[2], se = full_cs[[n]]$coef$std_error[2])
}))
sl$sample <- factor(sl$sample, rev(names(full_cs)))
ggplot(sl, aes(estimate, sample)) +
  geom_vline(xintercept = 0, colour = "grey60") +
  geom_vline(xintercept = b$estimate[2], linetype = "dashed", colour = "#9e2a2b") +
  geom_pointrange(aes(xmin = estimate - 1.96 * se, xmax = estimate + 1.96 * se), colour = "#1d5f99", size = 0.3) +
  labs(
    x = "Response of the market (% per point of surprise)", y = NULL,
    title = "The market's response to a surprise tightening, 1988-2023",
    subtitle = "95% intervals from HC3 standard errors. Dashed: the estimate for 1989-2002"
  )
```

**The market's response to a surprise tightening, 1988-2023**  
95% intervals from HC3 standard errors. Dashed: the estimate for
1989-2002

The next three columns each leave out the two March 2020 days, and each
gives a negative and significant coefficient of about the size found for
1989-2002, as does the sample before the lower bound. From December 2008
on, even without March 2020, the estimate is of similar size but far
from significant. Policy then worked through forward guidance and asset
purchases, the standard deviation of the surprise fell from 6.5 to 4.9
basis points, and a daily return cannot separate such small surprises
from the rest of the day’s news. The scatter of all 353 announcements
shows both the two March 2020 days and how narrow the surprises became:

``` r

all0$era <- ifelse(all0$date < zlb, "Before December 2008", "From December 2008")
m20 <- all0[all0$date %in% march_2020, ]
m20$text <- sub("^0", "", format(m20$date, "%d %B %Y"))
ggplot(all0, aes(100 * mps, 100 * car)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_point(aes(colour = era), size = 1.4) +
  geom_text(data = m20, aes(label = text), size = 3, hjust = -0.1, colour = "grey30") +
  scale_colour_manual(values = c("#1d5f99", "#9e2a2b")) +
  labs(
    x = "Monetary policy surprise (basis points)", y = "Market abnormal return on the day (%)",
    colour = NULL, title = "FOMC days, 1988 to 2023"
  ) +
  theme(legend.position = "bottom")
```

**FOMC days, 1988 to 2023**  

## 8. What replicates

- The market’s same-day response to a surprise tightening is negative,
  large and significant over the paper’s sample, with the same share of
  explained variance, using only open data.
- Its size is sensitive to a few influential days, as the paper found.
- The industry ordering broadly matches, and market betas explain most
  of it.
- Over 1988-2023 two emergency announcements in March 2020 hide the
  relation; without them it holds. After December 2008 daily returns
  cannot detect it.
- Treating industries on a shared date as independent events overstates
  significance; date clustering, date portfolios and the
  overlap-weighted Kolari-Pynnonen test correct it.
- Beyond the paper, the departures from beta follow the credit channels.
  Fix the industries of each channel before estimating, hold each group
  as one portfolio so that every meeting is one observation, and check
  the result on meetings the groups were not chosen on. Here those
  meetings have too little power to confirm it.

## References

Bauer, M. D., & Swanson, E. T. (2023). A reassessment of monetary policy
surprises and high-frequency identification. *NBER Macroeconomics
Annual*, 37, 87-155. <https://doi.org/10.1086/723574>

Bernanke, B. S., & Kuttner, K. N. (2005). What explains the stock
market’s reaction to Federal Reserve policy? *Journal of Finance*,
60(3), 1221-1257. Working paper version: Finance and Economics
Discussion Series 2004-16, Federal Reserve Board.
<https://www.federalreserve.gov/pubs/feds/2004/200416/200416pap.pdf>

Ehrmann, M., & Fratzscher, M. (2004). Taking stock: Monetary policy
transmission to equity markets. *Journal of Money, Credit and Banking*,
36(4), 719-737. <https://doi.org/10.1353/mcb.2004.0063>

English, W. B., Van den Heuvel, S. J., & Zakrajsek, E. (2018). Interest
rate risk and bank equity valuations. *Journal of Monetary Economics*,
98, 80-97. <https://doi.org/10.1016/j.jmoneco.2018.04.010>

French, K. R. Data Library.
<https://mba.tuck.dartmouth.edu/pages/faculty/ken.french/data_library.html>

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Kolari, J. W., Pape, B., & Pynnonen, S. (2018). Event study testing with
cross-sectional correlation due to partially overlapping event windows.
SSRN working paper 3167271. <https://doi.org/10.2139/ssrn.3167271>

Kuttner, K. N. (2001). Monetary policy surprises and interest rates:
Evidence from the Fed funds futures market. *Journal of Monetary
Economics*, 47(3), 523-544.

Lucca, D. O., & Moench, E. (2015). The pre-FOMC announcement drift.
*Journal of Finance*, 70(1), 329-371.
