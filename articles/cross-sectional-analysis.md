# Cross-sectional analysis of abnormal returns

The average abnormal return tells you *whether* the market reacted; the
cross-section tells you *which* firms reacted more and why. Two tools:

- [`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md):
  regress CARs (or BHARs) on firm and event characteristics, with OLS or
  WLS, robust or clustered standard errors, or Sefcik-Thompson portfolio
  inference;
- [`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md):
  split the sample (size terciles, good versus bad news), test each
  group, and test the difference.

``` r

library(eventstudyfin)
```

## A sample where the reaction depends on the news

We simulate 150 earnings-style announcements. The day-0 abnormal return
is 2% times a standardised earnings surprise, plus 1% for small firms (a
size effect), so the true cross-sectional slopes are known.

``` r

set.seed(1)
n <- 150
surprise <- round(rnorm(n), 2)
size <- round(rnorm(n, 7, 1.5), 2)
sim <- es_simulate(n_events = n, abnormal = 0.02 * surprise + 0.01 * (size < 6),
                   seed = 11)
events <- sim$events
events$size <- size
events$surprise <- surprise
events$industry <- sample(c("Tech", "Health", "Energy", "Finance", "Retail"),
                          n, replace = TRUE)
fit <- es_fit(es_data(sim$returns, events, market = "mkt", quiet = TRUE))
```

Extra columns of the `events` table (`size`, `surprise`, `industry`)
travel through the pipeline and appear in
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
output, so they are ready for the regression.

## OLS with robust standard errors

``` r

ols <- es_cross_section(fit, car ~ surprise + size, window = c(-1, 1))
ols
#> <es_cross_section> CAR(-1,1) on 150 events: OLS, HC1 standard errors
#>  term        estimate std_error t     p_value sig
#>  (Intercept) 0.01557  0.01182   1.32  0.190      
#>  surprise    0.02237  0.00291   7.69  <0.001  ***
#>  size        -0.00168 0.00158   -1.06 0.292      
#>   R-squared 0.302, adjusted 0.292
```

The default standard errors are White’s heteroskedasticity-consistent
`"HC1"`: CARs of volatile stocks are noisier, so classical standard
errors are wrong (White 1980). `"HC3"` is better in small samples
(MacKinnon and White 1985).

## WLS: weight by the precision of each CAR

Each CAR has a known variance from the estimation window,
$`\hat\sigma_i^2\,\iota' C_i \iota`$. Weighting by its inverse gives
efficient estimates (Karafiath 1994):

``` r

wls <- es_cross_section(fit, car ~ surprise + size, weights = "wls")
wls
#> <es_cross_section> CAR(-1,1) on 150 events: WLS, HC1 standard errors
#>  term        estimate std_error t     p_value sig
#>  (Intercept) -0.00266 0.01201   -0.22 0.825      
#>  surprise    0.02194  0.00272   8.07  <0.001  ***
#>  size        0.00041  0.00161   0.25  0.801      
#>   R-squared 0.343, adjusted 0.334
```

## Clustered standard errors

Events on the same date share market-wide shocks, and firms in one
industry share industry shocks. Cluster by event date, by an event
column, or both (two-way; Cameron, Gelbach and Miller 2011; Petersen
2009):

``` r

by_ind <- es_cross_section(fit, car ~ surprise + size, se = "cluster",
                           cluster = "industry")
two_way <- es_cross_section(fit, car ~ surprise + size, se = "cluster",
                            cluster = c("date", "industry"))
```

With few clusters, clustered t statistics use $`G - 1`$ degrees of
freedom; five industries is too few to rely on, which shows in the
larger standard errors and fewer degrees of freedom.

## Sefcik-Thompson portfolios

When many events share dates, abnormal returns are cross-correlated and
regression standard errors are too small. Sefcik and Thompson (1986)
treat each coefficient as a portfolio of the event firms and take its
variance from the portfolio’s estimation-window returns:

``` r

st <- es_cross_section(fit, car ~ surprise + size, portfolio = TRUE)
```

## One table for the paper

``` r

es_table(list(OLS = ols, WLS = wls, "Cluster (ind.)" = by_ind,
              "Two-way" = two_way, "Sefcik-Thompson" = st))
#>  Term        OLS      WLS      Cluster (ind.) Two-way  Sefcik-Thompson
#>  (Intercept) 0.016    -0.003   0.016          0.016    0.016          
#>              (1.32)   (-0.22)  (1.61)         (1.58)   (1.06)         
#>  surprise    0.022*** 0.022*** 0.022***       0.022*** 0.022***       
#>              (7.69)   (8.07)   (4.69)         (4.70)   (7.28)         
#>  size        -0.002   0.000    -0.002         -0.002   -0.002         
#>              (-1.06)  (0.25)   (-1.48)        (-1.45)  (-0.83)        
#>  N           150      150      150            150      150            
#>  R-squared   0.302    0.343    0.302          0.302    0.302          
#> Dependent variable: CAR. Values in parentheses: t statistics. Standard errors: HC1, cluster, portfolio. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01.
```

