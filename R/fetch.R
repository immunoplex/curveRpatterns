# =============================================================================
# fetch.R -- the database layer of the findings engine: fit_diag_fetch() and exactly
# the functions it needs. This is the only file of the package that reads the database.
#
# MOVED from the I-SPI application: fit_diag_fetch() from fit_diagnostics_findings.R;
# .calib_q, .tbl, .fetch_raw_scoped, .fetch_calib_scoped, fetch_raw_header, the
# fetch_calib_*_scoped functions and fetch_curve_lookup_scoped from calib_data_access.R;
# resolve_settings_scoped, export_settings_scoped and their helpers (.settings_q,
# .settings_tbl, .settings_as_bool, .settings_as_num, coerce_setting_value, .norm_txt,
# .normalize_scope) from settings_cascade_access.R. The function set was found with
# codetools::findGlobals, transitively, not from the original list. The SQL text and every
# expression are copied unchanged. The changed lines fall in these categories only:
#   1. the first argument `pool` is renamed `con` (a DBI connection; a pool object also
#      works because it implements the DBI generics). Every DBI call keeps its explicit
#      `DBI::` prefix, as in the original;
#   2. the three constants that the application read when its files were sourced are read
#      when a query is built, so that the options can be changed in a running session and are
#      not frozen when the package is installed: CALIB_SCHEMA and SETTINGS_SCHEMA became
#      .calib_schema(), and TBL_CURVE_LOOKUP became .curve_lookup_table(). The options are
#      "curveRpatterns.calib_schema" and "curveRpatterns.curve_lookup_table" (the
#      application's options were "ispi.calib_schema" and "ispi.curve_lookup_table"; the
#      same defaults);
#   3. the roxygen block above fit_diag_fetch();
#   4. the top-level stopifnot(requireNamespace("DBI")) lines are gone (DBI is an Import).
#   5. (0.2.0) the block of fit_diag_fetch() that resolves the settings moved, unchanged, into
#      .fd_settings_frame(), so that fit_diag_settings() reads the same frame without the other pieces.
# The comments are the original ones. The tables and columns that the queries read are
# declared in schema_uses.R, and a test checks the declaration against the SQL.
# =============================================================================

# ---- Constants and options (see category 2 above) ---------------------------
.calib_schema <- function() getOption("curveRpatterns.calib_schema", "madi_results")
.curve_lookup_table <- function() getOption("curveRpatterns.curve_lookup_table", "curve_lookup_unmasked")
SETTINGS_NONE <- "__none__"

# The 10-column natural key, in the exact order of the unique index curve_lookup_nk.
CALIB_NK_COLS <- c("project_id", "study_accession", "experiment_accession",
                   "plateid", "plate", "nominal_sample_dilution",
                   "source", "wavelength", "antigen", "feature")

# ---- Internal query helper --------------------------------------------------
# Runs a parameterized SELECT and returns a data.frame (0-row frame on empty).
# Runs a SELECT and returns a data.frame (0-row frame on empty/error). RPostgres
# errors ("Query does not require parameters") if you pass params to a query with
# no $1 placeholders, so only pass params when there are some.
.calib_q <- function(con, sql, params = list()) {
  out <- tryCatch(
    if (length(params)) DBI::dbGetQuery(con, sql, params = params)
    else                DBI::dbGetQuery(con, sql),
    error = function(e) {
      message("calib_data_access query FAILED",
              "\n  SQL: ",    gsub("\\s+", " ", substr(sql, 1, 240)),
              "\n  params: ", paste(unlist(params), collapse = " | "),
              "\n  error: ",  conditionMessage(e))
      NULL
    })
  if (is.null(out)) data.frame() else out
}

.tbl <- function(name) sprintf("%s.%s", .calib_schema(), name)

