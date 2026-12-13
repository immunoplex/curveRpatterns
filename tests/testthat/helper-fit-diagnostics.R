# Shared fixtures of the findings-engine tests (moved from I-SPI test-fit-diagnostics.R).

# Unit 1: 10 plates pooled in one job, P7 discordant and failing a gate, noisy sampler.
# Unit 2: 5 healthy plates from an earlier job.
mk_data <- function(bad_sampler = TRUE) {
  ids1 <- 1:10; ids2 <- 11:15
  ids  <- c(ids1, ids2)
  grp  <- c(rep("G", 10), rep("G", 5))             # same multiplate group, two jobs
  job  <- c(rep("J3", 10), rep("J1", 5))
  fit <- data.frame(curve_id = ids, method = "bayesian", model_name = "logistic4",
    is_best = TRUE, is_fallback = FALSE, eligible = ids != 7L, job_id = job,
    plateid = paste0("P", ids), antigen = "Ag", feature = "Abs", source = "Serum",
    wavelength = "delta", stringsAsFactors = FALSE)
  d_est <- ifelse(ids == 7L, 1.2, 3.0 + 0.05 * (ids %% 3))
  param <- do.call(rbind, lapply(seq_along(ids), function(i) data.frame(
    curve_id = ids[i], method = "bayesian", model_name = "logistic4",
    term = c("a", "b", "c", "d"),
    estimate = c(0.05, 1.0, 0.1 * (i %% 4), d_est[i]),
    std_error = c(0.01, 0.05, 0.05, if (ids[i] == 7L) 0.9 else 0.1), stringsAsFactors = FALSE)))
  diag <- data.frame(curve_id = ids, method = "bayesian", model_name = "logistic4",
    fit_seconds = ifelse(ids %in% ids1, 100, 40), fit_seed = ifelse(ids %in% ids1, 1, 2),
    converged = TRUE, rhat_max = ifelse(ids %in% ids1 & bad_sampler, 1.03, 1.001),
    ess_bulk_min = ifelse(ids %in% ids1 & bad_sampler, 250, 2000), ess_tail_min = 1500,
    n_divergent = ifelse(ids %in% ids1 & bad_sampler, 25L, 0L),
    pct_divergent = ifelse(ids %in% ids1 & bad_sampler, 0.6, 0),
    max_treedepth_hit = ifelse(ids %in% ids1 & bad_sampler, 12L, 0L), ebfmi_min = 0.9,
    stringsAsFactors = FALSE)
  hyper <- do.call(rbind, lapply(ids, function(cid) data.frame(
    curve_id = cid, method = "bayesian", model_name = "logistic4",
    term = c("mu_d", "sigma_d", "nu", "sigma_obs"),
    estimate = if (cid %in% ids1) c(2.9, 1.8, 3, 0.1) else c(3.0, 0.1, 30, 0.1),
    std_error = 0.1, q_lo = 0, q_hi = 1, stringsAsFactors = FALSE)))
  gate <- data.frame(curve_id = 7L, method = "bayesian", model_name = "logistic4",
    gate = "rel_se", passed = FALSE, detail = "SE/|est| 0.9 > 0.5", stringsAsFactors = FALSE)
  list(fit = fit, diag = diag, hyper = hyper, param = param, gate = gate,
       groups = data.frame(curve_id = ids, multiplate_group_id = grp), loo = NULL, run = NULL, lookup = NULL)
}

scale_frames <- function(d, raw_ids, log_ids, is_log_setting = "false", nu = 2.1) {
  ids <- d$fit$curve_id
  d$std <- data.frame(curve_id = ids, method = "bayesian", n_std = 8L, n_included = 8L,
    raw_min = 0.0075, raw_max = 3.65,
    dev_raw   = ifelse(ids %in% raw_ids, 0, 0.9),
    dev_log10 = ifelse(ids %in% log_ids, 0, 1.1), dev_ln = 2.5)
  d$settings <- data.frame(feature = "Abs", antigen = "Ag", param = "is_log_response",
                           value = is_log_setting, stringsAsFactors = FALSE)
  d$hyper$estimate[d$hyper$term == "nu"] <- nu
  d$run <- data.frame(job_id = c("J3", "J1"), params = c('{"use_heteroscedastic_noise": false}', "{}"))
  d
}

prov_frames <- function(assay = "absorbance", nu = 2.1) {
  d <- scale_frames(mk_data(), raw_ids = 1:15, log_ids = integer(0), is_log_setting = "false", nu = nu)
  d$header <- data.frame(experiment_accession = "E1", assay_response_variable = assay)
  d$study_settings <- data.frame(param = "is_log_response", value = "true")
  d$overrides <- data.frame(
    experiment = c("__none__", "E1"), feature = "__none__", antigen = "__none__",
    param = "is_log_response", value = c("true", "false"),
    set_by = c("analyst_a", "analyst_b"), set_at = c("11 Nov 04:05", "06 Nov 07:46"),
    stringsAsFactors = FALSE)
  d
}

