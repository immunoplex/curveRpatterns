# Changelog

## curveRpatterns 0.6.0

- **Every reference a card cites now links to a literature note.**
  Twenty-one notes are added to the library
  (`inst/topics/literature/data.results.lit.*`): Jacobson 2006, Sanz
  2017, Breen 2015, Ubillos 2018, van Gageldonk 2011, Vidal 2018,
  Pickering 2010, Azadeh 2018, Belanger et al. 1996, O’Connell et
  al. 1993, Giltinan and Davidian 1994, Andreasson 2015, Hanley 2007 and
  2008, Matson 2024, Maecker and Rosenberg-Hasson 2017, Entine 2015,
  Hong 2016, Smits 2025, Fang 2017 and Rosenberg-Hasson 2014. Each note
  gives the citation, what was read, the findings, what the paper
  supports here, what it does not support, and, where the paper has one,
  points to read with care. The references of 14 cards carry the new
  `help_id`s, and the pattern topics were regenerated from the cards.
- **Rule version `cards-1.2`** (was `cards-1.1`): the card references
  changed, and a published library never changes under its version.
  Evaluations stored under `cards-1.1` read as out of date until their
  experiment is evaluated again. The detectors and thresholds are
  unchanged.

## curveRpatterns 0.5.0

- **The settings that make a stored evaluation out of date are curated,
  in two published lists.** `FD_SETTINGS_EVAL` holds the settings the
  checks read (`is_log_response`, `is_log_independent`, `apply_prozone`,
  `noise_model`, `low_end_sides`): a change alters what the stored
  evaluation says. `FD_SETTINGS_FIT` holds the settings that shape a fit
  (model forms, sampler, hook and low-end handling, scale and posterior
  options): the checks never read them, so a change matters once the
  fits are recomputed, and a fit older than the latest of them was made
  under other settings. Settings of other analyses (dilutional
  linearity, bead count, decision cutoffs, precision weights) and of the
  compute infrastructure are in neither list.
  [`fit_diag_stamps()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_stamps.md)
  now stamps the two groups separately: `settings_*` is the evaluation
  group (what a stored run records) and the new `fit_settings_latest_at`
  and `fit_settings_row_count` are the fit group. The lists are
  published with the card library (`thresholds_json$settings$evaluation`
  and `$fit`), so a reader compares stamps without a copy of the lists.
  The report still prints the provenance of every listed setting.
- **Rule version `cards-1.1`** (was `cards-1.0`): the library now
  carries the two lists, and a published library never changes under its
  version. Evaluations stored under `cards-1.0` read as out of date
  until their experiment is evaluated again. The cards, detectors and
  thresholds are unchanged.

## curveRpatterns 0.4.0

- **The unit’s own pattern results are stored in the group row.** Some
  patterns are judged for a fit unit as a whole (for example the share
  of its curves with a flagged low-end well). Until now those results
  reached the stored rows only as a copy on each member curve, so a
  reader that showed them per curve spread a unit-level verdict over
  curves that could not be assessed. `calib_diag_group.group_json` now
  has a `patterns` entry: for each pattern evaluated for the unit, its
  `level`, `reason`, `needs_missing`, `assess` and `evidence` (counts of
  curves detected, indicated, not detected and not assessed, and the
  detector’s own measures). A reader shows it once per group and shows
  each curve’s own verdict from `calib_diag_pattern`. No schema change,
  no new grain: the group row is still keyed by multiplate group, method
  and fit job. Groups written before this change have no `patterns`
  entry until their experiment is evaluated again.

## curveRpatterns 0.3.2

- **Fix: a new release of the package no longer makes the published card
  library look edited.** The comparison in
  [`fit_diag_publish_rules()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_publish_rules.md)
  included `engine_version` (the version of the package that published
  the rows), so the first release after 0.3.0 stopped every evaluation
  with “already published with different content” although no card,
  threshold or topic had changed. `engine_version` is now left out of
  the comparison; a changed rule still needs a new `rule_version`. Found
  on the first patterns run after 0.3.1: all six experiments failed with
  this error.

## curveRpatterns 0.3.1

