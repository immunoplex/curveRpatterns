# Package index

## Read the stored fits

The one function that reads the database, the declaration of the tables
and columns it reads, and the check of a database against that
declaration.

- [`fit_diag_fetch()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_fetch.md)
  : Fetch every frame the fit-diagnostics report and the pattern engine
  read
- [`schema_uses()`](https://immunoplex.github.io/curveRpatterns/reference/schema_uses.md)
  : The tables and columns the fetch queries read
- [`check_fetch_schema()`](https://immunoplex.github.io/curveRpatterns/reference/check_fetch_schema.md)
  : Check a database against what the fetch queries read

## What an evaluation depends on

Read the resolved settings and the change stamps of an experiment, the
rule information of the installation, and combine them into the input
hash that tells whether a stored evaluation is still current. None of
these writes to the database.

- [`fit_diag_settings()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_settings.md)
  : The resolved settings of an experiment
- [`fit_diag_stamps()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_stamps.md)
  : Change stamps of the stored fits and settings of an experiment
- [`fit_diag_rule_info()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_rule_info.md)
  : The rule information of this installation
- [`fit_diag_input_hash()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_input_hash.md)
  : The input hash of an evaluation
- [`fit_diag_curve_status()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_curve_status.md)
  : Which curves have a stored diagnostic, which could have one, and
  which have no fit

## The report

Run the findings and the pattern engine on the fetched frames, and
expand the report onto curves and methods (the rows that are stored);
pure computation.

- [`fit_diag_report()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_report.md)
  : Build the fit diagnostics report from the fetched frames
- [`fit_diag_severity()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_severity.md)
  : The overall severity of a report
- [`fit_diag_tables()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_tables.md)
  : The rows of one evaluation, per curve and method

## Writing the stored results

The parts the worker calls inside its own transaction; none of them
begins or ends one.

- [`fit_diag_lock()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_lock.md)
  : Take the lock of an experiment's evaluation
- [`fit_diag_current_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_current_run.md)
  : The current evaluation of an experiment
- [`fit_diag_publish_rules()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_publish_rules.md)
  : Publish the card library of this installation
- [`fit_diag_insert_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_insert_run.md)
  : Write the rows of one evaluation
- [`fit_diag_promote_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_promote_run.md)
  : Make an evaluation the current one
- [`fit_diag_prune()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_prune.md)
  : Remove the detail rows of older evaluations
- [`fit_diag_record_failure()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_record_failure.md)
  : Record a failed evaluation

## Documentation of the pattern cards

Generate the help topics from the 19 pattern cards.

- [`cards_docs_build()`](https://immunoplex.github.io/curveRpatterns/reference/cards_docs_build.md)
  : Write the pattern help topics from the cards

## Package

- [`curveRpatterns`](https://immunoplex.github.io/curveRpatterns/reference/curveRpatterns-package.md)
  [`curveRpatterns-package`](https://immunoplex.github.io/curveRpatterns/reference/curveRpatterns-package.md)
  : curveRpatterns: fit-pattern findings for immunoassay calibration
  curves
