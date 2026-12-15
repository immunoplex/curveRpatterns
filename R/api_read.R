# =============================================================================
# api_read.R -- the public functions that READ what an evaluation needs besides the
# fit frames: the resolved settings, the change stamps of the stored fits, the rule
# information and the input hash. The compute worker calls them in this order to decide
# whether a stored evaluation is still current, before it fetches and builds anything
# (design note, section 4). None writes to the database.
#
# The basis of every diagnostic is curve_id of curve_lookup (curveRcore's basis rule); the
# stamps are taken over the curves of the experiment as the registry lists them.
# =============================================================================

# The stored tables whose change marks the fits as changed, and what they carry.
.stamp_tables <- c("calib_fit", "calib_standards", "calib_samples")

.stamp_q <- function(con, sql, params) {
  # A failure here must STOP the caller: an unreadable stamp must never look like "nothing changed".
  DBI::dbGetQuery(con, sql, params = params)
}

#' The resolved settings of an experiment
#'
#' The settings that apply to the experiment's curves after the cascade (system, project,
#' study, experiment, feature, antigen) is resolved: one row per feature, antigen and
#' parameter, for the parameters the report uses. This is the `settings` frame that
#' [fit_diag_fetch()] returns, read without the other 18 frames, so that the settings part
#' of the input hash can be computed first (see [fit_diag_input_hash()]). Who set a value and
#' when are not part of it.
#'
#' @param con A DBI connection to PostgreSQL.
#' @param project,study,experiment The project id, study accession and experiment accession.
#' @return A data frame with `feature`, `antigen`, `param` and `value`; zero rows when no
#'   setting applies. Stops with an error if the experiment has no curves in the registry.
#' @seealso [fit_diag_stamps()], [fit_diag_input_hash()]
#' @export
fit_diag_settings <- function(con, project, study, experiment) {
  lookup <- fetch_curve_lookup_scoped(con, project, study, experiment)
  if (!is.data.frame(lookup) || !nrow(lookup))
    stop("fit_diag_settings: the experiment has no curves in the registry", call. = FALSE)
  s <- .fd_settings_frame(con, project, study, experiment, lookup)
  if (is.null(s)) data.frame(feature = character(), antigen = character(), param = character(),
                             value = character(), stringsAsFactors = FALSE) else s
}

#' Change stamps of the stored fits and settings of an experiment
#'
#' Reads, for the curves of the experiment, what changes when the fits change: for each of
#' `calib_fit`, `calib_standards` and `calib_samples` the number of rows, the latest
#' `created_at` and the number of distinct `job_id`; and for the settings that apply to the
#' experiment the number of rows and the latest `updated_at`. A refit adds rows with a new
#' time and job; removing or masking rows changes the count. These are plain figures that a
#' reader (the worker, or the app with its own query) compares with the ones stored on an
#' evaluation, without this package.
#'
#' @param con A DBI connection to PostgreSQL.
#' @param project,study,experiment The project id, study accession and experiment accession.
#' @return A list: `stamps` (one row per table: `table`, `row_count`, `latest_at`, `n_jobs`),
#'   `fits_latest_at` (the latest of the three), `fits_row_count` (the sum of the three),
#'   `settings_latest_at` and `settings_row_count` (the settings the checks read, `FD_SETTINGS_EVAL`), and
#'   `fit_settings_latest_at` and `fit_settings_row_count` (the settings that shape a fit, `FD_SETTINGS_FIT`: a fit
#'   older than the latest of them was made under other settings). A table with no rows has `NA` for its time.
#'   An unreadable table stops with an error.
#' @seealso [fit_diag_input_hash()], [fit_diag_settings()]
#' @export
fit_diag_stamps <- function(con, project, study, experiment) {
  par <- list(project, study, experiment)
  rows <- lapply(.stamp_tables, function(tb) {
    r <- .stamp_q(con, sprintf(
      "SELECT count(*)::bigint AS row_count, max(t.created_at) AS latest_at,
              count(DISTINCT t.job_id)::bigint AS n_jobs
         FROM %s t JOIN %s cl ON cl.curve_id = t.curve_id
        WHERE cl.project_id = $1 AND cl.study_accession = $2 AND cl.experiment_accession = $3",
      .tbl(tb), .tbl(.curve_lookup_table())), par)
    data.frame(table = tb, row_count = as.numeric(r$row_count),
               latest_at = as.POSIXct(r$latest_at, tz = "UTC"),
               n_jobs = as.numeric(r$n_jobs), stringsAsFactors = FALSE)
  })
  stamps <- do.call(rbind, rows)
  # The settings rows that can apply to this experiment: system-wide, the project, the study and
  # the experiment (feature and antigen rows of the experiment included). Two stamps: the settings the
  # checks read (what the stored evaluation depends on) and the settings that shape a fit (what the
  # stored fits depend on); a setting of neither group is not stamped.
  set_stamp <- function(params) {
    ph <- paste0("$", 3L + seq_along(params), collapse = ", ")
    .stamp_q(con, sprintf(
      "SELECT count(*)::bigint AS row_count, max(updated_at) AS latest_at
         FROM %s
        WHERE project_id IN (-1, $1) AND study_accession IN ('__none__', $2)
          AND experiment_accession IN ('__none__', $3) AND param_name IN (%s)",
      .tbl("calib_settings"), ph), c(par, as.list(params)))
  }
  st <- set_stamp(FD_SETTINGS_EVAL)
  sf <- set_stamp(FD_SETTINGS_FIT)
  lat <- stamps$latest_at[!is.na(stamps$latest_at)]
  list(stamps = stamps,
       fits_latest_at = if (length(lat)) max(lat) else as.POSIXct(NA, tz = "UTC"),
       fits_row_count = sum(stamps$row_count),
       settings_latest_at = as.POSIXct(st$latest_at, tz = "UTC"),
       settings_row_count = as.numeric(st$row_count),
       fit_settings_latest_at = as.POSIXct(sf$latest_at, tz = "UTC"),
       fit_settings_row_count = as.numeric(sf$row_count))
}

