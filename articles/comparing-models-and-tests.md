# Comparing models and tests

Referees ask two questions of every event study: *does the result depend
on the expected-return model?* and *does it survive tests that make
fewer assumptions?*
[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md)
answers both in one call: it fits several models on the same events and
runs several tests over several windows, returning one tidy table.
[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
turns that into the table you put in the paper.

``` r

library(eventstudyfin)
d <- es_data(sim_returns, sim_events, market = "mkt", rf = "rf",
             factors = c(smb = "smb", hml = "hml", rmw = "rmw", cma = "cma",
                         umd = "umd"),
             quiet = TRUE)
```

## Models x tests x windows

``` r

cmp <- es_compare(d,
                  models = c("mean", "market_adjusted", "market", "ff3", "carhart"),
                  test = c("t", "patell", "bmp", "corrado", "gen_sign"),
                  windows = list(c(0, 0), c(-1, 1), c(-5, 5)))
cmp
#> <es_compare> 5 models x 5 tests x 3 windows, 40 events (common sample)
#>  Model           Window N  CAAR (%) Median (%) % positive t       Patell z
#>  mean            (0,0)  40 1.67     1.36       85.0       5.58*** 4.86*** 
#>  mean            (-1,1) 40 1.54     1.57       65.0       2.37**  2.76*** 
#>  mean            (-5,5) 40 0.83     1.33       52.5       0.62    0.65    
#>  market_adjusted (0,0)  40 1.66     1.70       82.5       6.16*** 5.42*** 
#>  market_adjusted (-1,1) 40 1.78     1.42       77.5       3.09*** 3.48*** 
#>  market_adjusted (-5,5) 40 0.82     0.86       55.0       0.70    0.74    
#>  market          (0,0)  40 1.66     1.69       85.0       5.91*** 5.48*** 
#>  market          (-1,1) 40 1.86     1.59       72.5       3.14*** 3.73*** 
#>  market          (-5,5) 40 0.96     -0.30      45.0       0.82    0.85    
#>  ff3             (0,0)  40 1.67     1.65       85.0       5.83*** 5.61*** 
#>  ff3             (-1,1) 40 1.83     1.49       67.5       3.07*** 3.77*** 
#>  ff3             (-5,5) 40 1.18     0.08       50.0       1.02    1.09    
#>  carhart         (0,0)  40 1.67     1.60       85.0       5.82*** 5.57*** 
#>  carhart         (-1,1) 40 1.85     1.40       67.5       3.16*** 3.81*** 
#>  carhart         (-5,5) 40 1.22     0.40       52.5       1.06    1.11    
#>  BMP t   Corrado z Gen. sign z
#>  5.56*** 4.30***   4.40***    
#>  2.65**  2.33**    1.87*      
#>  0.67    0.15      0.29       
#>  6.61*** 4.97***   4.10***    
#>  3.42*** 3.01***   3.47***    
#>  0.70    0.36      0.63       
#>  6.23*** 5.04***   4.40***    
#>  3.46*** 3.28***   2.82***    
#>  0.80    0.37      -0.66      
#>  6.28*** 5.01***   4.42***    
#>  3.43*** 3.24***   2.21**     
#>  1.05    0.62      -0.01      
#>  6.27*** 5.00***   4.44***    
#>  3.53*** 3.29***   2.22**     
#>  1.07    0.63      0.32       
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided). 
#>   Long format: tidy(x); publication table: es_table(x, format = "latex")
```

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) gives the
long table, one row per model, test and window, ready for your own
summaries or plots:

``` r

head(tidy(cmp)[c("model", "test", "window", "n", "estimate", "statistic", "p_value")])
#> # A tibble: 6 × 7
#>   model test     window     n estimate statistic    p_value
#>   <chr> <chr>    <chr>  <int>    <dbl>     <dbl>      <dbl>
#> 1 mean  t        (0,0)     40   0.0167      5.58 0.00000200
#> 2 mean  patell   (0,0)     40   0.0167      4.86 0.00000118
#> 3 mean  bmp      (0,0)     40   0.0167      5.56 0.00000214
#> 4 mean  corrado  (0,0)     40   0.0167      4.30 0.0000172 
#> 5 mean  gen_sign (0,0)     40   0.0167      4.40 0.0000108 
#> 6 mean  t        (-1,1)    40   0.0154      2.37 0.0226
```

**Same sample.** By default (`common_events = TRUE`) every model is
evaluated on the events that *all* models could fit, so a difference
between rows comes from the method and not from a different sample.
Events removed for this reason are listed in `cmp$events` with the
reason `"not fitted by every compared model"`. Set
`common_events = FALSE` to let each model keep its own sample.