.fetch_raw_scoped <- function(con, project, study, experiment, tbl) {
  .calib_q(con, sprintf(
    "SELECT * FROM %s
      WHERE project_id = $1 AND study_accession = $2 AND experiment_accession = $3", .tbl(tbl)),
    params = list(project, study, experiment))   # $1 project, $2 study, $3 experiment
}

fetch_raw_header   <- function(con, project, study, experiment) .fetch_raw_scoped(con, project, study, experiment, "xmap_header")

# calib_* rows for a whole study/experiment, NK-denormalized (curve_lookup
# columns prepended so every row is self-describing). Joins BASE curve_lookup so
# nothing is hidden on the audit surface. calib_run is keyed on job_id, not
# curve_id -- fetch it separately with fetch_calib_run().
.fetch_calib_scoped <- function(con, project, study, experiment, tbl) {
  .calib_q(con, sprintf(
    "SELECT cl.project_id, cl.study_accession, cl.experiment_accession,
            cl.plateid, cl.plate, cl.nominal_sample_dilution, cl.feature,
            cl.antigen, cl.source, cl.wavelength, t.*
       FROM %s t
       JOIN %s cl ON cl.curve_id = t.curve_id
      WHERE cl.project_id = $1 AND cl.study_accession = $2 AND cl.experiment_accession = $3
      ORDER BY cl.antigen, cl.plateid, t.curve_id",
    .tbl(tbl), .tbl("curve_lookup")),
    params = list(project, study, experiment))   # $1 project, $2 study, $3 experiment
}

fetch_calib_fit_scoped         <- function(con, project, study, experiment) .fetch_calib_scoped(con, project, study, experiment, "calib_fit")

fetch_calib_param_scoped       <- function(con, project, study, experiment) .fetch_calib_scoped(con, project, study, experiment, "calib_param")

fetch_calib_gate_scoped        <- function(con, project, study, experiment) .fetch_calib_scoped(con, project, study, experiment, "calib_gate")

fetch_calib_samples_scoped     <- function(con, project, study, experiment) .fetch_calib_scoped(con, project, study, experiment, "calib_samples")

fetch_calib_diagnostics_scoped <- function(con, project, study, experiment) .fetch_calib_scoped(con, project, study, experiment, "calib_diagnostics")

fetch_calib_loo_scoped         <- function(con, project, study, experiment) .fetch_calib_scoped(con, project, study, experiment, "calib_loo")

# The standard points and blank wells each fit used (the last fit's snapshot,
# incl. its included/mask_reason); calib_standards carries the stored estimates
# and recovery_pct from migration 011 on.
fetch_calib_standards_scoped   <- function(con, project, study, experiment) .fetch_calib_scoped(con, project, study, experiment, "calib_standards")

# Sampler/optimizer diagnostics (rhat, ESS, divergences, treedepth, E-BFMI) and the
# Bayesian population/noise parameters (mu_*, sigma_*, sigma_obs, nu), both written
# by the worker for the selected model. Feed the fit-diagnostics report.
fetch_calib_fit_diag_scoped    <- function(con, project, study, experiment) .fetch_calib_scoped(con, project, study, experiment, "calib_fit_diag")

fetch_calib_hyperparam_scoped  <- function(con, project, study, experiment) .fetch_calib_scoped(con, project, study, experiment, "calib_hyperparam")

# Blank wells per (curve, method) as stored with the fit: count, how many are
# <= 0, mean and SD of the included raw blank responses. Feeds the
# fit-diagnostics blank-spread rule. Aggregated in SQL like the standards summary.
fetch_calib_blanks_summary_scoped <- function(con, project, study, experiment) {
  .calib_q(con, sprintf(
    "SELECT cb.curve_id, cb.method, count(*) AS n_blank,
            count(*) FILTER (WHERE cb.included AND cb.assay_response_raw <= 0) AS n_blank_nonpos,
            avg(cb.assay_response_raw::float8) FILTER (WHERE cb.included) AS blank_mean,
            stddev_samp(cb.assay_response_raw::float8) FILTER (WHERE cb.included) AS blank_sd
       FROM %s cb JOIN %s cl ON cl.curve_id = cb.curve_id
      WHERE cl.project_id = $1 AND cl.study_accession = $2 AND cl.experiment_accession = $3
      GROUP BY cb.curve_id, cb.method",
    .tbl("calib_blanks"), .tbl("curve_lookup")),
    params = list(project, study, experiment))
}

# Which response scale each stored fit was actually computed on, per (curve, method).
# calib_standards keeps both the response the model saw (response_model) and the raw
# one, so the scale is measured, not assumed: dev_raw ~ 0 means the model fitted the
# raw response, dev_log10 ~ 0 means log10, dev_ln ~ 0 natural log. Aggregated in SQL
# (one row per curve/method) so no standard-well rows cross the wire.
fetch_calib_standards_summary_scoped <- function(con, project, study, experiment) {
  .calib_q(con, sprintf(
    "SELECT cs.curve_id, cs.method, count(*) AS n_std,
            count(*) FILTER (WHERE cs.included) AS n_included,
            min(cs.assay_response_raw)::float8 AS raw_min, max(cs.assay_response_raw)::float8 AS raw_max,
            avg(abs(cs.response_model::float8 - cs.assay_response_raw::float8)) AS dev_raw,
            avg(abs(cs.response_model::float8 - log(cs.assay_response_raw::float8)))
                FILTER (WHERE cs.assay_response_raw > 0) AS dev_log10,
            avg(abs(cs.response_model::float8 - ln(cs.assay_response_raw::float8)))
                FILTER (WHERE cs.assay_response_raw > 0) AS dev_ln
       FROM %s cs JOIN %s cl ON cl.curve_id = cs.curve_id
      WHERE cl.project_id = $1 AND cl.study_accession = $2 AND cl.experiment_accession = $3
      GROUP BY cs.curve_id, cs.method",
    .tbl("calib_standards"), .tbl("curve_lookup")),
    params = list(project, study, experiment))
}

# Per (curve, method): where the peak of the included standards sits and how far
# the most concentrated level falls below it (log10 of the level means of the
# raw response, positive values only). Used by the fit diagnostics to spot a
# hook in fits that did not run the worker's own detection (hook_handling
# correct / none, or runs from before i-spi-compute 1.4.0).
fetch_calib_standards_hook_scoped <- function(con, project, study, experiment) {
  .calib_q(con, sprintf(
    "WITH lv AS (
       SELECT cs.curve_id, cs.method, cs.dilution, avg(cs.assay_response_raw::float8) AS m
         FROM %s cs JOIN %s cl ON cl.curve_id = cs.curve_id
        WHERE cl.project_id = $1 AND cl.study_accession = $2 AND cl.experiment_accession = $3
          AND cs.included AND cs.assay_response_raw > 0 AND cs.dilution IS NOT NULL
        GROUP BY cs.curve_id, cs.method, cs.dilution),
     ranked AS (
       SELECT curve_id, method, m,
              row_number() OVER (PARTITION BY curve_id, method ORDER BY dilution) AS lvl,
              max(m) OVER (PARTITION BY curve_id, method) AS peak
         FROM lv)
     SELECT curve_id, method, count(*) AS n_levels,
            min(lvl) FILTER (WHERE m = peak) AS peak_rank,
            log(max(peak)) - log(max(m) FILTER (WHERE lvl = 1)) AS drop_log10
       FROM ranked GROUP BY curve_id, method",
    .tbl("calib_standards"), .tbl("curve_lookup")),
    params = list(project, study, experiment))
}

