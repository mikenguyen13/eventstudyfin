# Extending eventstudyfin: your own models and tests

``` r

library(eventstudyfin)
d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf",
             factors = c(smb = "smb", hml = "hml"))
```

Models and tests are plain R objects. Built-ins are constructed the same
way as yours, so anything a built-in can do, yours can too.

## Roles

[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
maps your columns to *roles*: `market`, `rf`, derived `mktrf`, and any
factor names you pass in `factors`. Models refer to roles, never to
column names, so a model works on any dataset that supplies its roles.

``` r

names(d$panel)
#>  [1] "event_id"   "firm"       "event_time" "date"       "window"    
#>  [6] "ret"        "market"     "rf"         "smb"        "hml"       
#> [11] "mktrf"
```

## A new OLS factor model

``` r

two_factor <- es_linear_model("mkt_smb", regressors = c("market", "smb"),
                              label = "Market + size")
two_factor
#> <es_model> mkt_smb: Market + size
#>   Requires roles: market, smb
#>   OLS with intercept, regressors: market, smb
fit <- es_fit(d, model = two_factor)
head(fit$params)
#> # A tibble: 6 × 8
#>   event_id        firm  n_estimation    df  sigma     alpha beta_market beta_smb
#>   <chr>           <chr>        <int> <int>  <dbl>     <dbl>       <dbl>    <dbl>
#> 1 F001_2016-11-25 F001           240   237 0.0156 -0.00311        0.649  -0.463 
#> 2 F002_2016-02-05 F002           240   237 0.0276 -0.00275        0.965  -0.218 
#> 3 F003_2016-06-21 F003           240   237 0.0140  0.000527       1.30   -0.0547
#> 4 F004_2016-10-11 F004           240   237 0.0247  0.00126        1.32    0.647 
#> 5 F005_2016-08-18 F005           240   237 0.0101 -0.000753       1.37   -0.329 
#> 6 F006_2016-06-13 F006           240   237 0.0224 -0.00183        0.491  -0.541
```

Arguments: `intercept` (estimate alpha?), `excess` (subtract `rf` from
the return?), `offset` (a role added with coefficient one, e.g. the
market-adjusted model is
`es_linear_model("ma", intercept = FALSE, offset = "market")`). The
exact OLS prediction-error variance is handled for you.

## Any other model

[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md)
takes a `fit` function (estimation-window rows in, a list with `coef`,
`sigma`, `df`, `residuals` out) and a `predict` function. Here a robust
market model estimated by least absolute deviations through iteratively
reweighted least squares:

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
    list(coef = c(alpha = b[1], beta = b[2]), sigma = sqrt(sum(e^2) / df),
         df = df, residuals = e)
  },
  predict = function(fitted, newdata) {
    fitted$coef[["alpha"]] + fitted$coef[["beta"]] * newdata$market
  },
  requires = "market",
  label = "Market model (LAD)"
)
fit_lad <- es_fit(d, lad_market)
es_test(fit_lad, test = c("t", "bmp"))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (-1,1)    40   0.0185      3.09 0.00368 ***   Cros… car               -1
#> 2 bmp   (-1,1)    40   0.0185      3.39 0.00159 ***   Boeh… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

Without a `forecast_cov` function, standardised tests use $`\sigma_i^2`$
without the estimation-error correction; supply one if your model has a
closed form.

## A new test

A test is a function of a context object `ctx` (documented in
[`?es_test_method`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_method.md))
returning a statistic and its null distribution. The p-value and the
`alternative` are handled for you.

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
fit <- es_fit(d)
es_test(fit, test = list(wilcoxon, "t", "bmp"))
#> # A tibble: 3 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 wilc… (-1,1)    40   0.0186      3.08 0.00208 ***   Wilc… car               -1
#> 2 t     (-1,1)    40   0.0186      3.14 0.00322 ***   Cros… car               -1
#> 3 bmp   (-1,1)    40   0.0186      3.46 0.00133 ***   Boeh… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
```

## Registering by name

Registration lets you (or a colleague’s script) refer to your objects by
name. It lasts for the R session and is the package’s only mutable
state; passing objects directly is the most reproducible choice.

``` r

es_register_test(wilcoxon)
es_register_model(two_factor)
es_test(es_fit(d, "mkt_smb"), test = c("wilcoxon", "bmp"))
#> # A tibble: 2 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 wilc… (-1,1)    40   0.0180      2.96 0.00311 ***   Wilc… car               -1
#> 2 bmp   (-1,1)    40   0.0180      3.35 0.00178 ***   Boeh… car               -1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>
es_unregister("wilcoxon", "test")
es_unregister("mkt_smb", "model")
```

## Catching errors programmatically

Every error has class `eventstudyfin_error` plus a specific subclass, so
pipelines can react to them:

``` r

res <- tryCatch(es_fit(d, "ff5"),
                eventstudyfin_error_missing_role = function(e) {
                  message("Missing roles: ",
                          paste(e$missing_roles, collapse = ", "))
                  NULL
                })
#> Missing roles: rmw, cma
```
