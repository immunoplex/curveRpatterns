# The resolved settings of an experiment

The settings that apply to the experiment's curves after the cascade
(system, project, study, experiment, feature, antigen) is resolved: one
row per feature, antigen and parameter, for the parameters the report
uses. This is the `settings` frame that
[`fit_diag_fetch()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_fetch.md)
returns, read without the other 18 frames, so that the settings part of
the input hash can be computed first (see
[`fit_diag_input_hash()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_input_hash.md)).
Who set a value and when are not part of it.

## Usage

``` r
fit_diag_settings(con, project, study, experiment)
```

## Arguments

- con:

  A DBI connection to PostgreSQL.

- project, study, experiment:

  The project id, study accession and experiment accession.

## Value

A data frame with `feature`, `antigen`, `param` and `value`; zero rows
when no setting applies. Stops with an error if the experiment has no
curves in the registry.

## See also

[`fit_diag_stamps()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_stamps.md),
[`fit_diag_input_hash()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_input_hash.md)