# Per (curve, method): how strong the standard is against the plate it sits on,
# for the weak-standard rule of the fit diagnostics. All on the RAW response:
#   std_top / std_bottom  highest / lowest level mean of the standard (wells in
#                         the fit or masked by the hook rule; manual masks out)
#   blank_median          median of the curve's included blank wells
#   n_samples, n_above    test samples of the same plate/antigen/feature, and how
#                         many read above std_top (unmasked, positive)
#   smp_p99               99th percentile of those samples' responses
#   plate_max             highest response of any sample or standard well on the
#                         plate (what the assay could read in that run)
# Aggregated in SQL: no well-level rows cross the wire.
fetch_calib_standard_strength_scoped <- function(con, project, study, experiment) {
  .calib_q(con, sprintf(
    "WITH cl AS (
       SELECT curve_id, plateid, antigen, feature, COALESCE(NULLIF(wavelength, ''), '__none__') AS wl
         FROM %1$s
        WHERE project_id = $1 AND study_accession = $2 AND experiment_accession = $3),
     lv AS (
       SELECT cs.curve_id, cs.method, cs.dilution, avg(cs.assay_response_raw::float8) AS m
         FROM %2$s cs JOIN cl ON cl.curve_id = cs.curve_id
        WHERE cs.assay_response_raw > 0 AND (cs.included OR cs.exclusion_reason = 'prozone')
        GROUP BY cs.curve_id, cs.method, cs.dilution),
     st AS (
       SELECT curve_id, method, max(m) AS std_top, min(m) AS std_bottom, count(*) AS n_levels
         FROM lv GROUP BY curve_id, method),
     bk AS (
       SELECT cb.curve_id, cb.method,
              percentile_cont(0.5) WITHIN GROUP (ORDER BY cb.assay_response_raw::float8) AS blank_median
         FROM %3$s cb JOIN cl ON cl.curve_id = cb.curve_id
        WHERE cb.included AND cb.assay_response_raw > 0
        GROUP BY cb.curve_id, cb.method),
     smp AS (
       SELECT cl.curve_id, x.antibody_mfi::float8 AS y
         FROM %4$s x
         JOIN cl ON x.plateid = cl.plateid AND x.antigen = cl.antigen AND x.feature = cl.feature
                AND COALESCE(NULLIF(x.wavelength, ''), '__none__') = cl.wl
        WHERE x.project_id = $1 AND x.study_accession = $2 AND x.experiment_accession = $3
          AND x.antibody_mfi > 0 AND NOT COALESCE(x.masked, FALSE)),
     pm AS (
       SELECT plateid, max(y) AS plate_max FROM (
         SELECT plateid, antibody_mfi::float8 AS y FROM %4$s
          WHERE project_id = $1 AND study_accession = $2 AND experiment_accession = $3
         UNION ALL
         SELECT plateid, antibody_mfi::float8 FROM %5$s
          WHERE project_id = $1 AND study_accession = $2 AND experiment_accession = $3) z
        GROUP BY plateid)
     SELECT st.curve_id, st.method, st.std_top, st.std_bottom, st.n_levels, bk.blank_median,
            count(s.y) AS n_samples, count(s.y) FILTER (WHERE s.y > st.std_top) AS n_above,
            percentile_cont(0.99) WITHIN GROUP (ORDER BY s.y) AS smp_p99,
            max(pm.plate_max) AS plate_max
       FROM st
       JOIN cl ON cl.curve_id = st.curve_id
       LEFT JOIN bk ON bk.curve_id = st.curve_id AND bk.method = st.method
       LEFT JOIN smp s ON s.curve_id = st.curve_id
       LEFT JOIN pm ON pm.plateid = cl.plateid
      GROUP BY st.curve_id, st.method, st.std_top, st.std_bottom, st.n_levels, bk.blank_median",
    .tbl("curve_lookup"), .tbl("calib_standards"), .tbl("calib_blanks"),
    .tbl("xmap_sample"), .tbl("xmap_standard")),
    params = list(project, study, experiment))
}

