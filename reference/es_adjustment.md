# Speed of price adjustment and duration of the event effect

**\[experimental\]**

## Usage

``` r
es_adjustment(
  fit,
  window = NULL,
  surprise = NULL,
  immediate = 2L,
  share = c(0.5, 0.9),
  cluster = c("event", "date"),
  n_boot = 999L,
  level = 0.95,
  seed = NULL
)
```

## Arguments

- fit:

  An `es_fit` or `event_study` object.

- window:

  `c(start, end)` inside the event window. Default: its post-event part.

- surprise:

  Optional column of the events table with each event's news (an
  earnings surprise, or a sign). Events with a missing value are dropped
  with a warning.

- immediate:

  Number of periods from the start of `window` that count as the
  immediate response. Default 2 (days 0 and 1).

- share:

  Shares of the total response for the times to completion.

- cluster:

  `"event"` (default) or `"date"`: the resampling and clustering unit.
  `"date"` keeps events announced on the same day together and needs the
  calendar layout.

- n_boot:

  Number of bootstrap draws. Default 999.

- level:

  Confidence level of the intervals and the sup-t band.

- seed:

  Optional seed for the bootstrap and the sample split. The global RNG
  state is restored afterwards.

## Value

An object of class `es_adjustment` with `summary` (tibble: `term`,
`estimate`, `std_error`, `conf_low`, `conf_high`), `path` (tibble per
period: `event_time`, `response`, `std_error`, `statistic`, `share`,
`share_low`, `share_high`, `increment`, `inc_low`, `inc_high`,
`significant`, `fitted`, `wpc`, `cum_wpc`, `unbiased_slope`,
`slope_low`, `slope_high`) and `window_choice` (tibble: `window`,
`n_select`, `n_test`, `estimate`, `std_error`, `statistic`, `p_value`).
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns
`summary`, or `path` with `what = "path"`.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the path (`type = "path"`), the WPC (`"wpc"`) or the unbiasedness
slopes (`"unbiased"`).

## Details

How fast prices absorb an event and how long the effect lasts, read from
the path of the cumulative response over `window`. Without `surprise`
the response at period \\\tau\\ is the CAAR from the start of the window
\\\tau_0\\, \\R\_\tau = N^{-1}\sum_i CAR_i(\tau_0, \tau)\\. With
`surprise` it is the slope of \\CAR_i(\tau_0, \tau)\\ on each event's
news across events, so good and bad news do not cancel in the mean
(DellaVigna and Pollet 2009). A period is a trading day, or a bar when
the fit was built in event time from intraday returns.

## Measures

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns one
row per measure. \\H\\ is the end of `window` and \\k = \tau - \tau_0 +
1\\ counts periods from its start.

- `total`, `immediate`: \\R_H\\, and the response over the first
  `immediate` periods.

- `delayed_ratio`: \\1 - R\_{\tau_0 + m - 1} / R_H\\ with \\m\\ =
  `immediate`, the share of the total response that arrives late. With
  `window = c(0, 75)` and `immediate = 2` this is the delayed response
  ratio of DellaVigna and Pollet (2009) and Hirshleifer, Lim and Teoh
  (2009).

- `theta`, `half_life`: least-squares fit of \\R\_\tau = A(1 -
  \theta^k)\\. In the partial adjustment model of Amihud and
  Mendelson (1987) prices close a share \\1 - \theta\\ of the remaining
  gap to their new value each period, so after a jump in value the
  response follows this curve. The half-life \\\log(1/2) / \log\theta\\
  is the number of periods until half the move is done, below 1 when
  most of it comes in the first period. The curve cannot describe a
  reversal: compare it with the path.

- `time_to_50`, `time_to_90` (one per value of `share`): the first
  period at which \\R\_\tau / R_H\\ reaches that share.

- `last_significant`: the last period whose increment \\R\_\tau -
  R\_{\tau - 1}\\ (the AAR without `surprise`) lies outside a sup-t band
  over the window (Montiel Olea and Plagborg-Moller 2019). The band
  controls the familywise error rate, so with probability at least
  `level` the effect lasts at least this long: a lower confidence bound
  on its duration. It does not show that later periods are zero.

`path` holds, per period, the response with its standard error and \\t\\
statistic, its share of \\R_H\\ with a bootstrap interval, the increment
with its uniform band, the fitted adjustment curve, and:

- `wpc`: the weighted price contribution of Barclay and Warner (1993),
  \\WPC\_\tau = \sum_i \mathrm{sign}(\Delta_i) AR\_{i\tau} / \sum_i
  \|\Delta_i\|\\ with \\\Delta_i = CAR_i(\tau_0, H)\\: the share of each
  event's own total move made in period \\\tau\\, weighted by the size
  of the move. It sums to 1 over the window and equals \\1/(H - \tau_0 +
  1)\\ in each period when moves are spread evenly. `cum_wpc` is its
  running sum.

- `unbiased_slope`: slope of \\CAR_i(\tau_0, H)\\ on \\CAR_i(\tau_0,
  \tau)\\ across events (Biais, Hillion and Spatt 1999). It is 1 when
  the response so far forecasts the final one without bias, above 1 when
  early moves continue (underreaction) and below 1 when they reverse
  (overreaction).

