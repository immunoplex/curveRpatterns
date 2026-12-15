# =============================================================================
# api_tables.R -- fit_diag_tables(): the rows of one evaluation, ready to be written.
#
# THE BASIS RULE (curveRcore 0.16.0): every stored diagnostic is about one curve_id of
# curve_lookup and one method. The engine works per fit unit (the curves of one method,
# multiplate group and fit job fitted together), so this function EXPANDS the report onto the
# curves: a result computed for a curve is stored with basis 'curve'; a result computed for
# the fit unit is COPIED onto each member curve with basis 'fit group'; a result about the
# whole experiment is copied onto every evaluated curve with basis 'experiment'. Nothing
# copies a column of curve_lookup: readers join on curve_id.
#
# Pure R: no database access. The frames have the columns of the calib_diag_* tables of
# curveRcore 0.16.0, without run_id (the writer adds it).
# =============================================================================

.EXPERIMENT_NAME <- "(experiment)"

# The evidence labels of a card, as the card library stores them (calib_diag_card.evidence_labels):
# Shown, Supported, Hypothesis, Convention, in that order, joined by ", ".
.card_evidence_labels <- function(cd) paste(cd_labels(cd), collapse = ", ")

.tbl_na <- function(x) { x <- as.character(x); x[!nzchar(x)] <- NA_character_; x }

# JSON as the pattern evidence is written (full precision, empty as null).
.dt_json <- function(x)
  as.character(jsonlite::toJSON(x, auto_unbox = TRUE, null = "null", na = "null", digits = NA, dataframe = "rows"))

# One curve's detail: its own slice of the unit's tables and flags. The part shared by the curves of the
# unit is NOT copied here (curveRcore 0.17.0): it is one row of calib_diag_group, see .group_detail().
# `i` is the position of the curve in the unit.
.curve_detail <- function(u, i) {
  plate <- u$plates[i]
  per_plate <- Filter(function(t) is.data.frame(t) && "plate" %in% names(t), u$tables)
  group_tabs <- Filter(function(t) !(is.data.frame(t) && "plate" %in% names(t)), u$tables)
  flags <- Filter(function(nm) plate %in% u[[nm]], intersect(c("ineligible_plates", "outlier_plates", "weak_plates"), names(u)))
  curve <- list(plate = plate,
                is_fallback = u$curve_ids[i] %in% u$fallback_ids,
                flags = unlist(flags, use.names = FALSE),
                tables = lapply(per_plate, function(t) t[as.character(t$plate) == plate, , drop = FALSE]))
  .dt_json(curve)
}

# The part shared by the curves of a fit unit: stored once per run, multiplate group, method and fit job.
# `patterns` is the unit's own pattern results (see .unit_patterns()): what was judged about the unit as
# a whole, such as the count of its curves with a pattern detected. Each curve keeps its own verdict in
# calib_diag_pattern; this is the unit-level summary a reader shows once per group.
.group_detail <- function(u, patterns = NULL) {
  group_tabs <- Filter(function(t) !(is.data.frame(t) && "plate" %in% names(t)), u$tables)
  drop <- c("findings", "strategy", "tables", "curve_ids", "plates", "fallback_ids")
  g <- c(u[setdiff(names(u), drop)], list(tables = group_tabs, plates = u$plates))
  if (length(patterns)) g$patterns <- patterns
  .dt_json(g)
}

# The unit-level rows of the pattern evaluation (the rows that carry no curve), for one fit unit, as a
# list keyed by pattern id: level, reason, needs_missing, assess and the evidence (counts of curves
# detected, indicated, not detected and not assessed, and what the detector measured).
.unit_patterns <- function(report, unit) {
  p <- report$patterns
  if (!isTRUE(p$ok) || is.null(p$eval) || !nrow(p$eval)) return(NULL)
  x <- p$eval[is.na(p$eval$curve_id) & p$eval$unit == unit, , drop = FALSE]
  if (!nrow(x)) return(NULL)
  x <- x[order(match(x$pattern, PATTERN_IDS)), , drop = FALSE]
  out <- lapply(seq_len(nrow(x)), function(i) {
    ev <- tryCatch(jsonlite::fromJSON(x$evidence_json[i], simplifyVector = FALSE), error = function(e) NULL)
    list(level = x$level[i], reason = x$reason[i], needs_missing = .tbl_na(x$needs_missing[i]),
         assess = if ("assess" %in% names(x)) x$assess[i] else NULL, evidence = ev)
  })
  stats::setNames(out, x$pattern)
}

