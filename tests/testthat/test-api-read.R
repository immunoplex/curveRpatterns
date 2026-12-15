# =============================================================================
# test-api-read.R -- the public functions that read what an evaluation needs besides the
# fetched frames: fit_diag_settings(), fit_diag_stamps(), fit_diag_rule_info(),
# fit_diag_input_hash(), fit_diag_report() and fit_diag_severity().
# Part A is pure R. Part B needs PostgreSQL (skipped otherwise): a scratch database loaded
# from the curveRcore snapshot, changed with psql, read with the functions.
# =============================================================================

# ---- Part A: no database ------------------------------------------------------------------

# Times are offsets in seconds from a fixed epoch value (no calendar dates in the files of the package).
at <- function(sec) .POSIXct(1.7e9 + sec, tz = "UTC")
ts <- function(sec) sprintf("(timestamptz 'epoch' + %.0f * interval '1 second')", 1.7e9 + sec)

stamps_a <- data.frame(table = c("calib_fit", "calib_standards", "calib_samples"),
                       row_count = c(120, 960, 5400),
                       latest_at = at(c(0, 5, 60)),
                       n_jobs = c(1, 1, 1), stringsAsFactors = FALSE)
settings_a <- data.frame(feature = "IgG", antigen = c("A", "B"), param = "is_log_response",
                         value = c("true", "false"), stringsAsFactors = FALSE)

test_that("the rule information carries the versions and the thresholds hash", {
  r <- fit_diag_rule_info()
  expect_named(r, c("rule_version", "report_version", "engine_version", "thresholds_hash", "hash"))
  expect_identical(r$rule_version, PATTERN_RULE_VERSION)
  expect_identical(r$report_version, FD_REPORT_VERSION)
  expect_identical(r$engine_version, as.character(utils::packageVersion("curveRpatterns")))
  expect_match(r$hash, "^[0-9a-f]{64}$"); expect_match(r$thresholds_hash, "^[0-9a-f]{64}$")
})

test_that("the input hash is the same for the same inputs and changes with each part", {
  h <- fit_diag_input_hash(stamps_a, settings_a)
  expect_named(h, c("fit_fingerprint", "settings_fingerprint", "rule_version", "report_version",
                    "engine_version", "thresholds_hash", "input_hash"))
  expect_match(h$input_hash, "^[0-9a-f]{64}$")
  expect_identical(h$input_hash, fit_diag_input_hash(stamps_a, settings_a)$input_hash)
  # the list from fit_diag_stamps() and its data frame are the same input; row order does not matter
  expect_identical(h$input_hash, fit_diag_input_hash(list(stamps = stamps_a[3:1, ]), settings_a[2:1, ])$input_hash)
  s2 <- stamps_a; s2$latest_at[1] <- s2$latest_at[1] + 1                       # a refit: a newer time
  expect_false(identical(h$input_hash, fit_diag_input_hash(s2, settings_a)$input_hash))
  s3 <- stamps_a; s3$row_count[2] <- 959                                       # rows removed
  expect_false(identical(h$input_hash, fit_diag_input_hash(s3, settings_a)$input_hash))
  s4 <- stamps_a; s4$n_jobs[3] <- 2                                            # a second job
  expect_false(identical(h$input_hash, fit_diag_input_hash(s4, settings_a)$input_hash))
  st2 <- settings_a; st2$value[1] <- "false"
  expect_false(identical(h$input_hash, fit_diag_input_hash(stamps_a, st2)$input_hash))
  expect_false(identical(h$input_hash, fit_diag_input_hash(stamps_a, settings_a[0, ])$input_hash))
  rules <- fit_diag_rule_info(); rules$hash <- strrep("0", 64)
  expect_false(identical(h$input_hash, fit_diag_input_hash(stamps_a, settings_a, rules)$input_hash))
})

