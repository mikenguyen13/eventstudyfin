# Cross-sectional regression of abnormal returns

Regresses event-level CARs (or BHARs) on firm and event characteristics,
the second stage of most event studies: *which* firms reacted more?

## Usage

``` r
es_cross_section(
  x,
  formula,
  window = NULL,
  measure = c("car", "bhar"),
  weights = c("ols", "wls"),
  se = c("HC3", "HC0", "HC1", "HC2", "classical", "cluster"),
  cluster = "date",
  portfolio = FALSE,
  data = NULL
)
```

## Arguments

- x:

  An `es_fit`, or a data frame of event-level results such as
  [`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  output (WLS then needs `var_car`, clustering by `"date"` needs
  `trading_date`).

- formula:

  Model formula with the measure on the left, e.g.
  `car ~ size + surprise`. Variables come from the event table (columns
  you put in `events` are carried along) and from `data`.

- window:

  Window for the CAR or BHAR. Default `c(-1, 1)` for CARs.

- measure:

  `"car"` (default) or `"bhar"`.

- weights:

  `"ols"` (default), `"wls"` (inverse CAR variance), the name of a
  numeric event column with non-negative weights such as market
  capitalisation (WLS with those weights), or `"per_firm"` (WLS with
  each firm counted once). A column called `per_firm` is an error, so
  the keyword cannot be mistaken for it.

- se:

  `"HC3"` (default), `"HC0"`, `"HC1"`, `"HC2"`, `"classical"` or
  `"cluster"`.

- cluster:

  One or two clustering variables for `se = "cluster"`: `"date"` or
  event column names. Default `"date"`.

- portfolio:

  Use the Sefcik-Thompson portfolio standard errors?

- data:

  Optional data frame of further event characteristics with an
  `event_id` column, joined to the event table.

## Value

An object of class `es_cross_section` with `coef` (tibble: `term`,
`estimate`, `std_error`, `statistic`, `df`, `p_value`, `stars`), `vcov`,
`vif` (variance inflation factor \\1/(1-R_j^2)\\ of each regressor,
uncentred without an intercept; above 10 is the usual multicollinearity
flag), `n`, `r_squared`, `adj_r_squared`, `data` (the estimation
sample), `formula` and the settings.
[`tidy()`](https://generics.r-lib.org/reference/tidy.html),
[`glance()`](https://generics.r-lib.org/reference/glance.html),
[`print()`](https://rdrr.io/r/base/print.html); combine several in
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
for a regression table.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the coefficients with confidence intervals.

## Details

\$\$CAR_i = X_i'\gamma + u_i.\$\$

**Weights.** CARs of volatile stocks are noisier, so OLS on CARs is
inefficient and its classical standard errors are wrong.
`weights = "wls"` weights each event by the inverse variance of its CAR,
\\1/\widehat{Var}(CAR_i) = 1/(\hat\sigma_i^2 \iota'C_i\iota)\\ from the
estimation window (for BHARs \\1/(\hat\sigma_i^2 L_i)\\), as recommended
by Karafiath (1994) and Chandra and Balachandran (1990). Weighting by
inverse variance is the same as regressing standardised CARs scaled the
same way. Your own weights answer a different question: with market
capitalisation the coefficients describe the average dollar rather than
the average firm, and `"per_firm"` gives each event the weight 1/(number
of its firm's events in the sample), so serial announcers count once.
Events with a missing or zero weight are dropped. Every standard error
below applies to any weights, as the sandwich forms for weighted least
squares (what
[`sandwich::vcovHC()`](https://zeileis.codeberg.page/sandwich/reference/vcovHC.html)
and
[`sandwich::vcovCL()`](https://zeileis.codeberg.page/sandwich/reference/vcovCL.html)
give for `lm(weights = )`).

**Standard errors.** `"HC3"` (default) is the jackknife-like
heteroskedasticity-consistent estimator of MacKinnon and White (1985),
which keeps its size in the small samples typical of event studies (Long
and Ervin 2000); White's (1980) `"HC0"`, its \\n/(n-k)\\ version `"HC1"`
(Stata's `robust`), `"HC2"`, `"classical"` and `"cluster"` are also
available. With 40 events, HC1 rejected a true null slope 8% of the time
at the 5% level in simulations; HC3, 6%. With `se = "cluster"`,
`cluster` names one or two variables: `"date"` (the event's trading
date, for events that share calendar dates and hence market-wide shocks)
or any event column such as an industry code. Two variables give two-way
clustering (Cameron, Gelbach and Miller 2011; Petersen 2009). Clustered
t statistics use \\G-1\\ degrees of freedom with \\G\\ the smallest
number of clusters.

**Portfolio approach.** With `portfolio = TRUE` (an `es_fit` input and
CARs only), inference follows Sefcik and Thompson (1986): each
coefficient \\\hat\gamma_k = \sum_i w\_{ki} CAR_i\\ is the CAR of a
portfolio with weights \\w_k\\, the \\k\\-th row of \\(X'\Omega
X)^{-1}X'\Omega\\. Its standard error comes from the time series of that
portfolio's abnormal returns in the estimation window (aligned by
relative day), \\se_k = \sqrt{L}\\ s_k\\, so it absorbs cross-sectional
correlation and heteroskedasticity of returns; the t statistic has
\\T-1\\ degrees of freedom. Estimates equal the regression's; only the
standard errors change. Because the variance comes from the estimation
window, it misses event-induced variance: when the event doubles return
variance, the slope test rejects a true null about twice as often as it
should (as Patell's test does). The heteroskedasticity-consistent errors
use event-window CARs and do not.

## References

Cameron, A. C., Gelbach, J. B., & Miller, D. L. (2011). Robust inference
with multiway clustering. *Journal of Business & Economic Statistics*,
29(2), 238-249.

Chandra, R., & Balachandran, B. V. (1990). A synthesis of alternative
testing procedures in event studies. *Contemporary Accounting Research*,
6(2), 611-640.

Karafiath, I. (1994). On the efficiency of least squares regression with
security abnormal returns as the dependent variable. *Journal of
Financial and Quantitative Analysis*, 29(2), 279-300.

Long, J. S., & Ervin, L. H. (2000). Using heteroscedasticity consistent
standard errors in the linear regression model. *The American
Statistician*, 54(3), 217-224.

MacKinnon, J. G., & White, H. (1985). Some heteroskedasticity-consistent
covariance matrix estimators with improved finite sample properties.
*Journal of Econometrics*, 29(3), 305-325.

Petersen, M. A. (2009). Estimating standard errors in finance panel data
sets. *Review of Financial Studies*, 22(1), 435-480.

Sefcik, S. E., & Thompson, R. (1986). An approach to statistical
inference in cross-sectional models with security abnormal returns as
dependent variable. *Journal of Accounting Research*, 24(2), 316-334.

White, H. (1980). A heteroskedasticity-consistent covariance matrix
estimator and a direct test for heteroskedasticity. *Econometrica*,
48(4), 817-838.

## See also

Other analyses:
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md),
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md),
[`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md),
[`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md),
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md),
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
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
cs <- es_cross_section(fit, car ~ size + true_beta, window = c(-1, 1))
cs
#> <es_cross_section> CAR(-1,1) on 40 events: OLS, HC3 standard errors
#>  term        estimate std_error t     p_value sig
#>  (Intercept) 0.03356  0.04535   0.74  0.464      
#>  size        0.00104  0.00566   0.18  0.855      
#>  true_beta   -0.02357 0.02158   -1.09 0.282      
#>   R-squared 0.037, adjusted -0.015; largest VIF 1.0 (true_beta)
autoplot(cs)

es_cross_section(fit, car ~ size, weights = "wls", se = "HC3")
#> <es_cross_section> CAR(-1,1) on 40 events: WLS, HC3 standard errors
#>  term        estimate std_error t     p_value sig
#>  (Intercept) 0.04799  0.03312   1.45  0.156      
#>  size        -0.00414 0.00461   -0.90 0.375      
#>   R-squared 0.030, adjusted 0.004; largest VIF 1.0 (size)
fit$events$mcap <- exp(fit$events$size) # `size` is log market cap
es_cross_section(fit, car ~ true_beta, weights = "mcap")
#> <es_cross_section> CAR(-1,1) on 40 events: WLS by mcap, HC3 standard errors
#>  term        estimate std_error t     p_value sig
#>  (Intercept) 0.08469  0.03392   2.50  0.017   ** 
#>  true_beta   -0.05601 0.03211   -1.74 0.089   *  
#>   R-squared 0.104, adjusted 0.080; largest VIF 1.0 (true_beta)
es_cross_section(fit, car ~ size, portfolio = TRUE)
#> <es_cross_section> CAR(-1,1) on 40 events: OLS, portfolio standard errors
#>  term        estimate std_error t    p_value sig
#>  (Intercept) 0.00663  0.02880   0.23 0.818      
#>  size        0.00165  0.00403   0.41 0.683      
#>   R-squared 0.004, adjusted -0.023; largest VIF 1.0 (size)
```
