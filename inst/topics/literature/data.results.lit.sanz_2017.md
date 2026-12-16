---
id: data.results.lit.sanz_2017
title: "Sanz et al. 2017: drLumi, standard-curve QC, background handling and limits of quantification for bead assays"
audience: both
category: conceptual
see_also: [patterns.L4, patterns.L6]
---
**What it is.** The paper describing drLumi, an open-source R package to manage data, calibrate and quality-control multiplex bead assays: four ways to treat the blank, outlier flagging and limits of quantification.

**Citation.** Sanz H, Aponte JJ, Harezlak J, Dong Y, Ayestaran A, Nhabomba A, Mpina M, Maurin OR, Diez-Padrisa N, Aguilar R, Moncunill G, Todagbe AS, Daubenberger C, Dobano C, Valim C (2017). drLumi: An open-source package to manage data, calibrate, and conduct quality control of multiplex bead-based immunoassays data analysis. PLoS ONE 12(11):e0187901. doi:10.1371/journal.pone.0187901.

**Read status.** Open-access full text. The methods, the QA/QC plots and statistics, the limit-of-quantification methods and the toy-data results were read; the demonstration on real vaccine-trial analytes and the discussion were not read in full.

**Key findings.**
- Four background treatments for the lower end: "Subtract" (blank MFI subtracted from every standard), "Ignore", "Include" (blank GM added as an extra standard point at minimum concentration divided by the dilution factor) and "Constraint" (lower asymptote fixed to the blank, one fewer parameter).
- Rationale: the lower asymptote represents absence of analyte; subtracting the blank "is equivalent to removing the lower asymptote", curves then have larger variance, and subtraction near the asymptote can produce negative MFIs which are dropped on the log scale. The random error of one blank well is not the error of other wells.
- "Include" risk: if blanks are contaminated and abnormally high the lower asymptote estimate "will be totally biased"; if there are too few dilutions the added blank point "will influence data similarly to an outlier" because the standards have not reached the asymptote. "Constraint" is "especially useful" only when blanks are reliably measured.
- Outlier handling: standardized residuals of the curve are plotted against fitted values; points beyond a user-set cutoff are flagged with plate and well (get_outliers); a flagged point is excluded from the fit but still plotted as an open circle so the QA/QC step is recorded. In the demo, |standardized residual| > 2 was used. Standardised residuals from the same fit, with the weakness noted in Motulsky and Brown (the fit adapts to the outlier).
- Demonstration on emulated analytes (4PL, 17 points, 1:2 dilutions; analyte 4 with two planted outliers): without flagging the CV-based LOQ could not be estimated at all (minimum CV above the 30% cutoff); after flagging 1 of 15 usable points (15 to 14 points) the LOQs became estimable and changed. A planted outlier in analyte 3 with residual below 2 was not flagged (the paper itself notes a point that "visually seemed an outlier").
- Three LOQ definitions: Derivative (extrema of second derivative), Interval (lower prediction bound vs asymptote confidence interval) and CV-based (delta-method CV of fitted concentration, default 20%). LOQs are plate-specific. "MFIs located at the asymptote cannot be mapped to a unique concentration."
- Other statistics: Neill ANOVA lack-of-fit test, AIC, slope-not-different-from-zero as a flat-curve flag; fits 5PL, then 4PL, then exponential on non-convergence.

**What it supports here.**
- Direct bead-array precedent for flagging by standardized residual with logging of the masked well and keeping masked points visible on the plot.
- Supports treating the lower asymptote and blank handling as the main way low-end data enter the fit, and shows an outlier can change LOQ estimates (in simulated data).
- Supports plate-specific LOQ and a CV-of-fitted-concentration definition; supports the idea that an LLOQ depends on which standards were kept.

**What it does not support.**
- The threshold of 2 is a user-adjustable default, not validated; no false-positive rate and no justification at small N; no robust scale; no cross-plate consensus.
- The outlier demonstration uses simulated data only, with outliers placed in a 4PL set; no real-data test of low-end masking, and no weighting model (nls fit shown, weights not discussed in the sections I read).
- It does not address a spike absorbed into the lower plateau specifically.