- **Fix: two workers writing the first run no longer collide.**
  [`fit_diag_publish_rules()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_publish_rules.md)
  checked whether the card library was there and then inserted it, so
  two workers that both found it missing, on a database with no library
  yet, both inserted; the second failed on the primary key of
  `calib_diag_rules` and its experiment was recorded as failed. Now the
  first publication takes a database-wide advisory lock, looks again,
  and the second worker finds the library `"unchanged"`. Once the
  library exists no lock is taken. Seen once in production, when two
  compute tiers ran their first patterns jobs at the same moment.
- **An experiment without fits is skipped, not failed.**
  [`fit_diag_tables()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_tables.md)
  now stops with an error of class `fit_diag_no_fits` (same message)
  when the report has no fit units, so a caller can tell “nothing to
  evaluate” from a real failure. Nothing is stored for such an
  experiment: no run header, no placeholder rows. The worker catches the
  class and skips the experiment.
- **New `fit_diag_curve_status(con, curve_ids)`** reads, for each curve
  and method, `available` (the current run has its row), `not_evaluated`
  (it has a fit but no row yet) or `no_fit` (no fit by that method). A
  missing fit is a state the caller reads from `curve_lookup` and
  `calib_fit`, never a stored row, so the basis stays one row per
  `curve_id` and method and nothing goes stale when the fit arrives. It
  writes nothing and does not judge staleness (the stamps do). A fit
  that failed leaves no `calib_fit` row, so it reads as `no_fit`.

## curveRpatterns 0.3.0

**The shared part of a fit group is stored once** (curveRcore 0.17.1,
schema 0.11.1; a reviewed exception to the per-curve key, see its NEWS).
Measured on six experiments of two production projects, copying the
group part onto every member curve made one run about 340 MB; stored
once it is about 55 MB.

- [`fit_diag_tables()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_tables.md)
  returns a new frame, `group`: one row per multiplate group, method and
  fit job (the fit unit) with `fit_job_id`, `n_curves` and `group_json`.
  A curve’s `detail_json` is now its own slice only, with no `group`
  part; a curve finds its group row by
  `curve_lookup.multiplate_group_id`, its `method` and its own
  `fit_job_id`. Two fit units with the same group, method and job are
  refused.
- [`fit_diag_insert_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_insert_run.md)
  writes the group rows;
  [`fit_diag_prune()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_prune.md)
  removes them with the curve rows and now **keeps only the current run
  by default** (`keep = 1`; the parameter stays).
- Requires `curveRcore` 0.17.1 or later. CI checks against `v0.17.1` and
  `main`.

## curveRpatterns 0.2.0

A public API to read what an evaluation needs, build the stored rows and
write them, on the per-curve basis of `curveRcore` 0.16.0 (design note
`curverpatterns_api_and_writer.md` in the I-SPI repository). **Every
stored diagnostic is one row per `run_id`, `curve_id` and `method`; the
package never stores anything at another grain, and the database refuses
a `curve_id` that is not in `curve_lookup`.** The worker calls the parts
inside its own transaction; the package begins none. The findings,
detectors, cards and thresholds are unchanged. Requires `curveRcore`
0.16.0 or later.

- **Six new exports.**
  [`fit_diag_settings()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_settings.md)
  (the resolved settings of an experiment),
  [`fit_diag_stamps()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_stamps.md)
  (row counts, latest times and job counts of the stored fits, and the
  settings stamps),
  [`fit_diag_rule_info()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_rule_info.md)
  (rule, report and package versions and the thresholds hash),
  [`fit_diag_input_hash()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_input_hash.md)
  (the fingerprint of fits, settings and rules),
  [`fit_diag_report()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_report.md)
  (the findings and pattern report, under its public name) and
  [`fit_diag_severity()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_severity.md)
  (the overall severity of a report). None writes to the database. An
  unreadable table stops
  [`fit_diag_stamps()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_stamps.md)
  with an error; it is never read as “nothing changed”.
- **`all_curves` option.** `fit_diag_report(all_curves = TRUE)` makes
  the detectors that compute per curve return a row for every curve, not
  only the fired ones, because every evaluated curve is stored under the
  basis rule. The default is unchanged; no detector, threshold or card
  changes.
