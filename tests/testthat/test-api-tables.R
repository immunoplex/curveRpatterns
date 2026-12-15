# =============================================================================
# test-api-tables.R -- fit_diag_tables(): the expansion of a report onto curves and methods
# (the basis rule of curveRcore 0.16.0). Pure R; no database.
# Part A uses a small hand-made report, so that each rule of the expansion is tested alone.
# Part B uses the engine's own report for the shared fixture.
# =============================================================================

test_that("every curve and method has a row, and nothing is keyed by fit unit", {
  t <- fit_diag_tables(mini_report(), meta_a())
  expect_named(t, c("run", "curve", "group", "pattern", "finding", "action"))
  expect_equal(nrow(t$curve), 4L)                                         # 2 curves x 2 methods
  expect_setequal(paste(t$curve$curve_id, t$curve$method), c("1 bayesian", "2 bayesian", "1 frequentist", "2 frequentist"))
  expect_false(any(c("unit", "plate", "antigen", "feature", "source") %in% unlist(lapply(t, names))))
  expect_equal(t$curve$basis_group_size, rep(2L, 4)); expect_equal(t$curve$fit_job_id, rep("J", 4))
  expect_equal(t$run$n_curves, 4L)
})

test_that("the frames have the columns of the tables of curveRcore, without run_id", {
  t <- fit_diag_tables(mini_report(), meta_a())
  ct <- curveRcore::calib_contract()
  cols <- function(tb) ct$column[ct$table == tb]
  expect_setequal(names(t$curve), setdiff(cols("calib_diag_curve"), "run_id"))
  expect_setequal(names(t$group), setdiff(cols("calib_diag_group"), "run_id"))
  expect_setequal(names(t$pattern), setdiff(cols("calib_diag_pattern"), "run_id"))
  expect_setequal(names(t$finding), setdiff(cols("calib_diag_finding"), "run_id"))
  expect_setequal(names(t$action), setdiff(cols("calib_diag_action"), "run_id"))
  # the run row carries what the writer does not leave to the database
  expect_true(all(names(t$run) %in% cols("calib_diag_run")))
  expect_false(any(c("run_id", "is_current", "created_at", "details_pruned") %in% names(t$run)))
})

test_that("a unit-level pattern is copied onto each member curve as fit group; a curve-level one is curve", {
  p <- fit_diag_tables(mini_report(), meta_a())$pattern
  expect_equal(nrow(p), 4 * 2)                                           # 4 curve-methods x the 2 patterns of the fixture
  p1 <- p[p$pattern == "P1", ]
  expect_equal(nrow(p1), 4L); expect_true(all(p1$basis == "fit group"))
  expect_equal(p1$level[p1$method == "frequentist"], c("detected", "detected"))
  expect_equal(p1$level[p1$method == "bayesian"], c("not_detected", "not_detected"))
  l4 <- p[p$pattern == "L4", ]
  b1 <- l4[l4$curve_id == 1 & l4$method == "bayesian", ]; b2 <- l4[l4$curve_id == 2 & l4$method == "bayesian", ]
  expect_equal(c(b1$basis, b1$level, b1$reason), c("curve", "detected", "curve one"))
  expect_equal(c(b2$basis, b2$level, b2$reason), c("curve", "not_detected", "curve two"))
  # the frequentist curves of that pattern had no curve row: the unit row is copied
  expect_true(all(l4$basis[l4$method == "frequentist"] == "fit group"))
  expect_true(all(is.na(p$needs_missing)))                               # an empty text is stored as missing
})

test_that("the card's evidence labels are on every pattern row", {
  p <- fit_diag_tables(mini_report(), meta_a())$pattern
  cards <- pattern_cards()
  for (id in unique(p$pattern))
    expect_true(all(p$evidence_label[p$pattern == id] == paste(cd_labels(cards[[id]]), collapse = ", ")), info = id)
  expect_false(anyNA(p$evidence_label))
  expect_true(all(grepl("Convention", p$evidence_label)))                # the detectors have thresholds
})

test_that("a unit finding goes to each member curve; an experiment finding to every curve; a named one only to its curves", {
  f <- fit_diag_tables(mini_report(), meta_a())$finding
  u <- f[f$finding == "sampler-divergences", ]
  expect_setequal(paste(u$curve_id, u$method), c("1 bayesian", "2 bayesian")); expect_true(all(u$basis == "fit group"))
  e <- f[f$finding == "scale-mixed", ]
  expect_equal(nrow(e), 4L); expect_true(all(e$basis == "experiment"))
  n <- f[f$finding == "bayes-fails-freq-passes", ]
  expect_equal(paste(n$curve_id, n$method), "2 bayesian"); expect_equal(n$basis, "curve")
  expect_equal(nrow(f), 2 + 4 + 1)
  expect_true(is.na(e$card[1])); expect_equal(u$card[1], "L4")
  # the short message comes from the finding map when the finding is in it
  expect_true("short_message" %in% names(f))
})

