---
id: data.results.lit.breen_2015
title: "Breen et al. 2015: MFI versus derived concentration in bead multiplex assays, blank handling and out-of-range values"
audience: both
category: conceptual
see_also: [patterns.L6]
---
**What it is.** A study of bead-based multiplex assays comparing raw median fluorescence intensity (MFI) with derived concentrations, with a proposed blank correction and a discussion of out-of-range values.

**Citation.** Breen EJ, Polaskova V, Khan A (2015). Bead-based multiplex immuno-assays for cytokines, chemokines, growth factors and other analytes: median fluorescence intensities versus their derived absolute concentration values for statistical analysis. Cytokine 71:188-198. doi:10.1016/j.cyto.2014.10.030.

**Read status.** Full text (pp 188-198) including tables and figure legends. The supplementary material was not available and was not read.

**Key findings.**
- Data: 177 patients, 2 time points, 14 analytes in 6 Milliplex kits, 60 plates, 4,956 test-sample MFI values (the abstract says 4965, Table 1 total says 4956), read on a Bio-Plex 100 (p188-189).
- Blank subtraction creates negatives (p188, 190): "subtracting analyte blanks produces 15% negative MFI"; 15% (1520) of 4,956 test values were lower than their blank and about 32% (1629) lay below or above the lowest or highest standard MFI (Table 1). Blank MFI was sometimes above sample MFI (VEGF, BNP).
- Proposed correction, Eq. (1) (p191): standards and controls: max(MFI - blank, 0) + 1; test samples: MFI + 1 (no blank subtraction). Rationale (p191): plasma proteins block non-specific detector-antibody binding sites in samples but not in blank/standard wells (kit diluent), so the blank over-represents background in samples. This reduced out-of-range test values by about 50% (Table 1: 688 below-range readings before correction vs 110 after; totals 1520 and 109 as printed).
- Blank origin (p190): blank signal is attributed by the authors to non-specific binding of detector complexes ("we believe"); VEGF blank was highest and Leptin lowest. This is interpretation, not tested.
- Standard failures (Figs 3-5, p192-193): per-standard inter-plate CV was "unacceptable" for BNP (mean about 60%), PAI-1 and MCP-1; on PAI-1 plates 7 and 8 every standard gave "no effective readings" while controls, blanks and samples looked normal; for other analytes failures occurred "only with respect to standard S1 or S2 on plates 1 or plate 10" (p192). Cause "unknown". The authors note standards, controls, blanks and samples are prepared separately, so a standards failure does not imply a sample failure.
- Out-of-range handling (p195): below the linear region "the concentration extracted from the curve is not accurate" and "the chance of identifying false positives is higher because small changes in small values can more easily be deemed statistically significant"; options are discard, flag, or inspect sample MFI alongside standards and blanks; IL-6 and TNF-alpha samples were below the lowest standard (S1) but well above blanks and in an apparently linear region, so "out-of-range" did not mean bad data.
- Their concentration mapping used a 3rd-degree polynomial of log2 MFI on log2 concentration; the high-end is described as saturated and low-end as inaccurate (Fig 7). MFI had lower inter-assay CV than concentrations (Fig 8) and the mixed model found 3 significant analytes with MFI vs none with Bio-Plex Manager observed concentrations (Table 3).
- Not discussed: carry-over, bead counts per region, a numeric rule for excluding a low standard, LOD/LLOQ definitions.

**What it supports here.**
- Shown (this dataset, Milliplex plasma panels): hard blank subtraction produces many negatives and a floor of clipped values; blank MFI can exceed sample MFI, so blank is not a safe additive offset for samples. Supports treating blank as an informative low point rather than subtracting and clipping.
- Shown: whole-plate failure of low standards (S1/S2) occurs on single plates while the rest of the plate looks normal; plotting standards, blanks, controls and samples together on a common MFI scale reveals this.
- Supported (author argument): samples below the lowest standard are not necessarily bad; an out-of-range flag should be a flag, not an automatic deletion.

**What it does not support.**
- No evidence on spikes/dips in a single dilute calibrator, carry-over or bead-count thresholds; no numeric masking rule.
- Authors' recommendation that standards are unnecessary on every plate is outside the low-end QC question and rests on one dataset with a balanced layout; it should not be read as a validation of standard-free quantitation.
- The +1 and polynomial mapping are the authors' choices, not shown to be optimal.
