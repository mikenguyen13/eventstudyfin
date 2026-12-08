# Abnormal returns and their aggregates

Accessors that turn an
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
object into tidy tibbles.

## Usage

``` r
es_ar(fit, window = NULL, estimation = FALSE)

es_aar(
  fit,
  window = NULL,
  level = 0.95,
  band = c("pointwise", "uniform"),
  n_boot = 1000L,
  seed = NULL
)

es_car(fit, window = c(-1L, 1L))

es_bhar(
  fit,
  window = NULL,
  benchmark = c("model", "market"),
  missing = c("benchmark", "drop")
)
```

## Arguments

- fit:

  An `es_fit` object.

- window:

  Integer vector `c(start, end)` inside the event window. `NULL`
  (`es_ar()`, `es_aar()`) means the whole event window. Default for
  `es_car()` is `c(-1, 1)`, the conventional three-day announcement
  window; for `es_bhar()` it is the post-event part of the event window.

- estimation:

  For `es_ar()`: also return estimation-window residuals?

- level:

  Confidence level for the AAR/CAAR bands. Default 0.95.

- band:

  For `es_aar()`: `"pointwise"` (default) intervals hold day by day;
  `"uniform"` (sup-t) bands cover the whole AAR and CAAR paths jointly
  at `level`, from a Rademacher multiplier bootstrap over events with
  each draw studentized by its own standard error (Montiel Olea and
  Plagborg-Moller 2019). Use uniform bands to read a path, e.g. "no
  pre-event drift on any day".

- n_boot, seed:

  For `band = "uniform"`: bootstrap draws and seed.

- benchmark:

  For `es_bhar()`: `"model"` (fitted expected returns) or `"market"`
  (the market role). When `fit` is an `es_data` object, any market or
  factor role (default `"market"`, which follows
  `es_data(market_by = )`).

- missing:

  For `es_bhar()`: how to treat missing firm returns inside the window
  (thin trading, or delisting when `max_missing_event` allows it).
  `"benchmark"` (default) fills them with the benchmark return, so the
  position is assumed reinvested in the benchmark (Lyon, Barber and Tsai
  1999); `"drop"` skips those days in both products.

## Value

A tibble. See Details for columns.

## Details

- `es_ar()`: abnormal returns, one row per event and relative day, with
  the single-event test \\p\\-value of each event-window AR (`p_value`,
  two-sided, \\SAR\_{it} \sim t\_{df_i}\\), then the other columns of
  the event table, such as a group or surprise, matched on `event_id`.
  An event column named like an AR column is left out.

- `es_aar()`: average abnormal return (AAR) per relative day and the
  cumulative average abnormal return (CAAR) from the start of `window`,
  with cross-sectional standard errors and confidence bands.

- `es_car()`: cumulative abnormal return per event over `window`, with
  its prediction-error variance, standardised CAR (SCAR) and the
  single-event test \\p\\-value (`p_value`, two-sided, \\SCAR_i \sim
  t\_{df_i}\\; Campbell, Lo and MacKinlay 1997, ch. 4).

- `es_bhar()`: buy-and-hold abnormal return per event over `window`.

**Definitions.** With \\N_t\\ events on relative day \\t\\, \\AAR_t =
N_t^{-1}\sum_i AR\_{it}\\; \\CAR_i(\tau_1,\tau_2) =
\sum\_{t=\tau_1}^{\tau_2} AR\_{it}\\; \\CAAR = N^{-1}\sum_i CAR_i\\. The
CAAR band at day \\t\\ uses the cross-sectional standard deviation of
\\CAR_i(\tau_1,t)\\, so it accounts for serial correlation and
event-induced variance (the "cross-sectional" approach of Brown and
Warner 1985). `var_car` is \\\sigma_i^2 \iota' C \iota\\ (MacKinlay
1997, eq. 13), and \\SCAR_i = CAR_i / \sqrt{var\\car_i}\\. \\BHAR_i =
\prod_t (1+R\_{it}) - \prod_t (1+E\[R\_{it}\])\\ (Barber and Lyon 1997),
with \\E\[R\_{it}\]\\ from the fitted model (`benchmark = "model"`) or
the market return (`benchmark = "market"`).