## Reading the comparison

Patterns worth knowing (Brown and Warner 1985; Boehmer, Musumeci and
Poulsen 1991; Kolari and Pynnonen 2010, 2011):

- Models agree on short windows: over one to three days the expected
  return is tiny compared with the abnormal return, so the market,
  factor and even the constant-mean models give nearly the same CAAR.
  Disagreement grows with the window length.
- The cross-sectional `t` and `bmp` are robust to event-induced
  variance; `patell` is not, and over-rejects when the event raises
  volatility.
- Rank and sign tests (`corrado`, `gen_sign`, `grank`) are robust to fat
  tails and a few extreme events. If parametric tests reject and rank
  tests do not, a handful of firms may drive the mean; look at the
  median and the share of positive CARs.
- When events cluster on the same dates, use `kp` or `cluster`.

``` r

autoplot(cmp)
```

![CAAR by window for five models; filled points are significant at 5
percent.](comparing-models-and-tests_files/figure-html/unnamed-chunk-5-1.png)

## Publication tables

[`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
makes the wide table common in papers: N, CAAR, median, percent positive
and one column per test, with stars.

``` r

es_table(cmp, test = c("t", "bmp", "corrado"))
#>  Model           Window N  CAAR (%) Median (%) % positive t       BMP t  
#>  mean            (0,0)  40 1.672    1.355      85.0       5.58*** 5.56***
#>  mean            (-1,1) 40 1.545    1.567      65.0       2.37**  2.65** 
#>  mean            (-5,5) 40 0.826    1.334      52.5       0.62    0.67   
#>  market_adjusted (0,0)  40 1.660    1.701      82.5       6.16*** 6.61***
#>  market_adjusted (-1,1) 40 1.779    1.421      77.5       3.09*** 3.42***
#>  market_adjusted (-5,5) 40 0.823    0.855      55.0       0.70    0.70   
#>  market          (0,0)  40 1.659    1.692      85.0       5.91*** 6.23***
#>  market          (-1,1) 40 1.855    1.591      72.5       3.14*** 3.46***
#>  market          (-5,5) 40 0.957    -0.299     45.0       0.82    0.80   
#>  ff3             (0,0)  40 1.674    1.655      85.0       5.83*** 6.28***
#>  ff3             (-1,1) 40 1.831    1.488      67.5       3.07*** 3.43***
#>  ff3             (-5,5) 40 1.180    0.081      50.0       1.02    1.05   
#>  carhart         (0,0)  40 1.674    1.599      85.0       5.82*** 6.27***
#>  carhart         (-1,1) 40 1.852    1.398      67.5       3.16*** 3.53***
#>  carhart         (-5,5) 40 1.220    0.399      52.5       1.06    1.07   
#>  Corrado z
#>  4.30***  
#>  2.33**   
#>  0.15     
#>  4.97***  
#>  3.01***  
#>  0.36     
#>  5.04***  
#>  3.28***  
#>  0.37     
#>  5.01***  
#>  3.24***  
#>  0.62     
#>  5.00***  
#>  3.29***  
#>  0.63     
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Show p-values instead of, or next to, the statistics:

``` r

es_table(cmp, test = c("bmp", "corrado"), stat = "both", digits = 2)
#>  Model           Window N  CAAR (%) Median (%) % positive BMP t           
#>  mean            (0,0)  40 1.67     1.36       85.0       5.56*** (<0.001)
#>  mean            (-1,1) 40 1.54     1.57       65.0       2.65** (0.012)  
#>  mean            (-5,5) 40 0.83     1.33       52.5       0.67 (0.505)    
#>  market_adjusted (0,0)  40 1.66     1.70       82.5       6.61*** (<0.001)
#>  market_adjusted (-1,1) 40 1.78     1.42       77.5       3.42*** (0.001) 
#>  market_adjusted (-5,5) 40 0.82     0.86       55.0       0.70 (0.486)    
#>  market          (0,0)  40 1.66     1.69       85.0       6.23*** (<0.001)
#>  market          (-1,1) 40 1.86     1.59       72.5       3.46*** (0.001) 
#>  market          (-5,5) 40 0.96     -0.30      45.0       0.80 (0.430)    
#>  ff3             (0,0)  40 1.67     1.65       85.0       6.28*** (<0.001)
#>  ff3             (-1,1) 40 1.83     1.49       67.5       3.43*** (0.001) 
#>  ff3             (-5,5) 40 1.18     0.08       50.0       1.05 (0.302)    
#>  carhart         (0,0)  40 1.67     1.60       85.0       6.27*** (<0.001)
#>  carhart         (-1,1) 40 1.85     1.40       67.5       3.53*** (0.001) 
#>  carhart         (-5,5) 40 1.22     0.40       52.5       1.07 (0.291)    
#>  Corrado z       
#>  4.30*** (<0.001)
#>  2.33** (0.020)  
#>  0.15 (0.878)    
#>  4.97*** (<0.001)
#>  3.01*** (0.003) 
#>  0.36 (0.720)    
#>  5.04*** (<0.001)
#>  3.28*** (0.001) 
#>  0.37 (0.708)    
#>  5.01*** (<0.001)
#>  3.24*** (0.001) 
#>  0.62 (0.533)    
#>  5.00*** (<0.001)
#>  3.29*** (<0.001)
#>  0.63 (0.527)    
#> N = number of events. Cells are test statistics, p-values in parentheses. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

Output for documents (all through Suggests: `knitr` for Markdown, HTML
and LaTeX with `booktabs`; `gt` for a `gt` table):

``` r

one <- es_compare(d, models = "market", test = c("t", "bmp", "corrado", "grank"))
es_table(one, format = "markdown", caption = "Table 1. Abnormal returns around the event")
```

| Model | Window | N | CAAR (%) | Median (%) | % positive | t | BMP t | Corrado z | GRANK t |
|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|
| market | (-1,1) | 40 | 1.855 | 1.591 | 72.5 | 3.14\*\*\* | 3.46\*\*\* | 3.28\*\*\* | 3.12\*\*\* |
| market | (0,1) | 40 | 1.346 | 1.095 | 65.0 | 2.94\*\*\* | 3.38\*\*\* | 3.13\*\*\* | 2.86\*\*\* |
| market | (0,0) | 40 | 1.659 | 1.692 | 85.0 | 5.91\*\*\* | 6.23\*\*\* | 5.04\*\*\* | 5.54\*\*\* |
| market | (-5,5) | 40 | 0.957 | -0.299 | 45.0 | 0.82 | 0.80 | 0.37 | 0.65 |
| market | (-10,10) | 40 | 1.935 | 1.357 | 57.5 | 1.17 | 1.36 | 1.06 | 1.28 |

Table 1. Abnormal returns around the event {.table}

N = number of events. Cells are test statistics. Stars: \* p \< 0.10,
\*\* p \< 0.05, \*\*\* p \< 0.01 (two-sided).

``` r

# LaTeX for a paper
writeLines(es_table(one, format = "latex", caption = "Abnormal returns"), "table1.tex")
# A gt table, then gt::gtsave() to HTML, Word or PDF
es_table(one, format = "gt", caption = "Abnormal returns")
```

## Comparing other choices

[`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md)
also takes a named list of fitted objects, so you can compare anything
that produces an `es_fit`: estimation-window lengths, return definitions
or winsorizing.

