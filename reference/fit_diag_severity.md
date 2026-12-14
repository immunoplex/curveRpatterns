# The overall severity of a report

The most serious severity among the findings of a report from
[`fit_diag_report()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_report.md).

## Usage

``` r
fit_diag_severity(rep)
```

## Arguments

- rep:

  A report from
  [`fit_diag_report()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_report.md).

## Value

One of `"ok"` (no findings), `"info"`, `"warn"` or `"error"`.

## Examples

``` r
fit_diag_severity(list(findings = data.frame(severity = c("info", "warn"))))
#> [1] "warn"
fit_diag_severity(list(findings = NULL))
#> [1] "ok"
```
