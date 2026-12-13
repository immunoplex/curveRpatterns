# =============================================================================
# test-report.R  --  the findings engine (fit_diag_build and its helpers), pure R.
# Moved from I-SPI test-fit-diagnostics.R; the tests of the text builders stay in the app.
# =============================================================================

test_that("fit units are (group, job): the 1-5 / 1-10 overwrite case gives two units", {
  rep <- fit_diag_build(mk_data(), list(project_id = 92, study = "S", experiment = "ELISA"))
  expect_length(rep$units, 2L)
  expect_setequal(vapply(rep$units, `[[`, 0L, "n_plates"), c(10L, 5L))
})

test_that("pooled vs per-plate fit mode is inferred from the shared seed/runtime", {
  rep <- fit_diag_build(mk_data())
  big <- Filter(function(i) i$n_plates == 10L, rep$units)[[1]]
  expect_match(big$fit_mode, "pooled")
  d <- mk_data(); d$diag$fit_seed <- seq_len(nrow(d$diag))
  big2 <- Filter(function(i) i$n_plates == 10L, fit_diag_build(d)$units)[[1]]
  expect_match(big2$fit_mode, "per-plate")
})

test_that("the discordant plate is found three ways: outlier, ineligible, weak", {
  rep <- fit_diag_build(mk_data())
  big <- Filter(function(i) i$n_plates == 10L, rep$units)[[1]]
  expect_true("P7" %in% big$outlier_plates)
  expect_equal(big$ineligible_plates, "P7")
  expect_true("P7" %in% big$weak_plates)
  ids <- big$findings$finding
  expect_true(all(c("heterogeneity-outlier", "eligibility", "weak-plate",
                    "heterogeneity-signal-level", "population-wide") %in% ids))
  expect_match(big$findings$evidence[big$findings$finding == "eligibility"], "P7: rel_se")
})

test_that("sampler problems are reported with their numbers", {
  rep <- fit_diag_build(mk_data())
  f <- rep$findings
  expect_true(all(c("sampler-rhat", "sampler-ess", "sampler-divergences", "sampler-treedepth") %in% f$finding))
  expect_equal(f$severity[f$finding == "sampler-divergences"], "warn")   # 0.6% < 1%
  d <- mk_data(); d$diag$pct_divergent[d$diag$curve_id <= 10] <- 2
  expect_equal(fit_diag_build(d)$findings$severity[fit_diag_build(d)$findings$finding == "sampler-divergences"], "error")
})

test_that("the healthy unit raises nothing; pooled-size note only rides on real problems", {
  rep <- fit_diag_build(mk_data())
  healthy <- Filter(function(i) i$n_plates == 5L, rep$units)[[1]]
  expect_null(healthy$findings); expect_null(healthy$strategy)
  big <- Filter(function(i) i$n_plates == 10L, rep$units)[[1]]
  expect_true("pooled-size" %in% big$findings$finding)
})

test_that("strategy: review the plate first, then batch/per-plate, then sampler knobs", {
  rep <- fit_diag_build(mk_data())
  s <- rep$strategy; s <- s[order(s$priority), ]
  expect_match(s$action[1], "P7"); expect_equal(s$priority[1], 1)
  expect_true(any(grepl("bayes_single_plate", s$action)))
  expect_true(any(grepl("adapt_delta", s$action)))
})

test_that("scale: a stored fit that disagrees with the current setting is flagged stale", {
  d <- scale_frames(mk_data(), raw_ids = integer(0), log_ids = 1:15, is_log_setting = "false", nu = 25)
  rep <- fit_diag_build(d)
  expect_true("settings-stale" %in% rep$findings$finding)
  d2 <- scale_frames(mk_data(), raw_ids = integer(0), log_ids = 1:15, is_log_setting = "true", nu = 25)
  expect_false("settings-stale" %in% fit_diag_build(d2)$findings$finding)
})

test_that("scale: units fitted on different scales are flagged at experiment level", {
  d <- scale_frames(mk_data(), raw_ids = 1:10, log_ids = 11:15, nu = 25)
  rep <- fit_diag_build(d)
  expect_true("scale-mixed" %in% rep$findings$finding)
  expect_equal(rep$strategy$priority[rep$strategy$unit == "(experiment)"], 0)
  expect_match(rep$findings$evidence[rep$findings$finding == "scale-mixed"], "raw")
})

