---
id: data.results.lit.matson_2024
title: "Matson et al. 2024: shinyMBA, a quality-control app for multiplex bead serosurveys"
audience: both
category: conceptual
see_also: [patterns.L3]
---
**What it is.** The paper describing shinyMBA, an R Shiny application for plate-, well- and control-level quality control of the multiplex bead assay (bead counts, background MFI, control charts).

**Citation.** Matson Z, Cooley G, Parameswaran N, Simon A, Bankamp B, Coughlin MM (2024). shinyMBA: a novel R shiny application for quality control of the multiplex bead assay for serosurveillance studies. Sci Rep 14:7442. doi:10.1038/s41598-024-57652-4.

**Read status.** Main article read in full (the reference list was skimmed). The supplement was read as well: its tables and figure legends, and two of its figures, one only at low resolution. drLumi is not discussed in the paper, so no drLumi rule is reported here.

**Key findings.**
- Scope: plate-, well- and control-level QC of xPONENT / Bio-Plex Manager output (bead count, MFI, controls). It does not fit curves and has no module that excludes or masks individual standard-curve points; the only mention of the standard curve is the demonstration design, "a 10-step threefold standard curve ran in singlet" (Methods, p5).
- Bead-count rules (Methods p4; Results p6): user-set lower and upper bead-count thresholds; default lower threshold 20 beads/well (red) and upper (warning) 35 (yellow). The text states "Per the performance recommendation from Luminex, >=35 beads/well is desired, however, based on reproducibility studies in our laboratory the default setting in the app was set to 20 ... (unpublished data)". Default plate failure rule used in the demonstrations: wells with < 20 beads are failed wells and plates with >= 30% failed wells for a given antigen are failed plates (p6; the inequality symbols are partly lost in extraction, so the direction of ">= 30%" is my reading of "plates with 30% failed wells ... were considered failed plates"). Bead counts agreed 100% with an Excel check on 5 synthetic plates.
- Causes of low bead count named (Results, p6): "pipetting errors, bead aggregation, or instrument clogging within the probe or fluidics system"; progressively falling bead counts in read order "can indicate instrument clogging that is occurring as a plate is run" (Discussion, p9).
- MFI rules (p4, 6, 8): net MFI = MFI minus background; wells at or below the background MFI are flagged red, with the highest-MFI background well used as the threshold where several exist; wells at or below a user "warning" net MFI are yellow (100 MFI in the figure example). Row- or column-wise runs of near-background wells across antigens signal pipetting or reagent addition errors (synthetic demonstration only: "no such pattern was present in either case study"; no validation of MFI failure rules was performed, p6).
- Control tracking (p4-5, 7-10): Levey-Jennings, individuals-moving-range (I-MR) and Shewhart charts on control MFI minus background; limits at 1, 2, 3 SD; Nelson rules or 2-SD/3-SD flags; I-MR used d2 = 1.128 and D4 = 3.267; Shewhart charts need at least 20 plates to set limits. I-MR gave tighter limits and more flagged points than the other two (Supp Fig 25). In the Guatemala data, removing outlier plate 1 reduced flagged points.
- Supplement content: Supplementary Table 1 lists the R packages (Rspc does the control-chart computations). Supplementary Table 2 lists the antigens of the Guatemala and Guyana studies: 18 antigens (NTD, vaccine-preventable disease, malaria, soil-transmitted helminth and WASH groups) plus two negative-control antigens, GST and Vero-cell lysate. Supplementary Figures 1-11: bead-count validation, shinyMBA against an Excel reimplementation, on five plates (plates 6, 10, 14, 17 and 25), using lower threshold 20 (red), upper threshold 35 (yellow between 20 and 35, green at or above 35) and bead-count fluctuation plots in read order. In the low-resolution Supplementary Figure 1, one plate shows a whole antigen row in red and one plate shows scattered red and yellow wells; the Excel and shinyMBA panels look identical. Supplementary Figures 12-24: I-MR (2-sigma and 3-sigma) and moving-range charts for antigens 1 to 3, shinyMBA against Excel. Supplementary Figure 25 (checked in the image): counts of out-of-control control points (3-sigma) per antigen for Levey-Jennings (LJ), I-MR and Shewhart (SH) charts; in Guyana (144 points per antigen, 3 controls on 48 plates) I-MR flags the most, for example rubella 11 (LJ 2, SH 3), measles 10 (LJ 2, SH 3), diphtheria 8 (LJ 0, SH 0), nie 6 (LJ 4, SH 3); in Guatemala (44 to 45 points per antigen) I-MR flags nie 4, bm33 3 and 1 to 2 for most others against 1 for most under LJ. Supplementary Figures 26-27: LJ against I-MR in Guatemala with the plate-1 outlier removed (legend only).
- Heat maps use log MFI "without the background signal removed ... to prevent undefined values" (p5).

**What it supports here.**
- Shown (a practised, validated-against-Excel rule set): a per-well bead-count floor (default 20, Luminex recommendation 35) and a flag for wells at or below plate background, with plate-level fail at a stated percentage of failed wells. Gives a published precedent for bead-count and near-background flags.
- Shown: instrument-run effects (clogging, pipetting, reagent omission) have recognisable spatial or read-order signatures (progressive bead-count decline, row/column patterns), useful for telling a plate-level fault from a single-calibrator fault. The patterns were demonstrated on altered synthetic data for MFI.
- Shown: control charts can use blank-subtracted MFI; the choice of SD estimator changes how many points are flagged.

**Points to read with care.**
- The supplement adds no new evidence on the 20-bead default, the 30% plate-fail rule, the 100 MFI warning value or row/column signatures. The only validation shown is that shinyMBA reproduces an Excel recalculation of the same rules on five plates and control charts for three antigens, and the plates carrying row/column patterns are altered synthetic data. It contains no calibrator or standard-curve content.
- Default for the bead count: below 20 beads a well is flagged red (failed), and between 20 and 35 it is yellow (warning).

**What it does not support.**
- No numeric rule for excluding a low calibrator or any standard-curve point, no LOD/LLOQ method, no carry-over test, no outlier-bead handling.
- The 20-bead default rests on unpublished in-house data; the 30% plate-fail rule and the 100 MFI warning value are demonstration settings, not validated limits.
- Calibrators were singlets in the synthetic data; controls, not standards, are charted.
