# Change stamps of the stored fits and settings of an experiment

Reads, for the curves of the experiment, what changes when the fits
change: for each of `calib_fit`, `calib_standards` and `calib_samples`
the number of rows, the latest `created_at` and the number of distinct
`job_id`; and for the settings that apply to the experiment the number
of rows and the latest `updated_at`. A refit adds rows with a new time
and job; removing or masking rows changes the count. These are plain
figures that a reader (the worker, or the app with its own query)
compares with the ones stored on an evaluation, without this package.

## Usage

``` r
fit_diag_stamps(con, project, study, experiment)
```

## Arguments

- con:

  A DBI connection to PostgreSQL.

- project, study, experiment:

  The project id, study accession and experiment accession.

## Value

A list: `stamps` (one row per table: `table`, `row_count`, `latest_at`,
`n_jobs`), `fits_latest_at` (the latest of the three), `fits_row_count`
(the sum of the three), `settings_latest_at` and `settings_row_count`. A
table with no rows has `NA` for its time. An unreadable table stops with
an error.

## See also

[`fit_diag_input_hash()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_input_hash.md),
[`fit_diag_settings()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_settings.md)
