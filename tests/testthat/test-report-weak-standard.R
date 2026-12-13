# test-report-weak-standard.R  --  the weak-standard check: platform, per-platform cut-offs, findings, summary.
# Fixtures: helper-fit-diagnostics.R.

test_that("platform comes from the plate header; no header assumes bead array", {
  expect_identical(.fd_platform(hdr("mfi"))$platform, "bead_array")
  expect_identical(.fd_platform(hdr("mfi", c("a.xlsx", "b.xlsx")))$platform, "flow")
  expect_identical(.fd_platform(hdr("absorbance"))$platform, "ELISA")
  expect_identical(.fd_platform(hdr("ecl"))$platform, "ECL")
  p <- .fd_platform(NULL); expect_identical(p$platform, "bead_array"); expect_true(p$assumed)
  expect_false(.fd_platform(hdr("mfi"))$assumed)
})

test_that("bead arrays: each plate is classified with the bead-array cut-offs", {
  s <- .fd_standard_strength(strength(), "bead_array")
  expect_identical(s$class[1:2], rep("very_weak", 2))        # 100 / 25 = 4x < 5
  expect_identical(s$class[3:4], rep("weak_signal", 2))      # 6x: 5 to 10
  expect_identical(s$class[5:6], rep("below_samples", 2))    # 42% above, plate 62x higher
  expect_identical(s$class[7:10], rep("ok", 4))
  expect_identical(s$class[11:13], rep("samples_above", 3))  # plate 1.2x higher: dilute
  expect_identical(s$above_warn[11:13], c(FALSE, FALSE, TRUE))  # 28%, 28%, 42%
  expect_equal(s$signal_to_blank[1], 4)
  # no blanks -> the lowest standard level is the baseline; nothing measurable -> NA
  nb <- strength()[1, ]; nb$blank_median <- NA
  expect_equal(.fd_standard_strength(nb)$signal_to_blank, 100 / 30)
  na <- strength()[1, ]; na$std_top <- NA
  expect_true(is.na(.fd_standard_strength(na)$class))
  expect_null(.fd_standard_strength(NULL))
  # weakness is reported before samples above
  both <- strength()[5, ]; both$std_top <- 100
  expect_identical(.fd_standard_strength(both)$class, "very_weak")
})

test_that("ELISA uses its own cut-offs and treats samples above as the assay ceiling", {
  s <- .fd_standard_strength(strength(), "ELISA")
  expect_identical(s$class[1:2], rep("weak_signal", 2))      # 4x: 3 to 5
  expect_identical(s$class[3:4], rep("ok", 2))               # 6x passes on ELISA
  expect_identical(s$class[5:6], rep("samples_above", 2))    # no headroom split on ELISA
  expect_false(any(s$above_warn))                            # no warning level on ELISA
  low <- strength()[1, ]; low$std_top <- 70                  # 2.8x
  expect_identical(.fd_standard_strength(low, "ELISA")$class, "very_weak")
})

test_that("flow cytometry and ECL are measured but not judged", {
  expect_true(all(.fd_standard_strength(strength(), "flow")$class == "not_judged"))
  expect_true(all(.fd_standard_strength(strength(), "ECL")$class == "not_judged"))
  d <- mk_data(bad_sampler = FALSE); d$std_strength <- strength(); d$header <- hdr("mfi", "plate1.xlsx")
  rep <- fit_diag_build(d)
  expect_false(any(c("weak-standard", "samples-above-standard") %in% rep$findings$finding))
  expect_true(all(rep$weak_standard$verdict == "not judged"))
  u <- Filter(function(i) i$n_plates == 10L, rep$units)[[1]]
  expect_equal(nrow(u$tables$standard_strength), 10L)        # the measures are still shown
})

test_that("weak standard on most plates of a unit: warning, evidence, table, action", {
  d <- mk_data(bad_sampler = FALSE); d$std_strength <- strength()
  rep <- fit_diag_build(d)
  u10 <- Filter(function(i) i$n_plates == 10L, rep$units)[[1]]
  f <- u10$findings[u10$findings$finding == "weak-standard", ]
  expect_equal(nrow(f), 1L); expect_identical(f$severity, "warn")            # 6 of 10, 2 very weak
  expect_match(f$message, "^Weak standard on 6 of 10 plates")
  expect_match(f$message, "on 2 plate\\(s\\) the top standard reads only 4x the blank \\(median; very weak, below 5x\\)")
  expect_match(f$message, "on 2 plate\\(s\\) the top standard reads 6x the blank \\(median; below 10x\\)")
  expect_match(f$message, "on 2 plate\\(s\\) a median 41.7% of the samples read above")
  expect_match(f$evidence, "bead array thresholds \\(platform not recorded; bead array assumed\\)")
  expect_match(f$evidence, "P1 \\(very_weak\\)"); expect_match(f$evidence, "P5 \\(below_samples\\)")
  expect_equal(nrow(u10$tables$standard_strength), 10L)
  expect_identical(u10$standard_strength$very_weak, 2L)
  expect_true(any(grepl("standard is weak", u10$strategy$action)))
  # half or more very weak: error
  d$std_strength$std_top[3:6] <- 100
  f2 <- fit_diag_build(d)$findings
  expect_identical(f2$severity[f2$finding == "weak-standard"], "error")
  # a minority of weak plates is information, not a warning
  d$std_strength <- strength(); d$std_strength$std_top[c(2:6)] <- 12000; d$std_strength$n_above[5:6] <- 0L
  f3 <- fit_diag_build(d)$findings
  expect_identical(f3$severity[f3$finding == "weak-standard"], "info")
  # no strength data: nothing reported, nothing breaks
  d$std_strength <- NULL
  expect_false(any(c("weak-standard", "samples-above-standard") %in% fit_diag_build(d)$findings$finding))
  expect_null(fit_diag_build(d)$weak_standard)
})

