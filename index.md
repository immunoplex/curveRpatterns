# curveRpatterns

Fit-pattern findings for immunoassay calibration curves.

`curveRpatterns` reads the stored fits of one experiment from the
`curveRcore` calibration tables, works out the findings of each fit
unit, and recognises the 19 documented fit-failure patterns (P1 to P9
for the upper end, L1 to L10 for the lower end), each with an evidence
card. It holds the rules, the thresholds and the versions, so that the
compute worker and the I-SPI application use the same ones.

**Status: version 0.6.0** (0.1.0 was the first release; 0.2.0 added the
read, table and write functions; 0.3.0 stores the shared group part of a
fit once; 0.3.1 fixes the first-run publication of the card library and
skips experiments without fits; 0.3.2 stops a new package release from
making the published card library look edited; 0.4.0 stores the unit’s
own pattern results in the group row; 0.5.0 publishes two curated
settings lists with the card library, rule version cards-1.1; 0.6.0
links every cited reference to a literature note, rule version
cards-1.2). The package contains:

- the findings engine and the 19 pattern detectors (`R/engine.R`,
  `R/report.R`, `R/thresholds.R`) and the input fingerprint;
- the pattern cards (`inst/cards/`) with the generated pattern topics
  and the literature notes they cite (`inst/topics/`), built by
  [`cards_docs_build()`](https://immunoplex.github.io/curveRpatterns/reference/cards_docs_build.md);
- the fetch layer:
  [`fit_diag_fetch()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_fetch.md)
  reads one experiment from the database, and
  [`schema_uses()`](https://immunoplex.github.io/curveRpatterns/reference/schema_uses.md)
  declares the tables and columns it reads, so that
  [`check_fetch_schema()`](https://immunoplex.github.io/curveRpatterns/reference/check_fetch_schema.md)
  can compare them with the `curveRcore` schema;
- the API for the worker: read functions
  ([`fit_diag_stamps()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_stamps.md),
  [`fit_diag_input_hash()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_input_hash.md),
  [`fit_diag_report()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_report.md),
  and
  [`fit_diag_curve_status()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_curve_status.md),
  which says per curve and method whether a diagnostic is available, not
  yet evaluated or has no fit),
  [`fit_diag_tables()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_tables.md)
  (the rows, one per curve and method, and one per fit unit for the
  shared group part) and the writers
  ([`fit_diag_insert_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_insert_run.md),
  [`fit_diag_promote_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_promote_run.md)
  and others), none of which begins a transaction;
- tests, and continuous integration that runs the package check against
  PostgreSQL on two versions of `curveRcore` (0.17.1 and `main`) and
  checks the declared schema uses.

The package is at version 0.x, so the interface may still change between
minor versions. `NEWS.md` lists what changed.

## Where it fits

| Package | Role |
|----|----|
| `curveRcore` | Model mathematics, result classes and the database schema (`calib_*` tables, including the `calib_diag_*` tables this package writes to) |
| `curveRpatterns` | The findings engine, the pattern detectors, the cards and the input fingerprint |
| I-SPI, i-spi-compute | The application and the compute worker that use it |

## Licence and use of AI

AGPL-3.0-or-later (see `LICENSE.md`). The statement on the use of
generative AI is in `AI_USE.md`. Contribution rules are in
`CONTRIBUTING.md`.
