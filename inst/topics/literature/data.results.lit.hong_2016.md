---
id: data.results.lit.hong_2016
title: "Hong et al. 2016: multidimensional normalization of plate effects in suspension bead array data"
audience: both
category: conceptual
see_also: [patterns.L8]
---
**What it is.** A normalisation method (multidimensional median adjustment, R package MDimNormn) that reduces plate effects in suspension bead array data without reference samples.

**Citation.** Hong M-G, Lee W, Nilsson P, Pawitan Y, Schwenk JM (2016). Multidimensional normalization to minimize plate effects of suspension bead array data. J Proteome Res 15(10):3473-3480. Open access. doi:10.1021/acs.jproteome.5b01131.

**Read status.** Full text read (all 8 pages). The Supporting Information (Figures S1 to S10) was not available and was not read. The procedure was read from the step list and the prose, because several equations were garbled.

**Key findings.**
- Data (p. 3474): 372 serum and plasma samples, 382 antibodies on a suspension bead array (FlexMap3D, Luminex); each data point is the median fluorescence intensity (MFI) of at least 32 beads; samples randomized across four 96-well source plates, each analysed in its own assay plate. A homogeneity experiment combined 24 samples from each source plate in one assay plate (run on two days) to show that the plate-wise clusters come from assay plates rather than sample sets.
- Method (pp. 3475-3476): no reference or calibrator samples are used. For each antibody and plate, a representative value (geometric mean in this paper, because MFI is roughly lognormal) is computed; in the n-dimensional space of plates, the coordinates are rotated into an A axis (average over plates, the line of identity) and n-1 M axes (deviations between plates). "multi-MA" shifts all values of an antibody on a plate by that plate's M deviation so that every plate has the same representative value; "MA-loess" instead subtracts a loess fit of M on A over antibodies, which allows an intensity-dependent shift. Model: observed value = plate-free value + plate effect + error, with plate effects "multiplicative or additive factors", handled additively after optional log transform.
- Results (pp. 3476-3479): PCA on 204 plasma samples: unprocessed PC1 explained 67.2 percent of variance with plate differences highly significant (Kruskal-Wallis p = 1.3e-28 for PC1); after multi-MA PC1 was 20.8 percent and the plate difference non-significant (p = 0.99 for PC1, 0.97 for PC2). Other tools in Normalyzer (LOESS, quantile) and PQN per plate did not remove the plate separation; multi-MA outperformed all, MA-loess second. Correlation of random antibody pairs (500 pairs) was inflated in raw data and after per-plate PQN and disappeared after MA normalization. Simulated biomarker study (200 individuals, effect size 0.5, four plates, plate shifts drawn with SD 2, 100 repetitions): the true association was found 53 times without plate effects, 11 times with plate effects and 52 times after multi-MA.
- Low-signal handling: the only mention is a preprocessing step: "The data of failed samples, for example, with MFI levels at background, were removed" (2 samples at this step, p. 3478). No floor, LOD, censoring, blank subtraction or non-detects are discussed; normalization acts on whole-plate representative values per antibody, not on standards.
- Stated requirements (Discussion, p. 3479): (1) "the number of samples to group for a technical variable, such as sample and assay plate should be large"; (2) "the assumption of homogeneity of samples across plates should be acceptable" (randomized, balanced designs); (3) "the variance within each assay plate should be invariable across several assay plates. Heteroscedastic data cannot be normalized by these methods utilizing a single adjusting factor per target"; (4) "it should be reasonable that normalization can also be achieved by an addition (or subtraction) in linear or log-scale". They suggest MA-loess "if the data would be less affected by plate effects" and note both tools avoid giving positions to standards or reference samples "which themselves may suffer from variations".

**What it supports here.**
- Shown (one real dataset, one simulation): with randomized samples and many samples per plate, a single additive shift per antibody per plate on the log scale removes plate clustering in MFI data, using only the unknowns, with no calibrators. This is a documented way to harmonize plates when no common reference is run.
- Shown: per-plate sample-wise normalization (PQN) alone left or increased the plate separation, so within-plate rescaling is not a substitute for between-plate harmonization.
- Supported: the paper's own list of four requirements is a usable pre-check list for any shift-based harmonization of MFI estimates (large n, random allocation, equal within-plate variance, additive shift adequate).

**What it does not support.**
- It does not address the low end: no model of a plate-specific floor, no treatment of values at or below background beyond deleting failed samples, and no rule for how a shift behaves where MFI is near blank. A constant additive shift on the log scale presumes the same relative offset at all intensities; the paper's own MA-loess variant is the only provision for intensity dependence and was shown only as second best. Whether log-scale shifts are appropriate for values at the floor is not tested here.
- It works on raw MFI of sample sets, not on concentrations from a standard curve; it is not a replacement for standard-curve-based harmonization, and it assumes no true biological difference between plates.
- Heteroscedastic data (variance differing by plate) are explicitly out of scope.