test_that("the strategy is expanded like the findings", {
  a <- fit_diag_tables(mini_report(), meta_a())$action
  u <- a[a$action == "do a", ]; e <- a[a$action == "do b", ]
  expect_setequal(paste(u$curve_id, u$method), c("1 bayesian", "2 bayesian")); expect_true(all(u$basis == "fit group"))
  expect_equal(nrow(e), 4L); expect_true(all(e$basis == "experiment")); expect_true(all(e$priority == 0L))
  expect_type(a$priority, "integer")
})

test_that("the run row carries the hash, the versions and the stamps", {
  st <- list(fits_latest_at = .POSIXct(1.7e9 + 5, tz = "UTC"), fits_row_count = 11, settings_latest_at = .POSIXct(1.7e9, tz = "UTC"),
             settings_row_count = 2)
  r <- fit_diag_tables(mini_report(), meta_a(stamps = st, seconds = 3.5, source_job_id = "job1", trigger = "fit"))$run
  expect_equal(nrow(r), 1L)
  h <- hash_a()
  expect_equal(r$input_hash, h$input_hash); expect_equal(r$fit_fingerprint, h$fit_fingerprint)
  expect_equal(r$rule_version, PATTERN_RULE_VERSION); expect_equal(r$engine_version, h$engine_version)
  expect_equal(c(r$fits_row_count, r$settings_row_count), c(11, 2))
  expect_equal(r$fits_latest_at, st$fits_latest_at)
  expect_equal(c(r$seconds, r$source_job_id, r$trigger, r$status, r$project_id), c("3.5", "job1", "fit", "ok", "16"))
  expect_true(is.na(r$error))
  av <- jsonlite::fromJSON(r$available_json)
  expect_true(av$fit); expect_false(av$diag); expect_true(av$patterns_ok)
  # without stamps the four figures are missing, not zero
  r2 <- fit_diag_tables(mini_report(), meta_a())$run
  expect_true(all(is.na(c(r2$fits_row_count, r2$settings_row_count))))
})

test_that("a report that cannot be stored is refused, not stored as 'no findings'", {
  rp <- mini_report(); rp$units <- list()
  expect_error(fit_diag_tables(rp, meta_a()), "no fit units")
  expect_error(fit_diag_tables(rp, meta_a()), class = "fit_diag_no_fits")     # the worker tells this one from a real failure
  e <- tryCatch(fit_diag_tables(mini_report(), list(project_id = 1L)), error = function(e) e)
  expect_false(inherits(e, "fit_diag_no_fits"))                                # other refusals keep the plain error class
  expect_error(fit_diag_tables(mini_report(), list(project_id = 1L)), "lacks")
  rp <- mini_report(); rp$units$f2 <- rp$units$b                          # a curve in two units of one method
  expect_error(fit_diag_tables(rp, meta_a()), "two fit units")
})

test_that("when the pattern engine failed, there are no pattern rows and the run says why", {
  rp <- mini_report(); rp$patterns <- list(ok = FALSE, error = "the engine failed")
  t <- fit_diag_tables(rp, meta_a())
  expect_equal(nrow(t$pattern), 0L); expect_equal(nrow(t$curve), 4L)
  av <- jsonlite::fromJSON(t$run$available_json)
  expect_false(av$patterns_ok); expect_equal(av$patterns_error, "the engine failed")
})

test_that("the shared part is one group row per multiplate group and method, not copied onto the curves", {
  t <- fit_diag_tables(mini_report(), meta_a())
  expect_equal(nrow(t$group), 2L)                                          # one group, two methods
  expect_setequal(t$group$method, c("bayesian", "frequentist"))
  expect_equal(unique(t$group$multiplate_group_id), "00000000-0000-0000-0000-00000000000a")
  expect_equal(t$group$n_curves, c(2L, 2L)); expect_equal(t$group$fit_job_id, c("J", "J"))
  g <- jsonlite::fromJSON(t$group$group_json[1], simplifyVector = FALSE)
  expect_equal(g$tables$population[[1]]$term, "mu"); expect_false("plate_params" %in% names(g$tables))
  expect_equal(unlist(g$plates), c("pa", "pb"))
  # the curve rows carry only the curve's slice
  d <- jsonlite::fromJSON(t$curve$detail_json[1], simplifyVector = FALSE)
  expect_named(d, c("plate", "is_fallback", "flags", "tables"), ignore.order = TRUE)
  expect_false(any(c("group", "plates", "population") %in% names(d)))
  # nothing of curve_lookup is copied: the curve frame has no group id
  expect_false("multiplate_group_id" %in% names(t$curve))
  # the size the design wanted: the group part does not grow with the number of curves
  big <- mini_report(); n <- 40L
  for (k in c("b", "f")) { big$units[[k]]$curve_ids <- as.character(seq_len(n)); big$units[[k]]$plates <- paste0("p", seq_len(n))
    big$units[[k]]$n_plates <- n; big$units[[k]]$tables$plate_params <- data.frame(plate = paste0("p", seq_len(n)), a = seq_len(n) / 100) }
  big$patterns$eval <- big$patterns$eval[0, ]; big$findings <- big$findings[0, ]; big$strategy <- big$strategy[0, ]; big$experiment_curves <- list()
  tb <- fit_diag_tables(big, meta_a())
  expect_equal(nrow(tb$curve), 2L * n); expect_equal(nrow(tb$group), 2L)
  expect_lt(sum(nchar(tb$curve$detail_json)), 2L * n * 400)                 # a few hundred bytes per curve
})