# curve_lookup registry rows for a study/experiment (unmasked view; masked
# curves excluded so they can't be offered as fit targets).
fetch_curve_lookup_scoped <- function(con, project, study, experiment) {
  if (is.null(project) || is.na(project))
    stop("fetch_curve_lookup_scoped: project_id is required")
  .calib_q(con, sprintf(
    "SELECT curve_id, %s FROM %s
      WHERE project_id = $1 AND study_accession = $2 AND experiment_accession = $3
      ORDER BY antigen, plateid",
    paste(CALIB_NK_COLS, collapse = ", "), .tbl(.curve_lookup_table())),
    params = list(project, study, experiment))
}

# calib_run rows for a study/experiment. calib_run has no study/experiment/
# curve_id columns (it's per job_id), so reach it through calib_fit -> curve_lookup.
fetch_calib_run_scoped <- function(con, project, study, experiment) {
  .calib_q(con, sprintf(
    "SELECT DISTINCT r.*
       FROM %s r
       JOIN %s f  ON f.job_id  = r.job_id
       JOIN %s cl ON cl.curve_id = f.curve_id
      WHERE cl.project_id = $1 AND cl.study_accession = $2 AND cl.experiment_accession = $3
      ORDER BY r.started_at DESC NULLS LAST",
    .tbl("calib_run"), .tbl("calib_fit"), .tbl("curve_lookup")),
    params = list(project, study, experiment))
}