## Choosing the event window

The variance of a CAR grows with the window, while the signal stops
growing once prices have adjusted, so the window with the most power
ends where \\\|R\_\tau\| / se(R\_\tau)\\ peaks (Krivin, Patton, Rose and
Tabak 2003). Choosing that end and testing it on the same events
overstates significance. `window_choice` therefore splits the events (or
event dates) at random in half, picks the end on one half and tests the
response over the chosen window on the other (Cox 1975), so its
\\p\\-value is valid. The peak of `statistic` in `path`, found on all
events, is descriptive only.

## Inference

Standard errors in `path` and `window_choice` are cross-sectional,
clustered by event date with `cluster = "date"`. Intervals for the
measures and shares are bootstrap percentile intervals from `n_boot`
resamples of events or event dates. Shares, ratios and times to
completion divide by \\R_H\\, so they are unstable when the total
response is near zero: a warning says so when \\\|R_H\| \< 2\\se(R_H)\\.

## References

Amihud, Y., & Mendelson, H. (1987). Trading mechanisms and stock
returns: An empirical investigation. *Journal of Finance*, 42(3),
533-553.

Barclay, M. J., & Warner, J. B. (1993). Stealth trading and volatility:
Which trades move prices? *Journal of Financial Economics*, 34(3),
281-305.

Biais, B., Hillion, P., & Spatt, C. (1999). Price discovery and learning
during the preopening period in the Paris Bourse. *Journal of Political
Economy*, 107(6), 1218-1248.

Cox, D. R. (1975). A note on data-splitting for the evaluation of
significance levels. *Biometrika*, 62(2), 441-444.

DellaVigna, S., & Pollet, J. M. (2009). Investor inattention and Friday
earnings announcements. *Journal of Finance*, 64(2), 709-749.

Hirshleifer, D., Lim, S. S., & Teoh, S. H. (2009). Driven to
distraction: Extraneous events and underreaction to earnings news.
*Journal of Finance*, 64(5), 2289-2325.

Krivin, D., Patton, R., Rose, E., & Tabak, D. (2003). Determination of
the appropriate event window length in individual stock event studies.
SSRN Working Paper 466161.

Montiel Olea, J. L., & Plagborg-Moller, M. (2019). Simultaneous
confidence bands: Theory, implementation, and an application to SVARs.
*Journal of Applied Econometrics*, 34(1), 1-17.

## See also

Other analyses:
[`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md),
[`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md),
[`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md),
[`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md),
[`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md),
[`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md),
[`es_model_check()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_check.md),
[`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md),
[`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md),
[`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md),
[`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md),
[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
adj <- es_adjustment(fit, window = c(0, 10), n_boot = 199, seed = 1)
adj
#> <es_adjustment> Market model, window (0,10), 40 events (40 events), response = CAAR
#>   Total 0.02717 (t = 2.08); first 2 periods 0.01346, delayed ratio 0.505 [-1.27, 0.904]
#>   Partial adjustment: theta 0.753 [0, 0.999], half-life 2.44 periods [0, 1.1e+03]
#>   50% of the response by period 0 [0, 7]
#>   90% of the response by period 8 [0, 10]
#>   Effect lasts at least through period 0 (95% sup-t band)
#>   Window chosen on half the events: (0,0); on the other half 0.01953 (t = 4.88, p = <0.001)
tidy(adj, what = "path")
#> # A tibble: 11 × 17
#>    event_time response std.error statistic share share_low share_high increment
#>         <int>    <dbl>     <dbl>     <dbl> <dbl>     <dbl>      <dbl>     <dbl>
#>  1          0   0.0166   0.00281      5.91 0.611   0.324         2.91  0.0166  
#>  2          1   0.0135   0.00457      2.94 0.495   0.0960        2.27 -0.00313 
#>  3          2   0.0138   0.00549      2.51 0.507   0.0594        1.98  0.000314
#>  4          3   0.0165   0.00708      2.33 0.607   0.148         2.53  0.00273 
#>  5          4   0.0177   0.00799      2.22 0.652   0.171         1.98  0.00121 
#>  6          5   0.0163   0.00922      1.77 0.601  -0.0256        1.64 -0.00137 
#>  7          6   0.0158   0.0101       1.57 0.581  -0.162         1.45 -0.000551
#>  8          7   0.0205   0.0107       1.91 0.756  -0.00422       1.85  0.00476 
#>  9          8   0.0247   0.0109       2.26 0.908   0.526         1.95  0.00412 
#> 10          9   0.0294   0.0126       2.33 1.08    0.591         2.05  0.00478 
#> 11         10   0.0272   0.0131       2.08 1       1             1    -0.00228 
#> # ℹ 9 more variables: inc_low <dbl>, inc_high <dbl>, significant <lgl>,
#> #   fitted <dbl>, wpc <dbl>, cum_wpc <dbl>, unbiased_slope <dbl>,
#> #   slope_low <dbl>, slope_high <dbl>
autoplot(adj)
```
