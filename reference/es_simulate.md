# Simulate event-study data

Generates daily returns for event firms from a known factor model, with
optional abnormal returns, event-induced variance, fat tails, event-date
clustering and cross-sectional correlation. Output plugs straight into
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
and is used by
[`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md)
to study size and power.

## Usage

``` r
es_simulate(
  n_events = 50L,
  abnormal = 0,
  abnormal_window = c(0L, 0L),
  event_variance = 1,
  clustered = FALSE,
  cross_correlation = 0,
  dist = c("normal", "t"),
  t_df = 4,
  pre_days = 260L,
  post_days = 30L,
  start = as.Date("2015-01-01"),
  volume = FALSE,
  abnormal_volume = 0,
  events_per_firm = 1L,
  event_spacing = 63L,
  delay = 0L,
  beta_shift = 0,
  seed = NULL
)
```

## Arguments

- n_events:

  Number of events.

- abnormal:

  Total abnormal return injected over `abnormal_window`, one number for
  all events or one per event, in the order of `$events` (decimal, e.g.
  0.01 = 1%).

- abnormal_window:

  Relative days `c(start, end)` receiving the abnormal return and extra
  variance. Default `c(0, 0)`.

- event_variance:

  Variance multiplier in `abnormal_window` (1 = none). Boehmer et
  al. (1991) and Kolari and Pynnonen (2010) study values such as 1.5 to
  2.

- clustered:

  If `TRUE`, all events share one calendar date (full clustering);
  otherwise event dates are spread at random.

- cross_correlation:

  Correlation \\\rho\\ of idiosyncratic returns across firms on the same
  date.

- dist:

  `"normal"` or `"t"` idiosyncratic shocks.

- t_df:

  Degrees of freedom when `dist = "t"`.

- pre_days, post_days:

  Trading days of data before and after each event date (`pre_days` must
  cover the estimation window).

- start:

  First calendar date (weekdays only are trading days).

- volume:

  If `TRUE`, add a daily share-turnover column `turnover`:
  \\\log(turnover\_{it}) = \mu_i + 0.6\\ m_t + e\_{it}\\, with firm
  level \\\mu_i \sim N(\log 0.004, 0.5^2)\\, common market factor \\m_t
  \sim N(0, 0.25^2)\\ and \\e\_{it} \sim N(0, 0.4^2)\\.

- abnormal_volume:

  Log-turnover increase on each day of `abnormal_window` (e.g. 0.5 =
  about 65% more trading).

- events_per_firm:

  Events per firm. The last firm has fewer if `n_events` is not a
  multiple.

- event_spacing:

  Trading days between consecutive events of a firm (63, about a
  quarter, by default).

- delay:

  Trading days from each event's expected date to its announcement, one
  whole number for all events or one per event. `0` (default) means no
  discretion. Must be shorter than `event_spacing` when
  `events_per_firm > 1`. See **Discretionary timing**.

- beta_shift:

  Added to the market beta of a late firm on its silent days. Back,
  Carlin, Kazempour and Xie (2026) predict a rise.

- seed:

  Optional integer seed. The global random-number state is restored
  afterwards, so the call has no side effects.

## Value

A list with tibbles `returns` (`firm`, `date`, `ret`, `mkt`, `rf`,
`smb`, `hml`, `rmw`, `cma`, `umd`, plus `turnover` when
`volume = TRUE`), `events` (`firm`, `event_date`, `size`, `true_beta`,
plus `expected_date` and `delay` when any `delay` is positive, sorted by
firm and date) and the true firm parameters `params`. `event_date` is
the announcement date.

## Details

True model: \\R\_{it} = R\_{ft} + \alpha_i + \beta_i (R\_{mt}-R\_{ft}) +
s_i SMB_t + h_i HML_t + \varepsilon\_{it}\\, with \\\varepsilon\_{it} =
\sigma_i(\sqrt{\rho}\\ c_t + \sqrt{1-\rho}\\ u\_{it})\\, \\c_t\\ a
common shock, \\u\_{it}\\ standard normal or standardised \\t\_\nu\\.
Parameters are drawn as \\\alpha_i \sim N(0, 0.0003^2)\\, \\\beta_i \sim
U(0.5, 1.5)\\, \\s_i, h_i \sim N(0, 0.3^2)\\, \\\sigma_i \sim U(0.01,
0.03)\\: magnitudes typical of daily US stock returns. Factors: \\R_m
\sim N(0.0004, 0.01^2)\\, other factors \\N(0, 0.005^2)\\, \\R_f =
0.0001\\.

In the event window `abnormal_window`, a total abnormal return of
`abnormal` is added (spread evenly over its days) and the idiosyncratic
standard deviation is multiplied by `sqrt(event_variance)`. Simulated
returns are floored at -0.99 (limited liability), which binds only for
extreme fat-tailed draws.

With `events_per_firm > 1` each firm has that many events,
`event_spacing` trading days apart (quarterly earnings, serial
acquisitions), so later events have earlier ones in their estimation
window: the setting of `es_data(overlap = )` and
[`es_exclusion_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exclusion_sim.md).

