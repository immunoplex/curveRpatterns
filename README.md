# curveRpatterns

Fit-pattern findings for immunoassay calibration curves.

`curveRpatterns` reads the stored fits of one experiment from the `curveRcore`
calibration tables, works out the findings of each fit unit, and recognises the
19 documented fit-failure patterns (P1 to P9 for the upper end, L1 to L10 for
the lower end), each with an evidence card. It holds the rules, the thresholds
and the versions, so that the compute worker and the I-SPI application use the
same ones.

**Status: skeleton (version 0.0.0.9000).** The repository, the licence, the
contribution rules and the checks are in place. The engine, the cards and the
fetch layer are added in the following steps; the first release is 0.1.0.
The repository is private until its content has been reviewed.

## Where it fits

| Package | Role |
|---|---|
| `curveRcore` | Model mathematics, result classes and the database schema (`calib_*` tables, including the `calib_diag_*` tables this package writes to in a later release) |
| `curveRpatterns` | The findings engine, the pattern detectors, the cards and the input fingerprint |
| I-SPI, i-spi-compute | The application and the compute worker that use it |

## Licence and use of AI

AGPL-3.0-or-later (see `LICENSE.md`). The statement on the use of generative AI
is in `AI_USE.md`. Contribution rules are in `CONTRIBUTING.md`.
