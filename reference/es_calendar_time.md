# Calendar-time portfolio regression

The calendar-time portfolio (CTP) approach (Jaffe 1974; Mandelker 1974;
advocated for long horizons by Fama 1998 and Mitchell and Stafford 2000)
forms, on each trading date, an equal-weighted portfolio of all firms
whose event happened `window[1]` to `window[2]` trading days earlier,
and regresses the portfolio return on the factors of an expected-return
model. The intercept (alpha) is the average daily abnormal return of
event firms and its t-statistic is robust to cross-sectional
correlation, because the portfolio is a single time series.

## Usage

``` r
es_calendar_time(
  x,
  window = c(1L, 250L),
  model = "ff3",
  min_firms = 1L,
  weights = NULL,
  regression = c("ols", "wls"),
  loadings = c("constant", "firm"),
  se = c("classical", "HC1", "HAC"),
  lag = NULL,
  rebalance = c("fixed", "buy_hold")
)
```

## Arguments

- x:

  An `es_data` object in the calendar layout.

- window:

  Holding period `c(start, end)` in trading days relative to each event.
  It need not lie inside the event window. Default `c(1, 250)`, about
  one trading year after the event.

- model:

  An OLS factor model with intercept (name or object). Default `"ff3"`,
  as in Mitchell and Stafford (2000).

- min_firms:

  Minimum number of firms in the portfolio for a date to enter the
  regression.

- weights:

  `NULL` (equal weights), the name of a positive numeric event column
  used as value weights, or time-varying weights: a data frame with
  columns `firm`, `date` and `weight`, used lagged one period (see
  Details).

- regression:

  `"ols"` (default) or `"wls"` (weights proportional to the number of
  firms in the portfolio).

- loadings:

  `"constant"` (default: one regression of the portfolio return on the
  factors) or `"firm"` (each member's own pre-event loadings; see
  Details).

- se:

  `"classical"` (default), `"HC1"` or `"HAC"` (Newey-West).

- lag:

  Number of lags for `se = "HAC"`; default \\\lfloor 4 (T/100)^{2/9}
  \rfloor\\.

- rebalance:

  `"fixed"` (default: each member is reset to its weight every period)
  or `"buy_hold"` (weights drift with each member's return since the
  weight was set). See Details.

## Value

An object of class `es_calendar_time` with elements `coef` (tibble:
`term`, `estimate`, `std_error`, `statistic`, `df`, `p_value`),
`portfolio` (tibble of daily portfolio returns and firm counts),
`model`, `window`, `sigma`, `r_squared`, `n_days`, `n_events`, `excess`
(whether returns were measured in excess of `rf`), `weights` (`"equal"`,
the column name, or `"table"` for a data frame), `lagged_weights`,
`rebalance`, `loadings`, `n_no_loadings` (events left out for lack of an
estimation window), `se` and `lag`. With `loadings = "firm"`,
`portfolio` also has the daily abnormal return `ar`, and `coef` has only
`alpha`.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the cumulative abnormal portfolio return over calendar time.

## Details

**No survivorship filter.** The portfolio is built from the full return
history stored in `x` (`x$returns`), not from the event panel. A firm is
in the portfolio on every date of its holding window on which it has a
return, and leaves when its returns stop (for example at delisting). No
estimation window is needed, so newly listed firms (IPOs) and later
delisted firms are kept. Every event with a known firm and a trading
date counts, including events that
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
dropped under its estimation-window or event-window rules. A firm counts
once per date even if two of its events overlap.

**Excess returns.** Factor models with `excess = TRUE` (`"ff3"`,
`"carhart"`, `"ff5"`) regress \\R_p - R_f\\ on the factors. For
`model = "market"`, if an `rf` role is available the regression is run
in excess returns, \\R_p - R_f = \alpha + \beta (R_m - R_f)\\ (Jensen's
alpha; Fama 1998). Without `rf` it uses raw returns, and the printed
output says so.

