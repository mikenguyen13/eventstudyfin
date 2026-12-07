# Market models with time-varying beta

Two market models whose beta changes over the estimation window, used
like any other model (`es_fit(d, model = es_model_dcc())`):

## Usage

``` r
es_model_rolling(width = 60L, min_obs = 30L)

es_model_dcc()
```

## Arguments

- width:

  For `es_model_rolling()`: window length in trading days.

- min_obs:

  For `es_model_rolling()`: fewest complete days a window needs.

## Value

An `es_model` object.

## Details

|  |  |  |  |
|----|----|----|----|
| name | expected return | variance of AR | beta |
| `"rolling"` | \\\alpha + \beta R\_{mt}\\, OLS on the `width` days nearest the event | \\\sigma^2\\ of those days | constant |
| `"dcc"` | \\\mu_i + \beta\_{T+k}(R\_{mt} - \mu_m)\\ | forecast \\h\_{11,T+k}(1 - \rho\_{T+k}^2)\\ | \\H\_{12,t}/H\_{22,t}\\, DCC-GARCH(1,1) |

**Rolling window.** The market model is fitted by OLS on the `width`
trading days of the estimation window nearest the event (the last ones
for a pre-event window, the first for a post-event one), so expected
returns use the most recent beta. The window is not rolled into the
event window, where the event itself would contaminate the beta. Sigma,
the degrees of freedom (`width - 2` with no missing days) and the
prediction-error correction \\X_0(X_s'X_s)^{-1}X_0'\\ all come from that
sub-sample. Estimation-window residuals are those of the same fitted
model on every estimation day. Rolling regressions of the same width
over the whole estimation window describe how stable the beta was:
`fit$params` reports the mean, SD, minimum and maximum of that beta path
(`beta_mean`, `beta_sd`, `beta_min`, `beta_max`) and a Chow (1960) test
of equal intercept and slope before and within the sub-sample (`chow_f`,
F with 2 and \\n - 4\\ df, and `chow_p`; `NA` with fewer than 3 earlier
days). A small `chow_p` says the recent beta differs from the earlier
one, the case for a rolling window; a large one favours the more precise
full-window market model. Fewer than `min_obs` complete days in the
sub-sample is an error (the event is dropped).

**DCC-GARCH.** Firm and market returns are demeaned and each gets a
GARCH(1,1) (Bollerslev 1986) fitted by variance-targeted Gaussian QML.
The correlation of the standardised residuals \\z_t\\ follows Engle's
(2002) DCC(1,1), \$\$Q_t = (1 - a - b)\bar{Q} + a z\_{t-1}z\_{t-1}' + b
Q\_{t-1},\quad \rho_t = q\_{12,t}/\sqrt{q\_{11,t}q\_{22,t}},\$\$ with
correlation targeting (\\\bar{Q}\\ the sample correlation of \\z_t\\),
\\a, b \ge 0\\, \\a + b \< 1\\, fitted by QML on the correlation part of
the likelihood. The beta is the conditional regression slope \\\beta_t =
H\_{12,t}/H\_{22,t} = \rho_t \sqrt{h\_{1t}/h\_{2t}}\\ (Bollerslev, Engle
and Wooldridge 1988).

In the event window, \\k\\ days after the last estimation day \\T\\, the
variances are the GARCH \\k\\-step forecasts and the correlation is
Engle and Sheppard's (2001) forecast \\\rho\_{T+k} \approx \bar{\rho} +
(a + b)^{k-1}(\rho\_{T+1} - \bar{\rho})\\. The expected return is the
conditional mean of the firm given the market under the fitted bivariate
model, \\\mu_i + \beta\_{T+k}(R\_{mt} - \mu_m)\\, so the intercept
\\\mu_i - \beta\_{T+k}\mu_m\\ moves with the beta; with constant
variances and correlation it is exactly the OLS market model. The
abnormal return variance is the forecast *residual* variance of the firm
given the market, \\h\_{11,T+k}(1 - \rho\_{T+k}^2)\\, one value per
event day, not the firm's total variance or an average of past
variances. As for the GARCH models
([es_models_extra](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md)),
the market-model term \\X_0(X'X)^{-1}X_0'\\ is added for estimation
error in the mean (exact in the constant-parameter limit), and the
degrees of freedom are \\n - 2\\ for the intercept and slope of the mean
equation; the variance parameters are not counted. For a post-event
estimation window the long-run (unconditional) forecasts are used. If
the DCC likelihood cannot be maximised the model falls back to a
constant correlation (\\a = b = 0\\) with a warning.

`fit$params` holds `dcc_a`, `dcc_b`, `dcc_persistence` (\\a + b\\),
`rho_bar`, the GARCH parameters of each leg (`firm_omega`, `firm_arch`,
`firm_garch`, `firm_persistence`, and the same for `market_`), the
summaries of the in-sample beta path (`beta_mean`, `beta_sd`,
`beta_min`, `beta_max`, `beta_last`) and `dcc_converged`. The
coefficients `alpha` and `beta_market` are the one-step-ahead values
\\\mu_i - \beta\_{T+1}\mu_m\\ and \\\beta\_{T+1}\\.
[`es_beta_path()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_beta_path.md)
returns the whole beta path of either model.

## References

Bollerslev, T. (1986). Generalized autoregressive conditional
heteroskedasticity. *Journal of Econometrics*, 31(3), 307-327.

Bollerslev, T., Engle, R. F., & Wooldridge, J. M. (1988). A capital
asset pricing model with time-varying covariances. *Journal of Political
Economy*, 96(1), 116-131.

Chow, G. C. (1960). Tests of equality between sets of coefficients in
two linear regressions. *Econometrica*, 28(3), 591-605.

Engle, R. F. (2002). Dynamic conditional correlation: A simple class of
multivariate generalized autoregressive conditional heteroskedasticity
models. *Journal of Business & Economic Statistics*, 20(3), 339-350.

Engle, R. F., & Sheppard, K. (2001). Theoretical and empirical
properties of dynamic conditional correlation multivariate GARCH. NBER
Working Paper 8554.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

## See also

Other models:
[`es_beta_path()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_beta_path.md),
[`es_char_benchmark()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_char_benchmark.md),
[`es_control_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md),
[`es_factor_roles()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factor_roles.md),
[`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md),
[`es_list_models()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_models.md),
[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md),
[`es_model_world()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_world.md),
[`es_model_zoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_zoo.md),
[`es_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md),
[`es_models_extra`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md)

## Examples

``` r
d <- es_data(sim_returns, sim_events, market = "mkt")
r <- es_fit(d, model = es_model_rolling(width = 60))
r$params[, c("event_id", "beta_market", "beta_sd", "chow_p")]
#> # A tibble: 40 × 4
#>    event_id        beta_market beta_sd chow_p
#>    <chr>                 <dbl>   <dbl>  <dbl>
#>  1 F001_2016-11-25       0.596   0.217 0.582 
#>  2 F002_2016-02-05       0.789   0.275 0.114 
#>  3 F003_2016-06-21       1.17    0.113 0.211 
#>  4 F004_2016-10-11       1.25    0.332 0.496 
#>  5 F005_2016-08-18       1.63    0.124 0.0388
#>  6 F006_2016-06-13       0.676   0.250 0.463 
#>  7 F007_2016-05-24       1.79    0.298 0.0796
#>  8 F008_2016-02-24       1.60    0.254 0.0690
#>  9 F009_2016-01-01       0.859   0.216 0.754 
#> 10 F010_2016-03-31       1.19    0.121 0.862 
#> # ℹ 30 more rows
g <- es_fit(es_data(sim_returns, sim_events[1:5, ], market = "mkt"), model = es_model_dcc())
g$params[, c("event_id", "beta_market", "dcc_a", "dcc_b")]
#> # A tibble: 5 × 4
#>   event_id        beta_market    dcc_a dcc_b
#>   <chr>                 <dbl>    <dbl> <dbl>
#> 1 F001_2016-11-25       0.529 0.0684   0.779
#> 2 F002_2016-02-05       1.06  0.0321   0.900
#> 3 F003_2016-06-21       1.33  0.000972 0.976
#> 4 F004_2016-10-11       1.31  0        0    
#> 5 F005_2016-08-18       1.35  0.00553  0.966
```
