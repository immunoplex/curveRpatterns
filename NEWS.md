# curveRpatterns 0.0.0.9000

* `README.md` and the package help page describe the current contents (engine, cards, fetch layer, CI) instead of the skeleton.

* One comment in `R/engine.R` reworded (comment only; no code change).

* Step 5 (CI): `check.yaml` runs `R CMD check` and the tests against a PostgreSQL 16 service, on curveRcore `v0.15.2` and on its `main`. After the check, `.github/scripts/schema_check.R` builds the curveRcore schema in a scratch database and requires `check_schema(con, schema_uses())` to report nothing; it also drops a column and a table to prove the check does report them. `pkgdown.yaml` checks the site configuration and builds it without deploying. `URL` in `DESCRIPTION` now lists the site address.

* `AI_USE.md`: the statement on the use of generative AI, written by the maintainer, replaces the
  placeholder. It lists what the assistant contributed (the findings engine, the
  pattern cards and their tests, and engineering), what people did, and how output is verified.

* Step 4 (fetch layer): `fit_diag_fetch(con, project, study, experiment)` (`R/fetch.R`, exported), the
  one function of the findings engine that reads the database, with exactly the functions it needs,
  moved from I-SPI with the SQL text unchanged (the changes: `pool` is now `con`, a DBI connection, and
  the schema and registry-view settings are read when a query is built, from the options
  `curveRpatterns.calib_schema` and `curveRpatterns.curve_lookup_table`). `schema_uses()` (`R/schema_uses.R`,
  exported) declares every table and column the queries read, in the form `curveRcore::check_schema()`
  takes. Tests: always-run tests with a recorded DBI call (SQL, parameters, degradation on an error, the
  SQL checked against the declaration) and tests against a scratch PostgreSQL loaded from the curveRcore
  schema snapshot (skipped without `PGHOST` and `psql`): every fetch on the empty schema, `check_schema()`
  with no problem, and a declared column that does not exist is reported.

* Step 4 (tests): the tests of the findings engine moved from I-SPI (31 blocks, 166 expectations:
  `test-report.R`, `test-report-noise.R`, `test-report-hook.R`, `test-report-weak-standard.R`,
  `test-low-end.R`, `test-thresholds.R`, with the shared fixtures in `helper-fit-diagnostics.R`).
  Blocks that call the text builders, the Shiny modules or the database fetch stay in the app.
  Text is unchanged except the loading code, comments that named a project number, a study or a
  date, and the e-mail addresses and dates in the settings-provenance fixture (reworded so that the
  masking test passes).

* Step 3: the documentation generator (`R/cards_docs.R`, exported `cards_docs_build()`), the 19
  generated pattern topics and the index (`inst/topics/patterns/`), the 11 literature notes the
  cards cite (`inst/topics/literature/`, ids unchanged, and only those the cards cite), and the
  tests moved from I-SPI (`test-cards-docs.R`, `test-pattern-cards.R`) with a drift test, a check that
  the shipped notes are exactly the cited ones, and the masking rule test (`test-masking.R`: public
  rules, and a private term list that is read from an environment variable or an untracked file).
  The topics are the same text as the I-SPI generated notes except the generated-file header and the
  closing sentence, which name this generator.
* Step 2: the thresholds and versions (`R/thresholds.R`), the findings engine
  (`R/report.R`, without the database fetch, which comes with the fetch layer), the 19
  pattern detectors and the evaluation (`R/engine.R`), the 19 masked cards and the finding
  map (`inst/cards/`), and the input fingerprint (`R/fingerprint.R`: fits, settings and
  rules combined into one `input_hash`). Moved from I-SPI 1.12.4 with no change to any
  expression or value; the engine tests move with them (504 and 62 expectations, unchanged).
  Only the way the cards are found changed: from the installed package.
* Skeleton: package description, licence (AGPL-3.0-or-later), contribution rules,
  the AI use file, and the commit-trailer check.