.settings_tbl <- function(name) sprintf("%s.%s", .calib_schema(), name)

# ---- Query helper (0-row frame on empty/error) -------------------------------
.settings_q <- function(con, sql, params = list()) {
  out <- tryCatch(
    if (length(params)) DBI::dbGetQuery(con, sql, params = params)
    else                DBI::dbGetQuery(con, sql),
    error = function(e) {
      warning("settings_cascade_access query failed: ", conditionMessage(e), call. = FALSE)
      NULL
    })
  if (is.null(out)) data.frame() else out
}

# ---- Typed coercions (IDENTICAL semantics to the worker) ---------------------
.settings_as_bool <- function(x, default = NA) {
  if (is.null(x) || length(x) == 0 || is.na(x)) return(default)
  tolower(trimws(as.character(x))) %in% c("true", "t", "1", "yes")
}

.settings_as_num <- function(x, default = NA_real_) {
  v <- suppressWarnings(as.numeric(x)); if (is.na(v)) default else v
}

coerce_setting_value <- function(value_text, param_data_type) {
  if (is.null(value_text) || is.na(value_text)) return(NA)
  switch(param_data_type,
    boolean   = .settings_as_bool(value_text),
    integer   = as.integer(.settings_as_num(value_text)),
    numeric   = .settings_as_num(value_text),
    character = as.character(value_text),
    as.character(value_text))
}

# ---- Scope normalization + well-formed-scope validation ----------------------
.norm_txt <- function(x) {
  if (is.null(x) || length(x) == 0) return(SETTINGS_NONE)
  x <- as.character(x)[1]
  if (is.na(x) || !nzchar(trimws(x))) SETTINGS_NONE else trimws(x)
}

.normalize_scope <- function(project, study, experiment, feature, antigen) {
  if (is.null(project) || length(project) == 0 || is.na(project))
    stop("settings scope: project_id is required (studies without a project are unsupported)")
  proj <- suppressWarnings(as.integer(project))
  if (is.na(proj)) stop("settings scope: project_id must be an integer, got: ", project)
  list(project = proj, study = .norm_txt(study), experiment = .norm_txt(experiment),
       feature = .norm_txt(feature), antigen = .norm_txt(antigen))
}