test_that("provenance: a non-critical override is only informational; strategy names the override", {
  d <- prov_frames(); d$settings <- rbind(d$settings,
    data.frame(feature = "Abs", antigen = "Ag", param = "adapt_delta", value = "0.99"))
  d$overrides <- rbind(d$overrides, data.frame(experiment = "E1", feature = "__none__", antigen = "__none__",
    param = "adapt_delta", value = "0.99", set_by = "analyst_c", set_at = "06 Nov 07:50"))
  d$study_settings <- rbind(d$study_settings, data.frame(param = "adapt_delta", value = "0.9"))
  big <- Filter(function(i) i$n_plates == 10L, fit_diag_build(d)$units)[[1]]
  f <- big$findings[big$findings$finding == "setting-overridden", ]
  expect_equal(f$severity[grepl("adapt_delta", f$message)], "info")
  s <- big$strategy[order(big$strategy$priority), ]
  expect_equal(s$priority[1], 0)
  expect_match(s$action[1], "experiment-level override.*analyst_b.*Revert that override")
})

test_that("assay-aware: absorbance on raw with nu pinned is flagged as the wrong setting for OD", {
  big <- Filter(function(i) i$n_plates == 10L, fit_diag_build(prov_frames())$units)[[1]]
  expect_equal(big$assay, "absorbance")
  f <- big$findings[big$findings$finding == "scale-vs-assay", ]
  expect_equal(f$severity, "warn"); expect_match(f$message, "probably wrong for OD data")
  # healthy noise model: only a gentle confirm-it note
  big2 <- Filter(function(i) i$n_plates == 10L, fit_diag_build(prov_frames(nu = 25))$units)[[1]]
  expect_equal(big2$findings$severity[big2$findings$finding == "scale-vs-assay"], "info")
  # bead data on the raw scale is not an ELISA concern
  big3 <- Filter(function(i) i$n_plates == 10L, fit_diag_build(prov_frames(assay = "mfi"))$units)[[1]]
  expect_false("scale-vs-assay" %in% big3$findings$finding)
})

test_that("strategy: when the setting is already true the advice is simply to recompute", {
  d <- prov_frames(); d$settings$value <- "true"; d$overrides <- NULL
  big <- Filter(function(i) i$n_plates == 10L, fit_diag_build(d)$units)[[1]]
  s <- big$strategy[order(big$strategy$priority), ]
  expect_match(s$action[1], "already true now")
})

test_that("frequentist: per-plate fits, no pooling advice, systematic gate failures summarised", {
  ids <- 1:38
  fit <- data.frame(curve_id = ids, method = "frequentist", model_name = "logistic4", is_best = TRUE,
    is_fallback = TRUE, eligible = FALSE, job_id = "F1", plateid = paste0("plate_", ids),
    antigen = "Ag", feature = "Abs", source = "S", wavelength = "0", stringsAsFactors = FALSE)
  par <- do.call(rbind, lapply(ids, function(i) data.frame(curve_id = i, method = "frequentist",
    model_name = "logistic4", term = c("a", "b", "c", "d"),
    estimate = c(0.3, 0.3, 2.8, 2 + 0.1 * i), std_error = 0.05, stringsAsFactors = FALSE)))
  gate <- rbind(
    data.frame(curve_id = ids[1:27], gate = "at_bound", detail = "d at upper bound"),
    data.frame(curve_id = ids[28:38], gate = "dynamic_range", detail = "dynamic range = 0 log10 (need >= 0.5)"))
  gate$method <- "frequentist"; gate$model_name <- "logistic4"; gate$passed <- FALSE
  diag <- data.frame(curve_id = ids, method = "frequentist", model_name = "logistic4", fit_seconds = NA_real_,
    fit_seed = NA_real_, converged = TRUE, hessian_condition_number = 4e5, stringsAsFactors = FALSE)
  rep <- fit_diag_build(list(fit = fit, param = par, gate = gate, diag = diag,
                             groups = data.frame(curve_id = ids, multiplate_group_id = "G")))
  u <- rep$units[[1]]
  expect_match(u$fit_mode, "per-plate")                       # NA seed/seconds must not read as pooled
  expect_false(any(grepl("^heterogeneity|^population", rep$findings$finding)))
  expect_false(any(grepl("bayes_single_plate|exchangeable", rep$strategy$action)))
  expect_match(rep$findings$evidence[rep$findings$finding == "eligibility"], "by gate: at_bound=27, dynamic_range=11")
  expect_match(rep$findings$evidence[rep$findings$finding == "eligibility"], "more, see table")
  s <- rep$strategy
  expect_true(any(grepl("upper plateau", s$action))); expect_true(any(grepl("dynamic_range", s$action)))
  expect_false(any(grepl("Review plate\\(s\\)", s$action)))   # no 38-plate list
})

test_that("integer64 curve ids are keyed correctly", {
  skip_if_not_installed("bit64")
  d <- mk_data(); for (n in names(d)) if (is.data.frame(d[[n]]) && "curve_id" %in% names(d[[n]]))
    d[[n]]$curve_id <- bit64::as.integer64(d[[n]]$curve_id)
  expect_length(fit_diag_build(d)$units, 2L)
})

