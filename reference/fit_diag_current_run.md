# The current evaluation of an experiment

The `calib_diag_run` row that the app shows for the experiment, or none.
The worker compares its `input_hash` and `status` with the hash computed
now to decide whether to skip.

## Usage

``` r
fit_diag_current_run(con, project, study, experiment)
```

## Arguments

- con:

  A DBI connection to PostgreSQL.

- project, study, experiment:

  The project id, study accession and experiment accession.

## Value

A data frame with the columns of `calib_diag_run`: one row, or zero rows
when no evaluation is current.
