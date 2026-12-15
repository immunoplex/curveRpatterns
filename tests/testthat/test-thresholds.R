# test-thresholds.R  --  settings listed by the findings engine.

test_that("the diagnostics report lists the settings that change what a fit means", {
  expect_true(all(c("group_scale_rule", "group_scale_max_plates", "posterior_estimates",
                    "posterior_zero_prob", "posterior_min_samples") %in% FD_SETTINGS))
})

test_that("the settings are in two groups that do not overlap, and the report lists both", {
  expect_false(length(intersect(FD_SETTINGS_EVAL, FD_SETTINGS_FIT)) > 0)
  expect_setequal(FD_SETTINGS, c(FD_SETTINGS_EVAL, FD_SETTINGS_FIT))
  expect_false(anyDuplicated(FD_SETTINGS) > 0)
  # settings of other analyses and of the infrastructure are in neither group
  expect_false(any(c("bead_count", "dilution_analysis", "decision_cutoff", "compute_cluster", "node_order") %in% FD_SETTINGS))
  # the checks read the evaluation group
  expect_true(all(c("is_log_response", "is_log_independent", "apply_prozone", "noise_model", "low_end_sides") %in% FD_SETTINGS_EVAL))
})