``` r

fits <- list(
  "est (-250,-11)" = es_fit(d, "market"),
  "est (-120,-11)" = es_fit(es_data(sim_returns, sim_events, market = "mkt",
                                    estimation_window = c(-120, -11),
                                    quiet = TRUE), "market"),
  "log returns" = es_fit(es_data(sim_returns, sim_events, market = "mkt",
                                 return_type = "log", quiet = TRUE), "market")
)
es_table(es_compare(fits, test = c("t", "bmp"), windows = list(c(-1, 1))))
#>  Model          Window N  CAAR (%) Median (%) % positive t       BMP t  
#>  est (-250,-11) (-1,1) 40 1.855    1.591      72.5       3.14*** 3.46***
#>  est (-120,-11) (-1,1) 40 1.758    1.330      70.0       2.89*** 3.10***
#>  log returns    (-1,1) 40 1.851    1.587      72.5       3.15*** 3.47***
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

## References

Boehmer, E., Musumeci, J., & Poulsen, A. B. (1991). Event-study
methodology under conditions of event-induced variance. *Journal of
Financial Economics*, 30(2), 253-272.

Brown, S. J., & Warner, J. B. (1985). Using daily stock returns: The
case of event studies. *Journal of Financial Economics*, 14(1), 3-31.

Kolari, J. W., & Pynnonen, S. (2010). Event study testing with
cross-sectional correlation of abnormal returns. *Review of Financial
Studies*, 23(11), 3996-4025.

Kolari, J. W., & Pynnonen, S. (2011). Nonparametric rank tests for event
studies. *Journal of Empirical Finance*, 18(5), 953-971.