#' The rule information of this installation
#'
#' The versions and the fingerprint that mark which rules produced an evaluation: the pattern
#' rule version, the report version, the version of this package and a hash of every threshold.
#' An evaluation stored with other values is out of date.
#'
#' @return A list: `rule_version`, `report_version`, `engine_version` (this package's version),
#'   `thresholds_hash` and `hash` (the SHA-256 of the four).
#' @examples
#' str(fit_diag_rule_info())
#' @export
fit_diag_rule_info <- function() {
  r <- pattern_rules_fingerprint()
  list(rule_version = r$rule_version, report_version = r$report_version,
       engine_version = r$package_version, thresholds_hash = r$thresholds_hash, hash = r$hash)
}

#' The input hash of an evaluation
#'
#' Combines what the evaluation depends on into one fingerprint: the stored fits (from
#' [fit_diag_stamps()]), the resolved settings (from [fit_diag_settings()]) and the rules
#' ([fit_diag_rule_info()]). The same inputs give the same hash on every machine. A stored
#' evaluation is current when its `input_hash` equals the one computed now.
#'
#' @param stamps The list from [fit_diag_stamps()] (or its `stamps` data frame).
#' @param settings The data frame from [fit_diag_settings()].
#' @param rules The list from [fit_diag_rule_info()] (default: this installation).
#' @return A list: `fit_fingerprint`, `settings_fingerprint`, `rule_version`, `report_version`,
#'   `engine_version`, `thresholds_hash` and `input_hash`, each a string.
#' @examples
#' stamps <- data.frame(table = "calib_fit", row_count = 3, latest_at = .POSIXct(1.7e9, tz = "UTC"), n_jobs = 1)
#' set <- data.frame(feature = "IgG", antigen = "A", param = "is_log_response", value = "true")
#' h <- fit_diag_input_hash(stamps, set)
#' identical(h$input_hash, fit_diag_input_hash(stamps, set)$input_hash)
#' @export
fit_diag_input_hash <- function(stamps, settings, rules = fit_diag_rule_info()) {
  if (is.list(stamps) && !is.data.frame(stamps)) stamps <- stamps$stamps
  fits <- fits_fingerprint(stamps)
  set <- settings_fingerprint(settings)
  h <- pattern_input_hash(fits, set, rules)
  list(fit_fingerprint = fits, settings_fingerprint = set, rule_version = rules$rule_version,
       report_version = rules$report_version, engine_version = rules$engine_version,
       thresholds_hash = rules$thresholds_hash, input_hash = h$input_hash)
}

