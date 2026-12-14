# Write the rows of one evaluation

Writes the run header and the curve, group, pattern, finding and action
rows from
[`fit_diag_tables()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_tables.md),
under a new `run_id` given by the database. The run is written **not
current** (`is_current = false`);
[`fit_diag_promote_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_promote_run.md)
makes it current. The rows are checked again with
[`curveRcore::validate_diag_table()`](https://immunoplex.github.io/curveRcore/reference/validate_diag_table.html).
Every row but the group rows is keyed by `run_id`, `curve_id` and
`method` and is refused by the database if its `curve_id` is not in
`curve_lookup`; a group row (the part shared by the curves fitted
together, stored once) is keyed by `run_id`, `multiplate_group_id`,
`method` and `fit_job_id`.

## Usage

``` r
fit_diag_insert_run(con, tables)
```

## Arguments

- con:

  A DBI connection to PostgreSQL.

- tables:

  The list from
  [`fit_diag_tables()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_tables.md).

## Value

The new `run_id`.

## Details

This function begins no transaction; call it inside the worker's
transaction, so that a failure leaves no half run.

## See also

[`fit_diag_promote_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_promote_run.md),
[`fit_diag_record_failure()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_record_failure.md)
