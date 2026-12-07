# Factor-zoo model: principal components of many factors

Expected returns from the market and the first `k` principal components
of a large set of factor returns, the "factor zoo" (Feng, Giglio and Xiu
2020), such as the 153 factors of Jensen, Kelly and Pedersen (2023) from
[`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md).
In each event's estimation window the factors are centred (and scaled
when `scale = TRUE`), their principal components are computed, and the
firm's excess return is regressed by OLS on the `extra` roles and the
first `k` components: \$\$R\_{it} - R\_{ft} = \alpha_i + \beta_i' X_t +
\gamma_i' W_k' D^{-1} (Z_t - \bar Z) + \varepsilon\_{it}\$\$ where
\\Z_t\\ holds the zoo factors, \\\bar Z\\ and \\D\\ their
estimation-window means and standard deviations (\\D = I\\ when
`scale = FALSE`), and \\W_k\\ the first `k` principal directions.
Event-window factors are projected on the same estimation-window
directions, so nothing from the event window enters the fit. The sign
and order of the components are set anew in each window, so compare
abnormal returns across events, not the coefficients on `pc1`, `pc2`.

## Usage

``` r
es_model_zoo(
  factors = NULL,
  k = 5L,
  extra = "mktrf",
  excess = TRUE,
  scale = TRUE
)
```

## Arguments

- factors:

  Roles of the zoo factors. `NULL` (default) uses every factor role of
  the data except `market`, `rf`, `mktrf` and `extra`.

- k:

  Number of components: a whole number, or `"er"` for the
  eigenvalue-ratio choice.

- extra:

  Roles kept as regressors next to the components. Default `"mktrf"`,
  the excess market return. Use
  [`character()`](https://rdrr.io/r/base/character.html) for none.

- excess:

  Model returns in excess of the `rf` role? With `excess = FALSE` and
  `extra = "market"` it is the market model plus components, for data
  without a risk-free rate.

- scale:

  Scale each factor to unit variance before the components are computed?
  Zoo factors differ in volatility, so the default `TRUE` keeps a few
  volatile ones from dominating.

## Value

An `es_model`.
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
reports per event the coefficients on `extra` and on `pc1`, `pc2`, ...,
and the parameters `k`, `n_factors` (the factors used) and `zoo_r2`, the
share of their variance the components explain.

## Details

Factors start and stop at different dates. Each event uses the factors
observed on every day of its estimation and event windows (reported as
`n_factors`), so a gap in one factor does not drop the event.

**Why components and not the factors themselves.** A firm regression on
150 factors over 250 days overfits: the estimation-window residuals are
too small and every standardised test rejects too often. A few
components span most of the zoo's common variation (Kozak, Nagel and
Santosh 2020). Because the directions \\W_k\\ depend only on factor
returns, the abnormal-return variance is the exact OLS prediction-error
formula (MacKinlay 1997, eq. 7-8) given the factors, as for any other
linear model. Selecting factors by the firm's own returns, as a lasso
would, breaks that formula.

**How many components.** `k = "er"` picks, per estimation window, the
number that maximises the ratio of adjacent eigenvalues (Ahn and
Horenstein 2013), between 1 and 20.

## References

Ahn, S. C., & Horenstein, A. R. (2013). Eigenvalue ratio test for the
number of factors. *Econometrica*, 81(3), 1203-1227.

Feng, G., Giglio, S., & Xiu, D. (2020). Taming the factor zoo: A test of
new factors. *Journal of Finance*, 75(3), 1327-1370.

Jensen, T. I., Kelly, B., & Pedersen, L. H. (2023). Is there a
replication crisis in finance? *Journal of Finance*, 78(5), 2465-2518.

Kozak, S., Nagel, S., & Santosh, S. (2020). Shrinking the cross-section.
*Journal of Financial Economics*, 135(2), 271-292.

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
[`es_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md),
[`es_models_extra`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md),
[`es_models_tv`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)

## Examples

``` r
# Ten simulated zoo factors driven by two common shocks
set.seed(1)
md <- data.frame(date = sort(unique(sim_returns$date)))
n <- nrow(md)
common <- matrix(rnorm(2 * n, 0, 0.01), n)
zoo <- common %*% matrix(rnorm(20), 2) + matrix(rnorm(10 * n, 0, 0.003), n)
md[paste0("f", 1:10)] <- zoo
md$rf <- 0
md$mkt <- aggregate(ret ~ date, sim_returns, mean)$ret
d <- es_data(sim_returns, sim_events,
  market_data = md, market = "mkt", rf = "rf",
  factors = paste0("f", 1:10)
)
fit <- es_fit(d, model = es_model_zoo(k = 2))
head(fit$params[c("event_id", "k", "zoo_r2", "beta_mktrf", "beta_pc1")])
#> # A tibble: 6 × 5
#>   event_id            k zoo_r2 beta_mktrf   beta_pc1
#>   <chr>           <int>  <dbl>      <dbl>      <dbl>
#> 1 F001_2016-11-25     2  0.951      0.654  0.000117 
#> 2 F002_2016-02-05     2  0.952      1.31   0.000314 
#> 3 F003_2016-06-21     2  0.953      1.35   0.0000903
#> 4 F004_2016-10-11     2  0.951      1.34   0.000252 
#> 5 F005_2016-08-18     2  0.951      1.29  -0.000178 
#> 6 F006_2016-06-13     2  0.953      0.627 -0.000246 
```
