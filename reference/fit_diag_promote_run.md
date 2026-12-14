# Make an evaluation the current one

Clears `is_current` on the experiment's earlier run and sets it on this
one, in that order (the partial unique index allows only one current run
per experiment). Only a run with status `ok` can become current: a
failed run never replaces a good one.

## Usage

``` r
fit_diag_promote_run(con, run_id)
```

## Arguments

- con:

  A DBI connection to PostgreSQL.

- run_id:

  The run from
  [`fit_diag_insert_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_insert_run.md).

## Value

`run_id`, invisibly.

## Details

This function begins no transaction; call it in the same transaction as
the insert.