#' Build the fit diagnostics report from the fetched frames
#'
#' Runs the findings and the pattern engine on the frames of [fit_diag_fetch()] and returns the
#' report: the findings, the strategy, what data was available, and the pattern results. Pure
#' computation; it reads no database.
#'
#' The report is made per fit unit (the curves of one method, multiplate group and fit job fitted
#' together). `all_curves = TRUE` makes the detectors that compute per curve return a row for
#' every curve, not only the curves where the pattern fired; the writer of stored results needs
#' that, because every evaluated curve is stored (the basis rule of curveRcore). The default
#' keeps the fired curves only. No detector or threshold changes with it.
#'
#' @param d The list from [fit_diag_fetch()].
#' @param scope A list naming the experiment (kept in the report).
#' @param patterns If `FALSE`, the pattern engine is not run.
#' @param all_curves See Details.
#' @return A list: `scope`, `generated`, `thresholds`, `units`, `findings`, `strategy`,
#'   `available`, `run`, `patterns` (`ok`, `eval`, `summary`, `rule_version`, `brief`, or
#'   `ok = FALSE` and `error`) and `weak_standard`.
#' @seealso [fit_diag_severity()]
#' @export
fit_diag_report <- function(d, scope = list(), patterns = TRUE, all_curves = FALSE)
  fit_diag_build(d, scope = scope, patterns = patterns, all_curves = all_curves)

#' Which curves have a stored diagnostic, which could have one, and which have no fit
#'
#' For each `curve_id` and each method (`bayesian`, `frequentist`) the state of its stored
#' diagnostic: **`available`** (the experiment's current run has a row for it), **`not_evaluated`**
#' (the curve has a fit by that method but no row in a current run: the patterns job has not run
#' for it yet) or **`no_fit`** (the curve has no fit by that method). A missing fit is therefore
#' a state the caller reads, never a stored placeholder row: the basis stays one row per
#' `curve_id` and method, and a row that said "no fit" would go stale the moment the fit arrived.
#'
#' The function reads `curve_lookup`, `calib_fit`, `calib_diag_curve` and `calib_diag_run` and
#' writes nothing. It does not judge whether an `available` row is still up to date with the
#' fits; that is what the stamps of [fit_diag_stamps()] and the input hash are for. A fit that
#' failed leaves no `calib_fit` row, so it reads as `no_fit`, the same as a curve never fitted.
#'
#' @param con A DBI connection to PostgreSQL.
#' @param curve_ids The `curve_id`s to look up (whole numbers). Stops with an error if one is not in
#'   `curve_lookup`.
#' @return A data frame with `curve_id`, `method` and `status`: two rows per curve, one per method,
#'   in `curve_id`, `method` order; zero rows for no ids.
#' @seealso [fit_diag_tables()], [fit_diag_current_run()]
#' @export
fit_diag_curve_status <- function(con, curve_ids) {
  ids <- unique(as.numeric(curve_ids))
  if (anyNA(ids) || any(!is.finite(ids)) || any(ids != round(ids)))
    stop("fit_diag_curve_status: curve_ids must be whole numbers", call. = FALSE)
  if (!length(ids)) return(data.frame(curve_id = numeric(), method = character(), status = character(), stringsAsFactors = FALSE))
  lst <- paste(sprintf("%.0f", ids), collapse = ",")     # integers checked above, as in the worker's own lists
  known <- DBI::dbGetQuery(con, sprintf("SELECT curve_id FROM %s WHERE curve_id IN (%s)", .tbl("curve_lookup"), lst))$curve_id
  if (length(unknown <- setdiff(ids, as.numeric(known))))
    stop("fit_diag_curve_status: not in curve_lookup: ", paste(utils::head(unknown, 10), collapse = ", "),
         if (length(unknown) > 10) ", ..." else "", call. = FALSE)
  r <- DBI::dbGetQuery(con, sprintf(
    "SELECT l.curve_id::float8 AS curve_id, m.method,
            CASE WHEN d.curve_id IS NOT NULL THEN 'available'
                 WHEN f.curve_id IS NOT NULL THEN 'not_evaluated'
                 ELSE 'no_fit' END AS status
       FROM %s l
       CROSS JOIN (VALUES ('bayesian'), ('frequentist')) AS m(method)
       LEFT JOIN (SELECT DISTINCT curve_id, method FROM %s WHERE curve_id IN (%s)) f
              ON f.curve_id = l.curve_id AND f.method = m.method
       LEFT JOIN (SELECT DISTINCT c.curve_id, c.method FROM %s c JOIN %s r USING (run_id)
                   WHERE r.is_current AND r.status = 'ok' AND c.curve_id IN (%s)) d
              ON d.curve_id = l.curve_id AND d.method = m.method
      WHERE l.curve_id IN (%s)
      ORDER BY l.curve_id, m.method",
    .tbl("curve_lookup"), .tbl("calib_fit"), lst, .tbl("calib_diag_curve"), .tbl("calib_diag_run"), lst, lst))
  r$curve_id <- as.numeric(r$curve_id); r$method <- as.character(r$method); r$status <- as.character(r$status)
  r
}
