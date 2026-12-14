# Contributing to curveRpatterns

`curveRpatterns` is part of the curveR ecosystem (`curveRcore`,
`curveRfreq`, `curveRbayes`, `curveRweights`). The conventions that
apply to every package, for example versioning and the data contract,
are in the hub document (`github.com/immunoplex/curveR`,
`CONTRIBUTING.md`); if this file and the hub document disagree, the hub
document wins. This file adds what is specific to this package.

## Rules for this repository

1.  **`main` changes by pull request.** One pull request is one step of
    the plan in `docs/design/curverpatterns_v0.1.0_plan.md` of the I-SPI
    repository, or one fix.
2.  **Commits.** A short subject line in the imperative, and a body that
    says why. No AI system is named as an author or co-author, and no
    commit carries a `Co-authored-by` or `Generated with` line for one
    (decision 28 of the design note). The `commit-trailers` workflow
    checks every commit of a pull request. Use of AI is disclosed in
    `AI_USE.md`, not in commits.
3.  **Tests move unchanged.** Code and tests moved from the I-SPI
    repository keep their expressions; a change to a moved test is its
    own, reviewed commit.
4.  **The cards are the maintainer’s text.** The evidence label of a
    mechanism (shown, supported, hypothesis, convention) is never
    changed by an edit that only removes or masks a name. Card ids are
    frozen.
5.  **Nothing private is committed.** The repository is public from
    version 0.1.0 and so is its history: no study names, antigen or
    analyte names that identify a study, host names, paths, credentials
    or e-mail addresses. A name found in a review is replaced before it
    is committed, not removed afterwards.
6.  **Schema.** Tables and columns the package reads or writes are
    declared in `R/schema_uses.R` and checked against the `curveRcore`
    snapshot in CI.

## Checks before a pull request

``` r

devtools::document()
devtools::test()
devtools::check()
```

The release scripts (`release*.sh`, `tag_*.sh`) live in the maintainer’s
checkout and are not committed.