# =============================================================================
# 1. READ -- effective settings for a scope (general reader; worker analogue)
# =============================================================================
resolve_settings_scoped <- function(con, project, study, experiment = NULL,
                                     feature = NULL, antigen = NULL, group = NULL) {
  s <- .normalize_scope(project, study, experiment, feature, antigen)
  sql <- sprintf(
    "SELECT r.param_name, m.param_group, m.param_label, m.param_control_type,
            m.param_choices_list, r.param_data_type, r.value_text, r.tier_rank
       FROM %s(($1)::int, $2, $3, $4, $5) r
       LEFT JOIN %s m USING (param_name)
      %s
      ORDER BY m.param_group, r.param_name",
    .settings_tbl("resolve_settings"), .settings_tbl("calib_settings_meta"),
    if (!is.null(group)) "WHERE m.param_group = $6" else "")
  params <- list(s$project, s$study, s$experiment, s$feature, s$antigen)
  if (!is.null(group)) params <- c(params, list(group))
  df <- .settings_q(con, sql, params)
  if (nrow(df)) df$value <- mapply(coerce_setting_value, df$value_text,
                                   df$param_data_type, SIMPLIFY = FALSE)
  df
}

# =============================================================================
# 6. EXPORT / IMPORT -- a study's OWN override rows (round-trippable)
# -----------------------------------------------------------------------------
# export_settings_scoped(): every calib_settings override row the study owns,
#   across all sub-scopes (study/experiment/feature/antigen). This is the sparse
#   DATA of the cascade -- NOT resolved values -- so a reload reproduces exactly
#   the overrides without materialising __system__ defaults.
# import_settings_scoped(): re-apply exported rows to a target project/study via
#   set_setting() (per-row sub-scope preserved; '__none__' sentinels -> NULL).
#   reset_first=TRUE clears the target study's existing overrides first, for a
#   clean restore rather than a merge.
# =============================================================================
export_settings_scoped <- function(con, project, study) {
  .settings_q(con, sprintf(
    "SELECT project_id, study_accession, experiment_accession, feature, antigen,
            param_name, param_group, param_data_type,
            param_integer_value, param_numeric_value,
            param_boolean_value, param_character_value,
            param_user, updated_at
       FROM %s
      WHERE project_id = ($1)::int AND study_accession = $2
      ORDER BY experiment_accession, feature, antigen, param_group, param_name",
    .settings_tbl("calib_settings")),
    params = list(project, study))
}

# The resolved settings of an experiment, one row per (feature, antigen, param): the frame that
# fit_diag_fetch() returns as `settings` and that fit_diag_settings() returns for the input hash.
.fd_settings_frame <- function(con, project, study, experiment, lookup) {
  fa <- unique(lookup[intersect(c("feature", "antigen"), names(lookup))])
  do.call(rbind, lapply(seq_len(nrow(fa)), function(i) {
    r <- resolve_settings_scoped(con, project, study, experiment, feature = fa$feature[i], antigen = fa$antigen[i])
    r <- r[r$param_name %in% FD_SETTINGS, , drop = FALSE]
    if (!nrow(r)) return(NULL)
    data.frame(feature = fa$feature[i], antigen = fa$antigen[i], param = r$param_name,
               value = as.character(r$value_text), stringsAsFactors = FALSE)
  }))
}

