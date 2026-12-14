# Build the fit diagnostics report from the fetched frames

Runs the findings and the pattern engine on the frames of
[`fit_diag_fetch()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_fetch.md)
and returns the report: the findings, the strategy, what data was
available, and the pattern results. Pure computation; it reads no
database.

## Usage

``` r
fit_diag_report(d, scope = list(), patterns = TRUE, all_curves = FALSE)
```

## Arguments

- d:

  The list from
  [`fit_diag_fetch()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_fetch.md).

- scope:

  A list naming the experiment (kept in the report).

- patterns:

  If `FALSE`, the pattern engine is not run.

- all_curves:

  See Details.

## Value

A list: `scope`, `generated`, `thresholds`, `units`, `findings`,
`strategy`, `available`, `run`, `patterns` (`ok`, `eval`, `summary`,
`rule_version`, `brief`, or `ok = FALSE` and `error`) and
`weak_standard`.

## Details

The report is made per fit unit (the curves of one method, multiplate
group and fit job fitted together). `all_curves = TRUE` makes the
detectors that compute per curve return a row for every curve, not only
the curves where the pattern fired; the writer of stored results needs
that, because every evaluated curve is stored (the basis rule of
curveRcore). The default keeps the fired curves only. No detector or
threshold changes with it.

## See also

[`fit_diag_severity()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_severity.md)
