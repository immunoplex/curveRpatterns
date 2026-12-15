# =============================================================================
# test-api-write.R -- the writers (fit_diag_insert_run and the others). They need PostgreSQL
# (skipped otherwise): a scratch database loaded with the curveRcore schema snapshot. Each test
# works inside its own transaction and rolls it back; the writers themselves begin none.
# =============================================================================

seed_sql <- function() paste(
  "INSERT INTO madi_results.curve_lookup (curve_id, project_id, study_accession, experiment_accession, plateid, plate, nominal_sample_dilution, feature, antigen)",
  "OVERRIDING SYSTEM VALUE VALUES (1, 16, 'S', 'E', 'pa', 'pa', '1', 'IgG', 'A'), (2, 16, 'S', 'E', 'pb', 'pb', '1', 'IgG', 'A');")

wdb <- function(label, envir = parent.frame()) {
  skip_if_no_pg()
  db <- pg_snapshot_db(label, envir = envir)
  expect_equal(pg_psql(db, sql = seed_sql())$status, 0L)
  db
}
q1 <- function(con, sql, ...) if (...length()) DBI::dbGetQuery(con, sql, params = list(...)) else DBI::dbGetQuery(con, sql)
n_rows <- function(con, tb, where = "true") q1(con, sprintf("SELECT count(*)::int AS n FROM madi_results.%s WHERE %s", tb, where))$n
new_tables <- function() fit_diag_tables(mini_report(), meta_a())

test_that("insert writes the header and the four tables, not current, keyed by curve and method", {
  db <- wdb("ins"); con <- pg_con(db)
  DBI::dbBegin(con)
  t <- new_tables()
  id <- fit_diag_insert_run(con, t)
  r <- q1(con, "SELECT * FROM madi_results.calib_diag_run WHERE run_id = $1", id)
  expect_equal(nrow(r), 1L); expect_false(r$is_current); expect_equal(r$status, "ok"); expect_equal(r$n_curves, 4L)
  expect_equal(n_rows(con, "calib_diag_curve", paste("run_id =", id)), nrow(t$curve))
  expect_equal(n_rows(con, "calib_diag_group", paste("run_id =", id)), nrow(t$group))          # once per group and method
  expect_equal(n_rows(con, "calib_diag_pattern", paste("run_id =", id)), nrow(t$pattern))
  expect_equal(n_rows(con, "calib_diag_finding", paste("run_id =", id)), nrow(t$finding))
  expect_equal(n_rows(con, "calib_diag_action", paste("run_id =", id)), nrow(t$action))
  cv <- q1(con, "SELECT curve_id, method, basis_group_size, detail_json::text AS d FROM madi_results.calib_diag_curve WHERE run_id = $1", id)
  expect_setequal(paste(cv$curve_id, cv$method), c("1 bayesian", "2 bayesian", "1 frequentist", "2 frequentist"))
  expect_true(all(vapply(cv$d, jsonlite::validate, TRUE)))
  pt <- q1(con, "SELECT basis, evidence_label FROM madi_results.calib_diag_pattern WHERE run_id = $1", id)
  expect_true(all(pt$basis %in% c("curve", "fit group"))); expect_false(anyNA(pt$evidence_label))
})

test_that("a curve_id that is not in curve_lookup is refused by the database", {
  db <- wdb("fk"); con <- pg_con(db)
  DBI::dbBegin(con)
  t <- new_tables(); t$curve$curve_id[1] <- 999
  t$pattern$curve_id[t$pattern$curve_id == 1] <- 999; t$finding$curve_id[t$finding$curve_id == 1] <- 999
  t$action$curve_id[t$action$curve_id == 1] <- 999
  expect_error(fit_diag_insert_run(con, t), "curve_lookup|foreign key|violates")
})

test_that("a failed run has no rows to write here, and a failure is recorded without disturbing the current run", {
  db <- wdb("fail"); con <- pg_con(db)
  DBI::dbBegin(con)
  good <- fit_diag_insert_run(con, new_tables()); fit_diag_promote_run(con, good)
  t <- new_tables(); t$run$status <- "failed"
  expect_error(fit_diag_insert_run(con, t), "status ok")
  bad <- fit_diag_record_failure(con, 16L, "S", "E", "the engine failed", list(hash = hash_a(), seconds = 1.5))
  r <- q1(con, "SELECT status, error, is_current FROM madi_results.calib_diag_run WHERE run_id = $1", bad)
  expect_equal(c(r$status, r$error, r$is_current), c("failed", "the engine failed", "FALSE"))
  expect_equal(fit_diag_current_run(con, 16L, "S", "E")$run_id, good)
  expect_error(fit_diag_promote_run(con, bad), "failed")
  expect_equal(n_rows(con, "calib_diag_curve", paste("run_id =", bad)), 0L)
})

