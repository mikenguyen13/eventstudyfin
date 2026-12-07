## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new submission.

## Suggested package outside mainstream repositories

`datacore` (the client for the DataCore Vietnamese market-data API) is
suggested but not on CRAN. As the Description field says, it is available
from <https://github.com/DataCore-VietNam/datacore-r>. Only `es_source_datacore()`
uses it, after `requireNamespace()`, and the tests mock it, so the package
checks and runs without it.

## Test environments

* Local: Windows 11, R 4.4.3
* GitHub Actions: Ubuntu (R devel, release, oldrel-1 and 4.2), macOS
  (R release), Windows (R release)