test_that("the parts of the hash match the internal fingerprints", {
  h <- fit_diag_input_hash(stamps_a, settings_a)
  expect_identical(h$fit_fingerprint, fits_fingerprint(stamps_a))
  expect_identical(h$settings_fingerprint, settings_fingerprint(settings_a))
  expect_identical(h$rule_version, PATTERN_RULE_VERSION)
})

test_that("fit_diag_severity returns the most serious severity, or ok", {
  expect_identical(fit_diag_severity(list(findings = NULL)), "ok")
  expect_identical(fit_diag_severity(list(findings = data.frame(severity = character()))), "ok")
  expect_identical(fit_diag_severity(list(findings = data.frame(severity = c("info", "warn", "info")))), "warn")
  expect_identical(fit_diag_severity(list(findings = data.frame(severity = c("info", "error", "warn")))), "error")
  expect_identical(fit_diag_severity(list(findings = data.frame(severity = "info"))), "info")
})

test_that("fit_diag_report is the report of the engine, and all_curves adds curve rows without changing a result", {
  d <- mk_data()
  a <- fit_diag_report(d); b <- fit_diag_build(d)
  a$generated <- b$generated <- NULL
  expect_identical(a, b)
  expect_true(a$patterns$ok)
  all <- fit_diag_report(d, all_curves = TRUE)
  ea <- a$patterns$eval; eb <- all$patterns$eval
  expect_gt(nrow(eb), nrow(ea))
  key <- function(e) paste(e$unit, e$curve_id, e$pattern, sep = "|")
  # every row of the default is in all_curves, unchanged
  m <- match(key(ea), key(eb)); expect_false(anyNA(m))
  expect_identical(eb[m, ], ea, ignore_attr = TRUE)
  # the extra rows are curve rows, and they are for the per-curve detectors
  extra <- eb[!key(eb) %in% key(ea), , drop = FALSE]
  expect_true(all(!is.na(extra$curve_id)))
  expect_true(all(c("L4", "L5", "L6", "L8", "L10") %in% extra$pattern))
  # a per-curve detector now has a row for every curve of the experiment
  for (p in c("L4", "L5", "L6", "L8", "L10"))
    expect_setequal(eb$curve_id[eb$pattern == p & !is.na(eb$curve_id)], as.character(1:15))
  # the findings, the strategy and the unit-level pattern rows do not change
  expect_identical(all$findings, a$findings); expect_identical(all$strategy, a$strategy)
  expect_identical(eb[is.na(eb$curve_id), ], ea[is.na(ea$curve_id), ], ignore_attr = TRUE)
  # and the pattern summary counts the same detected and indicated curves
  expect_identical(all$patterns$summary$by_pattern, a$patterns$summary$by_pattern)
})

test_that("the settings and stamps functions are exported, and the declaration covers the stamp columns", {
  ex <- getNamespaceExports("curveRpatterns")
  expect_true(all(c("fit_diag_settings", "fit_diag_stamps", "fit_diag_rule_info", "fit_diag_input_hash",
                    "fit_diag_report", "fit_diag_severity") %in% ex))
  u <- schema_uses()
  expect_true(all(c("job_id", "created_at") %in% u[["madi_results.calib_fit"]]))
  expect_true(all(c("job_id", "created_at") %in% u[["madi_results.calib_standards"]]))
  expect_true(all(c("job_id", "created_at") %in% u[["madi_results.calib_samples"]]))
})

# ---- Part B: a database -------------------------------------------------------------------

