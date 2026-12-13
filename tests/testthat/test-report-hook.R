# test-report-hook.R  --  hook (prozone) findings that need no text builder; fixtures: helper-fit-diagnostics.R.

test_that("the legacy prozone correction on hooked standards is called out", {
  d <- mk_data(); d$std_hook <- hook_std()
  d$run <- data.frame(job_id = c("J3", "J1"), params = c(hook_run("correct"), hook_run("correct")))
  f <- codes(fit_diag_build(d))
  expect_true("hook-corrector-used" %in% f)
  rep <- fit_diag_build(d)
  x <- rep$findings[rep$findings$finding == "hook-corrector-used", ]
  expect_equal(nrow(x), 1L)                                # J1 (plates 11-15) has no hook
  expect_match(x$message, "^2 of 10 curves")
  expect_match(x$evidence, "P5, P6")                       # P8's 0.02 drop is within the noise
  # a run from before the setting with apply_prozone in effect (default true)
  d$run <- data.frame(job_id = c("J3", "J1"), params = c(LEGACY, LEGACY))
  x2 <- fit_diag_build(d)$findings
  expect_match(x2$evidence[x2$finding == "hook-corrector-used"], "run predates the setting")
  # ... but not when apply_prozone is off
  d$settings <- data.frame(feature = "Abs", antigen = "Ag", param = c("is_log_response", "apply_prozone"),
                           value = c("true", "false"))
  expect_false("hook-corrector-used" %in% fit_diag_build(d)$findings$finding)
  # mask / none: not this rule
  d$settings <- NULL
  d$run <- data.frame(job_id = c("J3", "J1"), params = c(hook_run("none"), hook_run("none")))
  expect_false("hook-corrector-used" %in% fit_diag_build(d)$findings$finding)
})

test_that("a job with several fit groups: each unit reads its own group's record", {
  # i-spi-compute >= 1.4.1: the top-level keys are the group saved LAST (here
  # another antigen with hook handling 'none'); params.groups has one record per
  # group, and hook.curves holds every group's per-curve rows.
  own <- jsonlite::fromJSON(hook_run("mask", hook_curves()), simplifyVector = FALSE)$hook
  own$curves <- NULL
  other_hook <- list(handling = "none", source = "hook_handling")
  j3 <- list(noise_model = "add_prop", response_adjustment = list(offset = 0.3),
             hook = c(other_hook, list(curves = hook_curves())),
             groups = list(list(curve_ids = as.list(1:10), noise_model = "constant", hook = own),
                           list(curve_ids = list(901, 902), noise_model = "add_prop",
                                response_adjustment = list(offset = 0.3), hook = other_hook)))
  d <- mk_data()
  d$run <- data.frame(job_id = c("J3", "J1"),
                      params = c(as.character(jsonlite::toJSON(j3, auto_unbox = TRUE)), hook_run("mask", NULL)))
  rep <- fit_diag_build(d)
  unit <- Filter(function(i) i$n_plates == 10L, rep$units)[[1]]
  expect_identical(unit$hook_handling, "mask")
  expect_identical(unit$noise_model, "constant")
  expect_equal(unit$response_offset, 0)
  expect_true("hook-masked" %in% rep$findings$finding[rep$findings$unit == unit$unit])
  # the same params without the group records (a run of i-spi-compute 1.4.0):
  # the top-level keys are all there is
  j3$groups <- NULL
  d$run$params[1] <- as.character(jsonlite::toJSON(j3, auto_unbox = TRUE))
  unit0 <- Filter(function(i) i$n_plates == 10L, fit_diag_build(d)$units)[[1]]
  expect_identical(unit0$hook_handling, "none")
  expect_identical(unit0$noise_model, "add_prop")
  # the overlay itself: no curve_ids or no matching record leaves m unchanged
  js <- as.character(jsonlite::toJSON(c(j3, list(groups = list(list(curve_ids = list(100000), noise_model = "constant")))),
                                      auto_unbox = TRUE))
  m <- jsonlite::fromJSON(js)
  expect_identical(.fd_group_overlay(js, m, NULL), m)
  expect_identical(.fd_group_overlay(js, m, 5)$noise_model, "add_prop")
  expect_identical(.fd_group_overlay(js, m, "100000")$noise_model, "constant")   # 1e+05 formatting
  expect_null(.fd_group_overlay(js, m, 100000)$response_adjustment)              # not in the record -> absent
})