Only OLS factor models with an intercept (built-in `"market"`, `"ff3"`,
`"carhart"`, `"ff5"`, or your own
[`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md))
are allowed.

**Weighting.** Portfolios are equal-weighted by default. `weights =`
names an event column (for example market capitalisation at the event
date) for a value-weighted portfolio: each event firm keeps that weight
throughout its holding period. For value weights updated every period,
as in Fama (1998), give time-varying weights instead: a data frame with
columns `firm`, `date` and `weight`, such as daily or monthly market
capitalisation. A firm's weight on date \\t\\ is then its latest weight
dated before \\t\\, so the portfolio uses no information from \\t\\, as
in
[`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md).
Missing weights are skipped, and a firm with no earlier weight stays out
of the portfolio until it has one. Fama (1998) and Mitchell and Stafford
(2000) stress that equal- and value-weighted results can differ a lot,
because long-run anomalies concentrate in small firms. Report both.

**Rebalancing.** `rebalance = "fixed"` (default) resets every member to
its weight each period: equal weights rebalanced daily, or the
event-date value held throughout. Rebalancing to equal or other fixed
weights biases the mean portfolio return upward, because bid-ask bounce
and other noise in prices add to the measured return of the rebalanced
portfolio (Blume and Stambaugh 1983; Roll 1983).
`rebalance = "buy_hold"` lets each member's weight grow with its own
gross return since the weight was set. For equal or event-column weights
that is the date the firm entered the portfolio, so equal weights give
the buy-and-hold equal-weighted portfolio and market capitalisation at
the event tracks each member's current market value. For time-varying
weights it is the date of the latest weight: with daily market values
the two settings agree, and with monthly ones the weights are reset each
month and drift in between. A missing return leaves the weight
unchanged. Members leave when their returns stop (for example at
delisting) and the weights of the others are renormalised. Holding
periods and lags count periods of the trading calendar, so the same
rules apply to monthly returns.

**Standard errors.** `se = "classical"` (default) is OLS; `"HC1"` is
White's heteroskedasticity-robust estimator, useful because the number
of firms in the portfolio, and so its variance, changes over time;
`"HAC"` is Newey and West (1987) with a Bartlett kernel and `lag` lags
(default \\\lfloor 4 (T/100)^{2/9} \rfloor\\), robust also to the
autocorrelation that overlapping holding periods create.

**WLS.** `regression = "wls"` weights each day by the number of firms in
the portfolio, since an average of \\n_t\\ roughly independent residuals
has variance \\\sigma^2/n_t\\: days with thin portfolios no longer
dominate the alpha (Fama 1998; Mitchell and Stafford 2000). Combine with
`se = "HC1"` or `"HAC"` if the \\1/n_t\\ variance model is only
approximate, for example under cross-correlation.

**Time-varying loadings.** One regression gives the portfolio constant
factor loadings, although its members, and so its exposures, change from
day to day (Fama 1998; Mitchell and Stafford 2000). With
`loadings = "firm"` each member keeps its own loadings, estimated by
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
on its estimation window: its abnormal return on day \\t\\ is \\AR\_{it}
= R\_{it} - R\_{ft} - \hat b_i' f_t\\, without the estimation-window
intercept, so the portfolio's benchmark moves with its composition. The
daily portfolio abnormal return is the (weighted) mean over current
members, the calendar-time abnormal return of Jaffe (1974) and Mandelker
(1974) and the mean monthly abnormal return of Lyon, Barber and Tsai
(1999), and `alpha` is its time-series mean, tested with the same
`regression`, `se` and `lag` choices. Events without an estimation
window (IPOs) have no loadings and are left out; their number is
reported.

## References

Blume, M. E., & Stambaugh, R. F. (1983). Biases in computed returns: An
application to the size effect. *Journal of Financial Economics*, 12(3),
387-404.

Newey, W. K., & West, K. D. (1987). A simple, positive semi-definite,
heteroskedasticity and autocorrelation consistent covariance matrix.
*Econometrica*, 55(3), 703-708.

Fama, E. F. (1998). Market efficiency, long-term returns, and behavioral
finance. *Journal of Financial Economics*, 49(3), 283-306.

Jaffe, J. F. (1974). Special information and insider trading. *Journal
of Business*, 47(3), 410-428.

Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

Mandelker, G. (1974). Risk and return: The case of merging firms.
*Journal of Financial Economics*, 1(4), 303-335.

Jensen, M. C. (1968). The performance of mutual funds in the period
1945-1964. *Journal of Finance*, 23(2), 389-416.

Mitchell, M. L., & Stafford, E. (2000). Managerial decisions and
long-term stock price performance. *Journal of Business*, 73(3),
287-329.

Roll, R. (1983). On computing mean returns and the small firm premium.
*Journal of Financial Economics*, 12(3), 371-386.

## See also

Other outputs:
[`es_aggregate`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md)

## Examples

``` r
d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf")
ct <- es_calendar_time(d, window = c(1, 60), model = "market")
ct
#> <es_calendar_time> Market model (excess returns), holding window (1,60), equal-weighted, OLS, classical standard errors
#>   40 events, 307 portfolio days, mean 7.8 firms per day, R-squared 0.601
#>   Daily alpha = 0.00030 (t = 0.60, p = 0.552), excess returns
autoplot(ct)

tidy(ct)
#> # A tibble: 2 × 6
#>   term       estimate std.error statistic    df  p.value
#>   <chr>         <dbl>     <dbl>     <dbl> <int>    <dbl>
#> 1 alpha      0.000304  0.000510     0.595   305 5.52e- 1
#> 2 beta_mktrf 1.06      0.0493      21.4     305 9.74e-63
# value-weighted (size is log market cap in sim_events), Newey-West errors
d$events$mcap <- exp(d$events$size)
es_calendar_time(d,
  window = c(1, 60), model = "market", weights = "mcap",
  se = "HAC"
)
#> <es_calendar_time> Market model (excess returns), holding window (1,60), value (`mcap`)-weighted, OLS, HAC standard errors (5 lags)
#>   40 events, 307 portfolio days, mean 7.8 firms per day, R-squared 0.442
#>   Daily alpha = 0.00032 (t = 0.46, p = 0.647), excess returns
# each member's own pre-event beta instead of one portfolio beta
es_calendar_time(d, window = c(1, 60), model = "market", loadings = "firm")
#> <es_calendar_time> Market model (excess returns), holding window (1,60), equal-weighted, firm loadings, OLS, classical standard errors
#>   40 events, 307 portfolio days, mean 7.8 firms per day, 0 events without an estimation window left out
#>   Daily alpha = 0.00027 (t = 0.53, p = 0.594), excess returns
# buy-and-hold equal weights: equal at entry, then drifting with returns
es_calendar_time(d, window = c(1, 60), model = "market", rebalance = "buy_hold")
#> <es_calendar_time> Market model (excess returns), holding window (1,60), equal-weighted, buy-and-hold, OLS, classical standard errors
#>   40 events, 307 portfolio days, mean 7.8 firms per day, R-squared 0.591
#>   Daily alpha = 0.00035 (t = 0.67, p = 0.502), excess returns
# value weights updated daily from lagged market values (a made-up path:
# the event-date value compounded with the firm's returns)
mv <- sim_returns[order(sim_returns$firm, sim_returns$date), c("firm", "date", "ret")]
mv$weight <- d$events$mcap[match(mv$firm, d$events$firm)] *
  stats::ave(1 + mv$ret, mv$firm, FUN = cumprod)
es_calendar_time(d, window = c(1, 60), model = "market", weights = mv)
#> <es_calendar_time> Market model (excess returns), holding window (1,60), value (`table`, lagged)-weighted, OLS, classical standard errors
#>   40 events, 307 portfolio days, mean 7.8 firms per day, R-squared 0.452
#>   Daily alpha = 0.00043 (t = 0.62, p = 0.539), excess returns
```
