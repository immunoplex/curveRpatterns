# Publish the card library of this installation

Writes the card library (the rules with every threshold, the finding map
and the pattern keys; the 19 cards; the help topics) under the installed
rule version, so that a stored evaluation can be shown with the text of
the rules that made it. It is **idempotent**: if the rule version is
already published with the same content, nothing is written; if it is
published with different content, it stops with an error, because an
edit of a card or a threshold must come with a new rule version
(otherwise stored evaluations would be shown with text that is not the
text of their rules). The version of the package that published the rows
(`engine_version`) is not part of that comparison: a newer release of
the package with the same rules finds the library `"unchanged"`, and the
stored `engine_version` stays that of the first publication.

## Usage

``` r
fit_diag_publish_rules(con)
```

## Arguments

- con:

  A DBI connection to PostgreSQL.

## Value

`"published"` or `"unchanged"`, invisibly.

## Details

This function begins no transaction: the three tables are written on the
connection the caller controls, so a caller that wants all-or-nothing
calls it inside its transaction.

**Two workers on an empty library.** When the library is not there yet,
the first publication takes a database-wide advisory lock (released when
the transaction ends) and looks again, so two workers that both find it
missing do not both insert it: the second waits for the first to commit
and then finds `"unchanged"`. Once the library exists the lock is never
taken, so normal runs do not wait for each other. Call it inside a
transaction, as the lock is released at once outside one, and use the
default READ COMMITTED isolation, so the second look sees the first
writer's commit.

## See also

[`fit_diag_rule_info()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_rule_info.md)
