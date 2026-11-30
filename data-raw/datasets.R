# Regenerate the package datasets. Run from the package root:
#   Rscript data-raw/datasets.R
pkgload::load_all(".")
bw_n <- as.integer(Sys.getenv("BW_SIMS", "500"))

sim <- es_simulate(n_events = 40, abnormal = 0.015, seed = 20240101,
                   pre_days = 260, post_days = 60)
sim_returns <- sim$returns
sim_events <- sim$events
sim_factors <- unique(sim_returns[c("date", "mkt", "rf", "smb", "hml", "rmw", "cma", "umd")])
sim_factors <- sim_factors[order(sim_factors$date), ]

d <- es_data(sim_returns, sim_events, market = "mkt", event_window = c(-10, 10),
             quiet = TRUE)
p <- d$panel
sim_event_time <- tibble::as_tibble(
  p[!is.na(p$ret), c("firm", "event_time", "ret", "market")]
)
names(sim_event_time)[names(sim_event_time) == "market"] <- "mkt"

# Size and power of every CAR test under three scenarios (500 replications of
# 50 events, market model, event-day abnormal return, 5% two-sided tests).
bw_tests <- c(es_default_tests(), "crude", "sign", "skew_adj_t")
scenarios <- list(
  "normal" = list(),
  "t4 + 2x event variance" = list(dist = "t", t_df = 4, event_variance = 2),
  "clustered, correlation 0.2" = list(clustered = TRUE, cross_correlation = 0.2)
)
bw_results <- do.call(rbind, Map(function(name, args, seed) {
  s <- do.call(es_brown_warner, c(list(n_sims = bw_n, n_events = 50, test = bw_tests,
                                       abnormal = c(0, 0.005, 0.01, 0.02), seed = seed), args))
  cbind(scenario = name, s$summary)
}, names(scenarios), scenarios, seq_along(scenarios)))
bw_results <- tibble::as_tibble(bw_results)

usethis::use_data(sim_returns, sim_events, sim_factors, sim_event_time, bw_results,
                  overwrite = TRUE, compress = "xz")
