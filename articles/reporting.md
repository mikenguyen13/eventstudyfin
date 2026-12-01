# Reporting: publication tables and figures

An event-study paper usually has the same exhibits: a
sample-construction table, a main table of abnormal returns by window
with several tests, a figure of the CAAR around the event, a
cross-sectional regression table, and robustness tables. This guide
produces each, in formats ready for LaTeX, Word (through `gt`) or
Markdown. Every table function returns plain data first, so you can
always restyle it yourself.

``` r

library(eventstudyfin)
library(ggplot2)
# two problem events, to show the sample-construction table
ev <- rbind(sim_events,
            data.frame(firm = c("F999", "F001"),
                       event_date = as.Date(c("2016-06-01", "2030-01-02")),
                       size = NA, true_beta = NA))
d <- es_data(sim_returns, ev, market = "mkt", rf = "rf",
             factors = c(smb = "smb", hml = "hml"), event_window = c(-10, 10),
             quiet = TRUE)
fit <- es_fit(d, "market")
```

## Table 1: sample construction

``` r

es_attrition(d)
#> # A tibble: 4 × 3
#>   step                                             n_dropped n_remaining
#>   <chr>                                                <int>       <int>
#> 1 Events in input                                         NA          42
#> 2 Dropped: firm not found in returns                       1          41
#> 3 Dropped: event date outside the trading calendar         1          40
#> 4 Final sample                                            NA          40
```

