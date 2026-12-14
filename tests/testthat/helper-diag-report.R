# helper-diag-report.R -- a small hand-made report and its run metadata, shared by the tests of
# fit_diag_tables() and of the writers.

hash_a <- function() fit_diag_input_hash(
  data.frame(table = "calib_fit", row_count = 3, latest_at = .POSIXct(1.7e9, tz = "UTC"), n_jobs = 1),
  data.frame(feature = "IgG", antigen = "A", param = "is_log_response", value = "true"))
meta_a <- function(...) utils::modifyList(list(project_id = 16L, study_accession = "S", experiment_accession = "E", hash = hash_a()), list(...))

# two fit units; the curves 1 and 2 are fitted by both methods
mini_report <- function() {
  unit <- function(name, method, ids, plates)
    list(unit = name, method = method, group = "00000000-0000-0000-0000-00000000000a", job_id = "J", n_plates = length(ids), plates = plates,
         curve_ids = as.character(ids), fallback_ids = character(), fallback = FALSE,
         tables = list(plate_params = data.frame(plate = plates, a = seq_along(ids) / 10),
                       population = data.frame(term = "mu", estimate = 1)))
  ev <- function(unit, curve_id, pattern, level, reason = "r")
    data.frame(unit = unit, curve_id = curve_id, pattern = pattern, title = "t", end = "upper", level = level,
               evidence_json = "{}", reason = reason, needs_missing = "", rule_version = "rv", assess = "partial",
               stringsAsFactors = FALSE)
  list(units = list(b = unit("bayes/G/J", "bayesian", 1:2, c("pa", "pb")),
                    f = unit("freq/G/J", "frequentist", 1:2, c("pa", "pb"))),
       findings = data.frame(unit = c("bayes/G/J", "(experiment)", "(experiment)"),
                             finding = c("sampler-divergences", "scale-mixed", "bayes-fails-freq-passes"),
                             severity = c("warn", "warn", "warn"), message = c("m1", "m2", "m3"),
                             evidence = "e", action = "a", card = c("L4", "", ""), stringsAsFactors = FALSE),
       experiment_curves = list("bayes-fails-freq-passes" = "2"),
       strategy = data.frame(unit = c("bayes/G/J", "(experiment)"), priority = c(1, 0), action = c("do a", "do b"),
                             why = c("w1", "w2"), stringsAsFactors = FALSE),
       available = c(fit = TRUE, diag = FALSE),
       patterns = list(ok = TRUE, error = NULL, eval = rbind(
         ev("bayes/G/J", NA, "P1", "not_detected"), ev("freq/G/J", NA, "P1", "detected"),
         ev("bayes/G/J", NA, "L4", "not_detected"), ev("freq/G/J", NA, "L4", "not_detected"),
         ev("bayes/G/J", "1", "L4", "detected", "curve one"), ev("bayes/G/J", "2", "L4", "not_detected", "curve two"))))
}