test_that("promote clears the earlier current run, and the database refuses two current runs", {
  db <- wdb("prom"); con <- pg_con(db)
  DBI::dbBegin(con)
  expect_equal(nrow(fit_diag_current_run(con, 16L, "S", "E")), 0L)
  a <- fit_diag_insert_run(con, new_tables()); fit_diag_promote_run(con, a)
  b <- fit_diag_insert_run(con, new_tables()); fit_diag_promote_run(con, b)
  expect_equal(fit_diag_current_run(con, 16L, "S", "E")$run_id, b)
  expect_equal(n_rows(con, "calib_diag_run", "is_current"), 1L)
  expect_error(fit_diag_promote_run(con, 0L), "no run")
  DBI::dbExecute(con, "SAVEPOINT s")
  expect_error(DBI::dbExecute(con, "UPDATE madi_results.calib_diag_run SET is_current = true WHERE run_id = $1", params = list(a)))
  DBI::dbExecute(con, "ROLLBACK TO SAVEPOINT s")
})

test_that("prune keeps only the current run by default, and removes its group rows too", {
  db <- wdb("prune1"); con <- pg_con(db)
  DBI::dbBegin(con)
  a <- fit_diag_insert_run(con, new_tables()); fit_diag_promote_run(con, a)
  b <- fit_diag_insert_run(con, new_tables()); fit_diag_promote_run(con, b)
  expect_equal(fit_diag_prune(con, 16L, "S", "E"), 1L)                      # keep = 1: only the current run keeps its rows
  for (tb in c("calib_diag_curve", "calib_diag_group", "calib_diag_pattern", "calib_diag_finding"))
    expect_equal(n_rows(con, tb, paste("run_id =", a)), 0L, info = tb)
  expect_gt(n_rows(con, "calib_diag_curve", paste("run_id =", b)), 0L); expect_gt(n_rows(con, "calib_diag_group", paste("run_id =", b)), 0L)
  expect_true(q1(con, "SELECT details_pruned FROM madi_results.calib_diag_run WHERE run_id = $1", a)$details_pruned)
  expect_equal(fit_diag_current_run(con, 16L, "S", "E")$run_id, b)
})

test_that("prune with keep = 2 keeps the detail rows of the latest two runs and of the current one", {
  db <- wdb("prune"); con <- pg_con(db)
  DBI::dbBegin(con)
  ids <- vapply(1:4, function(i) fit_diag_insert_run(con, new_tables()), 1)
  fit_diag_promote_run(con, ids[1])                       # the oldest is current: it must be kept
  expect_equal(fit_diag_prune(con, 16L, "S", "E", keep = 2L), 1L)   # only run 2 is beyond the latest two and not current
  has <- function(i) n_rows(con, "calib_diag_curve", paste("run_id =", ids[i]))
  expect_equal(c(has(1), has(2), has(3), has(4)) > 0, c(TRUE, FALSE, TRUE, TRUE))
  expect_equal(q1(con, "SELECT details_pruned FROM madi_results.calib_diag_run WHERE run_id = $1", ids[2])$details_pruned, TRUE)
  expect_equal(n_rows(con, "calib_diag_pattern", paste("run_id =", ids[2])), 0L)   # cascade
  expect_equal(fit_diag_prune(con, 16L, "S", "E", keep = 2L), 0L)   # idempotent
  expect_error(fit_diag_prune(con, 16L, "S", "E", keep = 0), "keep")
})

test_that("the lock is held until the transaction ends and is taken per experiment", {
  db <- wdb("lock"); a <- pg_con(db); b <- pg_con(db)
  DBI::dbBegin(a); fit_diag_lock(a, 16L, "S", "E")
  try_lock <- function(exp) q1(b, "SELECT pg_try_advisory_xact_lock(hashtextextended($1, 0)) AS ok", .diag_lock_key(16L, "S", exp))$ok
  DBI::dbBegin(b)
  expect_false(try_lock("E"))        # the same experiment: held by a
  expect_true(try_lock("OTHER"))     # another experiment: free
  DBI::dbRollback(b)
  DBI::dbCommit(a)
  DBI::dbBegin(b); expect_true(try_lock("E")); DBI::dbRollback(b)
})

