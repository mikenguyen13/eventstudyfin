# Compare models, tests and windows on the same events

Runs every combination of expected-return model, test statistic and
window on one sample of events and stacks the results in one tidy table.
Reporting several models and tests is standard practice: a result that
holds under the market model but not under a factor model, or under
parametric but not rank tests, says something about the evidence (Brown
and Warner 1985; Kolari and Pynnonen 2010, 2011).

## Usage

``` r
es_compare(
  x,
  models = "market",
  test = NULL,
  windows = NULL,
  measure = c("car", "bhar"),
  common_events = TRUE,
  ...,
  quiet = TRUE
)
```

## Arguments

- x:

  An `es_data` object (models are fitted here), an `es_fit`, or a named
  list of `es_fit` objects (then `models` is ignored).

- models:

  Character vector of model names (or a list of `es_model` objects).
  Default `"market"`.

- test:

  Test names (see
  [es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md)).
  Default:
  [`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md)
  for the measure.

- windows:

  A list of windows `c(start, end)`. Default
  [`es_windows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_windows.md):
  the standard set that fits inside the event window.

- measure:

  `"car"` (default) or `"bhar"`.

- common_events:

  Evaluate every model on the events that all models could fit? Default
  `TRUE`.

- ...:

  Passed to
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
  (`alternative`, `benchmark`, `winsorize`, `trim`).

- quiet:

  Suppress fitting messages. Default `TRUE`.

## Value

An object of class `es_compare`: a list with `results` (tibble: `model`,
then the columns of
[`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)),
`fits` (named list of `es_fit`), `events` (event table with the
common-sample status) and `measure`.
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns
`results`; [`print()`](https://rdrr.io/r/base/print.html) shows a
compact wide table;
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws estimates with significance by window.

## Details

**Same events.** Models differ in the data they need, so a model can
drop events another keeps (for example the Fama-French models need
factor data). With `common_events = TRUE` (default) every model is
evaluated on the events that all models could fit, so differences
between rows come from the method, not from the sample. The dropped
events are listed in `$events`.

Turn the result into a publication table with
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md),
or plot it with
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html).

## References

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event
studies. *Journal of Empirical Finance*, 18(5), 953-971.

## See also

Other reporting:
[`es_advise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md),
[`es_attrition()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_attrition.md),
[`es_export()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_export.md),
[`es_report()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_report.md),
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md),
[`es_windows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_windows.md)

## Examples

``` r
d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf",
             factors = c(smb = "smb", hml = "hml"))
cmp <- es_compare(d, models = c("market", "mean", "ff3"),
                  test = c("t", "bmp", "corrado"))
cmp
#> <es_compare> 3 models x 3 tests x 5 windows, 40 events (common sample)
#>  Model  Window   N  CAAR (%) Median (%) % positive t       BMP t   Corrado z
#>  market (-1,1)   40 1.86     1.59       72.5       3.14*** 3.46*** 3.28***  
#>  market (0,1)    40 1.35     1.10       65.0       2.94*** 3.38*** 3.13***  
#>  market (0,0)    40 1.66     1.69       85.0       5.91*** 6.23*** 5.04***  
#>  market (-5,5)   40 0.96     -0.30      45.0       0.82    0.80    0.37     
#>  market (-10,10) 40 1.94     1.36       57.5       1.17    1.36    1.06     
#>  mean   (-1,1)   40 1.54     1.57       65.0       2.37**  2.65**  2.33**   
#>  mean   (0,1)    40 1.26     1.05       65.0       2.62**  3.02*** 2.39**   
#>  mean   (0,0)    40 1.67     1.36       85.0       5.58*** 5.56*** 4.30***  
#>  mean   (-5,5)   40 0.83     1.33       52.5       0.62    0.67    0.15     
#>  mean   (-10,10) 40 1.42     2.69       60.0       0.73    0.79    0.46     
#>  ff3    (-1,1)   40 1.83     1.49       67.5       3.07*** 3.43*** 3.24***  
#>  ff3    (0,1)    40 1.34     0.96       60.0       2.74*** 3.19*** 3.05***  
#>  ff3    (0,0)    40 1.67     1.65       85.0       5.83*** 6.28*** 5.01***  
#>  ff3    (-5,5)   40 1.18     0.08       50.0       1.02    1.05    0.62     
#>  ff3    (-10,10) 40 2.08     1.65       57.5       1.29    1.55    1.22     
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided). 
#>   Long format: tidy(x); publication table: es_table(x, format = "latex")
es_table(cmp)
#>  Model  Window   N  CAAR (%) Median (%) % positive t       BMP t   Corrado z
#>  market (-1,1)   40 1.855    1.591      72.5       3.14*** 3.46*** 3.28***  
#>  market (0,1)    40 1.346    1.095      65.0       2.94*** 3.38*** 3.13***  
#>  market (0,0)    40 1.659    1.692      85.0       5.91*** 6.23*** 5.04***  
#>  market (-5,5)   40 0.957    -0.299     45.0       0.82    0.80    0.37     
#>  market (-10,10) 40 1.935    1.357      57.5       1.17    1.36    1.06     
#>  mean   (-1,1)   40 1.545    1.567      65.0       2.37**  2.65**  2.33**   
#>  mean   (0,1)    40 1.261    1.047      65.0       2.62**  3.02*** 2.39**   
#>  mean   (0,0)    40 1.672    1.355      85.0       5.58*** 5.56*** 4.30***  
#>  mean   (-5,5)   40 0.826    1.334      52.5       0.62    0.67    0.15     
#>  mean   (-10,10) 40 1.425    2.690      60.0       0.73    0.79    0.46     
#>  ff3    (-1,1)   40 1.831    1.488      67.5       3.07*** 3.43*** 3.24***  
#>  ff3    (0,1)    40 1.336    0.959      60.0       2.74*** 3.19*** 3.05***  
#>  ff3    (0,0)    40 1.674    1.655      85.0       5.83*** 6.28*** 5.01***  
#>  ff3    (-5,5)   40 1.180    0.081      50.0       1.02    1.05    0.62     
#>  ff3    (-10,10) 40 2.079    1.649      57.5       1.29    1.55    1.22     
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided). 
```