The surprise slope is close to the true 0.02 in every column; only the
standard errors change. Use `stat = "std_error"` for standard errors in
parentheses and `format = "latex"` for the paper.

## Indicator and categorical variables

Formulas take factors and interactions as in
[`lm()`](https://rdrr.io/r/stats/lm.html):

``` r

fit$events$good_news <- fit$events$surprise > 0
es_cross_section(fit, car ~ good_news * size)
#> <es_cross_section> CAR(-1,1) on 150 events: OLS, HC1 standard errors
#>  term               estimate std_error t     p_value sig
#>  (Intercept)        0.01161  0.01743   0.67  0.507      
#>  good_newsTRUE      0.01223  0.02670   0.46  0.648      
#>  size               -0.00297 0.00237   -1.25 0.214      
#>  good_newsTRUE:size 0.00240  0.00367   0.65  0.515      
#>   R-squared 0.163, adjusted 0.146
```

## Subsamples and difference tests

[`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md)
runs the tests within groups and then tests whether two groups differ:
Welch’s t test on the difference in means, the Wilcoxon rank-sum test
(robust to outliers) and, across all groups, Kruskal-Wallis.

``` r

by_size <- es_split(fit, by = "size", groups = 3, test = c("t", "bmp"),
                    window = list(c(0, 0), c(-1, 1)))
by_size
#> <es_split> CAR by `size`: Q1 (53), Q2 (47), Q3 (50)
#>  Group Window N  CAAR (%) Median (%) % positive t       BMP t  
#>  Q1    (0,0)  53 1.03     0.87       60.4       2.71*** 2.71***
#>  Q1    (-1,1) 53 0.86     0.20       52.8       1.80*   1.51   
#>  Q2    (0,0)  47 0.33     0.25       61.7       0.93    0.64   
#>  Q2    (-1,1) 47 0.03     -0.72      44.7       0.06    -0.06  
#>  Q3    (0,0)  50 -0.15    -0.09      46.0       -0.38   -0.08  
#>  Q3    (-1,1) 50 0.32     0.21       52.0       0.60    0.41   
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided). 
#> Difference tests:
#>  window comparison difference welch_t p     wilcoxon_p kruskal_p
#>  (0,0)  Q3 - Q1    -0.0118    -2.17   0.032 0.055      0.134    
#>  (-1,1) Q3 - Q1    -0.0055    -0.77   0.442 0.582      0.381
```

Numeric variables are cut into quantile groups (`Q1` = lowest). The
smallest firms (`Q1`) show the size effect we built in. Good versus bad
news:

``` r

news <- es_split(fit, by = "good_news", test = c("t", "corrado"),
                 compare = c("TRUE", "FALSE"))
news$difference
#> # A tibble: 1 × 9
#>   window comparison difference t_statistic  t_df t_p_value w_statistic w_p_value
#>   <chr>  <chr>           <dbl>       <dbl> <dbl>     <dbl>       <dbl>     <dbl>
#> 1 (-1,1) TRUE - FA…     0.0293        5.18  141.   7.36e-7        3920 0.0000247
#> # ℹ 1 more variable: kw_p_value <dbl>
es_table(news)
#>  Group Window N  CAAR (%) Median (%) % positive t       Corrado z
#>  FALSE (-1,1) 80 -0.947   -0.532     40.0       -2.57** -2.06**  
#>  TRUE  (-1,1) 70 1.985    0.907      61.4       4.63*** 3.23***  
#> N = number of events. Cells are test statistics. Stars: * p < 0.10, ** p < 0.05, *** p < 0.01 (two-sided).
```

## Which to report?

- Regressions: OLS with HC standard errors as the baseline; WLS as a
  robustness check (it down-weights volatile firms, which can change the
  population the estimate speaks for); cluster by date when events
  cluster in time; Sefcik-Thompson when they cluster heavily.
- Splits: report N, the mean and median CAR and the share positive per
  group, plus the parametric and rank-based difference tests.

## References

Cameron, A. C., Gelbach, J. B., & Miller, D. L. (2011). Robust inference
with multiway clustering. *Journal of Business & Economic Statistics*,
29(2), 238-249.

Karafiath, I. (1994). On the efficiency of least squares regression with
security abnormal returns as the dependent variable. *Journal of
Financial and Quantitative Analysis*, 29(2), 279-300.

MacKinnon, J. G., & White, H. (1985). Some heteroskedasticity-consistent
covariance matrix estimators with improved finite sample properties.
*Journal of Econometrics*, 29(3), 305-325.

Petersen, M. A. (2009). Estimating standard errors in finance panel data
sets. *Review of Financial Studies*, 22(1), 435-480.

Sefcik, S. E., & Thompson, R. (1986). An approach to statistical
inference in cross-sectional models with security abnormal returns as
dependent variable. *Journal of Accounting Research*, 24(2), 316-334.

White, H. (1980). A heteroskedasticity-consistent covariance matrix
estimator and a direct test for heteroskedasticity. *Econometrica*,
48(4), 817-838.
