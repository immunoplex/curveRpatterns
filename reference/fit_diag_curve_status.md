# Which curves have a stored diagnostic, which could have one, and which have no fit

For each `curve_id` and each method (`bayesian`, `frequentist`) the
state of its stored diagnostic: **`available`** (the experiment's
current run has a row for it), **`not_evaluated`** (the curve has a fit
by that method but no row in a current run: the patterns job has not run
for it yet) or **`no_fit`** (the curve has no fit by that method). A
missing fit is therefore a state the caller reads, never a stored
placeholder row: the basis stays one row per `curve_id` and method, and
a row that said "no fit" would go stale the moment the fit arrived.

## Usage

``` r
fit_diag_curve_status(con, curve_ids)
```

## Arguments

- con:

  A DBI connection to PostgreSQL.

- curve_ids:

  The `curve_id`s to look up (whole numbers). Stops with an error if one
  is not in `curve_lookup`.

## Value

A data frame with `curve_id`, `method` and `status`: two rows per curve,
one per method, in `curve_id`, `method` order; zero rows for no ids.

## Details

The function reads `curve_lookup`, `calib_fit`, `calib_diag_curve` and
`calib_diag_run` and writes nothing. It does not judge whether an
`available` row is still up to date with the fits; that is what the
stamps of
[`fit_diag_stamps()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_stamps.md)
and the input hash are for. A fit that failed leaves no `calib_fit` row,
so it reads as `no_fit`, the same as a curve never fitted.

## See also

[`fit_diag_tables()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_tables.md),
[`fit_diag_current_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_current_run.md)
