---
id: data.results.lit.hanley_2008
title: "Hanley 2008: variance of bead counts in multiplex suspension array assays"
audience: both
category: conceptual
see_also: [patterns.L2, patterns.L3]
---
**What it is.** A study of the variance of bead counts per classifier in a multiplex suspension array assay, run in replicate wells.

**Citation.** Hanley B (2008). Variance in multiplex suspension array assays: a distribution generation machine for multiplex counts. Theor Biol Med Model 5:3. Open access. doi:10.1186/1742-4682-5-3.

**Read status.** Open-access full text read. Fluorescence is not analysed in the paper. Single lab, one 7-plex, one rhesus serum, 17 wells.

**Key findings.**
- Context: Jacobson et al. had reported more reliable means with up to 1000 beads per classifier; this paper tried that in a realistic 7-plex. (Jacobson itself was not obtained; this is relayed only.)
- Design: 10,000 beads per classifier per well injected (about 10% excess), 17 replicate wells, target 1,000 acquired per classifier, 3 min acquisition, Bio-Plex.
- Result: counts per classifier varied widely well to well; some did not reach 1,000. Overall mean 1,521, SD 299, N = 119 (7 x 17). Outliers for some classifiers (Fig 2F, 2G).
- Author's interpretation: counts expected to follow a multinomial distribution; extra spread from unequal bead proportions in the mix. Possible aggregation into dimers/trimers that get gated out: "No specific evidence was seen that this was occurring". Possible preferential binding of some bead sets to well or filter.
- Normal practice quoted: 30-100 beads per classifier acquired from 1,000-2,000 per well; users "Occasionally ... see that there is difficulty collecting enough microspheres for one of the assays in a multiplex".
- Conclusion: raising acquired counts "does not appear to effectively address" reliability in most situations; unpredictable large carryover between wells "is probably the most important" problem (relayed from Hanley 2007).

**What it supports here.**
- Low or variable bead count for a region in a given well (hence a noisier median in that well): Shown for count variability (counts only). Hypothesis only that this produces dilute-end MFI spikes; MFI and CV were not reported.
- Bead loss or aggregation: Hypothesis only; the paper itself says no evidence was seen.

**What it does not support.**
- No fluorescence, CV or standard-curve results; nothing specific to low-concentration wells.
- Does not show that low bead count biases MFI, only that count spread is large.