test_that("samples above a good standard: dilute; a warning when most plates reach 30%", {
  d <- mk_data(bad_sampler = FALSE); d$std_strength <- strength()
  u5 <- Filter(function(i) i$n_plates == 5L, fit_diag_build(d)$units)[[1]]
  f <- u5$findings[u5$findings$finding == "samples-above-standard", ]
  expect_identical(f$severity, "info")                                       # 1 of 5 at 30%+
  expect_match(f$message, "the samples are simply above a good standard")
  expect_match(f$message, "On 1 plate\\(s\\) 30% or more are above")
  expect_false("weak-standard" %in% u5$findings$finding)
  d$std_strength$n_above[11:12] <- 30L                                       # 3 of 5 at 42%
  u5b <- Filter(function(i) i$n_plates == 5L, fit_diag_build(d)$units)[[1]]
  expect_identical(u5b$findings$severity[u5b$findings$finding == "samples-above-standard"], "warn")
  # ELISA: the same plates are an assay ceiling, information only
  d$header <- hdr("absorbance")
  u5c <- Filter(function(i) i$n_plates == 5L, fit_diag_build(d)$units)[[1]]
  fe <- u5c$findings[u5c$findings$finding == "samples-above-standard", ]
  expect_identical(fe$severity, "info"); expect_match(fe$message, "assay ceiling")
})

test_that("experiment summary: one row per feature x antigen x source, plates counted once", {
  d <- mk_data(bad_sampler = FALSE); d$std_strength <- strength()
  # the same 10 plates also fitted by the frequentist engine
  fq <- d$fit[d$fit$job_id == "J3", ]; fq$method <- "frequentist"; fq$job_id <- "J4"
  d$fit <- rbind(d$fit, fq)
  sf <- strength()[1:10, ]; sf$method <- "frequentist"; d$std_strength <- rbind(d$std_strength, sf)
  ws <- fit_diag_build(d)$weak_standard
  expect_equal(nrow(ws), 1L)
  expect_equal(ws$plates, 15L)                                 # 15 plates, not 25
  expect_equal(ws$weak, 6L); expect_equal(ws$very_weak, 2L); expect_equal(ws$samples_above, 3L)
  expect_identical(ws$platform, "bead_array")
  expect_identical(ws$verdict, "weak on some plates")          # 6 of 15 < half
  expect_identical(ws$source, "Serum")
  # a second standard source on the same plates is its own row, not hidden by the first
  s2 <- d$fit[d$fit$method == "bayesian", ]; s2$source <- "NIBSC"; s2$curve_id <- s2$curve_id + 100L
  s2$job_id <- "J5"; d$fit <- rbind(d$fit, s2)
  d$groups <- rbind(d$groups, data.frame(curve_id = s2$curve_id, multiplate_group_id = "G2"))
  ss2 <- strength(); ss2$curve_id <- ss2$curve_id + 100L; ss2$std_top <- 12000; ss2$n_above <- 0L
  d$std_strength <- rbind(d$std_strength, ss2)
  ws2 <- fit_diag_build(d)$weak_standard
  expect_equal(nrow(ws2), 2L)
  expect_identical(ws2$verdict[ws2$source == "NIBSC"], "ok")
  expect_equal(ws2$plates[ws2$source == "Serum"], 15L)
  # verdicts at the unit share: very weak, and samples above (bead) vs assay ceiling (ELISA)
  one <- function(cls, platform) fit_diag_weak_standard_summary(list(units = list(list(
    feature = "F", antigen = "A", source = "S", platform = platform,
    tables = list(standard_strength = data.frame(plate = paste0("P", seq_along(cls)), class = cls,
      signal_to_blank = 50, pct_samples_above_top = 20, plate_reads_x_higher = 1.4))))))$verdict
  expect_identical(one(c("very_weak", "very_weak", "ok", "ok"), "bead_array"), "very weak standard")
  expect_identical(one(c("samples_above", "samples_above", "samples_above", "weak_signal"), "ELISA"), "assay ceiling")
  expect_identical(one(c("samples_above", "samples_above", "samples_above", "weak_signal"), "bead_array"), "samples above standard")
  expect_identical(one(c("samples_above", "ok", "ok", "ok"), "bead_array"), "samples above on some plates")
})
