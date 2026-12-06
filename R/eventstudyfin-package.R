#' eventstudyfin: finance event studies
#'
#' Abnormal returns, CAR, CAAR, BHAR, calendar-time portfolios and a battery
#' of test statistics for finance event studies, built as a small pipeline:
#'
#' 1. [es_data()] validates long-format returns and events and builds
#'    estimation/event windows on a trading calendar.
#' 2. [es_fit()] estimates an expected-return model ([es_models]) and the
#'    abnormal returns.
#' 3. [es_test()] runs test statistics ([es_tests]) over CAR or BHAR windows.
#'
#' [event_study()] runs all three in one call. Aggregates come from
#' [es_aar()], [es_car()], [es_bhar()] and [es_calendar_time()]; results have
#' `print`, `summary`, `tidy`, `glance` and `autoplot` methods. Models and
#' tests are plain objects you can build ([es_linear_model()], [es_model()],
#' [es_test_method()]) and register ([es_register_model()]).
#'
#' All errors inherit from class `eventstudyfin_error` (with a more specific
#' `eventstudyfin_error_<type>` class) and end with a line starting
#' `i Fix:` that says what to change.
#'
#' A machine-readable API summary for AI tools ships with the package:
#' `system.file("llms.txt", package = "eventstudyfin")`.
#'
#' @keywords internal
#' @importFrom ggplot2 .data
#' @importFrom lifecycle deprecated
"_PACKAGE"
