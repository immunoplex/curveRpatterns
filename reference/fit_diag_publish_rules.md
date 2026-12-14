# Publish the card library of this installation

Writes the card library (the rules with every threshold, the finding map
and the pattern keys; the 19 cards; the help topics) under the installed
rule version, so that a stored evaluation can be shown with the text of
the rules that made it. It is **idempotent**: if the rule version is
already published with the same content, nothing is written; if it is
published with different content, it stops with an error, because an
edit of a card or a threshold must come with a new rule version
(otherwise stored evaluations would be shown with text that is not the
text of their rules).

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

## See also

[`fit_diag_rule_info()`](https://immunoplex.github.io/curveRpatterns/reference/fit_diag_rule_info.md)
