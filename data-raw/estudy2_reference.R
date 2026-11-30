# Build reference output from the archived CRAN package estudy2 (0.9.3) for
# tests/testthat/test-reference-estudy2.R. estudy2 is not a dependency; this
# script only needs it once. Install from the CRAN archive with
#   remotes::install_version("estudy2", "0.9.3")
# then run from the package root:  Rscript data-raw/estudy2_reference.R
#
# estudy2 tests a common calendar event date, so the simulated sample is fully
# clustered (all events on the same date).
pkgload::load_all(".")
library(estudy2)

sim <- es_simulate(n_events = 30, abnormal = 0.01, abnormal_window = c(0, 1),
                   clustered = TRUE, seed = 99, pre_days = 260, post_days = 15)
returns <- sim$returns
events <- sim$events

d <- es_data(returns, events, market = "mkt", estimation_window = c(-250, -11),
             event_window = c(-10, 10), quiet = TRUE)
cal <- d$calendar
e0 <- match(events$event_date[1], cal)
est_start <- cal[e0 - 250]; est_end <- cal[e0 - 11]
ev_start <- cal[e0 - 10]; ev_end <- cal[e0 + 10]

wide <- stats::reshape(as.data.frame(returns[c("firm", "date", "ret")]),
                       idvar = "date", timevar = "firm", direction = "wide")
wide <- wide[order(wide$date), ]
rates <- zoo::zoo(as.matrix(wide[-1]), wide$date)
colnames(rates) <- sub("^ret[.]", "", colnames(rates))
mk <- unique(as.data.frame(returns[c("date", "mkt")]))
mk <- mk[order(mk$date), ]
regressor <- zoo::zoo(matrix(mk$mkt, ncol = 1, dimnames = list(NULL, "mkt")), mk$date)

fit2 <- apply_market_model(rates, regressor, same_regressor_for_all = TRUE,
                           market_model = "sim", estimation_method = "ols",
                           estimation_start = est_start, estimation_end = est_end)
daily_par <- parametric_tests(fit2, event_start = ev_start, event_end = ev_end)
daily_np <- nonparametric_tests(fit2, event_start = ev_start, event_end = ev_end)
car_start <- cal[e0]; car_end <- cal[e0 + 1]
car_par <- car_parametric_tests(fit2, car_start = car_start, car_end = car_end)
car_np <- car_nonparametric_tests(fit2, car_start = car_start, car_end = car_end)

ref <- list(
  returns = returns, events = events,
  estudy2_version = as.character(utils::packageVersion("estudy2")),
  alpha_beta = data.frame(firm = colnames(rates),
                          alpha = vapply(fit2, function(z) unname(z$coefficients[1]), 0),
                          beta = vapply(fit2, function(z) unname(z$coefficients[2]), 0)),
  daily_parametric = daily_par, daily_nonparametric = daily_np,
  car_parametric = car_par, car_nonparametric = car_np,
  dates = list(event = events$event_date[1], car = c(car_start, car_end))
)
saveRDS(ref, "tests/testthat/fixtures/estudy2_reference.rds", version = 2)
print(str(ref[-(1:2)], max.level = 1))
print(daily_par[11:12, ]); print(daily_np[11:12, ]); print(car_par); print(car_np)
