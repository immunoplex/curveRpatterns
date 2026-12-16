---
id: data.results.lit.hanley_2007
title: "Hanley 2007: carryover of microspheres between sample wells in multiplex suspension arrays"
audience: both
category: conceptual
see_also: [patterns.L2]
---
**What it is.** A study of carryover of beads between sample wells in a multiplex suspension array, which counted the beads found in deliberately empty wells.

**Citation.** Hanley B (2007). Variance in multiplex suspension array assays: carryover of microspheres between sample wells. J Negat Results Biomed 6:6. Open access. doi:10.1186/1477-5751-6-6.

**Read status.** Open-access full text read; the appendix (bead coupling protocol) was only skimmed. Single author, one lab, one monkey serum, protein-antigen beads; bead counts only, no fluorescence reported.

**Key findings.**
- Trigger: "a sample of 60+ beads was obtained by the instrument from a completely dry, unused well" (Abstract); others "have observed unexplained outliers in replicated wells". Seen on an older instrument and replicated on a new one (a Luminex model 100 and a Bio-Rad Bio-Plex).
- Design: sample plus beads only in rows A and E; the three rows after each were empty (kept dry, PBS-Tween added just before reading). Any bead counted in an empty well must be carryover, because dry wells make accidental bead pipetting visible.
- Table 2 (one bead identifier): sample wells 185-407 beads; trailing empty wells mostly 0-12 beads, but some large (29, 24, 31, 39, 57, 36, 37, 52, 114, 79, 62). The highest values were at the bottom edge of the plate and were not neighbours of sample wells.
- Two types of carryover: "one that is small, predictable and declines consistently, and another which is potentially very large, unpredictable, and does not decline" (Abstract). The large type "cannot be addressed without using multiple replicated samples or an intraplex method".
- Author's projection (by deduction, not measured): data "supports a minimum possible carryover level of 10%"; maximum observed 114 carryover beads against the usual 50-100 acquired, so "up to and including 90% or more" of the beads for a region could come from a different well. If carried beads are positive, a result up to ~10% below a cutoff could become false positive; if negative, a result >=10% above could become false negative.
- Suggested sources, explicitly "No definitive explanations": fluid adhering to the probe tip, scratches on the probe, partly blocked probe channels (5 holes in the tip), adhesion and release in valves and tubing, possibly microbial growth. Vendor clog-clearing procedures are cited as evidence clogging is common.
- Typical counts quoted: 1,000-2,000 beads per type per well in, 50-100 acquired, as low as 30-35 in use; in unshown experiments (32 replicates) "no significant difference in replicate standard deviation was seen until 700 to 1,000 beads are counted".
- Pipetting side-finding (preliminary bench test): at 3 microlitres "large variances occurred. Some wells had double inoculations"; volumes above 5 microlitres had minimal error.

**What it supports here.**
- Carry-over (bead carryover between wells giving one anomalous well that does not decline with distance): Shown for bead COUNTS in empty wells on two instruments. Supported (author's deduction) as a cause of isolated outlier MFI in a real well. That a dilute-end standard following a concentrated well is the vulnerable case: Hypothesis only (the paper runs no dilution series and reports no fluorescence).
- Small-volume pipetting error (3 microlitres, including double inoculation): Shown in a bench test, not within an assay.
- Source-suggested remedy: replicates or an intraplex design; the companion paper (Hanley 2008) says more beads per region does not help carryover.

**What it does not support.**
- No fluorescence data, so no demonstration that carryover creates a spike in an MFI standard curve.
- No size or direction of the effect on a dilute standard specifically; no wash-step or probe-wash data; no ELISA data.
- Not shown to occur on every plate: one plate had "very high outliers", the other did not. Protein-antigen beads only (author says oligonucleotide beads are unknown).
