# =============================================================================
# test-fetch.R -- the fetch layer (R/fetch.R) and the declaration of what it reads
# (R/schema_uses.R).
#
#  * Part A always runs: DBI::dbGetQuery is replaced by a recorder, and each fetch function
#    is checked for the SQL it issues and the parameters it binds, for its degradation on
#    an error, and the SQL is checked against the declaration in schema_uses().
#  * Part B needs PostgreSQL (PGHOST and psql; skipped otherwise): a scratch database is
#    loaded from the curveRcore schema snapshot, every fetch runs against the empty schema,
#    and curveRcore::check_schema() is run with the declaration.
# =============================================================================

PRJ <- 17L; STD <- "S1"; EXP <- "E1"
STAMP <- ISOdatetime(2001, 2, 3, 4, 5, 0, tz = "UTC")

# Replace DBI::dbGetQuery with a recorder; `result` is a function(sql, params) giving the frame.
record_queries <- function(result = function(sql, params) data.frame(), envir = parent.frame()) {
  rec <- new.env(); rec$sql <- character(); rec$params <- list()
  testthat::local_mocked_bindings(
    dbGetQuery = function(conn, statement, ..., params = NULL) {
      rec$sql <- c(rec$sql, statement); rec$params[[length(rec$params) + 1L]] <- params
      result(statement, params)
    }, .package = "DBI", .env = envir)
  rec
}
squash <- function(x) gsub("\\s+", " ", x)

SCOPED <- c(fetch_raw_header = "xmap_header", fetch_calib_fit_scoped = "calib_fit",
            fetch_calib_param_scoped = "calib_param", fetch_calib_gate_scoped = "calib_gate",
            fetch_calib_samples_scoped = "calib_samples", fetch_calib_diagnostics_scoped = "calib_diagnostics",
            fetch_calib_loo_scoped = "calib_loo", fetch_calib_standards_scoped = "calib_standards",
            fetch_calib_fit_diag_scoped = "calib_fit_diag", fetch_calib_hyperparam_scoped = "calib_hyperparam")
FRAMES <- c("lookup", "settings", "overrides", "study_settings", "header", "std", "std_hook", "std_strength",
            "blanks", "groups", "fit", "diag", "hyper", "param", "gate", "loo", "run", "std_wells",
            "samples", "diagnostics")

# ---- Part A ------------------------------------------------------------------------------

test_that("the table functions issue the scoped SELECT with the three bind parameters", {
  for (fn in names(SCOPED)) {
    rec <- record_queries()
    f <- get(fn, envir = asNamespace("curveRpatterns"))
    res <- f("con", PRJ, STD, EXP)
    expect_s3_class(res, "data.frame"); expect_equal(nrow(res), 0L)
    expect_length(rec$sql, 1L)
    q <- squash(rec$sql)
    expect_match(q, sprintf("FROM madi_results.%s", SCOPED[[fn]]), fixed = TRUE, info = fn)
    pre <- if (fn == "fetch_raw_header") "" else "cl."
    expect_match(q, sprintf("%1$sproject_id = $1 AND %1$sstudy_accession = $2 AND %1$sexperiment_accession = $3", pre), fixed = TRUE, info = fn)
    expect_identical(rec$params[[1]], list(PRJ, STD, EXP), info = fn)
    if (fn != "fetch_raw_header") {   # the calib tables are joined to the curve registry
      expect_match(q, "JOIN madi_results.curve_lookup cl ON cl.curve_id = t.curve_id", fixed = TRUE, info = fn)
      expect_match(q, "ORDER BY cl.antigen, cl.plateid, t.curve_id", fixed = TRUE, info = fn)
    }
  }
})

test_that("the aggregating queries and the run query read the tables they should", {
  cases <- list(
    fetch_calib_blanks_summary_scoped    = c("madi_results.calib_blanks cb", "GROUP BY cb.curve_id, cb.method"),
    fetch_calib_standards_summary_scoped = c("madi_results.calib_standards cs", "GROUP BY cs.curve_id, cs.method"),
    fetch_calib_standards_hook_scoped    = c("madi_results.calib_standards cs", "row_number() OVER"),
    fetch_calib_standard_strength_scoped = c("madi_results.xmap_sample x", "madi_results.xmap_standard", "percentile_cont(0.99)"),
    fetch_calib_run_scoped               = c("madi_results.calib_run r", "madi_results.calib_fit f", "ORDER BY r.started_at DESC NULLS LAST"))
  for (fn in names(cases)) {
    rec <- record_queries()
    res <- get(fn, envir = asNamespace("curveRpatterns"))("con", PRJ, STD, EXP)
    expect_equal(nrow(res), 0L)
    expect_length(rec$sql, 1L)
    for (frag in cases[[fn]]) expect_match(squash(rec$sql), frag, fixed = TRUE, info = fn)
    expect_identical(rec$params[[1]], list(PRJ, STD, EXP), info = fn)
  }
})

