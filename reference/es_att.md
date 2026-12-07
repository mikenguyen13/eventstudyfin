# Average treatment effect on the treated, with placebo inference

Estimates the event-time ATT path of Goldsmith-Pinkham and Lyu (2025,
Section 2.1.4), \$\$\theta_k = \sum_s w_s\\ \tau(s, s+k), \qquad w_s =
N_s / \sum\_{s'} N\_{s'},\$\$ where \\s\\ indexes cohorts (events on the
same trading date), \\\tau(s, t)\\ is the cohort's average effect on day
\\t\\, and its cumulative sum (CATT) over `window`. Any expected-return
model works; the control-firm models of
[es_control_models](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
are the point.

## Usage

``` r
es_att(
  x,
  model = "synth",
  window = NULL,
  by = c("cohort", "event"),
  inference = c("placebo", "cluster", "none"),
  n_placebo = 100L,
  level = 0.95,
  seed = NULL,
  conf = deprecated()
)
```

## Arguments

- x:

  An `es_data` object (calendar layout) whose `returns` include control
  firms.

- model:

  Expected-return model (name or `es_model`). Default `"synth"`.

- window:

  Window `c(start, end)` for the cumulative ATT. Default: the post-event
  part of the event window.

- by:

  `"cohort"` or `"event"`.

- inference:

  `"placebo"`, `"cluster"` or `"none"`.

- n_placebo:

  Number of placebo draws.

- level:

  Confidence level.

- seed:

  Optional seed for the placebo draws; the global random state is
  restored.

- conf:

  **\[deprecated\]** Use `level`.

## Value

An object of class `es_att`: a list with

- estimate:

  one-row tibble: `window`, `catt`, `se`, `statistic`, `p_value`,
  `placebo_p` (placebo inference only), `conf_low`, `conf_high`,
  `n_events`, `n_cohorts`, `inference`.

- path:

  tibble by `event_time`: `att`, `se`, `conf_low`, `conf_high`, and the
  cumulative `catt`, `catt_se`, `catt_low`, `catt_high` from the start
  of `window` (`NA` outside it).

- placebo:

  matrix of placebo ATT paths (draws x event days), or `NULL`.

- fit:

  the
  [`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
  object (of cohort portfolios when `by = "cohort"`).

- settings:

  the arguments used.

## Details

With `by = "cohort"` (the paper's construction) the treated firms of
each cohort are combined into one equal-weighted portfolio and the model
is fitted once per cohort. With `by = "event"` the model is fitted per
event and \\\theta_k\\ is the average abnormal return. Either way the
controls are the clean controls of
[es_control_models](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md):
firms with no event of their own between the start of the estimation
window and the end of the event window, so firms treated at other times
still serve.

## Inference

- `"placebo"` (default): the placebo variance of Arkhangelsky et al.
  (2021, Algorithm 4), used by Goldsmith-Pinkham and Lyu (2025). In each
  of `n_placebo` draws, \\N_s\\ firms that are untreated around each
  cohort date get that date as a fake event, and the whole estimator is
  re-run. The standard error is the standard deviation of the placebo
  estimates and the interval is normal. The placebo \\p\\-value (share
  of placebo CATTs at least as large in absolute value as the estimate)
  is reported too. Valid when untreated firms are exchangeable with
  treated firms under the null; it needs, on each event date, at least
  as many untreated firms as treated ones.

- `"cluster"`: standard errors clustered by event date (cohort), as
  Goldsmith-Pinkham and Lyu (2025, Remark 2) recommend when events share
  dates; \\t\_{G-1}\\ reference distribution with \\G\\ cohorts.
  Undefined with one event date.

- `"none"`: point estimates only.

With placebo inference,
[`es_honest()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_honest.md)
gauges how robust the path is to violations of parallel trends, using
the covariance of the placebo paths.

## References

Arkhangelsky, D., Athey, S., Hirshberg, D. A., Imbens, G. W., & Wager,
S. (2021). Synthetic difference-in-differences. *American Economic
Review*, 111(12), 4088-4118.

Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial
event studies. arXiv:2511.15123.

## See also

Other outputs:
[`es_aggregate`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md)

## Examples

``` r
sim <- es_simulate_panel(n_firms = 60, n_cohorts = 2, seed = 1)
d <- es_data(sim$returns, sim$events,
  market = "mkt", event_window = c(-5, 5),
  quiet = TRUE
)
att <- es_att(d, model = "synth", n_placebo = 10, seed = 1)
att
#> <es_att> Synthetic control (w >= 0), cohort level: 6 events in 2 cohorts
#>   CATT(0,5) = 0.05977 (SE 0.01136, p = 0.0000; 95% CI 0.03751 to 0.08204)
#>   Inference: placebo (10 draws, placebo p = 0.000)
#>   Next: tidy(att), tidy(att, "path"), autoplot(att)
```
