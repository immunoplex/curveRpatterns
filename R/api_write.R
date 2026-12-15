# =============================================================================
# api_write.R -- the parts that WRITE the stored results (design note, section 4).
#
# The worker orchestrates; the package gives the parts, as curveRcore does. NO function here
# begins, commits or rolls back a transaction: the worker opens the transaction, calls the
# parts in order and ends it. Every function runs on the DBI connection it is given, with
# parameterised statements (never values pasted into SQL text).
#
# Every stored diagnostic is about one curve_id of curve_lookup and one method (the basis
# rule of curveRcore 0.16.0); fit_diag_tables() builds the rows, these functions store them.
# =============================================================================

# ---- helpers ------------------------------------------------------------------------------------

# INSERT the rows of a data frame, one parameterised statement per row. `jsonb` names the columns
# whose text is cast to jsonb. Rows are written in the order given.
.insert_rows <- function(con, table, df, jsonb = character(), returning = NULL) {
  if (!nrow(df)) return(invisible(0L))
  cols <- names(df)
  ph <- paste0("$", seq_along(cols), ifelse(cols %in% jsonb, "::jsonb", ""))
  sql <- sprintf("INSERT INTO %s (%s) VALUES (%s)%s", .tbl(table),
                 paste(DBI::dbQuoteIdentifier(con, cols), collapse = ", "), paste(ph, collapse = ", "),
                 if (is.null(returning)) "" else paste(" RETURNING", returning))
  params <- unname(lapply(df, function(x) if (is.factor(x)) as.character(x) else x))
  if (is.null(returning)) DBI::dbExecute(con, sql, params = params)
  else DBI::dbGetQuery(con, sql, params = params)
}

.scope_params <- function(project, study, experiment) list(as.integer(project), as.character(study), as.character(experiment))

# The key of the advisory lock of an experiment: one text, one hash.
.diag_lock_key <- function(project, study, experiment)
  paste("curveRpatterns", "diag", as.integer(project), study, experiment, sep = "/")

#' Take the lock of an experiment's evaluation
#'
#' A transaction-level advisory lock on a hash of the project, study and experiment, so that two
#' workers do not evaluate the same experiment at once. The second waits here, and usually finds
#' the first one's result current when it gets the lock. The lock is released when the
#' transaction ends; **call it after the transaction has begun**, because outside a transaction
#' it is released at once. The partial unique index on `is_current` of `calib_diag_run` is the
#' second guard: it refuses a second current run whatever the callers do.
#'
#' This function begins no transaction.
#'
#' @param con A DBI connection to PostgreSQL, inside a transaction.
#' @param project,study,experiment The project id, study accession and experiment accession.
#' @return `TRUE`, invisibly, when the lock is held.
#' @seealso [fit_diag_promote_run()]
#' @export
fit_diag_lock <- function(con, project, study, experiment) {
  DBI::dbGetQuery(con, "SELECT pg_advisory_xact_lock(hashtextextended($1, 0))",
                  params = list(.diag_lock_key(project, study, experiment)))
  invisible(TRUE)
}

# The advisory-lock key of the first publication of the card library (see fit_diag_publish_rules()).
.rules_lock_key <- function() "curveRpatterns:publish_rules"

#' The current evaluation of an experiment
#'
#' The `calib_diag_run` row that the app shows for the experiment, or none. The worker compares
#' its `input_hash` and `status` with the hash computed now to decide whether to skip.
#'
#' @param con A DBI connection to PostgreSQL.
#' @param project,study,experiment The project id, study accession and experiment accession.
#' @return A data frame with the columns of `calib_diag_run`: one row, or zero rows when no
#'   evaluation is current.
#' @export
fit_diag_current_run <- function(con, project, study, experiment) {
  r <- DBI::dbGetQuery(con, sprintf(
    "SELECT * FROM %s WHERE project_id = $1 AND study_accession = $2 AND experiment_accession = $3 AND is_current",
    .tbl("calib_diag_run")), params = .scope_params(project, study, experiment))
  r$run_id <- as.numeric(r$run_id)
  r
}

# ---- the card library --------------------------------------------------------------------------