# one experiment (P=16, S, E) with two curves, one more experiment next to it
setup_sql <- function() paste(
  "INSERT INTO madi_results.curve_lookup (curve_id, project_id, study_accession, experiment_accession, plateid, plate, nominal_sample_dilution, feature, antigen)",
  "OVERRIDING SYSTEM VALUE VALUES (101, 16, 'S', 'E', 'p1', 'p1', '1', 'IgG', 'A'), (102, 16, 'S', 'E', 'p2', 'p2', '1', 'IgG', 'A'), (201, 16, 'S', 'OTHER', 'p9', 'p9', '1', 'IgG', 'A');",
  "INSERT INTO madi_results.calib_fit (curve_id, method, model_name, is_best, job_id, created_at) VALUES",
  sprintf("(101, 'frequentist', 'logistic4', true, 'J1', %s), (102, 'frequentist', 'logistic4', true, 'J1', %s),", ts(0), ts(0)),
  sprintf("(201, 'frequentist', 'logistic4', true, 'JX', %s);", ts(5e6)),
  "INSERT INTO madi_results.calib_standards (curve_id, method, well, dilution, included, job_id, created_at) VALUES",
  sprintf("(101, 'frequentist', 'A1', 1, true, 'J1', %s), (101, 'frequentist', 'A2', 2, true, 'J1', %s);", ts(5), ts(5)),
  "INSERT INTO madi_results.calib_settings (project_id, study_accession, experiment_accession, feature, antigen, param_name, param_data_type, param_boolean_value, updated_at)",
  sprintf("VALUES (-1, '__none__', '__none__', '__none__', '__none__', 'is_log_response', 'boolean', true, %s),", ts(-3600)),
  sprintf("(16, 'S', 'E', '__none__', '__none__', 'apply_prozone', 'boolean', false, %s),", ts(82800)),
  sprintf("(16, 'S', 'OTHER', '__none__', '__none__', 'apply_prozone', 'boolean', true, %s);", ts(1e7)),
  sep = "\n")

test_that("the stamps count the rows of the experiment's curves and nothing else", {
  skip_if_no_pg()
  db <- pg_snapshot_db("stamps"); con <- pg_con(db)
  expect_equal(pg_psql(db, sql = setup_sql())$status, 0L)
  # a fit-shaping setting of the experiment, and one that belongs to no group (a linearity setting)
  expect_equal(pg_psql(db, sql = paste(
    "INSERT INTO madi_results.calib_settings (project_id, study_accession, experiment_accession, feature, antigen, param_name, param_data_type, updated_at)",
    sprintf("VALUES (16, 'S', 'E', '__none__', '__none__', 'adapt_delta', 'numeric', %s),", ts(90000)),
    sprintf("(16, 'S', 'E', '__none__', '__none__', 'bead_count', 'integer', %s);", ts(95000))))$status, 0L)
  s <- fit_diag_stamps(con, 16L, "S", "E")
  expect_named(s, c("stamps", "fits_latest_at", "fits_row_count", "settings_latest_at", "settings_row_count",
                    "fit_settings_latest_at", "fit_settings_row_count"))
  expect_identical(s$stamps$table, c("calib_fit", "calib_standards", "calib_samples"))
  expect_equal(s$stamps$row_count, c(2, 2, 0))                    # the other experiment's fit is not counted
  expect_equal(s$stamps$n_jobs, c(1, 1, 0))
  expect_equal(s$stamps$latest_at[1:2], at(c(0, 5)))
  expect_true(is.na(s$stamps$latest_at[3]))
  expect_equal(s$fits_row_count, 4)
  expect_equal(s$fits_latest_at, at(5))
  # settings: the system row and the experiment row; the other experiment's row is not counted
  expect_equal(s$settings_row_count, 2)
  expect_equal(s$settings_latest_at, at(82800))
  # a fit-shaping setting has its own stamp; a setting of neither group (bead_count) is in neither
  expect_equal(s$fit_settings_row_count, 1)
  expect_equal(s$fit_settings_latest_at, at(90000))
})

