# Summaries

[`summary()`](https://rdrr.io/r/base/summary.html) methods print a
compact report and return (invisibly) a list of the underlying tables.

## Usage

``` r
# S3 method for class 'es_fit'
summary(object, window = c(-1L, 1L), ...)

# S3 method for class 'event_study'
summary(object, ...)
```

## Arguments

- object:

  An `es_fit` or `event_study` object.

- window:

  Test window for the summary's test table (`es_fit`).

- ...:

  Unused.

## Value

Invisibly, a list of class `summary.es_fit` or `summary.event_study`
with elements `glance`, `params`, `aar`, `tests` and `dropped`.

## Examples

``` r
fit <- es_fit(es_data(sim_returns, sim_events, market = "mkt"))
summary(fit)
#> Event study summary: model `market`, 40 events (40 firms), 0 dropped
#> Estimation window (-250,-11), event window (-10,10)
#> 
#> Model parameters across events:
#>     parameter      mean        min        q25    median       q75       max
#>  n_estimation 2.400e+02 240.000000  2.400e+02 2.400e+02 2.400e+02 2.400e+02
#>            df 2.380e+02 238.000000  2.380e+02 2.380e+02 2.380e+02 2.380e+02
#>         sigma 1.997e-02   0.010250  1.447e-02 1.922e-02 2.568e-02 2.934e-02
#>         alpha 2.196e-05  -0.002798 -5.054e-04 6.607e-06 6.265e-04 2.526e-03
#>   beta_market 9.248e-01   0.272800  6.698e-01 8.829e-01 1.237e+00 1.590e+00
#> 
#> Average abnormal returns:
#>  event_time  n        aar     t       caar  caar_low caar_high
#>         -10 40  0.0007367  0.23  0.0007367 -0.005821  0.007294
#>          -9 40  0.0011530  0.39  0.0018890 -0.006891  0.010670
#>          -8 40 -0.0047700 -1.34 -0.0028810 -0.015720  0.009961
#>          -7 40  0.0011740  0.36 -0.0017070 -0.014930  0.011520
#>          -6 40  0.0006612  0.20 -0.0010460 -0.017070  0.014970
#>          -5 40 -0.0071820 -2.26 -0.0082280 -0.027520  0.011060
#>          -4 40 -0.0021480 -0.61 -0.0103800 -0.033410  0.012660
#>          -3 40 -0.0041160 -1.34 -0.0144900 -0.038050  0.009066
#>          -2 40  0.0015750  0.42 -0.0129200 -0.038850  0.013010
#>          -1 40  0.0050980  1.40 -0.0078190 -0.034120  0.018480
#>           0 40  0.0165900  5.91  0.0087700 -0.018610  0.036150
#>           1 40 -0.0031340 -0.91  0.0056360 -0.021090  0.032360
#>           2 40  0.0003139  0.10  0.0059500 -0.022110  0.034010
#>           3 40  0.0027300  0.83  0.0086810 -0.022430  0.039790
#>           4 40  0.0012060  0.30  0.0098870 -0.019340  0.039110
#>           5 40 -0.0013650 -0.42  0.0085210 -0.020380  0.037420
#>           6 40 -0.0005508 -0.20  0.0079710 -0.021720  0.037660
#>           7 40  0.0047560  1.65  0.0127300 -0.017540  0.043000
#>           8 40  0.0041210  0.90  0.0168500 -0.013230  0.046920
#>           9 40  0.0047820  1.21  0.0216300 -0.008207  0.051460
#>          10 40 -0.0022780 -0.62  0.0193500 -0.014170  0.052870
#> 
#> Tests:
#>      test window  n estimate statistic p_value stars
#>         t (-1,1) 40  0.01855     3.139 0.00322   ***
#>    patell (-1,1) 40  0.01855     3.732 0.00019   ***
#>       bmp (-1,1) 40  0.01855     3.459 0.00133   ***
#>        kp (-1,1) 40  0.01855     3.448 0.00137   ***
#>   corrado (-1,1) 40  0.01855     3.276 0.00105   ***
#>  gen_sign (-1,1) 40  0.01855     2.818 0.00483   ***
#>     grank (-1,1) 40  0.01855     3.118 0.00204   ***
```
