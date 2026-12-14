# Write the pattern help topics from the cards

Reads the 19 pattern cards and writes one help topic per card
(`<id>.md`, help id `patterns.<id>`) and the index topic (`index.md`),
from the card text alone. Run it after any edit of a card; the package
tests fail when the committed topics differ from a fresh run.

## Usage

``` r
cards_docs_build(card_dir = .pe_card_dir(), out_dir)
```

## Arguments

- card_dir:

  Folder of the cards (default: the cards of the installed package).

- out_dir:

  Folder to write to.

## Value

The file names written (relative to `out_dir`), invisibly.
