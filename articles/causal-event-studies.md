# Causal event studies: control firms, synthetic controls and placebo inference

``` r

library(eventstudyfin)
```

Goldsmith-Pinkham and Lyu (2025) recast the finance event study as a
causal-inference problem. Their target is the average treatment effect
on the treated (ATT) at each event day, and their main result is a
warning. Abnormal returns from a factor model (market model, CAPM,
Fama-French) estimate the ATT consistently only if the factor model is
*correctly specified*. It never is exactly, and the bias:

- grows with how much the omitted factors move on the event dates;
- compounds over long windows, because small daily biases add up;
- does not average away with more events when event timing, or the
  choice of treated firms, is related to the omitted factors (industry
  waves, crisis days, macro announcements).

Their remedy is to build the counterfactual from the realised returns of
*control firms* rather than from a factor model: difference in means,
difference in differences, synthetic control, synthetic
difference-in-differences and the generalized synthetic control, with
placebo or event-date-clustered inference. This vignette shows how to
run each in eventstudyfin, on simulated data where the truth is known
and on Vietnamese data, and reports a Monte Carlo study of their bias
and coverage.

## 1. What is implemented

| eventstudyfin | estimator | counterfactual for firm $`i`$ on day $`t`$ |
|----|----|----|
| `"market"`, `"ff3"`, … | factor-model abnormal return | $`\hat\alpha_i + \hat\beta_i' F_t`$ |
| `"control"` | difference in means | mean return of the controls |
| `"did"` | difference in differences | controls’ mean + pre-event gap $`\hat\alpha_i`$ |
| `"synth"` | synthetic control (paper’s Definition 5) | $`\sum_j w_j R_{jt}`$, $`w_j \ge 0`$, no intercept, no adding up |
| `"sdid"` | synthetic DiD (Arkhangelsky et al. 2021) | simplex unit weights + intercept, ridge, time weights |
| `"gsynth"` | generalized synthetic control (Xu 2017) | $`\hat\alpha_i + \hat\lambda_i' \hat F_t`$, $`\hat F`$ by PCA of controls, $`r`$ by CV |
| [`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md) | cohort ATT path $`\theta_k = \sum_s w_s \tau(s, s+k)`$, $`w_s = N_s/N`$ | any of the above |
| `es_att(inference = "placebo")` | placebo variance (Arkhangelsky et al. 2021, Alg. 4) |  |
| `test = "cluster"`, `es_att(inference = "cluster")` | standard errors clustered by event date |  |

The control-firm models are ordinary `es_model` objects, so they work
with every other part of the package:
[`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
every
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
statistic and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html).
The validation tests check `"synth"` against non-negative least squares
(`nnls`), `"sdid"` against the `synthdid` package and `"gsynth"` against
the `gsynth` package for a single treated firm; they agree to numerical
precision.

**What controls are.** Control returns come from the `returns` you give
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md),
so include non-event firms: the whole market, an industry, or a matched
sample. For each event, a firm is a *clean control* if it has no event
of its own between the start of the estimation window and the end of the
event window, and if it has a return on every one of those days. Firms
treated at other times therefore still serve as controls. You can
restrict the pool to a list of firms, or give each event its own matched
set (`controls = data.frame(event_id, firm)`), for example matched on
size and book-to-market.

## 2. A market where factor models are wrong

