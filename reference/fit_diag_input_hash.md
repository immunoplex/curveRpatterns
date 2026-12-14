# The input hash of an evaluation

Combines what the evaluation depends on into one fingerprint: the stored
fits (from
[`fit_diag_stamps()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_stamps.md)),
the resolved settings (from
[`fit_diag_settings()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_settings.md))
and the rules
([`fit_diag_rule_info()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_rule_info.md)).
The same inputs give the same hash on every machine. A stored evaluation
is current when its `input_hash` equals the one computed now.

## Usage

``` r
fit_diag_input_hash(stamps, settings, rules = fit_diag_rule_info())
```

## Arguments

- stamps:

  The list from
  [`fit_diag_stamps()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_stamps.md)
  (or its `stamps` data frame).

- settings:

  The data frame from
  [`fit_diag_settings()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_settings.md).

- rules:

  The list from
  [`fit_diag_rule_info()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_rule_info.md)
  (default: this installation).

## Value

A list: `fit_fingerprint`, `settings_fingerprint`, `rule_version`,
`report_version`, `engine_version`, `thresholds_hash` and `input_hash`,
each a string.

## Examples

``` r
stamps <- data.frame(table = "calib_fit", row_count = 3, latest_at = .POSIXct(1.7e9, tz = "UTC"), n_jobs = 1)
set <- data.frame(feature = "IgG", antigen = "A", param = "is_log_response", value = "true")
h <- fit_diag_input_hash(stamps, set)
identical(h$input_hash, fit_diag_input_hash(stamps, set)$input_hash)
#> [1] TRUE
```
