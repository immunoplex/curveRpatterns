# Take the lock of an experiment's evaluation

A transaction-level advisory lock on a hash of the project, study and
experiment, so that two workers do not evaluate the same experiment at
once. The second waits here, and usually finds the first one's result
current when it gets the lock. The lock is released when the transaction
ends; **call it after the transaction has begun**, because outside a
transaction it is released at once. The partial unique index on
`is_current` of `calib_diag_run` is the second guard: it refuses a
second current run whatever the callers do.

## Usage

``` r
fit_diag_lock(con, project, study, experiment)
```

## Arguments

- con:

  A DBI connection to PostgreSQL, inside a transaction.

- project, study, experiment:

  The project id, study accession and experiment accession.

## Value

`TRUE`, invisibly, when the lock is held.

## Details

This function begins no transaction.

## See also

[`fit_diag_promote_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_promote_run.md)