[`es_simulate_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate_panel.md)
draws a universe of firms whose returns load on the market, SMB and HML,
**and on two latent factors the analyst never sees**. Firms with high
loadings on the first latent factor are more likely to be treated
(`selection = "loading"`), and on the event date that factor moves by
two standard deviations (`factor_shock = 2`). The true effect is 3% on
day 0.

``` r

sim <- es_simulate_panel(n_firms = 300, share_treated = 0.1, effect = 0.03,
                         selection = "loading", factor_shock = 2, seed = 7)
d <- es_data(sim$returns, sim$events, market = "mkt", rf = "rf",
             factors = c(smb = "smb", hml = "hml"),
             event_window = c(-5, 10), quiet = TRUE)
d
#> <es_data> finance event study data
#>   Layout:            calendar
#>   Events:            30 usable of 30 (30 firms)
#>   Estimation window: (-250,-11), min 100 obs
#>   Event window:      (-5,10)
#>   Returns:           simple
#>   Roles available:   market, rf, smb, hml, mktrf
#>   Trading calendar:  276 days, 2015-01-01 to 2016-01-21
```

Every model on the same `es_data` object:

``` r

models <- c("market", "ff3", "control", "did", "synth", "sdid", "gsynth")
cmp <- do.call(rbind, lapply(models, function(m) {
  tt <- es_test(es_fit(d, m, quiet = TRUE), test = "t", window = c(0, 0))
  data.frame(model = m, estimate = tt$estimate, bias = tt$estimate - 0.03,
             t = tt$statistic)
}))
cmp
#>     model   estimate          bias         t
#> 1  market 0.05647141  0.0264714108 13.483926
#> 2     ff3 0.05669108  0.0266910807 13.612963
#> 3 control 0.05758675  0.0275867532 14.144693
#> 4     did 0.05860335  0.0286033497 13.868735
#> 5   synth 0.02966029 -0.0003397054  8.532883
#> 6    sdid 0.04028232  0.0102823202 10.174806
#> 7  gsynth 0.02897189 -0.0010281146  7.473379
```

The factor models and the plain control comparisons put the latent
factor’s event-day move into the “abnormal” return, so they overstate
the 3% effect. The synthetic control and the generalized synthetic
control pick controls (or factors) that share the treated firms’
exposure to the latent factor, and land near the truth. The t statistics
are large for every model, so a biased estimate also looks highly
significant: the standard tests answer “is the abnormal return
non-zero?”, not “is the model right?”.

The synthetic DiD estimate sits between the two groups. Its unit weights
must lie on the simplex and are shrunk towards equal weights by a ridge
penalty, so its synthetic firm cannot fully match treated firms whose
latent loadings are higher than most controls’. The intercept removes
level differences, not differences in factor exposure. The paper’s
synthetic control drops the adding-up constraint for exactly this
reason: the weights can scale up to match the treated firm’s exposure
and volatility.

## 3. ATT with placebo inference

[`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md)
follows the paper’s construction. Treated firms with the same event date
form a cohort, each cohort becomes one equal-weighted portfolio, the
model is fitted once per cohort, and the ATT on event day $`k`$ is the
cohort-size-weighted average. Inference uses placebos: firms untreated
around each event date get that date as a fake event, the whole
estimator is re-run, and the standard deviation of the placebo estimates
is the standard error.

``` r

att <- es_att(d, model = "synth", window = c(0, 5), n_placebo = 50, seed = 1)
att
#> <es_att> Synthetic control (w >= 0), cohort level: 30 events in 1 cohort
#>   CATT(0,5) = 0.02480 (SE 0.01107, p = 0.0251; 95% CI 0.00310 to 0.04650)
#>   Inference: placebo (50 draws, placebo p = 0.040)
#>   Next: tidy(att), tidy(att, "path"), autoplot(att)
autoplot(att)
```

![](causal-event-studies_files/figure-html/unnamed-chunk-5-1.png)

`tidy(att, "path")` gives the daily and cumulative ATT with their
standard errors. With several event dates, `inference = "cluster"`
clusters by event date instead; it is undefined with one date, as here,
because every event then shares the same shocks. The same clustering is
available for any model as an
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
statistic (`test = "cluster"`).

``` r

sim3 <- es_simulate_panel(n_firms = 300, n_cohorts = 4, seed = 11)
d3 <- es_data(sim3$returns, sim3$events, market = "mkt",
              event_window = c(-5, 10), quiet = TRUE)
es_test(es_fit(d3, "gsynth", quiet = TRUE), test = c("t", "cluster"),
        window = c(0, 0))
#> # A tibble: 2 × 16
#>   test    window     n estimate statistic  p_value stars label           measure
#>   <chr>   <chr>  <int>    <dbl>     <dbl>    <dbl> <chr> <chr>           <chr>  
#> 1 t       (0,0)     30   0.0309      9.31 3.23e-10 ***   Cross-sectiona… car    
#> 2 cluster (0,0)     30   0.0309     14.0  7.91e- 4 ***   Event-date clu… car    
#> # ℹ 7 more variables: window_start <int>, window_end <int>, df <dbl>,
#> #   distribution <chr>, alternative <chr>, median <dbl>, pct_positive <dbl>
```

## 4. Monte Carlo: bias, RMSE and coverage

