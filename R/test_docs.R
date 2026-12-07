# Statistic, null distribution and robustness of each built-in test, written
# once for both ?es_tests and the test's own page. Entries are roxygen
# markdown. These helpers run only when the documentation is built.
test_docs <- function() {
  tibble::tribble(
    ~name, ~fun, ~group, ~statistic, ~null, ~robust,
    "t", "es_test_t", "cs",
    r"(\eqn{\overline{CAR}/(s_{CAR}/\sqrt N)})", r"(\eqn{t_{N-1}})",
    "event-induced variance",
    "patell", "es_test_patell", "cs",
    r"(\eqn{\sum_i SCAR_i / \sqrt{\sum_i df_i/(df_i-2)}})", r"(\eqn{N(0,1)})",
    "heteroskedasticity across firms",
    "bmp", "es_test_bmp", "cs",
    r"(\eqn{\overline{SCAR}/(s_{SCAR}/\sqrt N)})", r"(\eqn{t_{N-1}})",
    "heteroskedasticity across firms, event-induced variance",
    "pw", "es_test_pw", "cs",
    "precision-weighted CAAR over its cross-sectional standard error", r"(\eqn{t_{N-1}})",
    "heteroskedasticity across firms, event-induced variance",
    "egls", "es_test_egls", "cs",
    paste(
      r"(EGLS mean \eqn{\widehat{CAR}} over \eqn{\sqrt{\sum_i w_i(CAR_i-\widehat{CAR})^2/((N-1)\sum_i w_i)}},)",
      r"(\eqn{w_i = 1/\hat\sigma^2(CAR_i)})"
    ),
    r"(\eqn{t_{N-1}})", "heteroskedasticity across firms, event-induced variance",
    "egls_z", "es_test_egls", "cs",
    r"(\eqn{\widehat{CAR}\sqrt{\sum_i w_i}})", r"(\eqn{N(0,1)})",
    "heteroskedasticity across firms",
    "crude", "es_test_crude", "dep",
    r"(\eqn{\overline{CAR}/(\sqrt L\, s_{AAR})}, \eqn{s_{AAR}} from estimation-window AARs)",
    r"(\eqn{t_{T-1}})", "cross-correlation (same-date events)",
    "kp", "es_test_kp", "dep",
    r"(BMP \eqn{\times\sqrt{(1-\bar r)/(1+(N-1)\bar r)}})", r"(\eqn{t_{N-1}})",
    "heteroskedasticity, event-induced variance, cross-correlation",
    "kp_overlap", "es_test_kp", "dep",
    r"(as `"kp"`, \eqn{\bar r} over the days event windows share)", r"(\eqn{t_{N-1}})",
    "as `\"kp\"`, plus partially overlapping windows",
    "adj_patell", "es_test_adj_patell", "dep",
    r"(Patell \eqn{/\sqrt{1+(N-1)\bar r}})", r"(\eqn{N(0,1)})",
    "heteroskedasticity across firms, cross-correlation",
    "cluster", "es_test_cluster", "dep",
    r"(\eqn{\overline{CAR}/se_{CR}}, \eqn{se_{CR}} clustered by event date)", r"(\eqn{t_{G-1}})",
    "cross-correlation of same-date events",
    "date_portfolio", "es_test_date_portfolio", "dep",
    r"(\eqn{\sum_g SCAR_g/\sqrt{\sum_g df_g/(df_g-2)}}, one portfolio per event date)",
    r"(\eqn{N(0,1)}, \eqn{t_{T-1}} for one date)",
    "cross-correlation of same-date events, heteroskedasticity across dates",
    "crs", "es_test_crs", "dep",
    r"(t statistic of the \eqn{q} event-date mean CARs, against its \eqn{2^q} sign changes)",
    "exact randomization (as normal z)",
    "cross-correlation of same-date events, few event dates, heteroskedasticity across dates",
    "lamb", "es_test_lamb", "dep",
    r"(\eqn{\sum_{t\in w} z_t/\sqrt L}, \eqn{z_t = \overline{AR}_t/(s_{AAR}\sqrt{\bar c_t})})",
    r"(\eqn{N(0,1)})", "cross-correlation (same-date events)",
    "corrado", "es_test_corrado", "rank",
    r"(\eqn{\sum_{t\in w}\bar U_t/(\sqrt L\, S_U)})", r"(\eqn{N(0,1)})",
    "non-normality, cross-correlation (same-date events)",
    "cz_sign", "es_test_cz_sign", "rank",
    r"(\eqn{\sum_{t\in w}\bar G_t/(\sqrt L\, S_G)}, \eqn{G_{it}=\mathrm{sign}(U_{it})})",
    r"(\eqn{N(0,1)})", "non-normality, outliers, cross-correlation (same-date events)",
    "sign", "es_test_sign", "rank",
    r"(\eqn{(w - N/2)/\sqrt{N/4}})", r"(\eqn{N(0,1)})",
    "non-normality",
    "gen_sign", "es_test_gen_sign", "rank",
    r"(\eqn{(w - N\hat p)/\sqrt{N\hat p(1-\hat p)}})", r"(\eqn{N(0,1)})",
    "non-normality, skewness, event-induced variance",
    "grank", "es_test_grank", "rank",
    r"(\eqn{Z\sqrt{(T-2)/(T-1-Z^2)}})", r"(\eqn{t_{T-2}})",
    "non-normality, event-induced variance, cross-correlation, multi-day CARs",
    "grank_z", "es_test_grank", "rank",
    r"(\eqn{Z} of `"grank"`)", r"(\eqn{N(0,1)})",
    "as `\"grank\"`",
    "wilcoxon", "es_test_wilcoxon", "rank",
    r"(signed-rank \eqn{(W^+ - N(N+1)/4)/\sigma_W})", r"(\eqn{N(0,1)})",
    "non-normality (symmetric)",
    "permutation", "es_test_permutation", "few",
    "sign-flip permutation of the t statistic", "exact (as normal z)",
    "non-normality (symmetric)",
    "sq", "es_test_sq", "few",
    r"(rank of \eqn{\overline{CAR}} among estimation-window portfolio CARs of the same length)",
    "empirical (as normal z)", "non-normality, few events, a single event",
    "skew_adj_t", "es_test_skew_adj_t", "skew",
    r"(\eqn{\sqrt N (S + \hat\gamma S^2/3 + \hat\gamma/(6N))})", r"(\eqn{N(0,1)})",
    "skewness (BHAR)",
    "hall", "es_test_hall", "skew",
    r"(\eqn{\sqrt N (S + \hat\gamma S^2/3 + \hat\gamma^2 S^3/27 + \hat\gamma/(6N))})",
    r"(\eqn{N(0,1)})", "skewness",
    "dutta", "es_test_dutta", "long",
    "pooled mean abnormal standardised return, two-way (date, firm) clustered",
    r"(\eqn{t_{G-1}})", "cross-correlation, volatility clustering (long horizons)",
    "pooled", "es_test_pooled", "long",
    "mean of the event-period ARs in the window over its standard error clustered by calendar date",
    r"(\eqn{t_{G-1}})", "cross-correlation, heteroskedasticity (long horizons)",
    "fama_macbeth", "es_test_fama_macbeth", "long",
    r"(\eqn{\bar a/(s_a/\sqrt{G})}, \eqn{a_g} the mean AR of the events on calendar date \eqn{g})",
    r"(\eqn{t_{G-1}})", "cross-correlation, heteroskedasticity (long horizons)"
  )
}

