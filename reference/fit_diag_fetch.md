# Fetch every frame the fit-diagnostics report and the pattern engine read

Runs the queries for one experiment: the curve registry, the effective
settings and their overrides, the raw header, the stored fits and their
diagnostics, the standards, blanks, gates and samples. Every piece is
optional: a query that fails (for example on a database that lacks a
table) is reported as a message and the piece is `NULL`, so the report
says "not available" instead of failing. All values are bound as query
parameters.

## Usage

``` r
fit_diag_fetch(con, project, study, experiment)
```

## Arguments

- con:

  A DBI connection to PostgreSQL (a `pool` object also works).

- project, study, experiment:

  The project id, study accession and experiment accession of the
  experiment.

## Value

A named list of data frames (or `NULL` for a piece that could not be
read): `lookup`, `settings`, `overrides`, `study_settings`, `header`,
`std`, `std_hook`, `std_strength`, `blanks`, `groups`, `fit`, `diag`,
`hyper`, `param`, `gate`, `loo`, `run`, `std_wells`, `samples` and
`diagnostics`.

## See also

[`schema_uses()`](https://immunoplex.github.io/curveRpatterns/reference/schema_uses.md)