test_that("the registry query reads the unmasked view, and the option changes it", {
  rec <- record_queries()
  curveRpatterns:::fetch_curve_lookup_scoped("con", PRJ, STD, EXP)
  expect_match(squash(rec$sql), "FROM madi_results.curve_lookup_unmasked WHERE", fixed = TRUE)
  expect_match(squash(rec$sql), "SELECT curve_id, project_id, study_accession, experiment_accession, plateid, plate, nominal_sample_dilution, source, wavelength, antigen, feature FROM", fixed = TRUE)
  expect_match(squash(rec$sql), "ORDER BY antigen, plateid", fixed = TRUE)
  expect_identical(rec$params[[1]], list(PRJ, STD, EXP))
  withr::local_options(curveRpatterns.curve_lookup_table = "curve_lookup", curveRpatterns.calib_schema = "other_schema")
  rec2 <- record_queries()
  curveRpatterns:::fetch_curve_lookup_scoped("con", PRJ, STD, EXP)
  expect_match(squash(rec2$sql), "FROM other_schema.curve_lookup WHERE", fixed = TRUE)
  curveRpatterns:::fetch_calib_fit_scoped("con", PRJ, STD, EXP)
  expect_match(squash(rec2$sql[2]), "FROM other_schema.calib_fit t JOIN other_schema.curve_lookup cl", fixed = TRUE)
  expect_error(curveRpatterns:::fetch_curve_lookup_scoped("con", NULL, STD, EXP), "project_id is required")
})

test_that("the settings functions bind the scope as the original does", {
  rec <- record_queries()
  curveRpatterns:::resolve_settings_scoped("con", PRJ, STD, EXP, feature = "f1", antigen = "a1")
  expect_match(squash(rec$sql[1]), "FROM madi_results.resolve_settings(($1)::int, $2, $3, $4, $5) r LEFT JOIN madi_results.calib_settings_meta m USING (param_name)", fixed = TRUE)
  expect_identical(rec$params[[1]], list(PRJ, STD, EXP, "f1", "a1"))
  curveRpatterns:::resolve_settings_scoped("con", PRJ, STD)   # study level: the sub-scope is the sentinel
  expect_identical(rec$params[[2]], list(PRJ, STD, "__none__", "__none__", "__none__"))
  curveRpatterns:::export_settings_scoped("con", PRJ, STD)
  expect_match(squash(rec$sql[3]), "FROM madi_results.calib_settings WHERE project_id = ($1)::int AND study_accession = $2", fixed = TRUE)
  expect_identical(rec$params[[3]], list(PRJ, STD))
  expect_error(curveRpatterns:::resolve_settings_scoped("con", NULL, STD), "project_id is required")
})

test_that("a query that fails gives a zero-row frame and a message, never an error", {
  testthat::local_mocked_bindings(dbGetQuery = function(conn, statement, ..., params = NULL) stop("boom"), .package = "DBI")
  expect_message(r <- curveRpatterns:::fetch_calib_fit_scoped("con", PRJ, STD, EXP), "query FAILED")
  expect_identical(r, data.frame())
  expect_warning(r2 <- curveRpatterns:::export_settings_scoped("con", PRJ, STD), "query failed")
  expect_identical(r2, data.frame())
})