# Front matter and body of a help topic file.
.read_topic <- function(file) {
  x <- readLines(file, warn = FALSE, encoding = "UTF-8")
  if (!length(x) || x[1] != "---") stop("help topic without front matter: ", basename(file), call. = FALSE)
  end <- which(x[-1] == "---")[1] + 1L
  fm <- yaml::yaml.load(paste(x[2:(end - 1L)], collapse = "\n"))
  list(id = fm$id, title = fm$title, category = fm$category,
       body = paste(x[-seq_len(end)], collapse = "\n"))
}

.lib_json <- function(x)
  as.character(jsonlite::toJSON(x, auto_unbox = TRUE, null = "null", na = "null", digits = NA, dataframe = "rows"))

# The card library of the installed package: the rows of calib_diag_rules, _card and _topic.
.rules_library <- function() {
  info <- fit_diag_rule_info()
  cards <- pattern_cards()
  th <- list(pattern = lapply(PATTERN_THRESH, function(t) t[c("value", "source", "label", "desc", "status")]),
             report = FD_THRESH, weak_standard = FD_WEAK_THRESH,
             settings = list(evaluation = as.list(FD_SETTINGS_EVAL), fit = as.list(FD_SETTINGS_FIT)))
  fmap <- finding_card_map()
  fmap <- lapply(seq_len(nrow(fmap)), function(i)
    list(finding = fmap$finding[i], cards = as.character(fmap$cards[[i]]), reason = fmap$reason[i],
         short_message = fmap$short_message[i]))
  rules <- data.frame(rule_version = info$rule_version, report_version = info$report_version,
                      engine_version = info$engine_version, thresholds_json = .lib_json(th),
                      finding_map_json = .lib_json(fmap), pattern_keys_json = .lib_json(as.list(FD_PATTERN_KEYS)),
                      stringsAsFactors = FALSE)
  card <- do.call(rbind, lapply(cards, function(cd) data.frame(
    rule_version = info$rule_version, card_id = cd$id, card_end = tolower(cd$end), title = cd$title,
    in_brief = .cd_one(cd$rows$in_brief), summary = .cd_one(cd$summary),
    first_check = if (length(cd$first_checks)) .cd_one(cd$first_checks[[1]]) else "",
    evidence_labels = .card_evidence_labels(cd), assess = cd$detector$assess, card_json = .lib_json(cd),
    stringsAsFactors = FALSE)))
  tdir <- system.file("topics", package = "curveRpatterns")
  if (!nzchar(tdir)) stop("fit_diag_publish_rules: cannot find the help topics of the package", call. = FALSE)
  files <- list.files(tdir, pattern = "[.]md$", recursive = TRUE, full.names = TRUE)
  topic <- do.call(rbind, lapply(files, function(f) {
    t <- .read_topic(f)
    data.frame(rule_version = info$rule_version, topic_id = t$id, title = t$title, category = t$category,
               body_md = t$body, stringsAsFactors = FALSE)
  }))
  topic <- topic[order(topic$topic_id, method = "radix"), , drop = FALSE]
  rownames(card) <- rownames(topic) <- NULL
  list(rules = rules, card = card, topic = topic)
}

# A fingerprint of a library, equal when the content is equal: JSON columns by parsed content (jsonb
# does not keep key order or spacing), rows by key, published_at left out. `engine_version` is left out
# too: it records which package version published the rows, not what the rules say, so a new release of
# the package with the same cards, thresholds and topics must find the library "unchanged" (a changed
# rule needs a new rule_version, whatever the package version).
.lib_signature <- function(lib) {
  lib$rules$engine_version <- NULL
  norm <- function(df, key, json) {
    df <- df[do.call(order, c(unname(as.list(df[key])), list(method = "radix"))), , drop = FALSE]
    for (j in intersect(json, names(df)))
      df[[j]] <- vapply(df[[j]], function(s) if (is.na(s)) "<NA>" else .fp_hash(jsonlite::fromJSON(s, simplifyVector = FALSE)), "")
    rownames(df) <- NULL
    df[, sort(names(df)), drop = FALSE]
  }
  .fp_hash(list(rules = norm(lib$rules, "rule_version", c("thresholds_json", "finding_map_json", "pattern_keys_json")),
                card = norm(lib$card, "card_id", "card_json"), topic = norm(lib$topic, "topic_id", character())))
}