**Discretionary timing.** With `delay`, firms choose when to announce
(Back, Carlin, Kazempour and Xie 2026). Event \\j\\ is expected on its
scheduled day and announced `delay[j]` trading days later. While a late
firm is silent the market reads the silence as news: the price moves by
\\\bar a_L\\, the mean `abnormal` of the late events, spread evenly over
the silent days, and the market beta rises by `beta_shift`. At the
announcement `abnormal_window`, counted from the announcement, receives
the rest, \\a_j - \bar a_L\\, so each event's total abnormal return is
still `abnormal`. Which events are late is up to you:
`delay = ifelse(abnormal < 0, 10, 0)` delays bad news, as Givoly and
Palmon (1982) find firms do.

## References

Back, K., Carlin, B. I., Kazempour, S. M., & Xie, C. L. (2026).
Discretionary announcement timing and stock returns. *Journal of
Finance*, 81(6), 3845-3906.

Givoly, D., & Palmon, D. (1982). Timeliness of annual earnings
announcements: Some empirical evidence. *The Accounting Review*, 57(3),
486-508.

## See also

Other simulation:
[`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md),
[`es_causal_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_causal_sim.md),
[`es_exclusion_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exclusion_sim.md),
[`es_simulate_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate_panel.md)

## Examples

``` r
sim <- es_simulate(n_events = 20, abnormal = 0.02, seed = 1)
es <- event_study(sim$returns, sim$events, market = "mkt", window = c(0, 0))
es
#> <event_study> 20 events, Market model
#>   Estimation (-250,-11), event window (-10,10)
#>   CAAR(0,0) = 0.0161 (1.61%), median CAR = 0.0139, 95% positive
#> 
#>  test     window statistic p_value sig
#>  t        (0,0)  5.605     <1e-04  ***
#>  patell   (0,0)  4.558     <1e-04  ***
#>  bmp      (0,0)  6.095     <1e-04  ***
#>  kp       (0,0)  6.002     <1e-04  ***
#>  corrado  (0,0)  4.501     <1e-04  ***
#>  gen_sign (0,0)  3.995     <1e-04  ***
#>  grank    (0,0)  5.298     <1e-04  ***
# Bad news announced 10 trading days late, with a higher beta meanwhile
a <- seq(-0.03, 0.03, length.out = 20)
late <- es_simulate(
  n_events = 20, abnormal = a, delay = ifelse(a < 0, 10, 0),
  beta_shift = 0.5, seed = 1
)
head(late$events)
#> # A tibble: 6 × 6
#>   firm  event_date  size true_beta expected_date delay
#>   <chr> <date>     <dbl>     <dbl> <date>        <int>
#> 1 F001  2016-06-30  6.27     0.601 2016-06-16       10
#> 2 F002  2016-03-11  5.43     0.942 2016-02-26       10
#> 3 F003  2016-06-02  6.85     1.27  2016-05-19       10
#> 4 F004  2016-07-01  7.04     0.908 2016-06-17       10
#> 5 F005  2016-04-15  6.49     1.19  2016-04-01       10
#> 6 F006  2016-10-06  4.88     1.13  2016-09-22       10
```
