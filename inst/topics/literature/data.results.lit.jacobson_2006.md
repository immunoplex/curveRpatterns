---
id: data.results.lit.jacobson_2006
title: "Jacobson et al. 2006: analysis of individual data from bead-based assays"
audience: both
category: conceptual
see_also: [patterns.L4, patterns.L6]
---
**What it is.** A methods paper, by authors from the instrument maker, on analysing the individual bead readings of a bead array and on how the instrument's background subtraction adds variance at low analyte levels.

**Citation.** Jacobson JW, Oliver KG, Weiss C, Kettman J (2006). Analysis of individual data from bead-based assays ("bead arrays"). Cytometry Part A 69A(5):384-390. The authors are employees or stockholders of Luminex Corporation and Radix BioSolutions, and Luminex supplied the research software. doi:10.1002/cyto.a.20293.

**Read status.** Full text read (all 7 pages). Figures 2 to 4 were read from their captions and the text only.

**Key findings.**
- Model system (pp. 385-386): carboxylate beads coupled to biotinylated BSA, titrated with streptavidin-R-phycoerythrin (PE-SA), washed assay, Luminex 100, 20,000 beads per 100 ul well, flow rate 1 ul/s. Four instrument conditions: standard PMT (LOW) or Bio-Rad PMT (HIGH), each with the background-subtract feature ON or OFF. Turning the feature OFF "is not available to end-users and is prohibited under Luminex's end-user agreement" (p. 386). Individual-bead data (FCS file) came from special research software.
- What "background subtract" is (pp. 384-385): the Luminex 100 "measures sample stream fluorescence in the absence of a microsphere and subtracts that value from microsphere-associated fluorescence values". It is an instrument feature applied to bead events, not subtraction of blank wells.
- Mechanism offered (p. 385): in a washed assay free fluorescence is low, so photon counting (Poisson) error gives that low measurement "a high variance"; subtracting it "results in an abnormally high variance" at low analyte levels. This is stated as reasoning; the paper does not separately measure Poisson noise.
- Results (p. 387): with subtract ON, control beads show a distribution that is not normal because "all results with values less than zero must be assigned a value of zero", giving "a preponderance of zero values" (Figs. 1A, 1C, p. 386). Nonparametric Kolmogorov-Smirnov tests on 1,200 beads per sample: at standard PMT with subtract ON, 3.16 pg PE-SA (about 396 PE molecules per bead) was distinguishable from control; at the higher PMT with subtract ON, "a one-half log increase in statistical sensitivity" to 1 pg (about 125 PE per bead) (pp. 387-388). With subtract OFF, distributions are approximately normal (Figs. 1E to 1H); t-tests with 10 to 1,000 bead measurements improved the detection limit from 10 pg to 0.316 pg PE-SA (1,250 down to 40 PE per bead); no difference between the two PMT settings when subtract was OFF (p. 388).
- Number of beads (p. 388, Fig. 3): with 10 ng PE-SA as few as 10 beads per population distinguish treated from control; with 100 pg, significance at 300 or 100 measurements; with 1 pg, "at least 300 measurements of each population are necessary" and only the 300-bead sample was significant (Fig. 3 caption). Regression over 0 to 100 pg (subtract OFF, standard PMT): slope and intercept confidence intervals narrow markedly from 10 to 1,000 beads per sample (p. 389, Fig. 4C, 4D).
- Discussion (pp. 389-390): "the more measurements considered, the greater the surety of the determined values"; one MFI unit on the Luminex 100 is equivalent to about 17 PE molecules per bead (calibrated with QuantiBRITE PE beads, data not shown); as few as three PE per bead might distinguish populations at 1,200 beads each; "If the background subtract feature is turned OFF or the PMT voltage is increased, about 10-fold increase in sensitivity could be expected" (p. 390). The authors say elsewhere (in preparation) that the subtract feature is "essential for valid performance of highly multiplexed, no-wash assays" (p. 389).
- Conclusion (p. 390): for washed heterogeneous assays at low ligand, sensitivity is better with the subtract feature defeated, a large number of bead events acquired, and statistics applied to individual bead events.

**What it supports here.**
- Evidence, in one controlled model system, that the instrument's per-bead background subtraction clips values at zero and inflates variance near the bottom, and that detection of a weak signal depends on how many bead events are used (hundreds rather than tens at the lowest dose).
- Supports the guide advising a large bead count for the lowest signals and treating a low bead count as a source of noise; the quantitative anchors are 300 beads per population (1 pg, t-test) and 1,200 beads (K-S).
- Supports reporting uncertainty (a confidence interval) around a well's reading rather than a bare median, since the paper builds means and confidence intervals from individual bead events.

**What it does not support.**
- It does not concern blank-well subtraction on plate data. The subtraction studied is the instrument's bead-level free-fluorescence subtraction, which end users cannot turn off. Using it as evidence that blank subtraction removes the lower tail of the curve, or produces negative values on a logarithmic scale, goes beyond the paper (it mentions values below zero set to zero on the raw scale; logarithms are not discussed).
- It does not give a minimum bead count for routine assays or validate warning thresholds of 20, 35 or 50 beads; its smallest samples are 10 beads and its demonstrations of adequacy are at 300 to 1,200 beads, in a single biotin-streptavidin-PE model with no real samples, no matrix, no standard-curve fit and no kit.
- The Poisson explanation is offered, not tested. The authors have a commercial interest in the platform.
- No analysis of the lower asymptote, the LLOQ, or below-LLOQ censoring.
