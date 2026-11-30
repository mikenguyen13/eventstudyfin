# eventstudyfin: finance event studies

Abnormal returns, CAR, CAAR, BHAR, calendar-time portfolios and a
battery of test statistics for finance event studies, built as a small
pipeline:

## Details

1.  [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
    validates long-format returns and events and builds estimation/event
    windows on a trading calendar.

2.  [`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
    estimates an expected-return model
    ([es_models](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md))
    and the abnormal returns.

3.  [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
    runs test statistics
    ([es_tests](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md))
    over CAR or BHAR windows.

[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
runs all three in one call. Aggregates come from
[`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md),
[`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
and
[`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md);
results have `print`, `summary`, `tidy`, `glance` and `autoplot`
methods. Models and tests are plain objects you can build
([`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md),
[`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md),
[`es_test_method()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_method.md))
and register
([`es_register_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_register_model.md)).

All errors inherit from class `eventstudyfin_error` (with a more
specific `eventstudyfin_error_<type>` class) and end with a line
starting `i Fix:` that says what to change.

A machine-readable API summary for AI tools ships with the package:
`system.file("llms.txt", package = "eventstudyfin")`.

## See also

Useful links:

- <https://mikenguyen13.github.io/eventstudyfin/>

- <https://github.com/mikenguyen13/eventstudyfin>

- Report bugs at <https://github.com/mikenguyen13/eventstudyfin/issues>

## Author

**Maintainer**: Mike Nguyen <mikenguyen.contact@gmail.com>
([ORCID](https://orcid.org/0000-0002-3432-8595)) \[copyright holder\]