#' The rows of one evaluation, per curve and method
#'
#' Turns a report from [fit_diag_report()] (run with `all_curves = TRUE`) into the data frames
#' that are stored: one run header row and the rows of `calib_diag_curve`, `calib_diag_pattern`,
#' `calib_diag_finding` and `calib_diag_action`, every one of them about a `curve_id` and a `method`
#' (the basis rule of curveRcore 0.16.0). The report is made per fit unit, so the function expands it:
#' \itemize{
#'   \item a result computed for a curve is stored with `basis = "curve"`;
#'   \item a result computed for the fit unit (the curves of one method, multiplate group and fit
#'     job, fitted together) is copied onto each member curve with `basis = "fit group"`;
#'   \item a result about the whole experiment is copied onto every evaluated curve with
#'     `basis = "experiment"`; a result that names its curves (a Bayesian fit that fails where the
#'     frequentist fit of the same curve is fine) goes only to those curves, with `basis = "curve"`.
#' }
#' Every curve that was evaluated has a row in `curve`, with or without a finding, and every
#' pattern has a row for every curve, so "not assessed" is never silence. No column of
#' `curve_lookup` is copied. The rows are checked with `curveRcore::validate_diag_table()` before they
#' are returned, so a batch that the contract would refuse is caught here.
#'
#' @param report A report from [fit_diag_report()]. Use `all_curves = TRUE`, so that the detectors
#'   that compute per curve give a row for every curve; with the default, such a pattern is copied
#'   from its fit unit for the curves where it did not fire.
#' @param run_meta A list: `project_id`, `study_accession`, `experiment_accession` (required);
#'   `hash`, the list from [fit_diag_input_hash()] (required); `stamps`, the list from
#'   [fit_diag_stamps()]; `seconds`, `source_job_id` and `trigger` (all optional).
#' @return A list of data frames: `run` (one row, the columns of `calib_diag_run` that the writer
#'   fills in), `curve`, `group` (one row per multiplate group, method and fit job, the fit unit: the
#'   part shared by the curves fitted together, stored once; a curve finds its row by its own `fit_job_id`), `pattern`, `finding` and `action` (the columns of the
#'   tables, without `run_id`). Every table but `group` is keyed by `curve_id` and `method`. Stops with an error of class `fit_diag_no_fits` if the report has no fit units: an experiment
#'   without fits has nothing to evaluate, and nothing is stored for it. A caller that expects
#'   this (the worker) catches the class and treats the experiment as skipped, not failed; any other error is a real failure.
#'   Which curves have no fit is answered by [fit_diag_curve_status()], not by a stored row.
#' @seealso [fit_diag_report()], [fit_diag_input_hash()]
#' @export
fit_diag_tables <- function(report, run_meta) {
  need <- c("project_id", "study_accession", "experiment_accession", "hash")
  miss <- setdiff(need, names(run_meta))
  if (length(miss)) stop("fit_diag_tables: run_meta lacks ", paste(miss, collapse = ", "), call. = FALSE)
  units <- report$units
  if (!length(units))
    stop(structure(class = c("fit_diag_no_fits", "error", "condition"),
                   list(message = "fit_diag_tables: the report has no fit units (no fits to evaluate)", call = NULL)))

  # ---- curve: one row per curve and method ---------------------------------------------------
  curve <- do.call(rbind, lapply(units, function(u) {
    n <- length(u$curve_ids)
    data.frame(unit = u$unit, curve_id = as.numeric(u$curve_ids), method = u$method,
               fit_job_id = u$job_id, is_fallback = u$curve_ids %in% u$fallback_ids,
               basis_group_size = n,
               detail_json = vapply(seq_len(n), function(i) .curve_detail(u, i), character(1)),
               stringsAsFactors = FALSE)
  }))
  rownames(curve) <- NULL
  key <- paste(curve$curve_id, curve$method)
  if (anyDuplicated(key)) stop("fit_diag_tables: a curve appears in two fit units of one method", call. = FALSE)

  # ---- group: the part shared by the curves of a fit unit, once (curveRcore 0.17.0) ----------
  grp <- do.call(rbind, lapply(units, function(u)
    data.frame(multiplate_group_id = as.character(u$group), method = u$method, fit_job_id = as.character(u$job_id),
               n_curves = length(u$curve_ids), group_json = .group_detail(u, .unit_patterns(report, u$unit)), stringsAsFactors = FALSE)))
  rownames(grp) <- NULL
  if (anyDuplicated(paste(grp$multiplate_group_id, grp$method, grp$fit_job_id)))
    stop("fit_diag_tables: two fit units have the same multiplate group, method and fit job (the group table is keyed by all three)", call. = FALSE)

  # ---- pattern: 19 rows per curve and method -------------------------------------------------
  pat <- .tables_patterns(report, curve)
  # ---- finding and action --------------------------------------------------------------------
  fnd <- .tables_findings(report, curve)
  act <- .tables_actions(report, curve)

  # ---- run header ----------------------------------------------------------------------------
  h <- run_meta$hash; st <- run_meta$stamps
  pat_ok <- isTRUE(report$patterns$ok)
  avail <- c(as.list(report$available), list(patterns_ok = pat_ok,
             patterns_error = if (pat_ok) NULL else as.character(.fd_or(report$patterns$error, NA_character_))))
  or_na <- function(x, na) if (is.null(x) || !length(x)) na else x
  run <- data.frame(
    project_id = as.integer(run_meta$project_id), study_accession = as.character(run_meta$study_accession),
    experiment_accession = as.character(run_meta$experiment_accession), status = "ok", error = NA_character_,
    seconds = as.numeric(or_na(run_meta$seconds, NA_real_)), input_hash = h$input_hash,
    fit_fingerprint = h$fit_fingerprint, settings_fingerprint = h$settings_fingerprint,
    fits_latest_at = as.POSIXct(or_na(st$fits_latest_at, as.POSIXct(NA, tz = "UTC")), tz = "UTC"),
    fits_row_count = as.numeric(or_na(st$fits_row_count, NA_real_)),
    settings_latest_at = as.POSIXct(or_na(st$settings_latest_at, as.POSIXct(NA, tz = "UTC")), tz = "UTC"),
    settings_row_count = as.numeric(or_na(st$settings_row_count, NA_real_)),
    rule_version = h$rule_version, report_version = h$report_version, engine_version = h$engine_version,
    thresholds_hash = h$thresholds_hash, available_json = .dt_json(avail), n_curves = nrow(curve),
    source_job_id = as.character(or_na(run_meta$source_job_id, NA_character_)),
    trigger = as.character(or_na(run_meta$trigger, NA_character_)), stringsAsFactors = FALSE)

  curve$unit <- NULL
  out <- list(run = run, curve = curve, group = grp, pattern = pat, finding = fnd, action = act)
  # the contract refuses what it does not accept: check before the writer sees it
  curveRcore::validate_diag_table(run, "run")
  for (nm in c("curve", "group", "pattern", "finding", "action")) {
    x <- out[[nm]]; x$run_id <- rep(0, nrow(x))
    curveRcore::validate_diag_table(x, nm)
  }
  out
}