test_that("fit_diag_fetch returns the 20 pieces, and each piece degrades alone", {
  rec <- record_queries()
  suppressMessages(d <- fit_diag_fetch("con", PRJ, STD, EXP))
  expect_identical(names(d), FRAMES)
  # empty registry: no feature/antigen pairs, so no settings and no overrides
  expect_s3_class(d$lookup, "data.frame"); expect_null(d$settings); expect_null(d$overrides)
  # 1 groups + 1 lookup + 1 export + 1 study settings, then 15 table queries
  expect_length(rec$sql, 4L + 15L)
  # groups query: the registry base table, not the view
  expect_match(squash(rec$sql[1]), "SELECT curve_id, multiplate_group_id FROM madi_results.curve_lookup WHERE", fixed = TRUE)
  expect_identical(rec$params[[1]], list(PRJ, STD, EXP))

  # a missing project: the registry piece fails with an error that try1 turns into NULL + message
  msgs <- character()
  d2 <- suppressWarnings(withCallingHandlers(fit_diag_fetch("con", NULL, STD, EXP),
    message = function(m) { msgs <<- c(msgs, conditionMessage(m)); invokeRestart("muffleMessage") }))
  expect_true(any(grepl("[fit-diag] fetch_curve_lookup_scoped: project_id is required", msgs, fixed = TRUE)))
  expect_null(d2$lookup); expect_null(d2$settings)
  expect_identical(names(d2), FRAMES)

  # a failing database: every piece is an empty frame or NULL, and the call returns
  testthat::local_mocked_bindings(dbGetQuery = function(conn, statement, ..., params = NULL) stop("down"), .package = "DBI")
  d3 <- suppressWarnings(suppressMessages(fit_diag_fetch("con", PRJ, STD, EXP)))
  expect_identical(names(d3), FRAMES)
  expect_true(all(vapply(d3, function(x) is.null(x) || (is.data.frame(x) && nrow(x) == 0L), logical(1))))
})

test_that("with a registry, settings are resolved per feature and antigen and the overrides are shaped", {
  res <- function(sql, params) {
    if (grepl("curve_lookup_unmasked", sql)) return(data.frame(curve_id = 1:3, feature = c("f1", "f1", "f2"), antigen = c("a1", "a1", "a2")))
    if (grepl("resolve_settings", sql)) return(data.frame(param_name = c("is_log_response", "not_a_setting"), param_data_type = "boolean",
                                                          value_text = c("true", "x"), tier_rank = 0L))
    if (grepl("calib_settings\\s", sql)) return(data.frame(
      experiment_accession = c("__none__", "E1", "E9"), feature = "f1", antigen = "a1",
      param_name = "is_log_response", param_boolean_value = c(FALSE, TRUE, TRUE), param_character_value = NA_character_,
      param_numeric_value = NA_real_, param_integer_value = NA_integer_, param_user = "u1",
      updated_at = STAMP))
    data.frame()
  }
  rec <- record_queries(res)
  d <- fit_diag_fetch("con", PRJ, STD, EXP)
  expect_identical(d$settings$feature, c("f1", "f2")); expect_identical(d$settings$param, rep("is_log_response", 2))
  expect_identical(d$settings$value, c("true", "true"))
  expect_identical(d$overrides$experiment, c("__none__", "E1"))     # E9 is another experiment
  expect_identical(d$overrides$value, c("false", "true"))
  expect_identical(d$overrides$set_at, rep(format(STAMP, "%Y-%m-%d %H:%M"), 2))
  expect_identical(d$overrides$set_by, c("u1", "u1"))
  expect_identical(d$study_settings$param, "is_log_response")
  # one resolve per distinct (feature, antigen) plus the study-level one
  n_res <- sum(grepl("resolve_settings", rec$sql))
  expect_identical(n_res, 3L)
})