# ---- noise model, response offset, blanks (an ELISA project) ---------------
elisa_frames <- function(params, raw_min = -0.004, blank_sd = 0.01, scale = "log10") {
  d <- scale_frames(mk_data(), raw_ids = if (scale == "raw") 1:15 else integer(0),
                    log_ids = if (scale == "log10") 1:15 else integer(0),
                    is_log_setting = if (scale == "log10") "true" else "false", nu = 30)
  d$std$raw_min <- raw_min
  d$header <- data.frame(experiment_accession = "E1", assay_response_variable = "absorbance")
  d$run <- data.frame(job_id = c("J3", "J1"), params = params)
  d$blanks <- data.frame(curve_id = d$fit$curve_id, method = "bayesian", n_blank = 2L,
                         n_blank_nonpos = 1L, blank_mean = 0.001, blank_sd = blank_sd)
  d
}
LEGACY <- '{"use_heteroscedastic_noise": false}'
NEWRUN <- '{"noise_model": "add_prop", "response_offset": 0.006, "response_adjustment": {"offset": 0.006, "n_nonpositive": 3, "blank_value": 0}}'
codes <- function(rep, unit_plates = 10L) {
  u <- Filter(function(i) i$n_plates == unit_plates, rep$units)[[1]]
  u$findings$finding
}

# ---- hook (prozone) handling (i-spi-compute 1.4.0) ----
hook_run <- function(handling, curves = NULL, cap = 0) {
  h <- list(handling = handling, source = "hook_handling", hook_mask_sd = 1,
            hook_mask_max_levels = cap)
  if (identical(handling, "mask")) {
    h$rule_version <- "1"; h$n_params <- 5L
    h$noise <- list(noise_model = "add_prop", sigma_add = 0.01, cv = 0.03)
    h$curves <- curves
  }
  as.character(jsonlite::toJSON(list(noise_model = "constant", hook = h), auto_unbox = TRUE))
}
hook_curves <- function() data.frame(
  curve_id = as.character(1:10), hook_detected = 1:10 %in% c(2, 3, 4), peak_rank = ifelse(1:10 %in% c(2, 3, 4), 3L, 1L),
  max_drop_sd = ifelse(1:10 %in% c(2, 3, 4), 6.2, 0), sd_source = "model",
  n_affected = ifelse(1:10 %in% c(2, 3, 4), 2L, 0L) + (1:10 == 3), n_masked = ifelse(1:10 %in% c(2, 3, 4), 2L, 0L),
  guard = ifelse(1:10 == 3, "cap", "none"), unresolved = 1:10 == 3, stringsAsFactors = FALSE)

hook_std <- function() data.frame(curve_id = 1:15, method = "bayesian", n_levels = 10L,
  peak_rank = ifelse(1:15 %in% c(5, 6), 3L, 1L), drop_log10 = ifelse(1:15 %in% c(5, 6), 0.2, ifelse(1:15 == 8, 0.02, 0)))

# ---- weak standard (help: data.results.weak_standard) ----
# Per-platform thresholds (FD_WEAK_THRESH): bead array very weak < 5x blank, weak
# < 10x, samples above >= 10% (info) / >= 30% (warn), headroom split at 10x;
# ELISA very weak < 3x, weak < 5x, samples above = assay ceiling; flow/ECL not judged.
# Unit J3 (plates 1-10): 1-2 very weak (4x), 3-4 weak signal (6x), 5-6 below the
# samples (42% above, plate 62x higher), 7-10 fine.
# Unit J1 (plates 11-15): 11-12 samples above a good standard (28%, plate 1.2x),
# 13 the same with 42% above (warning level), 14-15 fine.
strength <- function() {
  ids <- 1:15
  data.frame(curve_id = ids, method = "bayesian",
    std_top = ifelse(ids <= 2, 100, ifelse(ids <= 4, 150, ifelse(ids <= 6, 400, 12000))), std_bottom = 30,
    n_levels = 10L, blank_median = 25, n_samples = 72L,
    n_above = ifelse(ids %in% c(5, 6, 13), 30L, ifelse(ids %in% 11:12, 20L, 0L)),
    smp_p99 = 3000, plate_max = ifelse(ids %in% 5:6, 25000, ifelse(ids %in% 11:13, 14000, 15000)),
    stringsAsFactors = FALSE)
}
hdr <- function(arv, file = "plate.rbx") data.frame(assay_response_variable = arv, file_name = file)

low_run <- function(flag_ids, handling = "flag", na_ids = NULL, masked = FALSE) {
  l <- list(handling = handling, low_end_sd = 4, low_end_min_sd = 0.03, low_end_levels = 3, low_end_min_plates = 6,
            rule_version = "1", n_curves = 10, n_assessed = 10 - length(na_ids))
  if (length(flag_ids)) l$flags <- data.frame(curve_id = flag_ids, dilution = 1e5, rank_dilute = 1L,
    side = rep(c("high", "low"), length.out = length(flag_ids)), z = 6, deviation = 0.4,
    method = "cross_plate", masked = masked, guard = "none")
  if (length(na_ids)) l$not_assessed <- data.frame(curve_id = na_ids, reason = "fewer than 3 levels with enough plates")
  as.character(jsonlite::toJSON(list(noise_model = "constant", low_end = l), auto_unbox = TRUE))
}
unit10 <- function(rep) Filter(function(i) i$n_plates == 10L, rep$units)[[1]]
