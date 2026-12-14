# Check a database against what the fetch queries read

Runs
[`curveRcore::check_schema()`](https://immunoplex.github.io/curveRcore/reference/check_schema.html)
with
[`schema_uses()`](https://immunoplex.github.io/curveRpatterns/reference/schema_uses.md):
every declared table and column must exist, and where the curveRcore
data contract describes a table, the column must have the type and the
nullability the contract gives. It reads only. Call it before
[`fit_diag_fetch()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_fetch.md)
to learn that a database is older than the package, rather than from
pieces that come back empty.

## Usage

``` r
check_fetch_schema(con, error = TRUE)
```

## Arguments

- con:

  A DBI connection to PostgreSQL.

- error:

  If `TRUE` (default), stop when anything is wrong.

## Value

A data frame of problems (`table`, `column`, `problem`) of class
`"schema_check"`, invisibly when there is none. Views and the settings
function are not checked here (see
[`schema_uses()`](https://immunoplex.github.io/curveRpatterns/reference/schema_uses.md)).
