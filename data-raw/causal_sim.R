# Regenerate `causal_sim_results`: Monte Carlo of Goldsmith-Pinkham and Lyu
# (2025, Section 3) style. 50 panels of 500 firms, 10% treated on one date,
# 3% effect on day 0, estimation window (-250, -11). Run from the package root;
# each scenario x inference part can run in its own process:
#   Rscript data-raw/causal_sim.R misspecified placebo
#   Rscript data-raw/causal_sim.R combine
pkgload::load_all(".")
args <- commandArgs(trailingOnly = TRUE)
out_dir <- file.path("data-raw", "causal_sim_parts")
scenarios <- list(
  misspecified = list(selection = "loading", factor_shock = 2),
  "well specified" = list(selection = "random", factor_shock = 0)
)
n_sims <- as.integer(Sys.getenv("CAUSAL_SIMS", "50"))

if (identical(args[1], "combine")) {
  parts <- lapply(list.files(out_dir, full.names = TRUE), readRDS)
  causal_sim_results <- tibble::as_tibble(do.call(rbind, parts))
  usethis::use_data(causal_sim_results, overwrite = TRUE, compress = "xz")
} else {
  scen <- args[1]
  inference <- args[2]
  s <- do.call(es_causal_sim, c(list(n_sims = n_sims, n_firms = 500, inference = inference,
                                     n_placebo = 20, seed = match(scen, names(scenarios))),
                                scenarios[[scen]]))
  dir.create(out_dir, showWarnings = FALSE)
  saveRDS(cbind(scenario = scen, inference = inference, s$summary),
          file.path(out_dir, sprintf("%s_%s.rds", gsub(" ", "_", scen), inference)))
}