# ---- patterns: per curve and method ---------------------------------------------------------
.tables_patterns <- function(report, curve) {
  cols <- c("curve_id", "method", "pattern", "basis", "level", "evidence_label", "evidence_json",
            "reason", "needs_missing", "assess")
  empty <- stats::setNames(data.frame(numeric(), character(), character(), character(), character(),
                                      character(), character(), character(), character(), character(),
                                      stringsAsFactors = FALSE), cols)
  p <- report$patterns
  if (!isTRUE(p$ok) || is.null(p$eval) || !nrow(p$eval)) return(empty)
  ev <- p$eval
  cards <- pattern_cards()
  labels <- vapply(cards, .card_evidence_labels, character(1))
  unit_rows <- ev[is.na(ev$curve_id), setdiff(names(ev), "curve_id"), drop = FALSE]   # the unit's rows carry no curve
  curve_rows <- ev[!is.na(ev$curve_id), , drop = FALSE]
  # every curve gets the rows of its unit (fit group) ...
  x <- merge(curve[c("unit", "curve_id", "method")], unit_rows, by = "unit", sort = FALSE)
  x$basis <- "fit group"
  # ... and a row computed for the curve itself replaces it (curve)
  k <- paste(x$unit, .cid_chr(x$curve_id), x$pattern)
  ck <- paste(curve_rows$unit, curve_rows$curve_id, curve_rows$pattern)
  m <- match(ck, k)
  if (anyNA(m)) stop("fit_diag_tables: a curve-level pattern row has no fit unit row", call. = FALSE)
  keep <- c("level", "evidence_json", "reason", "needs_missing")
  x[m, keep] <- curve_rows[keep]
  x$basis[m] <- "curve"
  x$evidence_label <- unname(labels[x$pattern])
  x$needs_missing <- .tbl_na(x$needs_missing)
  x <- x[order(match(x$pattern, PATTERN_IDS), x$curve_id, x$method), , drop = FALSE]
  out <- x[cols]; rownames(out) <- NULL
  out
}

