# test-thresholds.R  --  settings listed by the findings engine.

test_that("the diagnostics report lists the settings that change what a fit means", {
  expect_true(all(c("group_scale_rule", "group_scale_max_plates", "posterior_estimates",
                    "posterior_zero_prob", "posterior_min_samples") %in% FD_SETTINGS))
})
