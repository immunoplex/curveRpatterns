# =============================================================================
# schema_uses.R -- what the fetch queries read, declared for curveRcore::check_schema().
#
# The declaration was derived from the SQL of fetch.R (every column the SQL names, with the
# alias of its table resolved) and, for the tables the SQL reads with `*` or `t.*`, from the
# columns that the engine and the report then use (R/report.R, R/engine.R). The tests check
# both parts: every column that the SQL names is declared, and a database loaded from the
# curveRcore snapshot passes check_schema() with this list.
# =============================================================================

# Natural key of the curve registry, read by every query that joins `curve_lookup`.
.uses_nk <- c("project_id", "study_accession", "experiment_accession", "plateid", "plate",
              "nominal_sample_dilution", "source", "wavelength", "antigen", "feature")
.uses_scope <- c("project_id", "study_accession", "experiment_accession")

# Tables (base tables). Each entry: the columns the queries and the code that reads the
# result need. `*` means the query selects everything and these are the columns used.
.uses_tables <- list(
  curve_lookup     = c("curve_id", "multiplate_group_id", .uses_nk),
  # calib_* tables are read with `t.*` through .fetch_calib_scoped (with the curve_lookup columns)
  calib_fit        = c("curve_id", "method", "model_name", "is_best", "is_fallback", "eligible", "job_id", "created_at"),
  calib_fit_diag   = c("curve_id", "method", "fit_seed", "fit_seconds", "rhat_max", "ess_bulk_min",
                       "ess_tail_min", "n_divergent", "pct_divergent", "max_treedepth_hit", "ebfmi_min",
                       "converged", "hessian_condition_number"),
  calib_hyperparam = c("curve_id", "method", "term", "estimate", "std_error", "q_lo", "q_hi"),
  calib_param      = c("curve_id", "method", "model_name", "term", "estimate", "std_error"),
  calib_gate       = c("curve_id", "method", "model_name", "gate", "passed", "detail"),
  calib_loo        = c("curve_id", "model_name", "pareto_k_bad", "pareto_k_vbad"),
  calib_samples    = c("curve_id", "method", "sampleid", "patientid", "timeperiod", "dilution",
                       "final_concentration", "predicted_log10_concentration", "censor_class", "job_id", "created_at"),
  calib_diagnostics = c("curve_id", "method", "lloq_log10"),
  calib_standards  = c("curve_id", "method", "well", "dilution", "response_model", "assay_response_raw",
                       "included", "exclusion_reason", "job_id", "created_at"),
  calib_blanks     = c("curve_id", "method", "included", "assay_response_raw"),
  # reached through calib_fit.job_id (calib_run has no curve_id)
  calib_run        = c("job_id", "params", "started_at"),
  # raw tables: the header is read with `*` and the platform rule uses two columns; the
  # sample and standard tables are read by the weak-standard query
  xmap_header      = c(.uses_scope, "assay_response_variable", "file_name"),
  xmap_sample      = c(.uses_scope, "plateid", "antigen", "feature", "wavelength", "antibody_mfi", "masked"),
  xmap_standard    = c(.uses_scope, "plateid", "antibody_mfi"),
  # the settings cascade
  calib_settings   = c("project_id", "study_accession", "experiment_accession", "feature", "antigen",
                       "param_name", "param_group", "param_data_type", "param_integer_value",
                       "param_numeric_value", "param_boolean_value", "param_character_value",
                       "param_user", "updated_at"),
  calib_settings_meta = c("param_name", "param_group", "param_label", "param_control_type",
                          "param_choices_list"))

# Objects the queries read that are not base tables: check_schema() looks at tables only, so
# they are listed here and checked by the tests. The view has the columns of curve_lookup that
# the registry query selects; the function returns the columns named.
.uses_views <- list(curve_lookup_unmasked = c("curve_id", .uses_nk))
.uses_functions <- list(resolve_settings = c("param_name", "param_data_type", "value_text", "tier_rank"))

#' The tables and columns the fetch queries read
#'
#' The declaration of what [fit_diag_fetch()] reads from the database, in the form
#' `curveRcore::check_schema()` takes as `uses`: a named list, the table as
#' `"schema.table"`, each with the character vector of the columns the queries and the
#' code that uses their result need. A program that embeds the package can check its
#' database with `curveRcore::check_schema(con, schema_uses())` before it fetches.
#'
#' `check_schema()` reads base tables only. The view that the registry query reads
#' (`curve_lookup_unmasked`) and the settings function (`resolve_settings`) are returned
#' as the attributes `"views"` and `"functions"` (a named list of columns), so that a
#' caller can check them in its own way; the tests of the package do.
#'
#' @param schema The schema of the tables (default: the option
#'   `curveRpatterns.calib_schema`, otherwise `madi_results`).
#' @return A named list of character vectors, with the attributes `"views"` and `"functions"`.
#' @examples
#' names(schema_uses())
#' schema_uses()[["madi_results.calib_fit"]]
#' @export
schema_uses <- function(schema = .calib_schema()) {
  out <- stats::setNames(.uses_tables, paste0(schema, ".", names(.uses_tables)))
  attr(out, "views") <- stats::setNames(.uses_views, paste0(schema, ".", names(.uses_views)))
  attr(out, "functions") <- stats::setNames(.uses_functions, paste0(schema, ".", names(.uses_functions)))
  out
}

#' Check a database against what the fetch queries read
#'
#' Runs `curveRcore::check_schema()` with [schema_uses()]: every declared table and column
#' must exist, and where the curveRcore data contract describes a table, the column must have
#' the type and the nullability the contract gives. It reads only. Call it before
#' [fit_diag_fetch()] to learn that a database is older than the package, rather than from
#' pieces that come back empty.
#'
#' @param con A DBI connection to PostgreSQL.
#' @param error If `TRUE` (default), stop when anything is wrong.
#' @return A data frame of problems (`table`, `column`, `problem`) of class `"schema_check"`,
#'   invisibly when there is none. Views and the settings function are not checked here (see
#'   [schema_uses()]).
#' @export
check_fetch_schema <- function(con, error = TRUE) {
  curveRcore::check_schema(con, schema_uses(), error = error)
}
