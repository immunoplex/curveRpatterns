# Record a failed evaluation

Writes a `calib_diag_run` row with `status = 'failed'` and the error
message, not current. The previous current run stays current, so the app
keeps showing the last good result. Call it in a second, short
transaction after the worker has rolled back the one in which the
evaluation failed.

## Usage

``` r
fit_diag_record_failure(
  con,
  project,
  study,
  experiment,
  error,
  run_meta = list()
)
```

## Arguments

- con:

  A DBI connection to PostgreSQL.

- project, study, experiment:

  The project id, study accession and experiment accession.

- error:

  The error message.

- run_meta:

  Optional list: `hash` (from
  [`fit_diag_input_hash()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_input_hash.md),
  if it was computed before the failure), `stamps` (from
  [`fit_diag_stamps()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_stamps.md)),
  `seconds`, `source_job_id`, `trigger`.

## Value

The new `run_id`.

## Details

This function begins no transaction.
