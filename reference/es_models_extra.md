# Expected-return models for thin trading and time-varying volatility

Models beyond OLS factor models, used like any other
(`es_fit(d, model = "garch")`):

## Usage

``` r
es_model_scholes_williams()

es_model_dimson(lags = 1L)

es_model_trade_to_trade()

es_model_garch(variance = c("garch", "gjr", "egarch"))
```

## Arguments

- lags:

  For `es_model_dimson()`: number of leads and lags \\K\\.

- variance:

  For `es_model_garch()`: `"garch"`, `"gjr"` or `"egarch"`.

## Value

An `es_model` object.

## Details

|  |  |  |  |
|----|----|----|----|
| name | expected return | variance of AR | use when |
| `"scholes_williams"` | \\\alpha + \beta^{SW} R\_{mt}\\ | \\\sigma^2\\ | non-synchronous trading biases OLS betas |
| `"dimson"` | \\\alpha + (\sum\_{k=-K}^{K}\beta_k) R\_{mt}\\ | \\\sigma^2\\ | as above, `K` leads and lags |
| `"trade_to_trade"` | \\n_t\alpha + \beta R\_{mt}^{(n_t)}\\ | \\n_t\sigma^2\\ | thinly traded stocks (returns span \\n_t\\ days) |
| `"garch"`, `"gjr_garch"`, `"egarch"` | \\\alpha + \beta R\_{mt}\\ | conditional \\h_t\\ forecast | volatility clustering |

**Scholes and Williams (1977)**: \\\beta^{SW} = (\beta^- + \beta^0 +
\beta^+)/(1 + 2\rho_m)\\, the slopes on the lagged, contemporaneous and
leading market return over \\1 + 2\rho_m\\, with \\\rho_m\\ the
first-order autocorrelation of the market; \\\alpha = \bar R_i -
\beta^{SW}\bar R_m\\.

**Dimson (1979)**: one regression on \\R\_{m,t-K},\dots,R\_{m,t+K}\\;
the beta is the sum of the slopes. Expected returns use the summed beta
on the contemporaneous market return, as in the original.

For both, the prediction-error correction uses the market-model formula
\\X_0(X'X)^{-1}X_0'\\, an approximation.

**Trade-to-trade (Maynes and Rumsey 1993)**: build the data with
`es_data(trade_to_trade = TRUE)`, which compounds the market over the
\\n_t\\ days each return spans and records `gap` \\= n_t\\. The model is
fitted by weighted least squares with weights \\1/n_t\\, since the
variance of a multi-day return grows with its length, and abnormal
returns are standardised by \\\sigma\sqrt{n_t}\\.

**GARCH family**: the mean is the OLS market model; the residual
variance follows a GARCH(1,1) (Bollerslev 1986), GJR-GARCH (Glosten,
Jagannathan and Runkle 1993) or EGARCH(1,1) (Nelson 1991), fitted by
Gaussian quasi-maximum likelihood on the estimation-window residuals.
Event-window abnormal returns keep the market-model mean but are
standardised by the forecast conditional variance at each event day, so
a volatile period before the event no longer inflates standardised tests
(Savickas 2003). Fitted parameters are in `fit$params` (`omega`, `arch`,
`garch`, `gamma`, `persistence`).

## References

Bollerslev, T. (1986). Generalized autoregressive conditional
heteroskedasticity. *Journal of Econometrics*, 31(3), 307-327.

Dimson, E. (1979). Risk measurement when shares are subject to
infrequent trading. *Journal of Financial Economics*, 7(2), 197-226.

Glosten, L. R., Jagannathan, R., & Runkle, D. E. (1993). On the relation
between the expected value and the volatility of the nominal excess
return on stocks. *Journal of Finance*, 48(5), 1779-1801.

Maynes, E., & Rumsey, J. (1993). Conducting event studies with thinly
traded stocks. *Journal of Banking and Finance*, 17(1), 145-157.

Nelson, D. B. (1991). Conditional heteroskedasticity in asset returns: A
new approach. *Econometrica*, 59(2), 347-370.

Savickas, R. (2003). Event-induced volatility and tests for abnormal
performance. *Journal of Financial Research*, 26(2), 165-178.

Scholes, M., & Williams, J. (1977). Estimating betas from nonsynchronous
data. *Journal of Financial Economics*, 5(3), 309-327.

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
[`es_models_tv`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)

## Examples

``` r
d <- es_data(sim_returns, sim_events, market = "mkt")
es_fit(d, model = "scholes_williams")
#> <es_fit> Scholes-Williams market model, 40 events
#>   Estimation window: (-250,-11); event window: (-10,10)
#>   Median estimation obs: 240; median sigma: 0.0192
#>   AAR(0) = 0.01711 (t = 5.95); CAAR(-10,10) = 0.01987
#>   Next: es_test(fit, window = c(-1, 1)), es_car(), es_aar(), autoplot()
es_fit(d, model = es_model_dimson(lags = 2))
#> <es_fit> Dimson market model (2 leads/lags), 40 events
#>   Estimation window: (-250,-11); event window: (-10,10)
#>   Median estimation obs: 240; median sigma: 0.0193
#>   AAR(0) = 0.01720 (t = 5.93); CAAR(-10,10) = 0.01925
#>   Next: es_test(fit, window = c(-1, 1)), es_car(), es_aar(), autoplot()
g <- es_fit(d, model = "garch")
head(g$params)
#> # A tibble: 6 × 12
#>   event_id firm  n_estimation    df  sigma    alpha beta_market   omega     arch
#>   <chr>    <chr>        <int> <dbl>  <dbl>    <dbl>       <dbl>   <dbl>    <dbl>
#> 1 F001_20… F001           240   238 0.0158 -2.80e-3       0.667 2.95e-7 5.26e-18
#> 2 F002_20… F002           240   238 0.0276 -2.70e-3       0.972 1.03e-4 4.83e- 2
#> 3 F003_20… F003           240   238 0.0140  5.49e-4       1.30  2.85e-5 1.13e- 2
#> 4 F004_20… F004           240   238 0.0249  9.60e-4       1.31  7.33e-7 5.26e-18
#> 5 F005_20… F005           240   238 0.0102 -6.26e-4       1.38  2.44e-6 1.89e- 2
#> 6 F006_20… F006           240   238 0.0225 -1.61e-3       0.497 6.01e-7 5.26e-18
#> # ℹ 3 more variables: gamma <dbl>, garch <dbl>, persistence <dbl>
```
