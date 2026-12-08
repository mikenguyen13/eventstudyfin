# Subsample analysis with difference tests

Splits the events into groups (for example size terciles, or good versus
bad news), runs
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
within each group, and tests whether the groups differ. A difference
between two groups is tested with Welch's two-sample t test on the
measure (unequal variances) and the Wilcoxon rank-sum (Mann-Whitney)
test, which is robust to outliers; across all groups, with the
Kruskal-Wallis test and Welch's (1951) one-way ANOVA (equal means,
unequal variances).

## Usage

``` r
es_split(
  fit,
  by,
  groups = 3L,
  compare = NULL,
  test = c("t", "bmp"),
  window = NULL,
  measure = c("car", "bhar"),
  ...
)
```

## Arguments

- fit:

  An `es_fit`.

- by:

  Name of an event column (carried from the `events` table of
  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md))
  defining the groups.

- groups:

  For a numeric `by`: the number of quantile groups (default 3,
  terciles), labelled `Q1` (lowest) to `Qg`. Ignored for character,
  factor or logical `by`.

- compare:

  The two groups whose difference is tested, as `c(high, low)`; the
  difference is `high - low`. Default: the last and first group.

- test, window, measure:

  Passed to
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md);
  `window` may be a list.

- ...:

  Further arguments for
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md).

## Value

An object of class `es_split`: a list with `results` (tibble: `group`
then the
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
columns), `difference` (tibble, one row per window: `comparison`,
`difference`, Welch `t_statistic`, `t_df`, `t_p_value`, Wilcoxon
`w_statistic`, `w_p_value`, Kruskal-Wallis `kw_p_value`, Welch ANOVA
`anova_p_value`, each `NA` when a group has too few events for it, as
Welch's tests need two per group), `groups` (event id and group) and
`fits` (one `es_fit` per group).
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
makes a table of the group results;
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the CAAR path of each group.

## References

Kruskal, W. H., & Wallis, W. A. (1952). Use of ranks in one-criterion
variance analysis. *Journal of the American Statistical Association*,
47(260), 583-621.

Mann, H. B., & Whitney, D. R. (1947). On a test of whether one of two
random variables is stochastically larger than the other. *Annals of
Mathematical Statistics*, 18(1), 50-60.

Welch, B. L. (1947). The generalization of "Student's" problem when
several different population variances are involved. *Biometrika*,
34(1-2), 28-35.

Welch, B. L. (1951). On the comparison of several mean values: An
alternative approach. *Biometrika*, 38(3-4), 330-336.

## See also

Other analyses:
[`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md),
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
[`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md),
[`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md),
[`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
sp <- es_split(fit, by = "size", groups = 3, test = c("t", "bmp"))
sp
#> <es_split> CAR by `size`: Q1 (14), Q2 (13), Q3 (13)
#>  Group Window N  CAAR (%) Median (%) % positive t      BMP t 
#>  Q1    (-1,1) 14 2.31     3.07       71.4       2.72** 2.89**
#>  Q2    (-1,1) 13 0.74     0.92       69.2       0.72   1.09  
#>  Q3    (-1,1) 13 2.49     1.66       76.9       2.08*  1.93* 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided). 
#> Difference tests:
#>  window comparison difference welch_t p     wilcoxon_p kruskal_p welch_anova_p
#>  (-1,1) Q3 - Q1    0.0018     0.12    0.904 1.000      0.626     0.441        
es_table(sp)
#>  Group Window N  CAAR (%) Median (%) % positive t      BMP t 
#>  Q1    (-1,1) 14 2.308    3.069      71.4       2.72** 2.89**
#>  Q2    (-1,1) 13 0.737    0.920      69.2       0.72   1.09  
#>  Q3    (-1,1) 13 2.487    1.658      76.9       2.08*  1.93* 
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided). 
```
