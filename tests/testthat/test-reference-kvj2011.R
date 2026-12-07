# Krishnamurthy and Vissing-Jorgensen (2011), "The effects of quantitative
# easing on interest rates", Brookings Papers on Economic Activity, Fall,
# 215-287, Table 1: two-day changes (close of day -1 to close of day +1, in
# basis points) in constant-maturity Treasury yields on the five QE1
# announcement dates. Data: the H.15 yields from FRED the paper uses, built by
# data-raw/kvj2011_reference.R.
#
# The yields run through the event-study pipeline: daily changes from
# es_spread_changes(), a zero normal model in es_outcome(), and the CAR over
# event days 0 and 1. Every published Treasury cell and total is reproduced
# exactly. (The paper's significance stars come from a regression on QE1, QE2
# and QE3 dummies over 2008-2011 and are not reproduced here.)

test_that("QE1 two-day Treasury yield changes reproduce Krishnamurthy and Vissing-Jorgensen (2011, Table 1)", {
  y <- utils::read.csv(test_path("fixtures", "kvj2011_treasury.csv"))
  y$date <- as.Date(y$date)
  mats <- c("y30", "y10", "y5", "y3", "y1")
  ch <- es_spread_changes(y, cols = mats, firm = NULL, unit = "percent")
  long <- do.call(rbind, lapply(mats, function(m) {
    data.frame(firm = m, date = ch$date, ret = 0, change = ch[[paste0(m, "_change")]] * 1e4)
  }))
  long <- long[!is.na(long$change), ]
  qe1 <- as.Date(c("2008-11-25", "2008-12-01", "2008-12-16", "2009-01-28", "2009-03-18"))
  events <- expand.grid(firm = mats, event_date = qe1, stringsAsFactors = FALSE)
  d <- es_data(long, events,
    estimation_window = c(-12, -2), event_window = c(0, 1),
    min_estimation = 5, quiet = TRUE
  )
  car <- es_car(es_outcome(d, "change", data = long, model = "zero", quiet = TRUE), window = c(0, 1))
  ev <- d$events[match(car$event_id, d$events$event_id), ]
  ours <- tapply(round(car$car, 6), list(format(ev$event_date), ev$firm), sum)[, mats]

  published <- matrix(c(
    -24, -36, -23, -15, -2,
    -27, -25, -28, -15, -13,
    -32, -33, -15, -4, -5,
    31, 28, 28, 19, 4,
    -21, -41, -36, -24, -9
  ), 5, byrow = TRUE, dimnames = list(format(qe1), mats))
  expect_equal(ours, published)
  expect_equal(colSums(ours), c(y30 = -73, y10 = -107, y5 = -74, y3 = -39, y1 = -25))
})