test_that("the group row carries the unit's own pattern results, once per group, and the curve rows are unchanged", {
  rp <- mini_report()
  rp$patterns$eval$evidence_json[rp$patterns$eval$unit == "bayes/G/J" & is.na(rp$patterns$eval$curve_id) & rp$patterns$eval$pattern == "L4"] <-
    '{"n_curves":2,"n_detected":1,"n_indicated":0,"n_not_detected":1,"n_not_assessed":0,"low_end_share_limit":0.25}'
  t <- fit_diag_tables(rp, meta_a())
  gb <- jsonlite::fromJSON(t$group$group_json[t$group$method == "bayesian"], simplifyVector = FALSE)
  gf <- jsonlite::fromJSON(t$group$group_json[t$group$method == "frequentist"], simplifyVector = FALSE)
  expect_named(gb$patterns, c("P1", "L4"))                                  # the unit's own rows only, in pattern order
  expect_equal(gb$patterns$L4$level, "not_detected"); expect_equal(gb$patterns$L4$reason, "r")
  expect_equal(gb$patterns$L4$evidence$n_detected, 1L); expect_equal(gb$patterns$L4$evidence$low_end_share_limit, 0.25)
  expect_equal(gf$patterns$P1$level, "detected")                            # the other method's unit has its own
  expect_null(gb$patterns$L4$curve_id)                                      # no curve grain in the group row
  # a curve-level row of the same pattern is not in the group
  expect_false(any(grepl("curve one", t$group$group_json)))
  # the pattern rows per curve do not change
  expect_equal(nrow(t$group), 2L)
  expect_equal(t$pattern$level[t$pattern$curve_id == 1 & t$pattern$method == "bayesian" & t$pattern$pattern == "L4"], "detected")
  # no pattern results (engine failed): the group row has no patterns key, as before
  rp$patterns <- list(ok = FALSE, error = "x")
  t0 <- fit_diag_tables(rp, meta_a())
  expect_false("patterns" %in% names(jsonlite::fromJSON(t0$group$group_json[1], simplifyVector = FALSE)))
})

test_that("a group fitted in two jobs has one group row per job, and each curve finds its row by its fit_job_id", {
  rp <- mini_report(); rp$units$b2 <- rp$units$b; rp$units$b2$unit <- "bayes/G/J2"; rp$units$b2$job_id <- "J2"
  rp$units$b2$curve_ids <- c("5", "6"); rp$units$b2$plates <- c("pe", "pf"); rp$units$b2$tables$plate_params$plate <- c("pe", "pf")
  rp$patterns$eval <- rp$patterns$eval[0, ]; rp$findings <- rp$findings[0, ]; rp$strategy <- rp$strategy[0, ]; rp$experiment_curves <- list()
  t <- fit_diag_tables(rp, meta_a())
  expect_equal(nrow(t$group), 3L)                                           # bayesian x 2 jobs, frequentist x 1
  gb <- t$group[t$group$method == "bayesian", ]; expect_setequal(gb$fit_job_id, c("J", "J2"))
  expect_equal(unique(gb$multiplate_group_id), "00000000-0000-0000-0000-00000000000a")
  cv <- t$curve[t$curve$method == "bayesian", ]
  expect_true(all(paste(cv$fit_job_id) %in% gb$fit_job_id))                 # every curve's job has its group row
  expect_equal(cv$fit_job_id[cv$curve_id == 5], "J2")
  # the same group, method and job twice is refused
  rp$units$b3 <- rp$units$b2; rp$units$b3$unit <- "bayes/G/J2b"; rp$units$b3$curve_ids <- c("7", "8")
  expect_error(fit_diag_tables(rp, meta_a()), "same multiplate group, method and fit job")
})