test_that("a refit, a removed row, a settings change and a settings deletion each change a stamp and the hash", {
  skip_if_no_pg()
  db <- pg_snapshot_db("stampchg"); con <- pg_con(db)
  expect_equal(pg_psql(db, sql = setup_sql())$status, 0L)
  base_s <- fit_diag_stamps(con, 16L, "S", "E"); base_set <- fit_diag_settings(con, 16L, "S", "E")
  base_h <- fit_diag_input_hash(base_s, base_set)$input_hash
  change <- function(sql) { expect_equal(pg_psql(db, sql = sql)$status, 0L); list(s = fit_diag_stamps(con, 16L, "S", "E"), set = fit_diag_settings(con, 16L, "S", "E")) }
  # an unchanged read gives the same hash
  expect_identical(fit_diag_input_hash(fit_diag_stamps(con, 16L, "S", "E"), fit_diag_settings(con, 16L, "S", "E"))$input_hash, base_h)
  # a refit: new rows, a new time, a new job
  x <- change(sprintf("INSERT INTO madi_results.calib_fit (curve_id, method, model_name, is_best, job_id, created_at) VALUES (101, 'bayesian', 'logistic4', true, 'J2', %s);", ts(3e6)))
  expect_equal(x$s$stamps$row_count[1], 3); expect_equal(x$s$stamps$n_jobs[1], 2)
  expect_gt(x$s$fits_latest_at, base_s$fits_latest_at)
  h1 <- fit_diag_input_hash(x$s, x$set)$input_hash; expect_false(identical(h1, base_h))
  # a removed row (only the count changes; the latest time stays)
  x2 <- change("DELETE FROM madi_results.calib_standards WHERE well = 'A2';")
  expect_equal(x2$s$stamps$row_count[2], 1)
  expect_equal(x2$s$fits_latest_at, x$s$fits_latest_at)
  h2 <- fit_diag_input_hash(x2$s, x2$set)$input_hash; expect_false(identical(h2, h1))
  # a settings change: the resolved value and the stamp change
  x3 <- change(sprintf("UPDATE madi_results.calib_settings SET param_boolean_value = true, updated_at = %s WHERE project_id = 16 AND experiment_accession = 'E';", ts(8e6)))
  expect_gt(x3$s$settings_latest_at, x2$s$settings_latest_at)
  h3 <- fit_diag_input_hash(x3$s, x3$set)$input_hash; expect_false(identical(h3, h2))
  # a settings deletion: the count changes
  x4 <- change("DELETE FROM madi_results.calib_settings WHERE project_id = 16 AND experiment_accession = 'E';")
  expect_equal(x4$s$settings_row_count, x3$s$settings_row_count - 1)
  h4 <- fit_diag_input_hash(x4$s, x4$set)$input_hash; expect_false(identical(h4, h3))
})

test_that("the resolved settings are one row per feature, antigen and parameter, and the other experiment is not mixed in", {
  skip_if_no_pg()
  db <- pg_snapshot_db("settings"); con <- pg_con(db)
  expect_equal(pg_psql(db, sql = setup_sql())$status, 0L)
  s <- fit_diag_settings(con, 16L, "S", "E")
  expect_named(s, c("feature", "antigen", "param", "value"))
  expect_setequal(s$param, c("is_log_response", "apply_prozone"))
  expect_equal(s$value[s$param == "apply_prozone"], "false")      # the E value, not the OTHER experiment's
  expect_equal(nrow(s), 2L)
  # it is the settings frame of fit_diag_fetch()
  expect_identical(s, suppressMessages(fit_diag_fetch(con, 16L, "S", "E"))$settings)
  # an experiment with no curves in the registry is an error, not "no settings"
  expect_error(fit_diag_settings(con, 16L, "S", "NOPE"), "no curves in the registry")
})

test_that("an unreadable table stops the stamps with an error and is never read as no change", {
  skip_if_no_pg()
  db <- pg_snapshot_db("stampfail"); con <- pg_con(db)
  expect_equal(pg_psql(db, sql = setup_sql())$status, 0L)
  expect_equal(pg_psql(db, sql = "DROP TABLE madi_results.calib_samples;")$status, 0L)
  expect_error(fit_diag_stamps(con, 16L, "S", "E"))
})