test_that("publishing the card library is idempotent, and a changed card under the same rule version is an error", {
  db <- wdb("lib"); con <- pg_con(db)
  DBI::dbBegin(con)
  expect_equal(fit_diag_publish_rules(con), "published")
  rv <- fit_diag_rule_info()$rule_version
  expect_equal(n_rows(con, "calib_diag_rules"), 1L)
  expect_equal(n_rows(con, "calib_diag_card"), 19L)
  expect_gt(n_rows(con, "calib_diag_topic"), 0L)
  # the library carries the two settings lists, so a reader can compare without this package
  th <- jsonlite::fromJSON(q1(con, "SELECT thresholds_json::text AS j FROM madi_results.calib_diag_rules")$j, simplifyVector = TRUE)
  expect_setequal(th$settings$evaluation, FD_SETTINGS_EVAL); expect_setequal(th$settings$fit, FD_SETTINGS_FIT)
  expect_equal(fit_diag_publish_rules(con), "unchanged")
  expect_equal(n_rows(con, "calib_diag_card"), 19L)
  DBI::dbExecute(con, "UPDATE madi_results.calib_diag_card SET title = title || ' (edited)' WHERE card_id = (SELECT min(card_id) FROM madi_results.calib_diag_card)")
  expect_error(fit_diag_publish_rules(con), "different content")
})

# Two workers that both find the card library missing. Before the fix the second one inserted it too
# and failed on the primary key of calib_diag_rules. The second worker is a separate R process, so that
# it can wait on the database while this process holds the first writer's transaction open.
test_that("a new package release with the same rules finds the library unchanged; an edited rule still stops", {
  db <- wdb("engver"); con <- pg_con(db)
  DBI::dbBegin(con)
  expect_equal(fit_diag_publish_rules(con), "published")
  # the library was published by an older release of the package
  DBI::dbExecute(con, "UPDATE madi_results.calib_diag_rules SET engine_version = '0.0.1'")
  expect_equal(fit_diag_publish_rules(con), "unchanged")                      # was an error before this fix
  expect_equal(q1(con, "SELECT engine_version FROM madi_results.calib_diag_rules")$engine_version, "0.0.1")   # not rewritten
  DBI::dbExecute(con, "UPDATE madi_results.calib_diag_rules SET report_version = 'other'")
  expect_error(fit_diag_publish_rules(con), "different content")             # a real difference is still refused
})

test_that("two workers publishing the card library at once: the second waits and finds it unchanged", {
  db <- wdb("race"); a <- pg_con(db)
  skip_if_not(nzchar(Sys.which("Rscript")) || file.exists(file.path(R.home("bin"), "Rscript")), "Rscript not found")
  rscript <- file.path(R.home("bin"), "Rscript")
  tmp <- withr::local_tempdir(); ready <- file.path(tmp, "ready"); out <- file.path(tmp, "out")
  script <- file.path(tmp, "worker_b.R")
  writeLines(c(
    "args <- commandArgs(TRUE); db <- args[1]; ready <- args[2]; out <- args[3]; pkg <- args[4]",
    "if (nzchar(pkg) && requireNamespace('pkgload', quietly = TRUE)) pkgload::load_all(pkg, quiet = TRUE) else library(curveRpatterns)",
    "con <- DBI::dbConnect(RPostgres::Postgres(), dbname = db)",
    "DBI::dbBegin(con); writeLines('ready', ready)",
    "res <- tryCatch({ r <- fit_diag_publish_rules(con); DBI::dbCommit(con); r }, error = function(e) paste('error:', conditionMessage(e)))",
    "writeLines(res, out)"), script)
  pkg <- normalizePath(testthat::test_path("..", ".."), mustWork = FALSE)
  pkg <- if (file.exists(file.path(pkg, "DESCRIPTION")) && file.exists(file.path(pkg, "R", "api_write.R"))) pkg else ""

  DBI::dbBegin(a)
  expect_equal(fit_diag_publish_rules(a), "published")        # worker A holds its transaction open
  system2(rscript, c("--vanilla", shQuote(script), db, shQuote(ready), shQuote(out), shQuote(pkg)),
          stdout = FALSE, stderr = FALSE, wait = FALSE)       # worker B starts and publishes
  for (i in 1:120) { if (file.exists(ready)) break; Sys.sleep(0.5) }
  expect_true(file.exists(ready))
  Sys.sleep(2)
  expect_false(file.exists(out))                              # B is waiting for A, not finished
  DBI::dbCommit(a)                                            # A commits
  for (i in 1:120) { if (file.exists(out)) break; Sys.sleep(0.5) }
  expect_true(file.exists(out))
  expect_equal(readLines(out), "unchanged")                   # B found the library; no duplicate key
  expect_equal(n_rows(a, "calib_diag_rules"), 1L)
  expect_equal(n_rows(a, "calib_diag_card"), 19L)
})

