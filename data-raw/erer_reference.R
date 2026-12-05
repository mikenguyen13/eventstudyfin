# Build reference output from the CRAN package erer (4.0) for
# tests/testthat/test-reference-erer.R. erer is not a dependency; this script
# only needs it once. Run from the package root:
#   Rscript data-raw/erer_reference.R
#
# erer::evReturn() fits the market model by OLS on the `est.win` trading days
# before a symmetric event window of +/- `event.win` days, one event date per
# firm, so the simulated events are spread over the calendar.
pkgload::load_all(".")
library(erer)

sim <- es_simulate(n_events = 20, abnormal = 0.01, abnormal_window = c(0, 1),
                   clustered = FALSE, seed = 11, pre_days = 230, post_days = 10)
returns <- sim$returns
events <- sim$events
returns$firm <- make.names(returns$firm)
events$firm <- make.names(events$firm)

wide <- stats::reshape(as.data.frame(returns[c("firm", "date", "ret")]),
                       idvar = "date", timevar = "firm", direction = "wide")
names(wide) <- sub("^ret[.]", "", names(wide))
mk <- unique(as.data.frame(returns[c("date", "mkt")]))
wide <- merge(wide, mk, by = "date")
wide <- wide[order(wide$date), ]

fit <- evReturn(wide, firm = events$firm, event.date = events$event_date, y.date = "date",
                index = "mkt", event.win = 5, est.win = 200, digits = 12)

num <- function(x) as.numeric(as.character(x))
ref <- list(
  returns = returns, events = events,
  erer_version = as.character(utils::packageVersion("erer")),
  estimation_window = c(-205, -6), event_window = c(-5, 5),
  alpha_beta = data.frame(firm = fit$reg$firm, alpha = num(fit$reg$alpha.c), beta = num(fit$reg$beta.c)),
  ar = fit$abr,
  car = data.frame(firm = sub("^CiT[.]", "", fit$abc$name), car = num(fit$abc$estimate),
                   error = num(fit$abc$error), t = num(fit$abc$t.value))
)
saveRDS(ref, "tests/testthat/fixtures/erer_reference.rds", version = 2)
print(head(ref$alpha_beta)); print(tail(ref$car, 3))
