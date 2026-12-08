# Market-wide event studies: announcement-day regressions

Events that hit the whole market on one date (central bank meetings,
macroeconomic releases, elections) leave no unaffected firms to compare
with, so the cross-sectional machinery does not apply. The standard
design is a time-series regression of a market-level outcome (an index
return, a yield or exchange-rate change) on event-day dummies, \$\$y_t =
a + \sum\_{k} b_k D\_{t,k} + e_t,\$\$ where \\D\_{t,k} = 1\\ if date
\\t\\ is \\k\\ trading days from an event; \\b_0\\ is the extra mean
outcome on announcement days (Savor and Wilson 2013) and leads capture
pre-announcement drift (Lucca and Moench 2015). Standard errors are
Newey-West by default because daily outcomes are autocorrelated and
heteroskedastic.

## Usage

``` r
es_market_event(
  data,
  events,
  outcome,
  date = "date",
  event_date = "event_date",
  surprise = NULL,
  window = c(0L, 0L),
  se = c("HAC", "HC1", "classical"),
  lag = NULL
)
```

## Arguments

- data:

  Date-level data frame with `date` and the outcome column(s).

- events:

  Event dates: a Date vector, or a data frame with `event_date` (and
  `surprise`).

- outcome:

  Outcome column(s) of `data`.

- date, event_date:

  Column names.

- surprise:

  Optional column of `events` with the news surprise.

- window:

  Event days `c(start, end)` with their own dummy. Events on non-trading
  dates move to the next date in `data`.

- se:

  `"HAC"` (Newey-West), `"HC1"` or `"classical"` errors for the dummy
  regression.

- lag:

  Newey-West lag; default \\\lfloor 4(n/100)^{2/9}\rfloor\\.

## Value

An object of class `es_market_event` with `days` (per outcome and event
day: `estimate`, `std_error`, `statistic`, `p_value`), `cumulative` (the
sum of the event-day coefficients over `window`), `surprise` (if given:
intercept and slope per outcome) and `n_events`.
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns
`days`;
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
plots the event-day coefficients.

## Details

With `surprise`, the summed outcome over `window` is also regressed on
the surprise across events, \\\sum_k y\_{e+k} = c + \gamma s_e + u_e\\
with HC1 errors: the response to news, as for monetary policy surprises
measured from futures prices (Kuttner 2001; Gurkaynak, Sack and Swanson
2005) or macro surprises against survey medians (Andersen, Bollerslev,
Diebold and Vega 2003; see
[`es_surprise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_surprise.md)).
When other news lands in the same window or the surprise is noisy,
[`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md)
estimates the response by heteroskedasticity-based identification.

## References

Andersen, T. G., Bollerslev, T., Diebold, F. X., & Vega, C. (2003).
Micro effects of macro announcements: Real-time price discovery in
foreign exchange. *American Economic Review*, 93(1), 38-62.

Gurkaynak, R. S., Sack, B., & Swanson, E. T. (2005). Do actions speak
louder than words? The response of asset prices to monetary policy
actions and statements. *International Journal of Central Banking*,
1(1), 55-93.

Kuttner, K. N. (2001). Monetary policy surprises and interest rates:
Evidence from the Fed funds futures market. *Journal of Monetary
Economics*, 47(3), 523-544.

Lucca, D. O., & Moench, E. (2015). The pre-FOMC announcement drift.
*Journal of Finance*, 70(1), 329-371.

Newey, W. K., & West, K. D. (1987). A simple, positive semi-definite,
heteroskedasticity and autocorrelation consistent covariance matrix.
*Econometrica*, 55(3), 703-708.

Savor, P., & Wilson, M. (2013). How much do investors care about
macroeconomic risk? Evidence from scheduled economic announcements.
*Journal of Financial and Quantitative Analysis*, 48(2), 343-375.

## See also

Other analyses:
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md),
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md),
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md),
[`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md),
[`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md),
[`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md),
[`es_model_check()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_check.md),
[`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md),
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md),
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md),
[`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md),
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
set.seed(1)
days <- seq(as.Date("2020-01-01"), by = "day", length.out = 1000)
mkt <- data.frame(date = days, ret = rnorm(1000, 0.0003, 0.01))
fomc <- data.frame(event_date = days[seq(20, 1000, by = 45)])
fomc$surprise <- rnorm(nrow(fomc), 0, 0.05)
hit <- match(fomc$event_date, days)
mkt$ret[hit] <- mkt$ret[hit] + 0.004 - 0.05 * fomc$surprise
me <- es_market_event(mkt, fomc, "ret", surprise = "surprise", window = c(-1, 1))
me
#> <es_market_event> 22 events, window (-1,1), HAC errors
#>   ret: cumulative event effect 0.00549 (t = 1.53, p = 0.125)
#>     response to surprise -0.0375 (t = -0.61, p = 0.547, 22 events)
```