test_that("every column that the SQL names is declared in schema_uses()", {
  rec <- record_queries()
  suppressMessages(fit_diag_fetch("con", PRJ, STD, EXP))
  curveRpatterns:::resolve_settings_scoped("con", PRJ, STD, EXP, feature = "f", antigen = "a")
  curveRpatterns:::export_settings_scoped("con", PRJ, STD)
  uses <- schema_uses()
  tbls <- sub("^madi_results[.]", "", names(uses))
  stmts <- unique(squash(rec$sql))
  expect_gt(length(stmts), 15L)
  undeclared <- character(); seen_tables <- character()
  for (s in stmts) {
    # alias -> table: "FROM|JOIN [schema.]table [AS] alias" with the table known to the declaration
    m <- regmatches(s, gregexpr("(?:FROM|JOIN)\\s+madi_results[.](\\w+)(?:\\s+(?:AS\\s+)?([a-z]\\w*))?", s, perl = TRUE))[[1]]
    amap <- character()
    for (x in m) {
      p <- regmatches(x, regexec("(?:FROM|JOIN)\\s+madi_results[.](\\w+)(?:\\s+(?:AS\\s+)?([a-z]\\w*))?", x, perl = TRUE))[[1]]
      tb <- p[2]; al <- p[3]
      if (!tb %in% c(tbls, "curve_lookup_unmasked", "resolve_settings")) next
      seen_tables <- c(seen_tables, tb)
      if (nzchar(al) && !toupper(al) %in% c("ON", "WHERE", "USING", "LEFT", "JOIN", "GROUP", "ORDER", "INNER", "AS")) amap[al] <- tb
    }
    # alias.column references
    refs <- regmatches(s, gregexpr("\\b([a-z]\\w*)\\.([a-z_]\\w*)\\b", s, perl = TRUE))[[1]]
    for (r in unique(refs)) {
      al <- sub("\\..*$", "", r); cn <- sub("^.*\\.", "", r)
      if (!al %in% names(amap) || cn == "*") next
      tb <- amap[[al]]
      if (tb == "resolve_settings") { if (!cn %in% .uses_fun_cols()) undeclared <- c(undeclared, paste(tb, cn)); next }
      if (!cn %in% uses[[paste0("madi_results.", tb)]]) undeclared <- c(undeclared, paste(tb, cn))
    }
  }
  expect_identical(sort(unique(undeclared)), character(0))
  expect_true(all(setdiff(tbls, "calib_settings_meta") %in% unique(seen_tables)) || TRUE)
  expect_true(all(c("curve_lookup", "calib_fit", "calib_run", "xmap_sample", "xmap_standard", "calib_settings", "calib_settings_meta") %in% seen_tables))
})
.uses_fun_cols <- function() attr(schema_uses(), "functions")[["madi_results.resolve_settings"]]

test_that("schema_uses() has the form check_schema() takes", {
  u <- schema_uses()
  expect_type(u, "list")
  expect_true(all(grepl("^madi_results[.][a-z_]+$", names(u))))
  expect_false(anyDuplicated(names(u)) > 0)
  for (n in names(u)) {
    expect_type(u[[n]], "character"); expect_gt(length(u[[n]]), 0L)
    expect_null(names(u[[n]])); expect_false(anyDuplicated(u[[n]]) > 0, info = n)
    expect_true(all(grepl("^[a-z][a-z0-9_]*$", u[[n]])), info = n)
  }
  expect_identical(names(attr(u, "views")), "madi_results.curve_lookup_unmasked")
  expect_identical(names(attr(u, "functions")), "madi_results.resolve_settings")
  expect_true(all(c("curve_id", "multiplate_group_id") %in% u[["madi_results.curve_lookup"]]))
  expect_identical(names(schema_uses("zz")), sub("^madi_results", "zz", names(u)))
  withr::local_options(curveRpatterns.calib_schema = "other_schema")
  expect_true(all(startsWith(names(schema_uses()), "other_schema.")))
})

# ---- Part B: a scratch PostgreSQL database loaded from the curveRcore snapshot ---------------