**Return scale.** With `es_data(return_type = "log")` abnormal returns
are log returns and the CAR is their sum, which is exact for log
returns: \\\exp(CAR_i) - 1\\ is the gross abnormal return ratio minus
one. With simple returns the CAR is the usual arithmetic sum. BHARs
always compound on the simple scale, \\\prod_t(1+R\_{it}) = \exp(\sum_t
\log(1+R\_{it}))\\, so a BHAR is the same number whichever `return_type`
you analyse in (up to the benchmark, which is fitted on that scale).
With `excess = TRUE` both legs compound excess returns.

**BHAR without a model.** `es_bhar()` also accepts an `es_data` object
(calendar layout, simple returns) and then compounds each firm's returns
against a benchmark role, such as the market or a size and
book-to-market reference portfolio supplied as a factor (Barber and Lyon
1997). Like
[`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md)
it reads the full return history, so it needs no estimation window and
keeps every event with a known firm and trading date, including newly
listed firms (IPOs) and events that
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
dropped under its estimation-window rules; the holding `window` may
extend beyond the event window.

**BHAR caution.** Goldsmith-Pinkham and Lyu (2025, Lemma 1) show that
BHARs are hard to read causally: a buy-and-hold counterfactual must
match the event firm's return volatility as well as its mean, and a
diversified index is far less volatile than one stock. So BHARs against
an index can be systematically non-zero, and are right-skewed with a
negative median, without any treatment effect. Prefer cumulative
(arithmetic) measures for causal claims, ideally with control-firm
counterfactuals
([es_control_models](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md),
[`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md)).

## References

Barber, B. M., & Lyon, J. D. (1997). Detecting long-run abnormal stock
returns: The empirical power and specification of test statistics.
*Journal of Financial Economics*, 43(3), 341-372.

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Campbell, J. Y., Lo, A. W., & MacKinlay, A. C. (1997). *The Econometrics
of Financial Markets*. Princeton University Press.

Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial
event studies. arXiv:2511.15123.

Lyon, J. D., Barber, B. M., & Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

MacKinlay, A. C. (1997). Event studies in economics and finance.
*Journal of Economic Literature*, 35(1), 13-39.

## See also

