# eventstudyfin 1.0.0

First stable release. The API is frozen: exported functions and arguments
change only through the deprecation steps in `CONTRIBUTING.md`.

## Renamed arguments

The old names keep working with a deprecation warning.

* `es_att()`: the aggregation is now `by` (`"cohort"` or `"event"`) and
  the confidence level is `level`, as everywhere else (was `level` and
  `conf`).
* `es_panel()`: `conf` is now `level`.
* `es_test_permutation()`: `B` is now `n_perm`.
* `es_spread_changes()`: `level` is now `cols`.

## Experimental

* The Vietnamese data helpers, `es_source_vn()` and the `vn_*()` functions,
  are experimental: their names and arguments may still change.