- **Requires `curveRcore` 0.16.0 or later** (the basis rule and the
  reshaped diagnostics tables). CI checks against `v0.16.0` and `main`.
  [`schema_uses()`](https://immunoplex.github.io/curveRpatterns/reference/schema_uses.md)
  now declares `job_id` and `created_at` of the fit, standards and
  samples tables, which the stamps read.
- **[`fit_diag_tables()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_tables.md)
  (part 2).** Expands a report onto curves and methods, the grain of the
  stored results under the basis rule of `curveRcore` 0.16.0: the run
  header row and the rows of the curve, pattern, finding and action
  tables, every one keyed by `curve_id` and `method`. A result computed
  for a curve is stored with `basis = "curve"`; a result computed for
  the fit unit (the curves of one method, multiplate group and fit job
  fitted together) is copied onto each member curve with
  `basis = "fit group"`; a result about the whole experiment is copied
  onto every curve with `basis = "experiment"`, except a finding that
  names its curves (a Bayesian fit that fails where the frequentist fit
  of the same curve is fine), which goes only to them. Every evaluated
  curve has a row and every pattern a row for it, with the card’s
  evidence labels. No column of `curve_lookup` is copied. The rows are
  checked with
  [`curveRcore::validate_diag_table()`](https://immunoplex.github.io/curveRcore/reference/validate_diag_table.html)
  before they are returned. A report with no fit units is refused (no
  fits is a failed evaluation, not “no findings”). Pure R; no detector,
  threshold or card changes.
- The report gains two fields the expansion needs: `fallback_ids` on
  each unit (which curves were fitted by a fallback model) and
  `experiment_curves` (the curves an experiment-level finding names; the
  finding text lists at most ten).
- **The writers (part 3).**
  [`fit_diag_lock()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_lock.md)
  (a transaction-level advisory lock per experiment),
  [`fit_diag_current_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_current_run.md),
  [`fit_diag_publish_rules()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_publish_rules.md)
  (the card library under its rule version: idempotent, and a different
  content under the same version is an error),
  [`fit_diag_insert_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_insert_run.md)
  (the run header and the curve, pattern, finding and action rows,
  written not current),
  [`fit_diag_promote_run()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_promote_run.md)
  (clears the earlier current run, then sets this one; a failed run
  cannot be promoted),
  [`fit_diag_prune()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_prune.md)
  (keeps the detail rows of the latest runs and of the current one) and
  [`fit_diag_record_failure()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_record_failure.md)
  (a failed run row; the previous current run stays). All statements are
  parameterised and run on the connection given. **None begins, commits
  or rolls back a transaction**: the worker owns the transaction. Every
  row is keyed by `curve_id` and `method`; the database refuses a
  `curve_id` that is not in `curve_lookup`.

## curveRpatterns 0.1.0

First release. It moves the fit-pattern findings out of the I-SPI
application into a package of their own, so that the compute worker and
the application use the same rules, thresholds and versions. Nothing a
user sees changes.

- **Findings engine.** The findings of each fit unit (the strategy, the
  settings, the standards, the per-plate gates and the sampler figures),
  the 19 pattern detectors (P1 to P9 for the upper end, L1 to L10 for
  the lower end), the thresholds and versions, and the input fingerprint
  (`R/engine.R`, `R/report.R`, `R/thresholds.R`, `R/fingerprint.R`).
- **Pattern cards.** The 19 evidence cards and the finding map
  (`inst/cards/`), the documentation generator
  [`cards_docs_build()`](https://immunoplex.github.io/curveRpatterns/reference/cards_docs_build.md),
  the 20 generated pattern topics and the 11 literature notes the cards
  cite (`inst/topics/`).
- **Fetch layer.** `fit_diag_fetch(con, project, study, experiment)`
  reads one experiment from the database, and
  [`schema_uses()`](https://immunoplex.github.io/curveRpatterns/reference/schema_uses.md)
  and
  [`check_fetch_schema()`](https://immunoplex.github.io/curveRpatterns/reference/check_fetch_schema.md)
  declare and check the tables and columns it reads against the
  `curveRcore` schema.
- **Tests and CI.** The findings-engine and card tests moved from I-SPI,
  a documentation drift test, a masking test for what the package may
  publish, and tests against a scratch PostgreSQL. CI runs the package
  check on `curveRcore` 0.15.2 and on its `main`, checks the declared
  schema uses, and builds the site configuration. It also runs on a
  version tag.
- **Not in this release.** Writing findings back to the database, the
  `patterns` job type in the compute worker, the guides and the website.
- Requires `curveRcore` 0.15.2 or later. Licence AGPL-3.0-or-later; the
  use of generative AI is stated in `AI_USE.md`.

The steps that built this release follow.

## curveRpatterns 0.0.0.9000 (development)

- `README.md` and the package help page describe the current contents
  (engine, cards, fetch layer, CI) instead of the skeleton.

- One comment in `R/engine.R` reworded (comment only; no code change).

- Step 5 (CI): `check.yaml` runs `R CMD check` and the tests against a
  PostgreSQL 16 service, on curveRcore `v0.15.2` and on its `main`.
  After the check, `.github/scripts/schema_check.R` builds the
  curveRcore schema in a scratch database and requires
  `check_schema(con, schema_uses())` to report nothing; it also drops a
  column and a table to prove the check does report them. `pkgdown.yaml`
  checks the site configuration and builds it without deploying. `URL`
  in `DESCRIPTION` now lists the site address.

- `AI_USE.md`: the statement on the use of generative AI, written by the
  maintainer, replaces the placeholder. It lists what the assistant
  contributed (the findings engine, the pattern cards and their tests,
  and engineering), what people did, and how output is verified.

- Step 4 (fetch layer):
  `fit_diag_fetch(con, project, study, experiment)` (`R/fetch.R`,
  exported), the one function of the findings engine that reads the
  database, with exactly the functions it needs, moved from I-SPI with
  the SQL text unchanged (the changes: `pool` is now `con`, a DBI
  connection, and the schema and registry-view settings are read when a
  query is built, from the options `curveRpatterns.calib_schema` and
  `curveRpatterns.curve_lookup_table`).
  [`schema_uses()`](https://immunoplex.github.io/curveRpatterns/reference/schema_uses.md)
  (`R/schema_uses.R`, exported) declares every table and column the
  queries read, in the form
  [`curveRcore::check_schema()`](https://immunoplex.github.io/curveRcore/reference/check_schema.html)
  takes. Tests: always-run tests with a recorded DBI call (SQL,
  parameters, degradation on an error, the SQL checked against the
  declaration) and tests against a scratch PostgreSQL loaded from the
  curveRcore schema snapshot (skipped without `PGHOST` and `psql`):
  every fetch on the empty schema, `check_schema()` with no problem, and
  a declared column that does not exist is reported.

- Step 4 (tests): the tests of the findings engine moved from I-SPI (31
  blocks, 166 expectations: `test-report.R`, `test-report-noise.R`,
  `test-report-hook.R`, `test-report-weak-standard.R`, `test-low-end.R`,
  `test-thresholds.R`, with the shared fixtures in
  `helper-fit-diagnostics.R`). Blocks that call the text builders, the
  Shiny modules or the database fetch stay in the app. Text is unchanged
  except the loading code, comments that named a project number, a study
  or a date, and the e-mail addresses and dates in the
  settings-provenance fixture (reworded so that the masking test
  passes).

- Step 3: the documentation generator (`R/cards_docs.R`, exported
  [`cards_docs_build()`](https://immunoplex.github.io/curveRpatterns/reference/cards_docs_build.md)),
  the 19 generated pattern topics and the index
  (`inst/topics/patterns/`), the 11 literature notes the cards cite
  (`inst/topics/literature/`, ids unchanged, and only those the cards
  cite), and the tests moved from I-SPI (`test-cards-docs.R`,
  `test-pattern-cards.R`) with a drift test, a check that the shipped
  notes are exactly the cited ones, and the masking rule test
  (`test-masking.R`: public rules, and a private term list that is read
  from an environment variable or an untracked file). The topics are the
  same text as the I-SPI generated notes except the generated-file
  header and the closing sentence, which name this generator.

- Step 2: the thresholds and versions (`R/thresholds.R`), the findings
  engine (`R/report.R`, without the database fetch, which comes with the
  fetch layer), the 19 pattern detectors and the evaluation
  (`R/engine.R`), the 19 masked cards and the finding map
  (`inst/cards/`), and the input fingerprint (`R/fingerprint.R`: fits,
  settings and rules combined into one `input_hash`). Moved from I-SPI
  1.12.4 with no change to any expression or value; the engine tests
  move with them (504 and 62 expectations, unchanged). Only the way the
  cards are found changed: from the installed package.

- Skeleton: package description, licence (AGPL-3.0-or-later),
  contribution rules, the AI use file, and the commit-trailer check.
