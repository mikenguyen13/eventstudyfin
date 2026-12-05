# Publication table of event-study results

Turns results into the tables found in most event-study papers.

## Usage

``` r
es_table(
  x,
  test = NULL,
  stat = c("statistic", "p_value", "both", "std_error"),
  digits = 3,
  percent = TRUE,
  format = c("data.frame", "markdown", "latex", "html", "gt"),
  caption = NULL
)
```

## Arguments

- x:

  An
  [`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
  [`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md)
  or
  [`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
  result, a tibble from
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
  (optionally with a `model` or `group` column), an
  [`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
  or a (named) list of them.

- test:

  Tests to show as columns, in order. Default: all in `x`.

- stat:

  What each test cell shows: `"statistic"` (default, with stars),
  `"p_value"`, or `"both"` (`"3.14*** (0.002)"`). For regressions, what
  goes in parentheses: `"statistic"`, `"p_value"` or `"std_error"`.

- digits:

  Decimal places.

- percent:

  Show the mean and median in percent? Default `TRUE`.

- format:

  `"data.frame"` (default), `"markdown"`, `"latex"`, `"html"` or `"gt"`.

- caption:

  Optional table caption.

## Value

A data frame of class `es_table` (formatted character columns, notes in
`attr(, "notes")`), a `knitr_kable` object, or a `gt_tbl`.

## Details

- **Test results**
  ([`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
  [`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md),
  [`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
  or
  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
  output): one row per window (and model or group), with the number of
  events, the mean (CAAR or mean BHAR), the median, the share of
  positive values and one column per test statistic, starred by
  significance.

- **Regressions** (an
  [`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
  or a list of them): one column per regression, each coefficient with
  stars and, below it in parentheses, its t statistic
  (`stat = "statistic"`), p-value or standard error
  (`stat = "std_error"`); then N and R-squared.

Output formats use packages in Suggests only: `"markdown"`, `"latex"`
and `"html"` call
[`knitr::kable()`](https://rdrr.io/pkg/knitr/man/kable.html) (LaTeX with
`booktabs`), `"gt"` returns a `gt` table. The notes (star legend,
alternative, N) are added below the table.

## See also

Other reporting:
[`es_advise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md),
[`es_attrition()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_attrition.md),
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md),
[`es_export()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_export.md),
[`es_report()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_report.md),
[`es_windows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_windows.md)

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
tt <- es_test(fit, test = c("t", "bmp", "corrado"), window = es_windows(fit))
es_table(tt)
#>  Window   N  CAAR (%) Median (%) % positive t       BMP t   Corrado z
#>  (-1,1)   40 1.855    1.591      72.5       3.14*** 3.46*** 3.28***  
#>  (0,1)    40 1.346    1.095      65.0       2.94*** 3.38*** 3.13***  
#>  (0,0)    40 1.659    1.692      85.0       5.91*** 6.23*** 5.04***  
#>  (-5,5)   40 0.957    -0.299     45.0       0.82    0.80    0.37     
#>  (-10,10) 40 1.935    1.357      57.5       1.17    1.36    1.06     
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided). 
es_table(tt, stat = "both", format = "markdown")
#> 
#> 
#> |Window   |  N| CAAR (%)| Median (%)| % positive|                t|            BMP t|        Corrado z|
#> |:--------|--:|--------:|----------:|----------:|----------------:|----------------:|----------------:|
#> |(-1,1)   | 40|    1.855|      1.591|       72.5|  3.14*** (0.003)|  3.46*** (0.001)|  3.28*** (0.001)|
#> |(0,1)    | 40|    1.346|      1.095|       65.0|  2.94*** (0.005)|  3.38*** (0.002)|  3.13*** (0.002)|
#> |(0,0)    | 40|    1.659|      1.692|       85.0| 5.91*** (<0.001)| 6.23*** (<0.001)| 5.04*** (<0.001)|
#> |(-5,5)   | 40|    0.957|     -0.299|       45.0|     0.82 (0.419)|     0.80 (0.430)|     0.37 (0.708)|
#> |(-10,10) | 40|    1.935|      1.357|       57.5|     1.17 (0.250)|     1.36 (0.183)|     1.06 (0.289)|
#> 
#> N = number of events. Cells are test statistics, p-values in parentheses. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
cat(es_table(tt, format = "latex", caption = "Announcement returns"))
#> \begin{table}
#> 
#> \caption{Announcement returns}
#> \centering
#> \begin{tabular}[t]{lrrrrrrr}
#> \toprule
#> Window & N & CAAR (\%) & Median (\%) & \% positive & t & BMP t & Corrado z\\
#> \midrule
#> (-1,1) & 40 & 1.855 & 1.591 & 72.5 & 3.14*** & 3.46*** & 3.28***\\
#> (0,1) & 40 & 1.346 & 1.095 & 65.0 & 2.94*** & 3.38*** & 3.13***\\
#> (0,0) & 40 & 1.659 & 1.692 & 85.0 & 5.91*** & 6.23*** & 5.04***\\
#> (-5,5) & 40 & 0.957 & -0.299 & 45.0 & 0.82 & 0.80 & 0.37\\
#> (-10,10) & 40 & 1.935 & 1.357 & 57.5 & 1.17 & 1.36 & 1.06\\
#> \bottomrule
#> \end{tabular}
#> \end{table} \par\footnotesize N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
es_table(list(OLS = es_cross_section(fit, car ~ size),
              WLS = es_cross_section(fit, car ~ size, weights = "wls")))
#>  Term        OLS    WLS    
#>  (Intercept) 0.007  0.048  
#>              (0.16) (1.45) 
#>  size        0.002  -0.004 
#>              (0.29) (-0.90)
#>  N           40     40     
#>  R-squared   0.004  0.030  
#> Dependent variable: CAR. Values in parentheses: t statistics. Standard errors: HC3. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01. 
```
