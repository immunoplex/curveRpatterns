# Remove the detail rows of older evaluations

Keeps the detail rows (curve, group, pattern, finding and action) of the
latest `keep` evaluations of the experiment and of the current one;
deletes those of older ones and sets `details_pruned` on their run rows,
which stay. Failed runs have no detail rows and are not counted.

## Usage

``` r
fit_diag_prune(con, project, study, experiment, keep = 1L)
```

## Arguments

- con:

  A DBI connection to PostgreSQL.

- project, study, experiment:

  The project id, study accession and experiment accession.

- keep:

  How many of the latest evaluations keep their detail rows (default 1:
  only the current run keeps them).

## Value

The number of runs pruned, invisibly.

## Details

This function begins no transaction; call it in the worker's
transaction, after the promote.