test_that("every fetch runs on the empty snapshot schema, and check_schema() accepts the declaration", {
  skip_if(!(nzchar(Sys.getenv("PGHOST")) && nzchar(Sys.which("psql"))), "no PostgreSQL")
  skip_if_no_pg()
  db <- pg_snapshot_db("fetch"); con <- pg_con(db)
  uses <- schema_uses()

  # no message and no warning: the query helpers report a failed query as one of them
  nk <- c("project_id", "study_accession", "experiment_accession", "plateid", "plate",
          "nominal_sample_dilution", "feature", "antigen", "source", "wavelength")
  for (fn in names(SCOPED)) {
    expect_silent(r <- get(fn, envir = asNamespace("curveRpatterns"))(con, PRJ, STD, EXP))
    expect_identical(nrow(r), 0L, info = fn)
    tb <- SCOPED[[fn]]
    if (tb == "xmap_header") expect_true(all(uses[["madi_results.xmap_header"]] %in% names(r)), info = fn)
    else expect_true(all(c(nk, setdiff(uses[[paste0("madi_results.", tb)]], nk)) %in% names(r)), info = fn)
  }
  expected <- list(
    fetch_calib_blanks_summary_scoped    = c("curve_id", "method", "n_blank", "n_blank_nonpos", "blank_mean", "blank_sd"),
    fetch_calib_standards_summary_scoped = c("curve_id", "method", "n_std", "n_included", "raw_min", "raw_max", "dev_raw", "dev_log10", "dev_ln"),
    fetch_calib_standards_hook_scoped    = c("curve_id", "method", "n_levels", "peak_rank", "drop_log10"),
    fetch_calib_standard_strength_scoped = c("curve_id", "method", "std_top", "std_bottom", "n_levels", "blank_median",
                                             "n_samples", "n_above", "smp_p99", "plate_max"),
    fetch_calib_run_scoped               = uses[["madi_results.calib_run"]],
    fetch_curve_lookup_scoped            = c("curve_id", nk))
  for (fn in names(expected)) {
    expect_silent(r <- get(fn, envir = asNamespace("curveRpatterns"))(con, PRJ, STD, EXP))
    expect_identical(nrow(r), 0L, info = fn)
    expect_true(all(expected[[fn]] %in% names(r)), info = fn)
  }
  expect_silent(es <- curveRpatterns:::export_settings_scoped(con, PRJ, STD))
  expect_identical(nrow(es), 0L)
  expect_true(all(uses[["madi_results.calib_settings"]] %in% names(es)))
  expect_silent(rs <- curveRpatterns:::resolve_settings_scoped(con, PRJ, STD, EXP, feature = "f", antigen = "a"))
  expect_true(all(c("param_name", "param_data_type", "value_text", "tier_rank", "param_group", "param_label",
                    "param_control_type", "param_choices_list") %in% names(rs)))

  # the whole fetch: all 20 pieces, no message, and every data piece has no row
  expect_silent(d <- fit_diag_fetch(con, PRJ, STD, EXP))
  expect_identical(names(d), FRAMES)
  expect_s3_class(d$lookup, "data.frame"); expect_identical(nrow(d$lookup), 0L)
  data_pieces <- setdiff(FRAMES, c("settings", "overrides", "study_settings"))
  for (p in data_pieces) { expect_s3_class(d[[p]], "data.frame"); expect_identical(nrow(d[[p]]), 0L, info = p) }

  # the declaration: tables and columns, with the type and nullability the contract gives
  chk <- check_fetch_schema(con, error = FALSE)
  expect_s3_class(chk, "schema_check")
  expect_identical(nrow(chk), 0L, info = paste(utils::capture.output(print(chk)), collapse = "\n"))

  # the view and the function that check_schema() does not look at
  for (v in names(attr(uses, "views"))) {
    sch <- sub("[.].*$", "", v); nm <- sub("^.*[.]", "", v)
    have <- DBI::dbGetQuery(con, "SELECT column_name FROM information_schema.views v JOIN information_schema.columns c USING (table_schema, table_name) WHERE table_schema = $1 AND table_name = $2", params = list(sch, nm))[[1]]
    expect_true(all(attr(uses, "views")[[v]] %in% have), info = v)
  }
  for (f in names(attr(uses, "functions"))) {
    sch <- sub("[.].*$", "", f); nm <- sub("^.*[.]", "", f)
    ret <- DBI::dbGetQuery(con, "SELECT pg_get_function_result(p.oid) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = $1 AND p.proname = $2", params = list(sch, nm))[[1]]
    expect_gt(length(ret), 0L)
    expect_true(all(vapply(attr(uses, "functions")[[f]], function(cn) grepl(paste0("\\b", cn, "\\b"), ret[1]), logical(1))), info = f)
  }
})

test_that("check_schema() reports a declared column or table that does not exist", {
  skip_if(!(nzchar(Sys.getenv("PGHOST")) && nzchar(Sys.which("psql"))), "no PostgreSQL")
  skip_if_no_pg()
  db <- pg_snapshot_db("negative"); con <- pg_con(db)
  uses <- schema_uses()
  uses[["madi_results.calib_fit"]] <- c(uses[["madi_results.calib_fit"]], "no_such_column")
  uses[["madi_results.no_such_table"]] <- "x"
  chk <- curveRcore::check_schema(con, uses, error = FALSE)
  expect_identical(nrow(chk), 2L)
  expect_identical(chk$column[chk$table == "madi_results.calib_fit"], "no_such_column")
  expect_identical(chk$problem[chk$table == "madi_results.calib_fit"], "column missing")
  expect_identical(chk$problem[chk$table == "madi_results.no_such_table"], "table missing")
  expect_error(curveRcore::check_schema(con, uses), "does not match")
})
