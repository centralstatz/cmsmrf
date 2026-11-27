# Run testthat once substantive tests exist. test_check() errors if the
# package has no test files, as is expected during this foundation stage.
library(testthat)
library(cmsmrf)

if (dir.exists("testthat") &&
    length(list.files("testthat", pattern = "^test-.*\\.[rR]$")) > 0L) {
  test_check("cmsmrf")
}