test_that("the detail of a curve is its own slice and nothing of the group part", {
  cv <- fit_diag_tables(mini_report(), meta_a())$curve
  d <- lapply(cv$detail_json, jsonlite::fromJSON, simplifyVector = FALSE)
  bayes <- cv$method == "bayesian"
  one <- d[[which(bayes & cv$curve_id == 1)]]; two <- d[[which(bayes & cv$curve_id == 2)]]
  expect_equal(one$plate, "pa"); expect_equal(two$plate, "pb")
  expect_length(one$tables$plate_params, 1L); expect_equal(one$tables$plate_params[[1]]$plate, "pa")
  expect_equal(two$tables$plate_params[[1]]$plate, "pb")
  expect_null(one$group)                                                    # the group part is calib_diag_group, once
})

# ---- Part B: the engine's own report ------------------------------------------------------

test_that("the report of the shared fixture expands to every curve, with 19 patterns each", {
  rp <- fit_diag_report(mk_data(), all_curves = TRUE)
  t <- fit_diag_tables(rp, meta_a())
  expect_equal(nrow(t$curve), 15L)
  expect_false(anyDuplicated(t$curve[c("curve_id", "method")]) > 0)
  expect_setequal(t$curve$curve_id, 1:15)
  expect_equal(nrow(t$pattern), 15 * 19)
  expect_true(all(table(paste(t$pattern$curve_id, t$pattern$method)) == 19L))
  # the unit-level result is the same on every member of a unit; the per-curve ones differ by curve
  p1 <- t$pattern[t$pattern$pattern == "P1", ]
  expect_true(all(p1$basis == "fit group"))
  l4 <- t$pattern[t$pattern$pattern == "L4", ]
  expect_true(all(l4$basis == "curve"))
  # no result is lost: every row of the report appears for each member curve
  ev <- rp$patterns$eval; ue <- ev[is.na(ev$curve_id), ]
  members <- function(unit) rp$units[[unit]]$curve_ids
  for (i in seq_len(nrow(ue))) {
    m <- members(ue$unit[i]); rows <- t$pattern[t$pattern$pattern == ue$pattern[i] & t$pattern$curve_id %in% as.numeric(m), ]
    expect_equal(nrow(rows), length(m), info = paste(ue$unit[i], ue$pattern[i]))
  }
  # a unit finding appears once per member curve
  f <- rp$findings; fu <- f[f$unit != "(experiment)", ]
  expect_equal(nrow(t$finding), sum(vapply(fu$unit, function(k) length(members(k)), 1L)))
  expect_equal(nrow(t$action), sum(vapply(rp$strategy$unit, function(k) length(members(k)), 1L)))
})

test_that("the detail of the failing plate is on that curve only", {
  rp <- fit_diag_report(mk_data(), all_curves = TRUE)
  cv <- fit_diag_tables(rp, meta_a())$curve
  d7 <- jsonlite::fromJSON(cv$detail_json[cv$curve_id == 7], simplifyVector = FALSE)
  d3 <- jsonlite::fromJSON(cv$detail_json[cv$curve_id == 3], simplifyVector = FALSE)
  expect_equal(d7$plate, "P7")
  expect_true("ineligible_plates" %in% unlist(d7$flags) || length(d7$flags) > 0)
  expect_length(d3$flags, 0L)
  expect_equal(length(d7$tables$gate_failures), 1L); expect_equal(length(d3$tables$gate_failures), 0L)
  expect_equal(length(d3$tables$plate_params), 1L)
})

test_that("the expansion is deterministic", {
  rp <- fit_diag_report(mk_data(), all_curves = TRUE)
  expect_identical(fit_diag_tables(rp, meta_a()), fit_diag_tables(rp, meta_a()))
})

test_that("a report with no findings and no strategy gives empty finding and action frames that the contract accepts", {
  rp <- mini_report(); rp$findings <- NULL; rp$strategy <- NULL; rp$experiment_curves <- list()
  t <- fit_diag_tables(rp, meta_a())
  expect_equal(nrow(t$finding), 0L); expect_equal(nrow(t$action), 0L)
  expect_equal(nrow(t$curve), 4L)                                          # every evaluated curve is still stored
  ct <- curveRcore::calib_contract()
  expect_setequal(names(t$finding), setdiff(ct$column[ct$table == "calib_diag_finding"], "run_id"))
  expect_setequal(names(t$action), setdiff(ct$column[ct$table == "calib_diag_action"], "run_id"))
  # findings of the experiment only, no unit findings: still expanded
  rp2 <- mini_report(); rp2$findings <- rp2$findings[rp2$findings$unit == "(experiment)", ]
  expect_equal(nrow(fit_diag_tables(rp2, meta_a())$finding), 4 + 1)
})
