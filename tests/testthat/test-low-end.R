# test-low-end.R  --  the low-end (dilute-end) findings and the record read from the run parameters.
# Fixtures: helper-fit-diagnostics.R (low_run, unit10).

test_that("low-end findings: info for a few, warning at a quarter, not-assessed, silent otherwise", {
  d <- mk_data(); d$run <- data.frame(job_id = c("J3", "J1"), params = c(low_run(c(2, 4)), low_run(NULL)))
  rep <- fit_diag_build(d); u <- unit10(rep); f <- rep$findings[rep$findings$unit == u$unit, ]
  s <- f[f$finding == "low-end-spike", ]
  expect_equal(nrow(s), 1L); expect_identical(s$severity, "info")
  expect_match(s$message, "^2 dilute-end standard well\\(s\\) on 2 of 10 curves \\(20%\\)")
  expect_match(s$message, "kept in the fit"); expect_match(s$evidence, "low_end_sd=4")
  expect_equal(nrow(u$tables$low_end), 2L)
  expect_identical(u$low_end_handling, "flag")
  d$run <- data.frame(job_id = c("J3", "J1"), params = c(low_run(c(1, 2, 3), "mask", masked = TRUE), low_run(NULL)))
  s <- fit_diag_build(d)$findings; s <- s[s$finding == "low-end-spike" & grepl("30%", s$message), ]
  expect_equal(nrow(s), 1L); expect_identical(s$severity, "warn"); expect_match(s$message, "left out of the fit")
  d$run <- data.frame(job_id = c("J3", "J1"), params = c(low_run(NULL, na_ids = c(8, 9)), low_run(NULL)))
  n <- fit_diag_build(d)$findings; n <- n[n$finding == "low-end-not-assessed", ]
  expect_equal(nrow(n), 1L); expect_match(n$message, "^2 curve\\(s\\) could not be checked")
  for (pj in list(low_run(NULL), low_run(c(2), "none"), "{\"noise_model\":\"constant\"}")) {
    d$run <- data.frame(job_id = c("J3", "J1"), params = c(pj, pj))
    expect_false(any(c("low-end-spike", "low-end-not-assessed") %in% fit_diag_build(d)$findings$finding))
  }
})

test_that("the run params record is parsed for the report", {
  j <- list(noise_model = "constant",
            low_end = list(handling = "flag", low_end_sd = 4, low_end_min_sd = 0.03, low_end_levels = 3,
                           low_end_min_plates = 6, rule_version = "1", n_curves = 10, n_assessed = 9,
                           flags = data.frame(curve_id = c(2, 5), dilution = 1e5, rank_dilute = 1L,
                                              side = c("high", "low"), z = c(6, -5), deviation = c(0.4, -0.3),
                                              method = "cross_plate", masked = FALSE, guard = "none"),
                           not_assessed = data.frame(curve_id = 9, reason = "no examined level")))
  m <- .fd_run_meta(as.character(jsonlite::toJSON(j, auto_unbox = TRUE)))
  expect_identical(m$low_end$handling, "flag"); expect_equal(nrow(m$low_end$flags), 2L)
  expect_identical(m$low_end$flags$curve_id, c("2", "5")); expect_identical(m$low_end$not_assessed$reason, "no examined level")
  expect_null(.fd_run_meta("{\"noise_model\":\"constant\"}")$low_end)
})
