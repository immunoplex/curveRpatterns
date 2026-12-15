# The rows of one evaluation, per curve and method

Turns a report from
[`fit_diag_report()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_report.md)
(run with `all_curves = TRUE`) into the data frames that are stored: one
run header row and the rows of `calib_diag_curve`, `calib_diag_pattern`,
`calib_diag_finding` and `calib_diag_action`, every one of them about a
`curve_id` and a `method` (the basis rule of curveRcore 0.16.0). The
report is made per fit unit, so the function expands it:

- a result computed for a curve is stored with `basis = "curve"`;

- a result computed for the fit unit (the curves of one method,
  multiplate group and fit job, fitted together) is copied onto each
  member curve with `basis = "fit group"`;

- a result about the whole experiment is copied onto every evaluated
  curve with `basis = "experiment"`; a result that names its curves (a
  Bayesian fit that fails where the frequentist fit of the same curve is
  fine) goes only to those curves, with `basis = "curve"`.

Every curve that was evaluated has a row in `curve`, with or without a
finding, and every pattern has a row for every curve, so "not assessed"
is never silence. No column of `curve_lookup` is copied. The rows are
checked with
[`curveRcore::validate_diag_table()`](https://immunoplex.github.io/curveRcore/reference/validate_diag_table.html)
before they are returned, so a batch that the contract would refuse is
caught here.

## Usage

``` r
fit_diag_tables(report, run_meta)
```

## Arguments

- report:

  A report from
  [`fit_diag_report()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_report.md).
  Use `all_curves = TRUE`, so that the detectors that compute per curve
  give a row for every curve; with the default, such a pattern is copied
  from its fit unit for the curves where it did not fire.

- run_meta:

  A list: `project_id`, `study_accession`, `experiment_accession`
  (required); `hash`, the list from
  [`fit_diag_input_hash()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_input_hash.md)
  (required); `stamps`, the list from
  [`fit_diag_stamps()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_stamps.md);
  `seconds`, `source_job_id` and `trigger` (all optional).

## Value

A list of data frames: `run` (one row, the columns of `calib_diag_run`
that the writer fills in), `curve`, `group` (one row per multiplate
group, method and fit job, the fit unit: the part shared by the curves
fitted together, stored once; a curve finds its row by its own
`fit_job_id`), `pattern`, `finding` and `action` (the columns of the
tables, without `run_id`). Every table but `group` is keyed by
`curve_id` and `method`. Stops with an error of class `fit_diag_no_fits`
if the report has no fit units: an experiment without fits has nothing
to evaluate, and nothing is stored for it. A caller that expects this
(the worker) catches the class and treats the experiment as skipped, not
failed; any other error is a real failure. Which curves have no fit is
answered by
[`fit_diag_curve_status()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_curve_status.md),
not by a stored row.

## See also

[`fit_diag_report()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_report.md),
[`fit_diag_input_hash()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_input_hash.md)