[`es_causal_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_causal_sim.md)
repeats the experiment of section 2 and reports, for each model, the
bias, root mean squared error, mean absolute error and the coverage of
nominal 95% intervals. `causal_sim_results` holds 50 replications of 500
firms (10% treated, one event date, 3% effect on day 0) in two
scenarios: *misspecified* (selection on the latent loading and a
two-standard-deviation latent factor move on the event date) and *well
specified* (random treatment, no latent factor move). Intervals use
either the per-event cross-sectional t test or the cohort-level placebo
standard errors (20 placebo draws per replication). Regenerate them with
`data-raw/causal_sim.R`.

``` r

res <- causal_sim_results
res$model <- factor(res$model, levels = models)
res[order(res$scenario, res$inference, res$model),
    c("scenario", "inference", "model", "bias", "rmse", "coverage")]
#> # A tibble: 28 × 6
#>    scenario     inference model        bias    rmse coverage
#>    <chr>        <chr>     <fct>       <dbl>   <dbl>    <dbl>
#>  1 misspecified placebo   market   0.0244   0.0248      0   
#>  2 misspecified placebo   ff3      0.0241   0.0245      0   
#>  3 misspecified placebo   control  0.0268   0.0271      0   
#>  4 misspecified placebo   did      0.0269   0.0272      0   
#>  5 misspecified placebo   synth    0.000650 0.00441     0.84
#>  6 misspecified placebo   sdid     0.00614  0.00727     0.46
#>  7 misspecified placebo   gsynth  -0.000337 0.00338     0.94
#>  8 misspecified t         market   0.0236   0.0239      0   
#>  9 misspecified t         ff3      0.0236   0.0239      0   
#> 10 misspecified t         control  0.0269   0.0272      0   
#> # ℹ 18 more rows
```

``` r

library(ggplot2)
ggplot(res[res$inference == "placebo", ],
       aes(model, bias, fill = scenario)) +
  geom_col(position = "dodge") +
  geom_hline(yintercept = 0) +
  labs(x = NULL, y = "Bias of the day-0 ATT (true effect 0.03)", fill = NULL) +
  theme_minimal() + theme(legend.position = "bottom")
```

![](causal-event-studies_files/figure-html/unnamed-chunk-8-1.png)

How to read the table:

- **Well specified**: every estimator is close to unbiased. The bias of
  factor models is a consequence of misspecification, not of the method
  itself.
- **Misspecified**: the factor models, difference in means and DiD carry
  the latent factor’s event-day move into their estimates. The synthetic
  control and the generalized synthetic control remove most of it.
- **Coverage** of the per-event t interval is poor even when bias is
  small, because all events share one date and therefore one set of
  shocks. The cross-section of abnormal returns is not a sample of
  independent observations. Placebo intervals are built from the whole
  estimator re-run on untreated firms, so they reflect that common
  noise. Their coverage is still below 95% when the estimator is biased:
  no standard error repairs a biased point estimate. With only 20
  placebo draws per replication the standard error is itself noisy,
  which costs some coverage (the synthetic control in the misspecified
  scenario); use 100 or more draws in applied work.

A smaller live run, to try other settings:

``` r

small <- es_causal_sim(n_sims = 4, models = c("market", "synth", "gsynth"),
                       n_firms = 150, seed = 3)
small
#> <es_causal_sim> 4 simulations, CAR(0,0), t test interval (95%)
#>   model n_sims truth mean_estimate    bias    rmse     mae coverage mean_se
#>  market      4  0.03        0.0563 0.02633 0.02697 0.02633     0.00 0.00680
#>   synth      4  0.03        0.0355 0.00549 0.00749 0.00554     0.75 0.00600
#>  gsynth      4  0.03        0.0328 0.00284 0.00513 0.00458     1.00 0.00555
```

## 5. Vietnamese data

The same code runs on data from
[`es_source_vn()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_vn.md).
The example files are synthetic, so the true effect is not known. Their
dividend announcements fall on many different dates, which makes
event-date clustering possible.

``` r

be <- vn_files(vn_example_files(n_firms = 60))
d_vn <- es_data(source = es_source_vn(be, event_codes = "DIV"),
                estimation_window = c(-120, -11), event_window = c(-5, 10),
                min_estimation = 60, quiet = TRUE)
vn <- do.call(rbind, lapply(c("market", "did", "synth", "gsynth"), function(m) {
  a <- es_att(d_vn, model = m, window = c(0, 3), inference = "cluster")
  data.frame(model = m, catt = a$estimate$catt, se = a$estimate$se,
             p = a$estimate$p_value)
}))
vn
#>    model       catt          se            p
#> 1 market 0.03210215 0.005482450 2.905137e-07
#> 2    did 0.03284554 0.005672360 3.688511e-07
#> 3  synth 0.03331211 0.005623391 2.258435e-07
#> 4 gsynth 0.03180306 0.005546053 4.530877e-07
```