# curve ids as the text the engine uses for them (whole numbers, no exponent)
.cid_chr <- function(x) format(x, scientific = FALSE, trim = TRUE)

# ---- findings: unit findings copied to member curves, experiment findings to all ------------------
.tables_findings <- function(report, curve) {
  cols <- c("curve_id", "method", "finding", "basis", "severity", "message", "evidence", "action", "card", "short_message")
  f <- report$findings
  if (is.null(f) || !nrow(f)) return(stats::setNames(data.frame(numeric(), character(), character(), character(), character(),
      character(), character(), character(), character(), character(), stringsAsFactors = FALSE), cols))
  map <- tryCatch(finding_card_map(), error = function(e) NULL)
  f$short_message <- if (is.null(map)) NA_character_ else map$short_message[match(f$finding, map$finding)]
  f$card <- .tbl_na(f$card)
  parts <- list()
  # a finding of a fit unit: copied onto each member curve
  fu <- f[f$unit != .EXPERIMENT_NAME, , drop = FALSE]
  if (nrow(fu)) {
    x <- merge(curve[c("unit", "curve_id", "method")], fu, by = "unit", sort = FALSE)
    x$basis <- "fit group"; parts[[length(parts) + 1L]] <- x
  }
  # a finding about the whole experiment
  fe <- f[f$unit == .EXPERIMENT_NAME, , drop = FALSE]
  named <- report$experiment_curves
  for (i in seq_len(nrow(fe))) {
    id <- fe$finding[i]
    if (!is.null(named[[id]])) {                 # it names its curves: only those (Bayesian) curves
      tgt <- curve[curve$method == "bayesian" & .cid_chr(curve$curve_id) %in% as.character(named[[id]]), , drop = FALSE]
      b <- "curve"
    } else { tgt <- curve; b <- "experiment" }
    if (nrow(tgt)) {
      x <- cbind(tgt[c("unit", "curve_id", "method")], fe[i, setdiff(names(fe), "unit"), drop = FALSE], row.names = NULL)
      x$basis <- b; parts[[length(parts) + 1L]] <- x
    }
  }
  out <- do.call(rbind, parts)
  if (is.null(out)) out <- stats::setNames(data.frame(matrix(ncol = length(cols), nrow = 0)), cols)
  out <- out[order(out$finding, out$curve_id, out$method), , drop = FALSE]
  out <- out[cols]; rownames(out) <- NULL
  out
}

# ---- actions: the strategy, expanded like the findings ----------------------------------------------
.tables_actions <- function(report, curve) {
  cols <- c("curve_id", "method", "priority", "action", "basis", "why")
  s <- report$strategy
  if (is.null(s) || !nrow(s)) return(stats::setNames(data.frame(numeric(), character(), integer(), character(), character(), character(),
                                                               stringsAsFactors = FALSE), cols))
  s$priority <- as.integer(s$priority)
  parts <- list()
  su <- s[s$unit != .EXPERIMENT_NAME, , drop = FALSE]
  if (nrow(su)) { x <- merge(curve[c("unit", "curve_id", "method")], su, by = "unit", sort = FALSE); x$basis <- "fit group"; parts[[1L]] <- x }
  se <- s[s$unit == .EXPERIMENT_NAME, , drop = FALSE]
  for (i in seq_len(nrow(se))) {
    x <- cbind(curve[c("unit", "curve_id", "method")], se[i, setdiff(names(se), "unit"), drop = FALSE], row.names = NULL)
    x$basis <- "experiment"; parts[[length(parts) + 1L]] <- x
  }
  out <- do.call(rbind, parts)
  out <- out[order(out$priority, out$curve_id, out$method, out$action), , drop = FALSE]
  out <- out[cols]; rownames(out) <- NULL
  out
}
