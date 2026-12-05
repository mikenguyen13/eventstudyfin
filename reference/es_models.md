# Expected-return models

Expected-return ("normal return") models are plain objects of class
`es_model`. Pass one to
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
by name (`model = "ff3"`) or as an object (`model = es_model_market()`).
Build your own with
[`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md)
(any OLS factor model) or
[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md)
(anything else).

## Usage

``` r
es_model_mean()

es_model_market_adjusted()

es_model_market()

es_model_capm()

es_model_ff3()

es_model_carhart()

es_model_ff5()
```

## Value

An `es_model` object.

## Details

|  |  |  |  |
|----|----|----|----|
| name | expected return | estimated | roles needed |
| `"mean"` | \\\mu_i\\ | \\\mu_i\\ | none |
| `"market_adjusted"` | \\R\_{mt}\\ | nothing | `market` |
| `"market"` | \\\alpha_i + \beta_i R\_{mt}\\ | \\\alpha_i,\beta_i\\ | `market` |
| `"capm"` | \\R\_{ft} + \beta_i (R\_{mt}-R\_{ft})\\ | \\\beta_i\\ | `mktrf`, `rf` |
| `"ff3"` | \\R\_{ft} + \alpha_i + b'(MKT,SMB,HML)\\ | \\\alpha_i, b\\ | `mktrf`, `smb`, `hml`, `rf` |
| `"carhart"` | FF3 + \\UMD\\ | \\\alpha_i, b\\ | FF3 roles + `umd` |
| `"ff5"` | FF3 + \\RMW, CMA\\ | \\\alpha_i, b\\ | FF3 roles + `rmw`, `cma` |

All estimated models are fitted by OLS on the estimation window. The
market model is the default throughout the package, following MacKinlay
(1997), who notes it improves on the constant-mean model by removing the
market component of return variance. The constant-mean model performs
surprisingly well in daily data (Brown and Warner 1985). The
market-adjusted model needs no estimation of the mean (useful when the
estimation window is contaminated) but still uses the estimation window
to estimate the abnormal-return variance for standardised tests. The
`capm` model imposes the CAPM restriction (zero intercept in excess
returns), MacKinlay's (1997) "economic model"; use `"ff3"` etc. for
unrestricted factor models, which estimate an intercept as is standard.

## References

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Carhart, M. M. (1997). On persistence in mutual fund performance.
*Journal of Finance*, 52(1), 57-82.

Fama, E. F., & French, K. R. (1993). Common risk factors in the returns
on stocks and bonds. *Journal of Financial Economics*, 33(1), 3-56.

Fama, E. F., & French, K. R. (2015). A five-factor asset pricing model.
*Journal of Financial Economics*, 116(1), 1-22.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

Sharpe, W. F. (1964). Capital asset prices: A theory of market
equilibrium under conditions of risk. *Journal of Finance*, 19(3),
425-442.

## See also

Other models:
[`es_beta_path()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_beta_path.md),
[`es_control_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md),
[`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md),
[`es_list_models()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_models.md),
[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md),
[`es_models_extra`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md),
[`es_models_tv`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)

## Examples

``` r
es_model_market()
#> <es_model> market: Market model
#>   Requires roles: market
#>   OLS with intercept, regressors: market
#>   Reference: MacKinlay (1997); Fama, Fisher, Jensen and Roll (1969)
es_list_models()
#> # A tibble: 20 × 5
#>    name             label                              requires source reference
#>    <chr>            <chr>                              <chr>    <chr>  <chr>    
#>  1 mean             Constant mean return               ""       built… MacKinla…
#>  2 market_adjusted  Market-adjusted return             "market" built… Brown an…
#>  3 market           Market model                       "market" built… MacKinla…
#>  4 capm             CAPM (zero intercept, excess retu… "mktrf,… built… Sharpe (…
#>  5 ff3              Fama-French three-factor           "mktrf,… built… Fama and…
#>  6 carhart          Carhart four-factor                "mktrf,… built… Carhart …
#>  7 ff5              Fama-French five-factor            "mktrf,… built… Fama and…
#>  8 control          Difference in means (control firm… ""       built… Goldsmit…
#>  9 did              Difference in differences (contro… ""       built… Goldsmit…
#> 10 synth            Synthetic control (w >= 0)         ""       built… Goldsmit…
#> 11 sdid             Synthetic difference in differenc… ""       built… Arkhange…
#> 12 gsynth           Generalized synthetic control (r … ""       built… Xu (2017…
#> 13 scholes_williams Scholes-Williams market model      "market" built… Scholes …
#> 14 dimson           Dimson market model (1 leads/lags) "market" built… Dimson (…
#> 15 trade_to_trade   Trade-to-trade market model (WLS)  "market" built… Maynes a…
#> 16 garch            Market model, GARCH(1,1) errors    "market" built… Bollersl…
#> 17 gjr_garch        Market model, GJR-GARCH(1,1) erro… "market" built… Glosten,…
#> 18 egarch           Market model, EGARCH(1,1) errors   "market" built… Nelson (…
#> 19 rolling          Rolling market model (60 days)     "market" built… Chow (19…
#> 20 dcc              Market model, DCC-GARCH(1,1) beta  "market" built… Engle (2…
```
