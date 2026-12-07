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

es_model_ff6()

es_model_q4()

es_model_q5()

es_model_sy4()

es_model_dhs3()

es_model_bs6()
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
| `"ff6"` | FF5 + \\UMD\\ | \\\alpha_i, b\\ | FF5 roles + `umd` |
| `"q4"` | MKT + \\ME, IA, ROE\\ | \\\alpha_i, b\\ | `mktrf`, `me`, `ia`, `roe`, `rf` |
| `"q5"` | q4 + \\EG\\ | \\\alpha_i, b\\ | q4 roles + `eg` |
| `"sy4"` | MKT + \\SMB\_{SY}, MGMT, PERF\\ | \\\alpha_i, b\\ | `mktrf`, `smb_sy`, `mgmt`, `perf`, `rf` |
| `"dhs3"` | MKT + \\PEAD, FIN\\ | \\\alpha_i, b\\ | `mktrf`, `pead`, `fin`, `rf` |
| `"bs6"` | \\MKT,SMB,IA,ROE,UMD,HML_m\\ | \\\alpha_i, b\\ | `mktrf`, `smb`, `ia`, `roe`, `umd`, `hml_m`, `rf` |

The Carhart model is the four-factor model, sometimes called FF4. FF6
adds momentum to FF5 (Fama and French 2018). The q-factor model (`"q4"`)
prices returns by investment and profitability (Hou, Xue and Zhang 2015)
and `"q5"` adds expected growth (Hou, Mo, Xue and Zhang 2021). `"sy4"`
is the mispricing model of Stambaugh and Yuan (2017), `"dhs3"` the
behavioural model of Daniel, Hirshleifer and Sun (2020), and `"bs6"` the
six-factor model Barillas and Shanken (2018) select across these
families, with the timely value factor of Asness and Frazzini (2013).
[`es_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factors.md)
downloads the factors of any of these models in the role names above, so
several models can be compared on one
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md).
All use the Fama-French market factor `mktrf`: the q-factor market of
Hou, Xue and Zhang correlates 0.9999 with it in daily data from 1967 to
2025. The Stambaugh-Yuan size factor is built differently from the
Fama-French one (daily correlation 0.88) and has its own role, `smb_sy`.
DHS factors are published monthly only. For a model on many factors at
once, see
[`es_model_zoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_zoo.md).

Which model to use matters little over short daily windows, where the
abnormal return is dominated by the event-day move, and much more for
long-horizon buy-and-hold returns and calendar-time alphas (Kothari and
Warner 2007).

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

Asness, C., & Frazzini, A. (2013). The devil in HML's details. *Journal
of Portfolio Management*, 39(4), 49-68.

Barillas, F., & Shanken, J. (2018). Comparing asset pricing models.
*Journal of Finance*, 73(2), 715-754.

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Carhart, M. M. (1997). On persistence in mutual fund performance.
*Journal of Finance*, 52(1), 57-82.

Daniel, K., Hirshleifer, D., & Sun, L. (2020). Short- and long-horizon
behavioral factors. *Review of Financial Studies*, 33(4), 1673-1736.

Fama, E. F., & French, K. R. (1993). Common risk factors in the returns
on stocks and bonds. *Journal of Financial Economics*, 33(1), 3-56.

Fama, E. F., & French, K. R. (2015). A five-factor asset pricing model.
*Journal of Financial Economics*, 116(1), 1-22.

Fama, E. F., & French, K. R. (2018). Choosing factors. *Journal of
Financial Economics*, 128(2), 234-252.

Hou, K., Mo, H., Xue, C., & Zhang, L. (2021). An augmented q-factor
model with expected growth. *Review of Finance*, 25(1), 1-41.

Hou, K., Xue, C., & Zhang, L. (2015). Digesting anomalies: An investment
approach. *Review of Financial Studies*, 28(3), 650-705.

Kothari, S. P., & Warner, J. B. (2007). Econometrics of event studies.
In B. E. Eckbo (Ed.), *Handbook of Empirical Corporate Finance* (Vol. 1,
pp. 3-36). Elsevier.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

Sharpe, W. F. (1964). Capital asset prices: A theory of market
equilibrium under conditions of risk. *Journal of Finance*, 19(3),
425-442.

Stambaugh, R. F., & Yuan, Y. (2017). Mispricing factors. *Review of
Financial Studies*, 30(4), 1270-1315.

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