#' Fetch every frame the fit-diagnostics report and the pattern engine read
#'
#' Runs the queries for one experiment: the curve registry, the effective settings
#' and their overrides, the raw header, the stored fits and their diagnostics, the
#' standards, blanks, gates and samples. Every piece is optional: a query that fails
#' (for example on a database that lacks a table) is reported as a message and the
#' piece is `NULL`, so the report says "not available" instead of failing. All values are
#' bound as query parameters.
#'
#' @param con A DBI connection to PostgreSQL (a `pool` object also works).
#' @param project,study,experiment The project id, study accession and experiment
#'   accession of the experiment.
#' @return A named list of data frames (or `NULL` for a piece that could not be read):
#'   `lookup`, `settings`, `overrides`, `study_settings`, `header`, `std`, `std_hook`,
#'   `std_strength`, `blanks`, `groups`, `fit`, `diag`, `hyper`, `param`, `gate`, `loo`,
#'   `run`, `std_wells`, `samples` and `diagnostics`.
#' @seealso [schema_uses()]
#' @export
# ---- fetch ------------------------------------------------------------------
# Every piece is optional: an older database may lack calib_fit_diag /
# calib_hyperparam, and the report should degrade to "not available", not fail.
fit_diag_fetch <- function(con, project, study, experiment) {
  try1 <- function(f) tryCatch(f(), error = function(e) { message("[fit-diag] ", conditionMessage(e)); NULL })
  groups <- try1(function() .calib_q(con, sprintf(
    "SELECT curve_id, multiplate_group_id FROM %s
      WHERE project_id = $1 AND study_accession = $2 AND experiment_accession = $3",
    .tbl("curve_lookup")), params = list(project, study, experiment)))
  lookup <- try1(function() fetch_curve_lookup_scoped(con, project, study, experiment))
  # Effective settings per (feature, antigen): the cascade can differ by antigen.
  settings <- try1(function() .fd_settings_frame(con, project, study, experiment, lookup))
  # Provenance: the override rows that exist for this experiment (any tier, with who/when)
  # and what the STUDY-level value is, so an experiment/feature/antigen override that
  # differs from it can be called out.
  overrides <- try1(function() {
    o <- export_settings_scoped(con, project, study)
    o <- o[o$param_name %in% FD_SETTINGS & o$experiment_accession %in% c("__none__", experiment), , drop = FALSE]
    if (!nrow(o)) return(NULL)
    val <- vapply(seq_len(nrow(o)), function(i) {
      if (!is.na(o$param_boolean_value[i])) tolower(as.character(o$param_boolean_value[i]))
      else if (!is.na(o$param_character_value[i])) as.character(o$param_character_value[i])
      else if (!is.na(o$param_numeric_value[i])) as.character(o$param_numeric_value[i])
      else as.character(o$param_integer_value[i])
    }, character(1))
    data.frame(experiment = o$experiment_accession, feature = o$feature, antigen = o$antigen,
               param = o$param_name, value = val, set_by = as.character(o$param_user),
               set_at = format(o$updated_at, "%Y-%m-%d %H:%M"), stringsAsFactors = FALSE)
  })
  study_settings <- try1(function() {
    r <- resolve_settings_scoped(con, project, study)
    r <- r[r$param_name %in% FD_SETTINGS, , drop = FALSE]
    data.frame(param = r$param_name, value = as.character(r$value_text), stringsAsFactors = FALSE)
  })
  list(
    lookup = lookup, settings = settings, overrides = overrides, study_settings = study_settings,
    header = try1(function() fetch_raw_header(con, project, study, experiment)),
    std    = try1(function() fetch_calib_standards_summary_scoped(con, project, study, experiment)),
    std_hook = try1(function() fetch_calib_standards_hook_scoped(con, project, study, experiment)),
    std_strength = try1(function() fetch_calib_standard_strength_scoped(con, project, study, experiment)),
    blanks = try1(function() fetch_calib_blanks_summary_scoped(con, project, study, experiment)),
    groups = groups,
    fit    = try1(function() fetch_calib_fit_scoped(con, project, study, experiment)),
    diag   = try1(function() fetch_calib_fit_diag_scoped(con, project, study, experiment)),
    hyper  = try1(function() fetch_calib_hyperparam_scoped(con, project, study, experiment)),
    param  = try1(function() fetch_calib_param_scoped(con, project, study, experiment)),
    gate   = try1(function() fetch_calib_gate_scoped(con, project, study, experiment)),
    loo    = try1(function() fetch_calib_loo_scoped(con, project, study, experiment)),
    run    = try1(function() fetch_calib_run_scoped(con, project, study, experiment)),
    # Frames for the pattern engine (pattern_engine.R). Each is optional: a pattern
    # that needs a missing one is reported as 'not assessed', never skipped silently.
    std_wells   = try1(function() fetch_calib_standards_scoped(con, project, study, experiment)),
    samples     = try1(function() fetch_calib_samples_scoped(con, project, study, experiment)),
    diagnostics = try1(function() fetch_calib_diagnostics_scoped(con, project, study, experiment)))
}
