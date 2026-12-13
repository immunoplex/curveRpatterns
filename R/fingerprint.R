# =============================================================================
# fingerprint.R -- the input fingerprint of a pattern evaluation (design note,
# "Staleness"). One function computes it, so the compute worker and the app get the
# same value for the same inputs. A stored evaluation is current when its
# `input_hash` equals the one computed now; otherwise it is stale.
#
# `input_hash` combines three fingerprints:
#   fits      what the stored fits, standards and samples of the experiment are
#             (counts and the latest change stamp per table, from the caller)
#   settings  the resolved settings rows of the experiment
#   rules     the rule version, the report version, the package version and a hash
#             of every threshold
#
# Pure R. The queries that produce the `fits` and `settings` frames belong to the
# fetch layer (a later step); every function here takes plain data.
# =============================================================================

# Canonical text of a value: lists by name order, data frames by row content (rows
# sorted, columns in name order), numbers at full precision, NA written out, so the
# same content gives the same text on every machine.
.fp_canon <- function(x) {
  if (is.data.frame(x)) {
    x <- x[, sort(names(x)), drop = FALSE]
    x[] <- lapply(x, function(col) if (is.factor(col)) as.character(col) else col)
    if (nrow(x) > 1L) x <- x[do.call(order, c(unname(as.list(x)), list(method = "radix"))), , drop = FALSE]
    rownames(x) <- NULL
    return(list(df = lapply(x, function(col) lapply(col, .fp_scalar))))
  }
  if (is.list(x)) {
    if (!is.null(names(x))) x <- x[order(names(x), method = "radix")]
    return(lapply(x, .fp_canon))
  }
  lapply(x, .fp_scalar)
}
.fp_scalar <- function(v) {
  if (is.na(v)) return("<NA>")
  if (inherits(v, c("POSIXt", "Date"))) return(format(v, "%Y-%m-%dT%H:%M:%OS6", tz = "UTC"))
  if (is.numeric(v)) return(format(v, digits = 17, scientific = FALSE, trim = TRUE))
  as.character(v)
}

# SHA-256 (hex) of the canonical text of any value.
.fp_hash <- function(x) {
  txt <- jsonlite::toJSON(.fp_canon(x), auto_unbox = TRUE, null = "null", digits = NA)
  digest::digest(as.character(txt), algo = "sha256", serialize = FALSE)
}

#' Fingerprint of the rules of the evaluation
#'
#' Combines the pattern rule version, the report version, the package version and a
#' hash of every threshold (the accepted pattern thresholds, the report thresholds and
#' the weak-standard thresholds). A change to a card rule, a threshold or a detector
#' changes it.
#'
#' @param thresh The accepted pattern thresholds (default `PATTERN_THRESH`).
#' @param version The package version string (default: the installed version).
#' @return A named list: `rule_version`, `report_version`, `package_version`,
#'   `thresholds_hash` and `hash`, the SHA-256 of the four.
#' @noRd
pattern_rules_fingerprint <- function(thresh = PATTERN_THRESH,
                                      version = as.character(utils::packageVersion("curveRpatterns"))) {
  th <- .fp_hash(list(pattern = lapply(thresh, function(t) t$value),
                      report = FD_THRESH, weak = FD_WEAK_THRESH))
  parts <- list(rule_version = PATTERN_RULE_VERSION, report_version = FD_REPORT_VERSION,
                package_version = version, thresholds_hash = th)
  c(parts, list(hash = .fp_hash(parts)))
}

#' Fingerprint of the resolved settings of an experiment
#'
#' @param settings A data frame of the resolved settings rows (any columns; the same
#'   columns for the worker and the app). Row order does not matter. `NULL` or no
#'   rows give the fingerprint of "no settings".
#' @return A SHA-256 hex string.
#' @noRd
settings_fingerprint <- function(settings) {
  if (is.null(settings)) settings <- data.frame()
  .fp_hash(settings)
}

#' Fingerprint of the stored fits of an experiment
#'
#' @param stamps A data frame with one row per table (`calib_fit`, `calib_standards`,
#'   `calib_samples`) and the figures the caller read for it: the row count and the
#'   latest change stamp. Row order does not matter.
#' @return A SHA-256 hex string.
#' @noRd
fits_fingerprint <- function(stamps) {
  if (is.null(stamps)) stamps <- data.frame()
  .fp_hash(stamps)
}

#' The input hash of a pattern evaluation
#'
#' @param fits Output of `fits_fingerprint()`.
#' @param settings Output of `settings_fingerprint()`.
#' @param rules Output of `pattern_rules_fingerprint()` (its `hash` is used).
#' @return A list: the three parts and `input_hash`, the SHA-256 of the three.
#' @noRd
pattern_input_hash <- function(fits, settings, rules = pattern_rules_fingerprint()) {
  parts <- list(fits = fits, settings = settings, rules = rules$hash)
  c(parts, list(input_hash = .fp_hash(parts)))
}