test_groups <- c(
  cs = "Cross-sectional and standardised tests",
  dep = "Events that share calendar dates",
  rank = "Rank and sign tests",
  few = "Few events",
  skew = "Skewed measures such as BHAR",
  long = "Long horizons"
)

test_table_md <- function(names, link = TRUE) {
  d <- test_docs()
  d <- d[match(names, d$name), ]
  name <- sprintf('`"%s"`', d$name)
  if (link) name <- sprintf("%s [%s()]", name, d$fun)
  paste(c(
    "| name | statistic | null distribution | robust to |", "|---|---|---|---|",
    sprintf("| %s | %s | %s | %s |", name, d$statistic, d$null, d$robust)
  ), collapse = "\n")
}

# ?es_tests: one table per group, so the overview also guides the choice.
tests_overview_md <- function() {
  d <- test_docs()
  paste(vapply(names(test_groups), function(g) {
    paste0("## ", test_groups[[g]], "\n\n", test_table_md(d$name[d$group == g]))
  }, ""), collapse = "\n\n")
}

# A test's own page: its statistic, then its size and power in bw_results.
test_page_md <- function(fun) {
  d <- test_docs()
  names <- d$name[d$fun == fun]
  paste0(
    "# Statistic\n\nNotation as in [es_tests].\n\n", test_table_md(names, link = FALSE),
    "\n\n# Size and power\n\n", test_size_md(names)
  )
}

test_size_md <- function(names) {
  bw <- eventstudyfin::bw_results
  sim <- intersect(names, bw$test)
  check <- sprintf(
    paste(
      "Check size and power on a design like yours with",
      '`es_brown_warner(test = "%s")`, which takes the scenario arguments',
      "of [es_simulate()] (for example `clustered = TRUE, cross_correlation = 0.2`)."
    ),
    names[1]
  )
  if (!length(sim)) {
    return(paste(
      "Not part of the stored simulation [bw_results], which covers the",
      "default battery and a few classics.", check
    ))
  }
  label <- c(
    "normal" = "normal returns, dispersed dates",
    "t4 + 2x event variance" = "fat tails (t, 4 df), event-day variance doubled",
    "clustered, correlation 0.2" = "one common date, residual correlation 0.2"
  )
  ab <- sort(unique(bw$abnormal))
  tables <- vapply(sim, function(nm) {
    b <- bw[bw$test == nm, ]
    rows <- vapply(names(label), function(s) {
      r <- b$rejection_rate[b$scenario == s][match(ab, b$abnormal[b$scenario == s])]
      paste0("| ", label[[s]], " | ", paste(sprintf("%.3f", r), collapse = " | "), " |")
    }, "")
    head <- paste0(
      "| scenario | ", paste(sprintf("AR = %g%%", 100 * ab), collapse = " | "), " |\n|---|",
      strrep("---|", length(ab))
    )
    paste0(if (length(sim) > 1) sprintf('`"%s"`:\n\n', nm), head, "\n", paste(rows, collapse = "\n"))
  }, "")
  b <- bw[bw$test == sim[1], ]
  paste0(
    "Share of ", b$n_sims[1], " simulated samples of 50 events in which the test ",
    "rejects at the 5% level ([bw_results]: market model, abnormal return on day 0, ",
    "test window (0, 0)). With no abnormal return the share is the size and should ",
    "be near 0.05, give or take about 0.01 of Monte Carlo error. The other columns ",
    "are power.\n\n",
    paste(tables, collapse = "\n\n"), "\n\n", check
  )
}
