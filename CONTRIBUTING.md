# Contributing to eventstudyfin

Thanks for helping. This package is meant to be a long-lived reference
implementation, so correctness and clarity come before features.

## Ground rules

- Open an issue before large changes so the design can be discussed.
- Every new statistic or model needs:
  1.  a citation in its roxygen docs (`@references`) and in
      [`?es_tests`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md)
      /
      [`?es_models`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md);
  2.  a test in `tests/testthat/` that recomputes it independently (base
      R, from the published formula), and where possible a check against
      a published number or another implementation;
  3.  a row in the relevant vignette table.
- Every new default must be documented with its source.
- Errors go through the internal `es_abort()` with a `type` and a `fix`.
- Keep argument names consistent with the existing API (`window`,
  `estimation_window`, `event_window`, `model`, `test`, `measure`).
- Outputs are tibbles; no hidden global state (the model/test registries
  are the only exception and are documented).

## Workflow

``` r

devtools::document()
devtools::test()
devtools::check()   # must give 0 errors, 0 warnings, 0 notes
```

The Monte Carlo size and power studies in `tests/testthat/test-size.R`
take several minutes and are skipped unless
`EVENTSTUDYFIN_SLOW_TESTS=true`. One CI job sets it; set it locally when
you change a test statistic, standard error or simulation:

``` r

withr::with_envvar(c(EVENTSTUDYFIN_SLOW_TESTS = "true"), devtools::test(filter = "size"))
```

Work on a feature branch and open a pull request into `main`. The
package is experimental, so there is no changelog yet; describe the
change in the pull request.

Regenerate datasets with `Rscript data-raw/datasets.R` (slow: runs the
Brown-Warner simulation) and the estudy2 reference fixture with
`Rscript data-raw/estudy2_reference.R` (needs estudy2 0.9.3 from the
CRAN archive).

## Code of conduct

Be respectful and constructive. Harassment of any kind is not tolerated.
