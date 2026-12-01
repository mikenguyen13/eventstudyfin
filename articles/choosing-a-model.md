# Choosing an expected-return model

``` r

library(eventstudyfin)
es_list_models()
#> # A tibble: 12 × 5
#>    name            label                               requires source reference
#>    <chr>           <chr>                               <chr>    <chr>  <chr>    
#>  1 mean            Constant mean return                ""       built… MacKinla…
#>  2 market_adjusted Market-adjusted return              "market" built… Brown an…
#>  3 market          Market model                        "market" built… MacKinla…
#>  4 capm            CAPM (zero intercept, excess retur… "mktrf,… built… Sharpe (…
#>  5 ff3             Fama-French three-factor            "mktrf,… built… Fama and…
#>  6 carhart         Carhart four-factor                 "mktrf,… built… Carhart …
#>  7 ff5             Fama-French five-factor             "mktrf,… built… Fama and…
#>  8 control         Difference in means (control firms) ""       built… Goldsmit…
#>  9 did             Difference in differences (control… ""       built… Goldsmit…
#> 10 synth           Synthetic control (w >= 0)          ""       built… Goldsmit…
#> 11 sdid            Synthetic difference in differences ""       built… Arkhange…
#> 12 gsynth          Generalized synthetic control (r b… ""       built… Xu (2017…
```

## What a model does

The abnormal return is $`AR_{it} = R_{it} - E[R_{it} \mid X_t]`$. The
model supplies $`E[R_{it} \mid X_t]`$, estimated on the estimation
window, and the variance of the prediction error used by standardised
tests. For every OLS model the package uses the exact prediction-error
variance $`\sigma_i^2(1 + x_t'(X'X)^{-1}x_t)`$ (MacKinlay 1997, eq. 8),
not just $`\sigma_i^2`$.

## The built-in models

| model | expected return | when to use |
|----|----|----|
| `mean` | estimation-window mean | Benchmark; surprisingly hard to beat in short-window daily studies (Brown and Warner 1985). |
| `market_adjusted` | market return | When the estimation window is unavailable or contaminated; no beta risk adjustment. |
| `market` (default) | $`\alpha_i + \beta_i R_{mt}`$ | The standard for short windows (MacKinlay 1997). |
| `capm` | $`R_f + \beta_i(R_m - R_f)`$ | Imposes the CAPM restriction (no alpha). |
| `ff3` | $`R_f + \alpha_i + b' (MKT, SMB, HML)`$ | Fama and French (1993); long windows, size/value tilted samples. |
| `carhart` | FF3 + momentum | Carhart (1997); momentum-sorted samples. |
| `ff5` | FF3 + RMW + CMA | Fama and French (2015). |
| `control`, `did` | mean return of control firms (+ pre-event gap) | Treatment as good as random across firms (Goldsmith-Pinkham and Lyu 2025). |
| `synth`, `sdid`, `gsynth` | weighted control firms, or factors estimated from them | Treated firms differ from the market, or events fall on volatile days; see [`vignette("causal-event-studies")`](https://mikenguyen13.github.io/eventstudyfin/articles/causal-event-studies.md). |

Every factor model assumes that it captures all common variation in
returns. When it does not, and the omitted factors move on event dates
or treated firms load on them differently, factor-model abnormal returns
are biased, and more events do not fix it (Goldsmith-Pinkham and Lyu
2025). The control-firm models build the counterfactual from the
realised returns of untreated firms instead, so they need non-event
firms in `returns`.

For short windows (a few days) the choice of model rarely changes
conclusions, because day-to-day variation in expected returns is tiny
relative to the variance of abnormal returns (Brown and Warner 1985;
MacKinlay 1997). It matters for long windows, where small
expected-return errors compound; see also the calendar-time approach
below.

## Comparing models on the same data

Because
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
is separate from
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md),
comparing models costs one line each:

``` r

d <- es_data(sim_returns[c("firm", "date", "ret")], sim_events,
             market_data = sim_factors, market = "mkt", rf = "rf",
             factors = c(smb = "smb", hml = "hml", rmw = "rmw", cma = "cma",
                         umd = "umd"))

models <- c("mean", "market_adjusted", "market", "capm", "ff3", "carhart",
            "ff5")
cmp <- do.call(rbind, lapply(models, function(m) {
  f <- es_fit(d, model = m)
  tt <- es_test(f, test = "bmp", window = c(-1, 1))
  data.frame(model = m, caar = tt$estimate, bmp = tt$statistic,
             median_sigma = median(f$params$sigma))
}))
cmp
#>             model       caar      bmp median_sigma
#> 1            mean 0.01544732 2.650584   0.02226705
#> 2 market_adjusted 0.01779162 3.417083   0.02050374
#> 3          market 0.01855382 3.458609   0.01922273
#> 4            capm 0.01858553 3.507638   0.01919175
#> 5             ff3 0.01830895 3.432822   0.01917333
#> 6         carhart 0.01852422 3.534616   0.01918197
#> 7             ff5 0.01775897 3.391721   0.01919212
```

Models that explain more return variance (smaller `median_sigma`) give
sharper tests.

## Long horizons: BHAR and calendar-time portfolios

Over months, CARs and BHARs depend strongly on the benchmark (Barber and
Lyon 1997; Lyon, Barber and Tsai 1999). Two complements:

``` r

d_long <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf",
                  factors = c(smb = "smb", hml = "hml"),
                  event_window = c(-5, 60))
fit_long <- es_fit(d_long, "market")
es_test(fit_long, measure = "bhar", window = c(1, 60))
#> # A tibble: 3 × 16
#>   test  window     n estimate statistic p_value stars label measure window_start
#>   <chr> <chr>  <int>    <dbl>     <dbl>   <dbl> <chr> <chr> <chr>          <int>
#> 1 t     (1,60)    40   0.0379      1.32   0.194 ""    Cros… bhar               1
#> 2 skew… (1,60)    40   0.0379      1.32   0.186 ""    Skew… bhar               1
#> 3 sign  (1,60)    40   0.0379      1.26   0.206 ""    Sign  bhar               1
#> # ℹ 6 more variables: window_end <int>, df <dbl>, distribution <chr>,
#> #   alternative <chr>, median <dbl>, pct_positive <dbl>

es_calendar_time(d_long, window = c(1, 60), model = "ff3")
#> <es_calendar_time> Fama-French three-factor, holding window (1,60), equal-weighted, classical standard errors
#>   40 events, 307 portfolio days, mean 7.8 firms per day, R-squared 0.601
#>   Daily alpha = 0.00027 (t = 0.52, p = 0.605), excess returns
```

The calendar-time portfolio alpha (Jaffe 1974; Mitchell and Stafford
2000) is robust to cross-sectional dependence because all event firms
are pooled into one daily portfolio.

## Your own model

Any OLS factor model is one line with
[`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md);
anything else with
[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md).
See
[`vignette("extending")`](https://mikenguyen13.github.io/eventstudyfin/articles/extending.md).

## References

Barber, B. M., and Lyon, J. D. (1997). Detecting long-run abnormal stock
returns. *Journal of Financial Economics*, 43(3), 341-372.

Brown, S. J., and Warner, J. B. (1985). Using daily stock returns.
*Journal of Financial Economics*, 14(1), 3-31.

Carhart, M. M. (1997). On persistence in mutual fund performance.
*Journal of Finance*, 52(1), 57-82.

Fama, E. F., and French, K. R. (1993). Common risk factors in the
returns on stocks and bonds. *Journal of Financial Economics*, 33(1),
3-56.

Fama, E. F., and French, K. R. (2015). A five-factor asset pricing
model. *Journal of Financial Economics*, 116(1), 1-22.

Goldsmith-Pinkham, P., and Lyu, T. (2025). Causal inference in financial
event studies. arXiv:2511.15123.

Jaffe, J. F. (1974). Special information and insider trading. *Journal
of Business*, 47(3), 410-428.

Lyon, J. D., Barber, B. M., and Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

Mitchell, M. L., and Stafford, E. (2000). Managerial decisions and
long-term stock price performance. *Journal of Business*, 73(3),
287-329.