.lib_read <- function(con, rule_version) {
  q <- function(sql) DBI::dbGetQuery(con, sql, params = list(rule_version))
  list(rules = q(sprintf("SELECT rule_version, report_version, engine_version, thresholds_json::text AS thresholds_json,
                                 finding_map_json::text AS finding_map_json, pattern_keys_json::text AS pattern_keys_json
                            FROM %s WHERE rule_version = $1", .tbl("calib_diag_rules"))),
       card = q(sprintf("SELECT rule_version, card_id, card_end, title, in_brief, summary, first_check, evidence_labels,
                                assess, card_json::text AS card_json FROM %s WHERE rule_version = $1", .tbl("calib_diag_card"))),
       topic = q(sprintf("SELECT rule_version, topic_id, title, category, body_md FROM %s WHERE rule_version = $1",
                         .tbl("calib_diag_topic"))))
}

#' Publish the card library of this installation
#'
#' Writes the card library (the rules with every threshold, the finding map and the pattern
#' keys; the 19 cards; the help topics) under the installed rule version, so that a stored
#' evaluation can be shown with the text of the rules that made it. It is **idempotent**: if the
#' rule version is already published with the same content, nothing is written; if it is
#' published with different content, it stops with an error, because an edit of a card or a
#' threshold must come with a new rule version (otherwise stored evaluations would be shown with
#' text that is not the text of their rules). The version of the package that published the rows
#' (`engine_version`) is not part of that comparison: a newer release of the package with the same
#' rules finds the library `"unchanged"`, and the stored `engine_version` stays that of the first
#' publication.
#'
#' This function begins no transaction: the three tables are written on the connection the
#' caller controls, so a caller that wants all-or-nothing calls it inside its transaction.
#'
#' **Two workers on an empty library.** When the library is not there yet, the first publication
#' takes a database-wide advisory lock (released when the transaction ends) and looks again, so
#' two workers that both find it missing do not both insert it: the second waits for the first to
#' commit and then finds `"unchanged"`. Once the library exists the lock is never taken, so
#' normal runs do not wait for each other. Call it inside a transaction, as the lock is released
#' at once outside one, and use the default READ COMMITTED isolation, so the second look sees the
#' first writer's commit.
#'
#' @param con A DBI connection to PostgreSQL.
#' @return `"published"` or `"unchanged"`, invisibly.
#' @seealso [fit_diag_rule_info()]
#' @export
fit_diag_publish_rules <- function(con) {
  lib <- .rules_library(); rv <- lib$rules$rule_version
  n_have <- function() DBI::dbGetQuery(con, sprintf("SELECT count(*) AS n FROM %s WHERE rule_version = $1", .tbl("calib_diag_rules")),
                                        params = list(rv))$n
  have <- n_have()
  if (have == 0) {
    # Not published yet: one writer at a time. Without this, two workers that both saw "none" would
    # both insert, and the second would fail on the primary key of calib_diag_rules.
    DBI::dbGetQuery(con, "SELECT pg_advisory_xact_lock(hashtextextended($1, 0))", params = list(.rules_lock_key()))
    have <- n_have()   # a writer that held the lock may have committed it meanwhile
  }
  if (have > 0) {
    if (identical(.lib_signature(.lib_read(con, rv)), .lib_signature(lib))) return(invisible("unchanged"))
    stop("fit_diag_publish_rules: the card library for rule version '", rv, "' is already published with different content. ",
         "An edit of a card, a threshold or a help topic needs a new rule version.", call. = FALSE)
  }
  .insert_rows(con, "calib_diag_rules", lib$rules, jsonb = c("thresholds_json", "finding_map_json", "pattern_keys_json"))
  .insert_rows(con, "calib_diag_card", lib$card, jsonb = "card_json")
  .insert_rows(con, "calib_diag_topic", lib$topic)
  invisible("published")
}

# ---- the run -----------------------------------------------------------------------------------

#' Write the rows of one evaluation
#'
#' Writes the run header and the curve, group, pattern, finding and action rows from
#' [fit_diag_tables()], under a new `run_id` given by the database. The run is written **not
#' current** (`is_current = false`); [fit_diag_promote_run()] makes it current. The rows are
#' checked again with `curveRcore::validate_diag_table()`. Every row but the group rows is keyed by
#' `run_id`, `curve_id` and `method` and is refused by the database if its `curve_id` is not in
#' `curve_lookup`; a group row (the part shared by the curves fitted together, stored once) is keyed by
#' `run_id`, `multiplate_group_id`, `method` and `fit_job_id`.
#'
#' This function begins no transaction; call it inside the worker's transaction, so that a
#' failure leaves no half run.
#'
#' @param con A DBI connection to PostgreSQL.
#' @param tables The list from [fit_diag_tables()].
#' @return The new `run_id`.
#' @seealso [fit_diag_promote_run()], [fit_diag_record_failure()]
#' @export
fit_diag_insert_run <- function(con, tables) {
  curveRcore::validate_diag_table(tables$run, "run")
  for (nm in c("curve", "group", "pattern", "finding", "action")) {
    x <- tables[[nm]]; x$run_id <- rep(0, nrow(x)); curveRcore::validate_diag_table(x, nm)
  }
  run <- tables$run
  if (!identical(run$status, "ok")) stop("fit_diag_insert_run: only a run with status ok has rows to write; use fit_diag_record_failure()", call. = FALSE)
  rid <- .insert_rows(con, "calib_diag_run", run, jsonb = "available_json", returning = "run_id")$run_id
  rid <- as.numeric(rid)       # RPostgres returns bigint as integer64, which cbind() and comparisons handle badly
  child <- function(nm, jsonb = character()) {
    x <- tables[[nm]]
    if (nrow(x)) .insert_rows(con, paste0("calib_diag_", nm), data.frame(run_id = rep(rid, nrow(x)), x, stringsAsFactors = FALSE), jsonb = jsonb)
  }
  child("curve", "detail_json"); child("group", "group_json"); child("pattern", "evidence_json"); child("finding"); child("action")
  rid
}

#' Make an evaluation the current one
#'
#' Clears `is_current` on the experiment's earlier run and sets it on this one, in that order
#' (the partial unique index allows only one current run per experiment). Only a run with status
#' `ok` can become current: a failed run never replaces a good one.
#'
#' This function begins no transaction; call it in the same transaction as the insert.
#'
#' @param con A DBI connection to PostgreSQL.
#' @param run_id The run from [fit_diag_insert_run()].
#' @return `run_id`, invisibly.
#' @export
fit_diag_promote_run <- function(con, run_id) {
  force(run_id)   # a nested call such as promote(con, insert(con, t)) must run its statements before ours
  r <- DBI::dbGetQuery(con, sprintf("SELECT project_id, study_accession, experiment_accession, status FROM %s WHERE run_id = $1",
                                    .tbl("calib_diag_run")), params = list(run_id))
  if (!nrow(r)) stop("fit_diag_promote_run: no run ", run_id, call. = FALSE)
  if (!identical(r$status, "ok")) stop("fit_diag_promote_run: run ", run_id, " failed and cannot become current", call. = FALSE)
  DBI::dbExecute(con, sprintf(
    "UPDATE %s SET is_current = false WHERE project_id = $1 AND study_accession = $2 AND experiment_accession = $3 AND is_current AND run_id <> $4",
    .tbl("calib_diag_run")), params = list(r$project_id, r$study_accession, r$experiment_accession, run_id))
  DBI::dbExecute(con, sprintf("UPDATE %s SET is_current = true WHERE run_id = $1", .tbl("calib_diag_run")), params = list(run_id))
  invisible(run_id)
}

#' Remove the detail rows of older evaluations
#'
#' Keeps the detail rows (curve, group, pattern, finding and action) of the latest `keep` evaluations of
#' the experiment and of the current one; deletes those of older ones and sets `details_pruned`
#' on their run rows, which stay. Failed runs have no detail rows and are not counted.
#'
#' This function begins no transaction; call it in the worker's transaction, after the promote.
#'
#' @param con A DBI connection to PostgreSQL.
#' @param project,study,experiment The project id, study accession and experiment accession.
#' @param keep How many of the latest evaluations keep their detail rows (default 1: only the current
#'   run keeps them).
#' @return The number of runs pruned, invisibly.
#' @export
fit_diag_prune <- function(con, project, study, experiment, keep = 1L) {
  if (!is.numeric(keep) || length(keep) != 1L || keep < 1) stop("fit_diag_prune: keep must be 1 or more", call. = FALSE)
  runs <- DBI::dbGetQuery(con, sprintf(
    "SELECT run_id, is_current FROM %s WHERE project_id = $1 AND study_accession = $2 AND experiment_accession = $3
        AND status = 'ok' AND NOT details_pruned ORDER BY run_id DESC", .tbl("calib_diag_run")),
    params = .scope_params(project, study, experiment))
  old <- as.numeric(runs$run_id)[seq_len(nrow(runs)) > keep & !runs$is_current]
  for (id in old) {
    DBI::dbExecute(con, sprintf("DELETE FROM %s WHERE run_id = $1", .tbl("calib_diag_curve")), params = list(id))   # cascades
    DBI::dbExecute(con, sprintf("DELETE FROM %s WHERE run_id = $1", .tbl("calib_diag_group")), params = list(id))
    DBI::dbExecute(con, sprintf("UPDATE %s SET details_pruned = true WHERE run_id = $1", .tbl("calib_diag_run")), params = list(id))
  }
  invisible(length(old))
}

#' Record a failed evaluation
#'
#' Writes a `calib_diag_run` row with `status = 'failed'` and the error message, not current. The
#' previous current run stays current, so the app keeps showing the last good result. Call it in
#' a second, short transaction after the worker has rolled back the one in which the evaluation
#' failed.
#'
#' This function begins no transaction.
#'
#' @param con A DBI connection to PostgreSQL.
#' @param project,study,experiment The project id, study accession and experiment accession.
#' @param error The error message.
#' @param run_meta Optional list: `hash` (from [fit_diag_input_hash()], if it was computed before
#'   the failure), `stamps` (from [fit_diag_stamps()]), `seconds`, `source_job_id`, `trigger`.
#' @return The new `run_id`.
#' @export
fit_diag_record_failure <- function(con, project, study, experiment, error, run_meta = list()) {
  info <- fit_diag_rule_info(); h <- run_meta$hash; st <- run_meta$stamps
  or_na <- function(x, na) if (is.null(x) || !length(x)) na else x
  na_t <- as.POSIXct(NA, tz = "UTC")
  row <- data.frame(
    project_id = as.integer(project), study_accession = as.character(study), experiment_accession = as.character(experiment),
    status = "failed", error = as.character(error), seconds = as.numeric(or_na(run_meta$seconds, NA_real_)),
    input_hash = as.character(or_na(h$input_hash, "none")), fit_fingerprint = as.character(or_na(h$fit_fingerprint, NA_character_)),
    settings_fingerprint = as.character(or_na(h$settings_fingerprint, NA_character_)),
    fits_latest_at = as.POSIXct(or_na(st$fits_latest_at, na_t), tz = "UTC"), fits_row_count = as.numeric(or_na(st$fits_row_count, NA_real_)),
    settings_latest_at = as.POSIXct(or_na(st$settings_latest_at, na_t), tz = "UTC"),
    settings_row_count = as.numeric(or_na(st$settings_row_count, NA_real_)),
    rule_version = info$rule_version, report_version = info$report_version, engine_version = info$engine_version,
    thresholds_hash = info$thresholds_hash, source_job_id = as.character(or_na(run_meta$source_job_id, NA_character_)),
    trigger = as.character(or_na(run_meta$trigger, NA_character_)), stringsAsFactors = FALSE)
  curveRcore::validate_diag_table(row, "run")
  as.numeric(.insert_rows(con, "calib_diag_run", row, returning = "run_id")$run_id)
}