Other outputs:
[`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md),
[`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
es_aar(fit)
#> # A tibble: 21 × 14
#>    event_time     n       aar     sd      se      t p_value conf_low conf_high
#>         <int> <int>     <dbl>  <dbl>   <dbl>  <dbl>   <dbl>    <dbl>     <dbl>
#>  1        -10    40  0.000737 0.0205 0.00324  0.227  0.821  -0.00582  0.00729 
#>  2         -9    40  0.00115  0.0186 0.00294  0.392  0.697  -0.00479  0.00710 
#>  3         -8    40 -0.00477  0.0224 0.00355 -1.34   0.187  -0.0119   0.00241 
#>  4         -7    40  0.00117  0.0204 0.00323  0.363  0.718  -0.00536  0.00771 
#>  5         -6    40  0.000661 0.0214 0.00338  0.196  0.846  -0.00618  0.00750 
#>  6         -5    40 -0.00718  0.0201 0.00318 -2.26   0.0298 -0.0136  -0.000740
#>  7         -4    40 -0.00215  0.0224 0.00354 -0.607  0.547  -0.00930  0.00501 
#>  8         -3    40 -0.00412  0.0195 0.00308 -1.34   0.189  -0.0103   0.00211 
#>  9         -2    40  0.00157  0.0240 0.00379  0.415  0.680  -0.00610  0.00925 
#> 10         -1    40  0.00510  0.0230 0.00364  1.40   0.169  -0.00226  0.0125  
#> # ℹ 11 more rows
#> # ℹ 5 more variables: caar <dbl>, caar_se <dbl>, caar_low <dbl>,
#> #   caar_high <dbl>, band <chr>
es_car(fit, window = c(-1, 1))
#> # A tibble: 40 × 14
#>    event_id  firm  window_start window_end n_days     car var_car sd_car    scar
#>    <chr>     <chr>        <int>      <int>  <int>   <dbl>   <dbl>  <dbl>   <dbl>
#>  1 F001_201… F001            -1          1      3 5.56e-2 7.58e-4 0.0275 2.02   
#>  2 F002_201… F002            -1          1      3 3.41e-2 2.31e-3 0.0481 0.710  
#>  3 F003_201… F003            -1          1      3 6.95e-3 5.98e-4 0.0245 0.284  
#>  4 F004_201… F004            -1          1      3 1.31e-2 1.88e-3 0.0434 0.301  
#>  5 F005_201… F005            -1          1      3 3.84e-2 3.24e-4 0.0180 2.13   
#>  6 F006_201… F006            -1          1      3 2.41e-2 1.54e-3 0.0393 0.613  
#>  7 F007_201… F007            -1          1      3 3.87e-4 2.35e-3 0.0484 0.00799
#>  8 F008_201… F008            -1          1      3 4.80e-2 2.41e-3 0.0491 0.977  
#>  9 F009_201… F009            -1          1      3 3.95e-2 1.40e-3 0.0374 1.06   
#> 10 F010_201… F010            -1          1      3 2.91e-3 1.04e-3 0.0323 0.0900 
#> # ℹ 30 more rows
#> # ℹ 5 more variables: df <int>, n_estimation <int>, size <dbl>,
#> #   true_beta <dbl>, p_value <dbl>
es_bhar(fit, window = c(0, 10))
#> # A tibble: 40 × 10
#>    event_id   firm  window_start window_end n_days     bhr benchmark_bhr    bhar
#>    <chr>      <chr>        <int>      <int>  <int>   <dbl>         <dbl>   <dbl>
#>  1 F001_2016… F001             0         10     11  0.0949       0.00208  0.0928
#>  2 F002_2016… F002             0         10     11 -0.0749      -0.0282  -0.0467
#>  3 F003_2016… F003             0         10     11 -0.0552       0.00875 -0.0639
#>  4 F004_2016… F004             0         10     11  0.201        0.104    0.0976
#>  5 F005_2016… F005             0         10     11 -0.0284      -0.0833   0.0549
#>  6 F006_2016… F006             0         10     11  0.118       -0.0317   0.150 
#>  7 F007_2016… F007             0         10     11  0.0438      -0.0100   0.0538
#>  8 F008_2016… F008             0         10     11  0.185        0.00800  0.177 
#>  9 F009_2016… F009             0         10     11 -0.0567       0.0241  -0.0808
#> 10 F010_2016… F010             0         10     11 -0.0189       0.0489  -0.0679
#> # ℹ 30 more rows
#> # ℹ 2 more variables: size <dbl>, true_beta <dbl>
# no model, so no estimation window is needed
es_bhar(es_data(sim_returns, sim_events, market = "mkt"), window = c(0, 60))
#> # A tibble: 40 × 10
#>    event_id   firm  window_start window_end n_days     bhr benchmark_bhr    bhar
#>    <chr>      <chr>        <int>      <int>  <int>   <dbl>         <dbl>   <dbl>
#>  1 F001_2016… F001             0         60     61  0.181        0.0744   0.107 
#>  2 F002_2016… F002             0         60     61 -0.0190       0.0177  -0.0367
#>  3 F003_2016… F003             0         60     61 -0.253       -0.113   -0.141 
#>  4 F004_2016… F004             0         60     61  0.476        0.124    0.352 
#>  5 F005_2016… F005             0         60     61 -0.0735      -0.0570  -0.0165
#>  6 F006_2016… F006             0         60     61  0.211       -0.105    0.316 
#>  7 F007_2016… F007             0         60     61  0.192       -0.00693  0.199 
#>  8 F008_2016… F008             0         60     61  0.275        0.0453   0.230 
#>  9 F009_2016… F009             0         60     61 -0.188       -0.0697  -0.119 
#> 10 F010_2016… F010             0         60     61  0.149        0.0595   0.0897
#> # ℹ 30 more rows
#> # ℹ 2 more variables: size <dbl>, true_beta <dbl>
```