test_that("once the card library is published, publishing takes no lock, so workers do not wait for each other", {
  db <- wdb("nolock"); a <- pg_con(db); b <- pg_con(db)
  DBI::dbBegin(a); fit_diag_publish_rules(a); DBI::dbCommit(a)
  DBI::dbBegin(a); expect_equal(fit_diag_publish_rules(a), "unchanged")    # a's transaction stays open
  DBI::dbBegin(b)
  free <- q1(b, "SELECT pg_try_advisory_xact_lock(hashtextextended($1, 0)) AS ok", .rules_lock_key())$ok
  expect_true(free)
  DBI::dbRollback(b); DBI::dbRollback(a)
})

test_that("fit_diag_curve_status reads available, not_evaluated and no_fit per curve and method, and writes nothing", {
  db <- wdb("status"); con <- pg_con(db)
  expect_equal(pg_psql(db, sql = paste(
    "INSERT INTO madi_results.curve_lookup (curve_id, project_id, study_accession, experiment_accession, plateid, plate, nominal_sample_dilution, feature, antigen)",
    "OVERRIDING SYSTEM VALUE VALUES (3, 16, 'S', 'E', 'pc', 'pc', '1', 'IgG', 'A');",
    "INSERT INTO madi_results.calib_fit (curve_id, method, model_name) VALUES",
    "(1, 'bayesian', 'logistic4'), (1, 'frequentist', 'logistic4'), (2, 'bayesian', 'logistic4'), (2, 'frequentist', 'logistic4');"))$status, 0L)
  st <- function() fit_diag_curve_status(con, c(3, 1, 2))
  key <- function(x) setNames(x$status, paste(x$curve_id, x$method))
  n0 <- n_rows(con, "calib_diag_run")

  r <- st()
  expect_named(r, c("curve_id", "method", "status")); expect_equal(nrow(r), 6L)        # two rows per curve: the diagnostic grain
  expect_equal(r$curve_id, c(1, 1, 2, 2, 3, 3)); expect_equal(r$method, rep(c("bayesian", "frequentist"), 3))
  expect_equal(unname(key(r)), c(rep("not_evaluated", 4), "no_fit", "no_fit"))         # curve 3 has no fit by either method

  DBI::dbBegin(con)
  id <- fit_diag_insert_run(con, new_tables())                                         # written, not current
  expect_equal(unname(key(st())), c(rep("not_evaluated", 4), "no_fit", "no_fit"))      # a run that is not current does not count
  fit_diag_promote_run(con, id)
  DBI::dbCommit(con)
  expect_equal(unname(key(st())), c(rep("available", 4), "no_fit", "no_fit"))
  expect_equal(n_rows(con, "calib_diag_run"), n0 + 1L)                                 # reading added no row
  expect_equal(n_rows(con, "calib_diag_curve", "curve_id = 3"), 0L)                    # and no placeholder for the curve without a fit

  DBI::dbExecute(con, "DELETE FROM madi_results.calib_fit WHERE curve_id = 2 AND method = 'frequentist'")
  expect_equal(key(st())[["2 frequentist"]], "available")                              # the stored row is still there; staleness is the stamps' job

  expect_equal(nrow(fit_diag_curve_status(con, numeric())), 0L)
  expect_error(fit_diag_curve_status(con, c(1, 99)), "not in curve_lookup: 99")
  expect_error(fit_diag_curve_status(con, c(1.5)), "whole numbers")
  expect_error(fit_diag_curve_status(con, NA_real_), "whole numbers")
})

test_that("the worker sequence: skip an identical input, run again after a refit", {
  db <- wdb("seq"); con <- pg_con(db)
  step <- function(h, force = FALSE) {      # what the worker does, in the order of the design note
    DBI::dbBegin(con); on.exit(DBI::dbCommit(con))
    fit_diag_lock(con, 16L, "S", "E")
    cur <- fit_diag_current_run(con, 16L, "S", "E")
    if (!force && nrow(cur) && identical(cur$input_hash, h$input_hash)) return("skipped")
    t <- fit_diag_tables(mini_report(), meta_a(hash = h))
    fit_diag_promote_run(con, fit_diag_insert_run(con, t)); fit_diag_prune(con, 16L, "S", "E")
    "written"
  }
  h1 <- hash_a()
  h2 <- fit_diag_input_hash(data.frame(table = "calib_fit", row_count = 4, latest_at = .POSIXct(1.7e9 + 60, tz = "UTC"), n_jobs = 2),
                            data.frame(feature = "IgG", antigen = "A", param = "is_log_response", value = "true"))
  expect_equal(step(h1), "written"); expect_equal(step(h1), "skipped"); expect_equal(step(h1, force = TRUE), "written")
  expect_equal(step(h2), "written")
  expect_equal(n_rows(con, "calib_diag_run", "is_current"), 1L)
  expect_equal(fit_diag_current_run(con, 16L, "S", "E")$input_hash, h2$input_hash)
})
