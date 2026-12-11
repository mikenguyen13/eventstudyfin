# Package index

## Pipeline

From returns and event dates to tested abnormal returns.
[`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
runs the three steps in one call.

- [`event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/event_study.md)
  : Run a complete finance event study in one call
- [`es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_data.md)
  : Prepare data for an event study
- [`es_check_calendar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_calendar.md)
  : Check a trading calendar
- [`es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_fit.md)
  : Estimate expected returns and abnormal returns
- [`es_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test.md)
  : Test for abnormal returns
- [`es_event_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_time.md)
  : Align returns of any frequency to event time
- [`es_returns_from_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_returns_from_prices.md)
  : Build daily returns from prices

## Abnormal returns

AR, AAR, CAR and BHAR per event, and calendar-time portfolio alphas.

- [`es_ar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  [`es_aar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  [`es_car()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  [`es_bhar()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aggregate.md)
  : Abnormal returns and their aggregates
- [`es_calendar_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_calendar_time.md)
  : Calendar-time portfolio regression

## Expected-return models

Factor models from Fama-French to the q-factor, mispricing and
behavioural families, the factor zoo, thin-trading and volatility
models, the characteristic-based benchmark of Bessembinder, Cooper and
Zhang (2019), and constructors for your own.

- [`es_model_mean()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  [`es_model_market_adjusted()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  [`es_model_market()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  [`es_model_capm()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  [`es_model_ff3()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  [`es_model_carhart()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  [`es_model_ff5()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  [`es_model_ff6()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  [`es_model_q4()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  [`es_model_q5()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  [`es_model_sy4()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  [`es_model_dhs3()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  [`es_model_bs6()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models.md)
  : Expected-return models
- [`es_model_scholes_williams()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md)
  [`es_model_dimson()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md)
  [`es_model_trade_to_trade()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md)
  [`es_model_garch()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_extra.md)
  : Expected-return models for thin trading and time-varying volatility
- [`es_model_rolling()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)
  [`es_model_dcc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_models_tv.md)
  : Market models with time-varying beta
- [`es_model_zoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_zoo.md)
  : Factor-zoo model: principal components of many factors
- [`es_factor_roles()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factor_roles.md)
  : Factor roles of a model
- [`es_model_world()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_world.md)
  : World market model
- [`es_beta_path()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_beta_path.md)
  : Beta path of a time-varying market model
- [`es_char_benchmark()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_char_benchmark.md)
  [`es_model_char()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_char_benchmark.md)
  : Characteristic-based benchmark returns
- [`es_linear_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_linear_model.md)
  : Build an OLS factor model
- [`es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model.md)
  : Build a custom expected-return model
- [`es_list_models()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_models.md)
  : List available models

## Control-firm (causal) models

Counterfactuals built from control firms’ returns, valid when the factor
model is wrong (Goldsmith-Pinkham and Lyu 2025). Conformal inference
(Chernozhukov, Wuthrich and Zhu 2021) gives exact tests for a single
treated firm or event date.

- [`es_model_control()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
  [`es_model_did()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
  [`es_model_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
  [`es_model_classo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
  [`es_model_sdid()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
  [`es_model_gsynth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_control_models.md)
  : Control-firm expected-return models
- [`es_att()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_att.md)
  : Average treatment effect on the treated, with placebo inference
- [`es_conformal()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md)
  [`tidy(`*`<es_conformal>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md)
  [`glance(`*`<es_conformal>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md)
  [`autoplot(`*`<es_conformal>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_conformal.md)
  : Conformal inference for event and synthetic-control effects
- [`es_match_controls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_match_controls.md)
  : Characteristic-matched control firms

## Panel designs: difference-in-differences and synthetic control

Event-study designs on unit-by-period panels: dynamic TWFE, Sun-Abraham,
Callaway-Sant’Anna, de Chaisemartin-D’Haultfoeuille,
Borusyak-Jaravel-Spiess imputation, stacked DiD (Cengiz et al.; Wing,
Freedman and Hollingsworth), the Goodman-Bacon decomposition,
Rambachan-Roth sensitivity to parallel-trends violations, and
Abadie-Diamond-Hainmueller synthetic control with placebo inference.

- [`es_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_panel.md)
  : Staggered difference-in-differences on a panel
- [`es_bacon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bacon.md)
  : Goodman-Bacon decomposition of the two-way fixed-effects estimator
- [`es_honest()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_honest.md)
  : Sensitivity of an event study to violations of parallel trends
- [`es_synth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md)
  [`tidy(`*`<es_synth>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md)
  [`glance(`*`<es_synth>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md)
  [`autoplot(`*`<es_synth>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth.md)
  : Synthetic control for one treated unit
- [`es_synth_in_time()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_in_time.md)
  : In-time placebo for a synthetic control
- [`es_synth_loo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_synth_loo.md)
  : Leave-one-out synthetic controls

## Test statistics

Parametric and nonparametric tests, a check of their assumptions on your
sample, and constructors for your own.

- [`es_tests`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md)
  : Event-study test statistics
- [`es_default_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_default_tests.md)
  : Default test batteries
- [`es_test_method()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_method.md)
  : Build a custom test statistic
- [`es_list_tests()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_list_tests.md)
  : List available tests
- [`es_diagnose()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_diagnose.md)
  : Check the assumptions behind the test statistics
- [`es_pretrend()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_joint.md)
  [`es_joint_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_joint.md)
  : Joint tests: pre-event trends and all-event hypotheses
- [`es_model_check()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_model_check.md)
  : Per-event model diagnostics
- [`residual_correlation()`](https://mikenguyen13.github.io/eventstudyfin/reference/residual_correlation.md)
  : Average pairwise correlation of estimation-window residuals

### One page per test

Each test’s statistic, assumptions, references, and size and power in
simulation. Grouped as in
[`?es_tests`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tests.md).

- [`es_test_t()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_t.md)
  : Cross-sectional t test
- [`es_test_patell()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_patell.md)
  : Patell standardised residual test
- [`es_test_bmp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_bmp.md)
  : Boehmer-Musumeci-Poulsen standardised cross-sectional test
- [`es_test_pw()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_pw.md)
  : Precision-weighted CAAR test
- [`es_test_egls()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_egls.md)
  : Sanders-Robins EGLS test
- [`es_test_crude()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_crude.md)
  : Crude dependence adjustment test
- [`es_test_kp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_kp.md)
  : Kolari-Pynnonen adjusted BMP test
- [`es_test_adj_patell()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_adj_patell.md)
  : Kolari-Pynnonen adjusted Patell test
- [`es_test_cluster()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_cluster.md)
  : Cross-sectional t test clustered by event date
- [`es_test_date_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_date_portfolio.md)
  : Event-date portfolio test
- [`es_test_crs()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_crs.md)
  : Canay-Romano-Shaikh randomization test over event dates
- [`es_test_lamb()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_lamb.md)
  : Lamb portfolio test
- [`es_test_corrado()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_corrado.md)
  : Corrado rank test
- [`es_test_cz_sign()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_cz_sign.md)
  : Corrado-Zivney sign test
- [`es_test_sign()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_sign.md)
  : Sign test
- [`es_test_gen_sign()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_gen_sign.md)
  : Generalized sign test
- [`es_test_grank()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_grank.md)
  : Kolari-Pynnonen generalized rank test
- [`es_test_wilcoxon()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_wilcoxon.md)
  : Wilcoxon signed-rank test
- [`es_test_permutation()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_permutation.md)
  : Sign-flip permutation test
- [`es_test_sq()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_sq.md)
  : Sample-quantile test for one event or a few
- [`es_test_skew_adj_t()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_skew_adj_t.md)
  : Skewness-adjusted t test
- [`es_test_hall()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_hall.md)
  : Hall skewness-corrected t test
- [`es_test_dutta()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_dutta.md)
  : Dutta-Knif-Kolari-Pynnonen long-horizon test
- [`es_test_pooled()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_pooled.md)
  : Pooled test with calendar-clustered standard errors
- [`es_test_fama_macbeth()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_test_fama_macbeth.md)
  : Fama-MacBeth test over calendar periods

## Analyses

Cross-sectional regressions, subsamples, trading volume, volatility, the
speed of price adjustment and the money value of events.

- [`es_cross_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section.md)
  : Cross-sectional regression of abnormal returns
- [`es_cross_section_days()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cross_section_days.md)
  : Cross-sectional event regressions tested against placebo days
- [`es_split()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_split.md)
  : Subsample analysis with difference tests
- [`es_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_portfolio.md)
  : Event portfolios: one return series per group of events
- [`es_volume()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volume.md)
  : Abnormal trading volume
- [`es_volatility()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_volatility.md)
  : Abnormal volatility and event-induced variance
- [`es_adjustment()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_adjustment.md)
  **\[experimental\]** : Speed of price adjustment and duration of the
  event effect
- [`es_value()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_value.md)
  : Value created or destroyed by events, in money
- [`es_intraday_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_returns.md)
  : Intraday returns from bar prices
- [`es_intraday_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_intraday_test.md)
  : Intraday event study: percentile test with a data-driven event
  window

## Outcomes beyond returns

The same pipeline on any firm-level outcome (spreads, illiquidity, order
imbalance, flows, implied volatility, analyst coverage), the builders
that compute those outcomes from raw data, and designs for accounting
performance, related firms and market-wide events.

- [`es_outcome()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_outcome.md)
  : Abnormal outcomes: event studies of any firm-level variable
- [`es_liquidity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_liquidity.md)
  : Daily liquidity measures
- [`es_microstructure()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_microstructure.md)
  : Daily market-quality measures from trade and quote data
- [`es_sign_trades()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sign_trades.md)
  : Classify trades as buyer- or seller-initiated
- [`es_pin()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pin.md)
  : Probability of informed trading (PIN)
- [`es_flows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_flows.md)
  : Order and fund flow measures
- [`es_consensus()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_consensus.md)
  : Analyst consensus, dispersion and revisions
- [`es_bond_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bond_returns.md)
  : Bond returns and matched-portfolio benchmarks
- [`es_implied_move()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_implied_move.md)
  : Option-implied announcement move
- [`es_operating()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_operating.md)
  : Abnormal operating performance
- [`es_spillover()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spillover.md)
  : Spillover portfolios: rivals, suppliers and customers
- [`es_market_event()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_event.md)
  : Market-wide event studies: announcement-day regressions
- [`es_market_response()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_response.md)
  : Response of market prices to announcement news

## Robustness and inference

The whole battery in one call, bootstrap and placebo inference,
estimation-window sensitivity, power and long-run pseudo-portfolios.

- [`es_robustness()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_robustness.md)
  : Run the full robustness battery in one call
- [`es_bootstrap()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_bootstrap.md)
  : Bootstrap inference for CAARs and mean BHARs
- [`es_placebo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_placebo.md)
  : Placebo (pseudo-event) tests: size and power on your own data
- [`es_sensitivity()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_sensitivity.md)
  : Sensitivity to the estimation window
- [`es_power()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_power.md)
  : Power and size curves by sample size
- [`es_mde()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_mde.md)
  : Minimum detectable effect
- [`es_pseudo_portfolio()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_pseudo_portfolio.md)
  : Pseudo-portfolio (Ikenberry) bootstrap for long-run returns

## Comparison and publication tables

Models, tests and windows side by side, and tables ready for a journal.

- [`es_compare()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_compare.md)
  : Compare models, tests and windows on the same events
- [`es_windows()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_windows.md)
  : Standard event windows
- [`es_table()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_table.md)
  : Publication table of event-study results
- [`es_attrition()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_attrition.md)
  : Sample attrition table
- [`es_export()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_export.md)
  : Export event-study results to CSV, Excel, LaTeX, HTML or Markdown
- [`es_report()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_report.md)
  [`es_report_section()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_report.md)
  : Render an event-study report
- [`es_advise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md)
  [`tidy(`*`<es_advice>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_advise.md)
  : Advice on test choice and robustness

## Reporting

Summaries, broom tidiers, model accessors, data frames and ggplot2
figures.

- [`summary(`*`<es_fit>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_summary.md)
  [`summary(`*`<event_study>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_summary.md)
  : Summaries
- [`tidy(`*`<es_adjustment>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_adjustment>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_att>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_att>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_robustness>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_data>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_data>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_calendar_time>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_calendar_time>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_causal_sim>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_char_benchmark>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_compare>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_cross_section>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_cross_section>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_cross_section_days>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_cross_section_days>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_diagnose>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_exclusion_sim>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_honest>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_honest>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_intraday_test>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_intraday_test>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_market_response>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_market_response>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_pseudo>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_pseudo>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_fit>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_fit>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<event_study>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<event_study>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_operating>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_panel>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_panel>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_bootstrap>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_power>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_brown_warner>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_market_event>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_split>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_value>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`glance(`*`<es_value>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  [`tidy(`*`<es_volatility>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tidiers.md)
  : Tidy and glance methods
- [`coef(`*`<es_cross_section>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_accessors.md)
  [`vcov(`*`<es_cross_section>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_accessors.md)
  [`confint(`*`<es_cross_section>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_accessors.md)
  [`residuals(`*`<es_cross_section>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_accessors.md)
  [`fitted(`*`<es_cross_section>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_accessors.md)
  [`df.residual(`*`<es_cross_section>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_accessors.md)
  [`nobs(`*`<es_cross_section>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_accessors.md)
  [`augment(`*`<es_cross_section>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_accessors.md)
  : Model accessors for event-study regressions
- [`as_tibble(`*`<es_data>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_coerce.md)
  [`as.data.frame(`*`<es_data>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_coerce.md)
  [`fortify(`*`<es_fit>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_coerce.md)
  : Coerce event-study objects to data frames
- [`autoplot(`*`<es_adjustment>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_att>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_robustness>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_calendar_time>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_compare>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_cross_section>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_cross_section_days>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_honest>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_intraday_test>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_pseudo>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_operating>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_panel>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_bacon>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_fit>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<event_study>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_data>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`plot(`*`<es_fit>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`plot(`*`<event_study>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_bootstrap>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_power>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_brown_warner>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_market_event>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_split>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_value>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  [`autoplot(`*`<es_volatility>`*`)`](https://mikenguyen13.github.io/eventstudyfin/reference/es_autoplot.md)
  : Plot event-study results

## Data sources and factors

Adapters named after the data provider: CRSP, IBES and Compustat
earnings dates, SEC EDGAR filings, Yahoo Finance (worldwide), DataCore,
prices from any package or API with the index from anywhere, and any
vendor’s price and event tables in local files or object storage;
factors for any country from their authors’ libraries (French,
Jensen-Kelly-Pedersen, AQR and others), the factor zoo, and factors
built from your own stock data; multi-country, currency and
credit-spread helpers.

- [`es_source_crsp()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_crsp.md)
  : CRSP data source via a DBI connection (e.g. WRDS)
- [`es_events_ibes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md)
  [`es_events_compustat()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_events_earnings.md)
  : Earnings announcement dates from IBES and Compustat
- [`es_edgar_filings()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_edgar_filings.md)
  : Filings of U.S. firms from SEC EDGAR, as event dates
- [`es_source_yahoo()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_yahoo.md)
  : Yahoo Finance data source (free)
- [`es_source_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_prices.md)
  : Daily price data source from any provider
- [`es_source_tables()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_tables.md)
  : Daily prices and corporate events from tables, as a data source
- [`es_source_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
  [`es_source_s3()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
  [`es_source_datacore()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source_files.md)
  : Table sources for files, object storage and DataCore
- [`es_columns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_columns.md)
  : Column mapping for price and event tables
- [`es_read()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md)
  [`es_prices()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read.md)
  : Read tables and adjusted prices from a table source
- [`es_event_types()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_types.md)
  : Standard event types
- [`es_example_files()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_example_files.md)
  : Synthetic example files
- [`es_cache_dir()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cache_dir.md)
  : Cache folder for downloaded data
- [`es_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_factors.md)
  : Factors of the published factor models
- [`es_french_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_french_factors.md)
  : Fama-French factors from the Kenneth French data library
- [`es_jkp_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_jkp_factors.md)
  : Factors of Jensen, Kelly and Pedersen for any country
- [`es_aqr_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_aqr_factors.md)
  : AQR factors by country
- [`es_cz_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_cz_factors.md)
  : The open-source predictors of Chen and Zimmermann
- [`es_build_factors()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_build_factors.md)
  : Build Fama-French style factors from stock-level data
- [`es_market_return()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_market_return.md)
  : Market return built from stock returns
- [`es_rf_from_yield()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_rf_from_yield.md)
  : Risk-free rate from a bond yield
- [`es_convert_currency()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_convert_currency.md)
  : Convert returns to another currency
- [`es_lag_returns()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_lag_returns.md)
  : Lagged and leading returns for markets that close at different times
- [`es_spread_changes()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_spread_changes.md)
  : Spread and yield changes for bond and CDS event studies
- [`es_read_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_read_arc.md)
  : Read EventStudyTools abnormal return calculator files
- [`es_write_arc()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_write_arc.md)
  : Write EventStudyTools abnormal return calculator files

## Form 8-K events

U.S. current reports coded by what triggered them (Bochkay, Chychyla,
Joffre and Krupa 2026): trailing counts of event-driven and
disclosure-driven items, and a screen for confounding events dated by
the event or by the filing.

- [`es_event_count()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_event_count.md)
  : Count event-driven and disclosure-driven Form 8-K items
- [`es_confound_screen()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_confound_screen.md)
  : Screen events for other Form 8-K events of the same firm
- [`es_8k_items`](https://mikenguyen13.github.io/eventstudyfin/reference/es_8k_items.md)
  : Form 8-K items: event-driven or disclosure-driven, and who sets them
  off

## AI assistants

Event-study tools for Claude, ChatGPT, Copilot and any other client of
the Model Context Protocol (MCP), or for an ellmer chat in R.

- [`es_tools()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tools.md)
  [`es_mcp_server()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_tools.md)
  : Event-study tools for AI assistants (MCP server)

## Exchanges

Market rules keyed by ISO 10383 MIC: currency, time zone, trading hours,
settlement cycle, dated daily price limits, indices and Yahoo tickers,
each with a cited source; add or correct an exchange and check it with
the conformance kit.

- [`es_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md)
  [`es_exchanges()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange.md)
  : Exchange profiles
- [`es_exchange_profile()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md)
  [`es_register_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md)
  [`es_check_exchange()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exchange_profile.md)
  : Create, register and check an exchange profile
- [`es_limit_hits()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_limit_hits.md)
  : Flag daily price-limit hits

## Text and news

Event dates found in text, dictionary counts with wildcards and
proximity terms, and earnings or macro surprises.

- [`es_find_dates()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_find_dates.md)
  : Find calendar dates in text
- [`es_content_analysis()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_content_analysis.md)
  : Dictionary-based content analysis of text
- [`es_surprise()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_surprise.md)
  : Earnings and news surprises

## Simulation

Simulated event studies and Monte Carlo size, power and bias studies.

- [`es_simulate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate.md)
  : Simulate event-study data
- [`es_brown_warner()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_brown_warner.md)
  : Brown-Warner style size and power simulation
- [`es_simulate_panel()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_simulate_panel.md)
  : Simulate a firm panel where factor models are misspecified
- [`es_causal_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_causal_sim.md)
  : Bias, RMSE and coverage of event-study estimators under
  misspecification
- [`es_exclusion_sim()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_exclusion_sim.md)
  : Simulate what keeping or excluding events does

## For developers

The input contract, validators, data-source adapters, result classes and
registries, for data providers and downstream packages.

- [`es_contract()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md)
  [`es_contract_version()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_contract.md)
  : The eventstudyfin input contract
- [`es_validate()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_validate.md)
  : Validate a table against the input contract
- [`es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
  [`es_register_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
  [`es_list_sources()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_source.md)
  : Data-source adapters
- [`es_check_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_check_source.md)
  : Check a data-source adapter against the input contract
- [`is_es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md)
  [`is_es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md)
  [`is_event_study()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md)
  [`is_es_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md)
  [`is_es_test_method()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md)
  [`is_es_source()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md)
  [`validate_es_data()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md)
  [`validate_es_fit()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_classes.md)
  : eventstudyfin S3 classes: stable fields and extension rules
- [`es_register_model()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_register_model.md)
  [`es_unregister()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_register_model.md)
  [`es_register_test()`](https://mikenguyen13.github.io/eventstudyfin/reference/es_register_model.md)
  : Register a model or test under a name

## Datasets

Simulated data used in examples and the guide, and stored simulation
results.

- [`sim_returns`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_returns.md)
  : Simulated daily returns for 40 event firms

- [`sim_events`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_events.md)
  :

  Simulated events for `sim_returns`

- [`sim_factors`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_factors.md)
  : Simulated date-level market and factor returns

- [`sim_event_time`](https://mikenguyen13.github.io/eventstudyfin/reference/sim_event_time.md)
  : Simulated returns already in event time

- [`bw_results`](https://mikenguyen13.github.io/eventstudyfin/reference/bw_results.md)
  : Precomputed Brown-Warner simulation

- [`causal_sim_results`](https://mikenguyen13.github.io/eventstudyfin/reference/causal_sim_results.md)
  : Precomputed Monte Carlo of causal event-study estimators

## Package

- [`eventstudyfin`](https://mikenguyen13.github.io/eventstudyfin/reference/eventstudyfin-package.md)
  [`eventstudyfin-package`](https://mikenguyen13.github.io/eventstudyfin/reference/eventstudyfin-package.md)
  : eventstudyfin: finance event studies
- [`reexports`](https://mikenguyen13.github.io/eventstudyfin/reference/reexports.md)
  [`tidy`](https://mikenguyen13.github.io/eventstudyfin/reference/reexports.md)
  [`glance`](https://mikenguyen13.github.io/eventstudyfin/reference/reexports.md)
  [`augment`](https://mikenguyen13.github.io/eventstudyfin/reference/reexports.md)
  [`autoplot`](https://mikenguyen13.github.io/eventstudyfin/reference/reexports.md)
  : Objects exported from other packages
