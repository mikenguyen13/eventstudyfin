# Simulate a firm panel where factor models are misspecified

Generates daily returns for a universe of firms, some of which are
treated on one or more event dates, from a factor model with *latent*
factors that the analyst does not observe. It reproduces the setting of
Goldsmith-Pinkham and Lyu (2025, Section 3) in which abnormal returns
from observed-factor models are biased, and is the data-generating
process behind
[`es_causal_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_causal_sim.md).

## Usage

``` r
es_simulate_panel(
  n_firms = 500L,
  share_treated = 0.1,
  effect = 0.03,
  effect_window = c(0L, 0L),
  n_cohorts = 1L,
  n_latent = 2L,
  latent_sd = 0.01,
  selection = c("loading", "random"),
  factor_shock = 2,
  pre_days = 260L,
  post_days = 15L,
  start = as.Date("2015-01-01"),
  seed = NULL
)
```

## Arguments

- n_firms:

  Number of firms (treated plus controls).

- share_treated:

  Share of firms treated.

- effect:

  Total treatment effect (decimal return) over `effect_window`.

- effect_window:

  Relative days `c(start, end)` of the effect.

- n_cohorts:

  Number of distinct event dates; treated firms are split evenly across
  them, 20 trading days apart.

- n_latent:

  Number of latent factors.

- latent_sd:

  Daily standard deviation of the latent factors.

- selection:

  `"loading"` or `"random"` assignment of treatment.

- factor_shock:

  Value of the first latent factor on event dates, in units of
  `latent_sd`.

- pre_days, post_days:

  Trading days before the first and after the last event date.

- start:

  First calendar date.

- seed:

  Optional seed; the global random state is restored.

## Value

A list with tibbles `returns` (`firm`, `date`, `ret`, `mkt`, `rf`,
`smb`, `hml`; the latent factors are not included), `events` (`firm`,
`event_date`), `params` (firm loadings and `treated`), and the true
`effect` and `effect_window`.

## Details

Returns follow \$\$R\_{it} = R\_{ft} + \beta_i (R\_{mt} - R\_{ft}) + s_i
SMB_t + h_i HML_t + \gamma_i' G_t + \tau\_{it} + \varepsilon\_{it},\$\$
with \\\beta_i \sim U(0.5, 1.5)\\, \\s_i, h_i \sim N(0, 0.3^2)\\, latent
loadings \\\gamma\_{ik} \sim N(0, 1)\\, latent factors \\G\_{kt} \sim
N(0, \texttt{latent\\sd}^2)\\ and \\\varepsilon\_{it} \sim N(0,
\sigma_i^2)\\, \\\sigma_i \sim U(0.01, 0.03)\\. Observed factors are
drawn as in
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md).
The treatment effect \\\tau\\ totals `effect`, spread evenly over
`effect_window`.

Two switches create the bias the paper documents:

- `selection = "loading"`: firms with high loadings on the first latent
  factor are more likely to be treated (treated firms differ from the
  market in an unmodelled risk exposure, as with industry or size
  clustering of events).

- `factor_shock`: on every event date the first latent factor is set to
  `factor_shock` standard deviations (events happen on days with large
  factor moves, such as crises or macro announcements). With
  `factor_shock = 0` and `selection = "random"`, every estimator is
  unbiased.

## References

Goldsmith-Pinkham, P., & Lyu, T. (2025). Causal inference in financial
event studies. arXiv:2511.15123.

## See also

Other simulation:
[`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md),
[`es_causal_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_causal_sim.md),
[`es_exclusion_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exclusion_sim.md),
[`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)

## Examples

``` r
sim <- es_simulate_panel(n_firms = 100, seed = 1)
table(sim$params$treated)
#> 
#> FALSE  TRUE 
#>    90    10 
```