Each
[`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
and
[`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
screen (missing firms, non-trading dates, overlapping events, too few
estimation returns, thin trading, missing event-window returns, failed
fits) gets its own row when it removes events.

## Table 2: abnormal returns by window

``` r

main <- es_test(fit, test = c("t", "bmp", "kp", "corrado", "gen_sign"),
                window = es_windows(d))
tab2 <- es_table(main, caption = "Table 2. Cumulative abnormal returns")
tab2
#> Table 2. Cumulative abnormal returns 
#>  Window   N  CAAR (%) Median (%) % positive t       BMP t   KP t    Corrado z
#>  (-1,1)   40 1.855    1.591      72.5       3.14*** 3.46*** 3.45*** 3.28***  
#>  (0,1)    40 1.346    1.095      65.0       2.94*** 3.38*** 3.37*** 3.13***  
#>  (0,0)    40 1.659    1.692      85.0       5.91*** 6.23*** 6.21*** 5.04***  
#>  (-5,5)   40 0.957    -0.299     45.0       0.82    0.80    0.79    0.37     
#>  (-10,10) 40 1.935    1.357      57.5       1.17    1.36    1.35    1.06     
#>  Gen. sign z
#>  2.82***    
#>  1.87*      
#>  4.40***    
#>  -0.66      
#>  0.92       
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
returns a data frame with formatted cells, so you can drop or rename
columns before rendering:

``` r

tab2b <- es_table(main, test = c("bmp", "corrado"), stat = "both", digits = 2)
names(tab2b)[names(tab2b) == "BMP t"] <- "BMP"
tab2b
#>  Window   N  CAAR (%) Median (%) % positive BMP              Corrado z       
#>  (-1,1)   40 1.86     1.59       72.5       3.46*** (0.001)  3.28*** (0.001) 
#>  (0,1)    40 1.35     1.10       65.0       3.38*** (0.002)  3.13*** (0.002) 
#>  (0,0)    40 1.66     1.69       85.0       6.23*** (<0.001) 5.04*** (<0.001)
#>  (-5,5)   40 0.96     -0.30      45.0       0.80 (0.430)     0.37 (0.708)    
#>  (-10,10) 40 1.94     1.36       57.5       1.36 (0.183)     1.06 (0.289)    
#> N = number of events. Cells are test statistics, p-values in parentheses. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

### Rendering

Markdown (here) and HTML go through
[`knitr::kable()`](https://rdrr.io/pkg/knitr/man/kable.html):

``` r

es_table(main, test = c("t", "bmp", "corrado"), format = "markdown",
         caption = "Table 2. Cumulative abnormal returns")
```

| Window   |   N | CAAR (%) | Median (%) | % positive |          t |      BMP t |  Corrado z |
|:---------|----:|---------:|-----------:|-----------:|-----------:|-----------:|-----------:|
| (-1,1)   |  40 |    1.855 |      1.591 |       72.5 | 3.14\*\*\* | 3.46\*\*\* | 3.28\*\*\* |
| (0,1)    |  40 |    1.346 |      1.095 |       65.0 | 2.94\*\*\* | 3.38\*\*\* | 3.13\*\*\* |
| (0,0)    |  40 |    1.659 |      1.692 |       85.0 | 5.91\*\*\* | 6.23\*\*\* | 5.04\*\*\* |
| (-5,5)   |  40 |    0.957 |     -0.299 |       45.0 |       0.82 |       0.80 |       0.37 |
| (-10,10) |  40 |    1.935 |      1.357 |       57.5 |       1.17 |       1.36 |       1.06 |

Table 2. Cumulative abnormal returns {.table style="width:100%;"}

N = number of events. Cells are test statistics. Stars: \* p \< 0.10,
\*\* p \< 0.05, \*\*\* p \< 0.01 (two-sided).

LaTeX with `booktabs`, for `\input{}` in the paper:

``` r

tex <- es_table(main, test = c("t", "bmp", "corrado"), format = "latex",
                caption = "Cumulative abnormal returns")
cat(tex, sep = "\n")
#> \begin{table}
#> 
#> \caption{\label{tab:unnamed-chunk-7}Cumulative abnormal returns}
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
#> \end{table}
#> \par\footnotesize N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

``` r

writeLines(tex, "tables/table2.tex")
```

A `gt` table, which
[`gt::gtsave()`](https://gt.rstudio.com/reference/gtsave.html) writes to
HTML, Word (`.docx`), PNG or PDF:

``` r

g <- es_table(main, test = c("t", "bmp", "corrado"), format = "gt",
              caption = "Cumulative abnormal returns")
g
```

| Cumulative abnormal returns |  |  |  |  |  |  |  |
|----|----|----|----|----|----|----|----|
| Window | N | CAAR (%) | Median (%) | % positive | t | BMP t | Corrado z |
| (-1,1) | 40 | 1.855 | 1.591 | 72.5 | 3.14\*\*\* | 3.46\*\*\* | 3.28\*\*\* |
| (0,1) | 40 | 1.346 | 1.095 | 65.0 | 2.94\*\*\* | 3.38\*\*\* | 3.13\*\*\* |
| (0,0) | 40 | 1.659 | 1.692 | 85.0 | 5.91\*\*\* | 6.23\*\*\* | 5.04\*\*\* |
| (-5,5) | 40 | 0.957 | -0.299 | 45.0 | 0.82 | 0.80 | 0.37 |
| (-10,10) | 40 | 1.935 | 1.357 | 57.5 | 1.17 | 1.36 | 1.06 |
| N = number of events. Cells are test statistics. Stars: \* p \< 0.10, \*\* p \< 0.05, \*\*\* p \< 0.01 (two-sided). |  |  |  |  |  |  |  |

``` r

gt::gtsave(g, "tables/table2.docx")
```

## Several models in one table

``` r

cmp <- es_compare(d, models = c("market", "ff3", "mean"),
                  test = c("t", "bmp", "corrado"),
                  windows = list(c(0, 0), c(-1, 1), c(-5, 5)))
es_table(cmp)
#>  Model  Window N  CAAR (%) Median (%) % positive t       BMP t   Corrado z
#>  market (0,0)  40 1.659    1.692      85.0       5.91*** 6.23*** 5.04***  
#>  market (-1,1) 40 1.855    1.591      72.5       3.14*** 3.46*** 3.28***  
#>  market (-5,5) 40 0.957    -0.299     45.0       0.82    0.80    0.37     
#>  ff3    (0,0)  40 1.674    1.655      85.0       5.83*** 6.28*** 5.01***  
#>  ff3    (-1,1) 40 1.831    1.488      67.5       3.07*** 3.43*** 3.24***  
#>  ff3    (-5,5) 40 1.180    0.081      50.0       1.02    1.05    0.62     
#>  mean   (0,0)  40 1.672    1.355      85.0       5.58*** 5.56*** 4.30***  
#>  mean   (-1,1) 40 1.545    1.567      65.0       2.37**  2.65**  2.33**   
#>  mean   (-5,5) 40 0.826    1.334      52.5       0.62    0.67    0.15     
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

## Figure 1: CAAR around the event

[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
returns a ggplot, so the usual ggplot2 layers restyle it:

``` r

autoplot(fit) +
  scale_y_continuous(labels = function(x) paste0(100 * x, "%")) +
  labs(title = NULL, subtitle = NULL, x = "Trading days relative to the announcement",
       y = "Cumulative average abnormal return") +
  theme_classic(base_size = 11)
```

![CAAR in percent from day -10 to +10 with a 95 percent confidence band
and a jump at day
0.](reporting_files/figure-html/unnamed-chunk-12-1.png)

For full control, plot the tidy data yourself:

``` r

a <- es_aar(fit)
ggplot(a, aes(event_time, aar)) +
  geom_col(fill = "grey60") +
  geom_errorbar(aes(ymin = conf_low, ymax = conf_high), width = 0.3) +
  labs(x = "Day", y = "AAR") +
  theme_classic()
```

![Bar chart of daily average abnormal returns with error bars; only day
0 stands out.](reporting_files/figure-html/unnamed-chunk-13-1.png)

``` r

ggsave("figures/caar.pdf", width = 6, height = 3.5)
```

## Figure 2: groups and distributions

CAAR paths by subsample, and the distribution of event CARs:

``` r

autoplot(es_split(fit, by = "size", groups = 2, test = "t"))
```

![CAAR paths for small and large
firms.](reporting_files/figure-html/unnamed-chunk-15-1.png)

``` r

autoplot(fit, type = "car_dist", car_window = c(-1, 1))
```

![Histogram of three-day CARs with the mean
marked.](reporting_files/figure-html/unnamed-chunk-16-1.png)

Model comparison at a glance:

``` r

autoplot(cmp)
```

![CAAR by window and model, with filled points for significant
estimates.](reporting_files/figure-html/unnamed-chunk-17-1.png)

## Table 3: cross-sectional regressions

``` r

r1 <- es_cross_section(fit, car ~ size, window = c(-1, 1))
r2 <- es_cross_section(fit, car ~ size + true_beta, window = c(-1, 1))
r3 <- es_cross_section(fit, car ~ size + true_beta, window = c(-1, 1), weights = "wls")
es_table(list("(1)" = r1, "(2)" = r2, "(3) WLS" = r3), stat = "std_error")
#>  Term        (1)     (2)     (3) WLS
#>  (Intercept) 0.007   0.034   0.068**
#>              (0.037) (0.042) (0.027)
#>  size        0.002   0.001   -0.004 
#>              (0.005) (0.005) (0.004)
#>  true_beta           -0.024  -0.019 
#>                      (0.020) (0.017)
#>  N           40      40      40     
#>  R-squared   0.004   0.037   0.059  
#> Dependent variable: CAR. Values in parentheses: standard errors. Standard errors: HC1. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

``` r

es_table(list("(1)" = r1, "(2)" = r2, "(3) WLS" = r3), format = "markdown",
         caption = "Table 3. Determinants of CAR(-1, 1)")
```

| Term        |  \(1\) |   \(2\) | \(3\) WLS |
|:------------|-------:|--------:|----------:|
| (Intercept) |  0.007 |   0.034 | 0.068\*\* |
|             | (0.18) |  (0.79) |    (2.46) |
| size        |  0.002 |   0.001 |    -0.004 |
|             | (0.31) |  (0.20) |   (-1.01) |
| true_beta   |        |  -0.024 |    -0.019 |
|             |        | (-1.15) |   (-1.08) |
| N           |     40 |      40 |        40 |
| R-squared   |  0.004 |   0.037 |     0.059 |

Table 3. Determinants of CAR(-1, 1) {.table}

Dependent variable: CAR. Values in parentheses: t statistics. Standard
errors: HC1. Stars: \* p \< 0.10, \*\* p \< 0.05, \*\*\* p \< 0.01.

## Robustness tables

All robustness tools return objects that
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
or [`tidy()`](https://generics.r-lib.org/reference/tidy.html)
understand:

``` r

es_table(es_sensitivity(d, lengths = c(120, 240), gaps = c(0, 20),
                        test = c("t", "bmp"), windows = list(c(-1, 1))))
#>  Model         Window N  CAAR (%) Median (%) % positive t       BMP t  
#>  L=120, gap=0  (-1,1) 40 1.773    1.480      70.0       2.90*** 3.18***
#>  L=240, gap=0  (-1,1) 40 1.855    1.591      72.5       3.14*** 3.46***
#>  L=120, gap=20 (-1,1) 40 1.776    1.657      72.5       2.98*** 3.25***
#>  L=240, gap=20 (-1,1) 40 1.863    1.556      72.5       3.18*** 3.50***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
tidy(es_bootstrap(fit, window = list(c(0, 0), c(-1, 1)), n_boot = 499, seed = 1))
#> # A tibble: 2 × 12
#>   window     n n_clusters estimate std_error statistic p_value conf_low
#>   <chr>  <int>      <int>    <dbl>     <dbl>     <dbl>   <dbl>    <dbl>
#> 1 (0,0)     40         40   0.0166   0.00281      5.91   0.002  0.0115 
#> 2 (-1,1)    40         40   0.0186   0.00591      3.14   0.008  0.00638
#> # ℹ 4 more variables: conf_high <dbl>, method <chr>, cluster <chr>,
#> #   n_boot <int>
```

## Checklist for the text

- State the return definition, estimation window, model and the rules
  that removed events (Table 1).
- Report N, the mean and median CAR and the share positive, with at
  least one parametric and one non-parametric test (Table 2).
- Show the CAAR figure with its confidence band.
- For cross-sectional tests, say which standard errors you use.
- Put robustness to models, windows, outliers and inference in an
  appendix table.