In these 60 example firms every firm has a dividend event, so few firms
are untreated around any given date and placebo inference cannot be run.
With the full HOSE, HNX and UPCoM universe in `returns`, most firms are
clean controls on any given date and `es_att(d, inference = "placebo")`
works as in section 3. A study on your own data looks like this:

``` r

src <- es_source_vn(vn_s3("my-bucket"),
                    event_codes = "DIV")
d <- es_data(source = src)           # all listed stocks become candidates
att <- es_att(d, model = "synth", window = c(0, 10), n_placebo = 200)
```

For US studies, include the CRSP universe of common stocks
([`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md))
so that controls exist for every event date.

## 6. Buy-and-hold returns

Goldsmith-Pinkham and Lyu (2025, Lemma 1) show that buy-and-hold
abnormal returns are hard to interpret causally: the buy-and-hold
counterfactual must match the event firm’s volatility as well as its
mean return. A diversified index is much less volatile than one stock,
so BHARs against an index are non-zero without any treatment effect.
With no effect at all and a one-year window:

``` r

nul <- es_simulate_panel(n_firms = 200, effect = 0, selection = "random",
                         factor_shock = 0, post_days = 260, seed = 5)
d_nul <- es_data(nul$returns, nul$events, market = "mkt",
                 event_window = c(-5, 250), quiet = TRUE)
f_nul <- es_fit(d_nul, "market")
bh <- es_bhar(f_nul, window = c(0, 250), benchmark = "market")
ca <- es_car(f_nul, window = c(0, 250))
data.frame(measure = c("BHAR vs market", "CAR (market model)"),
           mean = c(mean(bh$bhar), mean(ca$car)),
           median = c(median(bh$bhar), median(ca$car)),
           skewness = c(mean(scale(bh$bhar)^3), mean(scale(ca$car)^3)))
#>              measure         mean     median  skewness
#> 1     BHAR vs market -0.008227911 -0.1392017 1.1027099
#> 2 CAR (market model) -0.006978466 -0.1520011 0.5861052
```

The BHAR distribution is skewed with a median below zero, which is why
Lyon, Barber and Tsai (1999) need skewness-adjusted and bootstrapped
tests, and why the paper bases its causal estimands on arithmetic
CAR-type sums.

## 7. Practical guidance

- Put the **whole universe** of firms in `returns`, not only event
  firms. Control-firm estimators and placebo inference need it.
- Report a factor-model CAR **and** a control-firm estimate. A large gap
  between them is evidence that the factor model is missing something
  correlated with your events.
- Prefer `"synth"` or `"gsynth"` when treated firms differ
  systematically from the market (industry, size, style) or when events
  cluster on volatile days. Use `"did"` or `"control"` when treatment is
  plausibly random across firms.
- When events share dates, use placebo inference
  ([`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md))
  or event-date clustering (`test = "cluster"`); per-event t and BMP
  tests overstate precision.
- Avoid BHARs for causal claims; if you report them, use a benchmark
  built from control firms and skewness-robust tests.

**Limits.** The synthetic control here keeps non-negative weights, as in
the paper’s formal estimator; the paper notes that negative weights
could help match the treated firm, but its unbiasedness result does not
cover them. Placebo inference assumes that untreated firms are
exchangeable with treated firms under the null; with strong selection,
choose controls from the same industry or matched on characteristics
(`controls =`). The cohort-portfolio construction follows the paper;
`level = "event"` gives the per-firm version.

## References

Arkhangelsky, D., Athey, S., Hirshberg, D. A., Imbens, G. W., and Wager,
S. (2021). Synthetic difference-in-differences. *American Economic
Review*, 111(12), 4088-4118.

Abadie, A., Diamond, A., and Hainmueller, J. (2010). Synthetic control
methods for comparative case studies. *Journal of the American
Statistical Association*, 105(490), 493-505.

Goldsmith-Pinkham, P., and Lyu, T. (2025). Causal inference in financial
event studies. arXiv:2511.15123.

Lyon, J. D., Barber, B. M., and Tsai, C.-L. (1999). Improved methods for
tests of long-run abnormal stock returns. *Journal of Finance*, 54(1),
165-201.

Xu, Y. (2017). Generalized synthetic control method: Causal inference
with interactive fixed effects models. *Political Analysis*, 25(1),
57-76.
