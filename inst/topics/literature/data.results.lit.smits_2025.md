---
id: data.results.lit.smits_2025
title: "Smits et al. 2025: BAMBOO, batch-effect correction with bridging controls"
audience: both
category: conceptual
see_also: [patterns.L8]
---
**What it is.** The BAMBOO method for correcting batch effects in proximity extension assays using bridging controls. It is not a bead assay.

**Citation.** Smits HM, Delemarre EM, Pandit A, Schoneveld AH, Oldenburg B, van Wijk F, Nierkens S, Drylewicz J (2025). The BAMBOO method for correcting batch effects in high throughput proximity extension assays for proteomic studies. Sci Rep 15:1498. Open access. doi:10.1038/s41598-024-84320-4.

**Read status.** Whole article read, with the figures seen by their legends only. The step formulas were scrambled in extraction and were reconstructed from the surrounding sentences. The supplement holds only figure legends and no data.

**Key findings.**
- Platform: Olink proximity extension assay, 92-protein panels; NPX values on a log2 scale ("one unit increase in NPX values represents a doubling of the protein concentration", Methods). Not a bead assay.
- Practice cited (Introduction): "at least 8 so-called bridging controls (BCs) in every measurement", the same samples with identical freeze-thaw history on every plate (attributed to an Olink white paper, ref 5; not checked).
- Three batch effects (Results, Fig. 1): 24 samples (8 healthy, 16 autoimmune patients, chosen to cover the range) run on two plates. Protein-specific (four proteins deviate from x = y, Fig. 1A), sample-specific (Fig. 1B), and plate-wide: "A notable deviation from the first diagonal can be observed for lower NPX values" (Fig. 1C). A robust regression (intercept -0.5, SE 0.0178; slope 1.04, SE 0.0024) differed from 0 and 1 (p < 0.01). Values below LOD on one plate are marked with open symbols in Fig. 1A. The regression direction is plate 1 on plate 2; at 12 NPX the difference is near zero and below that it is negative (my arithmetic from the stated line).
- BAMBOO (Results): (1) per-BC batch-effect size BE_j = NPX(j, plate1) minus NPX(j, plate2); BCs outside Q1 - 1.5 IQR or Q3 + 1.5 IQR removed; values below LOD removed "as they have a higher chance of being on the non-linear phase of the S-curve" (citing an Olink FAQ, ref 13; not tested here); if fewer than 6 BC measurements remain for a protein the below-LOD values are kept and the protein flagged; (2) robust linear regression of plate-1 on plate-2 BC values gives intercept b0 and slope b1; (3) per-protein adjustment factor = median of the residuals; (4) adjusted NPX = b0 + b1 x NPX + AF.
- Simulation (Table 1; 2 plates x 88 samples x 92 proteins; BCs 3, 5, 10, 15, 24; outlier BC samples shifted by +/-1.5 to 3 NPX; plate-wide slope 0, 0.025, 0.05, 0.1; each combination 50 times): no correction mean accuracy 84%, falling to 74%, 58% and 35% with small, moderate and large plate-wide effect. With no plate effect or outliers all four methods above 95% (median centring 96.8-97.2%); more than 10 BCs gave no gain for BAMBOO, MOD or ComBat. With 1-3 outlying BCs and fewer than 10 BCs median centring and ComBat fell to 60-80%, BAMBOO and MOD stayed above 90%. With moderate or large plate effects BAMBOO was clearly better than ComBat and MOD. With 10 BCs and no plate effect, BAMBOO and MOD had TPR 99% and TNR 97%; with outliers TPR above 98%, TNR above 96%. With 5 BCs BAMBOO accuracy exceeded 96% under strong plate-wide effects but dropped with one outlier; hence advice of 10-12 BCs (Abstract, Discussion).
- Experimental check (Results): 31 healthy controls on plate A versus 14 virally infected on plate B (Olink Immuno-Oncology panel; 10 BCs on each plate). Uncorrected: 84 of 92 proteins "significant"; after correction all four methods agreed on the same 60; 9 proteins were significant by only one method (ComBat 5, median centring 3, BAMBOO 1, MOD 0). The BAMBOO-only protein had more than 6 measured values below LOD and was flagged. ComBat's and median centring's extra calls showed deviation from the diagonal in the BCs after correction, and 4 of the 5 ComBat proteins had an outlying measurement. (The paper says "more than 6 values below LOD" here, while the method says "fewer than 6 BC measurements remaining": loose wording.)
- Recommendation (Discussion): use a biologically heterogeneous BC set "to increase the ranges of measurements and making sure that the majority will be above the LOD"; "it is difficult to compute adjustment factors" when BCs are below LOD "as the difference between two plates for those BCs will be null".
- Limits: ComBat and median centring "cannot properly correct" in this setting; MOD not recommended with plate-wide effect (authors' conclusions). Data available only on request.

**What it supports here.**
- Plate effects are not always constant offsets: a plate-wide effect visible at low NPX needs intercept and slope, and plotting bridge samples plate against plate reveals it: Shown for one PEA dataset of 24 samples (visual plus a significant robust regression); the shape of the deviation is read from Fig. 1C, not tested separately.
- Excluding below-LOD bridge values from the correction fit, flagging proteins with too few left, and using a robust fit so that a few bad bridges do not dominate: Supported (method design; the S-curve rationale is cited, not demonstrated; the simulation does not model the LOD).
- A bridge-sample count of about 10 (10-12 advised) for this assay type: Supported in simulation only; the experimental data used 10 BCs per plate.
- Bridging controls spanning the range with most above LOD: Convention (authors' recommendation).

**What it does not support.**
- Developed on Olink NPX (log2-type readout), simulated data and one real two-plate comparison; not tested on bead-array MFI or on concentrations from fitted standard curves.
- Below-LOD bridges are dropped, not modelled; nothing about values below LLOQ in study samples or about pooling standard curves across plates.
- Success is measured by differential-protein calls (accuracy, TPR, TNR, false discoveries), not by reduction of between-plate variance or by accuracy of low-end quantities.
- The ComBat comparison is for NPX with BCs, not for serology data.
