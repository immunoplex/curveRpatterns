stamps <- data.frame(table = c("calib_fit", "calib_standards", "calib_samples"),
                     n = c(120L, 960L, 5400L),
                     latest = c("stamp-a1", "stamp-b1", "stamp-c1"),
                     stringsAsFactors = FALSE)
sett <- data.frame(param_name = c("a", "b", "c"), value_text = c("1", "TRUE", "mask"), stringsAsFactors = FALSE)

test_that("a hash is a 64-character SHA-256 and does not change between calls", {
  h <- settings_fingerprint(sett)
  expect_match(h, "^[0-9a-f]{64}$")
  expect_identical(h, settings_fingerprint(sett))
})

test_that("row order and factor versus character do not change a fingerprint", {
  expect_identical(settings_fingerprint(sett), settings_fingerprint(sett[3:1, ]))
  s2 <- sett; s2$param_name <- factor(s2$param_name)
  expect_identical(settings_fingerprint(sett), settings_fingerprint(s2))
  expect_identical(fits_fingerprint(stamps), fits_fingerprint(stamps[c(2, 3, 1), ]))
})

test_that("a settings change alone changes the settings fingerprint", {
  s2 <- sett; s2$value_text[3] <- "keep"
  expect_false(identical(settings_fingerprint(sett), settings_fingerprint(s2)))
  expect_false(identical(settings_fingerprint(sett), settings_fingerprint(sett[-1, ])))
})

test_that("a refit (a new change stamp or count) changes the fits fingerprint", {
  st2 <- stamps; st2$latest[1] <- "stamp-a2"
  expect_false(identical(fits_fingerprint(stamps), fits_fingerprint(st2)))
  st3 <- stamps; st3$n[2] <- 962L
  expect_false(identical(fits_fingerprint(stamps), fits_fingerprint(st3)))
})

test_that("no settings and no stamps give a defined fingerprint", {
  expect_match(settings_fingerprint(NULL), "^[0-9a-f]{64}$")
  expect_identical(settings_fingerprint(NULL), settings_fingerprint(data.frame()))
  expect_match(fits_fingerprint(NULL), "^[0-9a-f]{64}$")
})

test_that("the rules fingerprint carries the versions and changes with a threshold, a version or the package version", {
  r <- pattern_rules_fingerprint()
  expect_identical(r$rule_version, PATTERN_RULE_VERSION)
  expect_identical(r$report_version, FD_REPORT_VERSION)
  expect_match(r$hash, "^[0-9a-f]{64}$")
  expect_identical(r$hash, pattern_rules_fingerprint()$hash)
  th <- PATTERN_THRESH; th$p3_headroom_max$value <- th$p3_headroom_max$value + 0.5
  expect_false(identical(r$hash, pattern_rules_fingerprint(thresh = th)$hash))
  expect_false(identical(r$hash, pattern_rules_fingerprint(version = "99.0.0")$hash))
  expect_identical(r$thresholds_hash, pattern_rules_fingerprint(version = "99.0.0")$thresholds_hash)
})

test_that("the input hash changes when any of the three parts changes, and not otherwise", {
  f <- fits_fingerprint(stamps); s <- settings_fingerprint(sett); r <- pattern_rules_fingerprint()
  h <- pattern_input_hash(f, s, r)
  expect_match(h$input_hash, "^[0-9a-f]{64}$")
  expect_identical(h$input_hash, pattern_input_hash(f, s, r)$input_hash)
  s2 <- sett; s2$value_text[1] <- "2"
  expect_false(identical(h$input_hash, pattern_input_hash(f, settings_fingerprint(s2), r)$input_hash))
  expect_false(identical(h$input_hash, pattern_input_hash(fits_fingerprint(stamps[-1, ]), s, r)$input_hash))
  expect_false(identical(h$input_hash, pattern_input_hash(f, s, pattern_rules_fingerprint(version = "99.0.0"))$input_hash))
})

test_that("numbers are written at full precision, so a tiny change is seen", {
  a <- data.frame(x = 0.1 + 0.2); b <- data.frame(x = 0.3)
  expect_false(identical(settings_fingerprint(a), settings_fingerprint(b)))
  expect_identical(settings_fingerprint(data.frame(x = 1)), settings_fingerprint(data.frame(x = 1L)))
})
