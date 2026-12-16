---
id: data.results.lit.giltinan_1994
title: "Giltinan and Davidian 1994: assays for recombinant proteins, a problem in non-linear calibration"
audience: both
category: conceptual
see_also: [patterns.L1]
---
**What it is.** A statistical paper on nonlinear calibration for recombinant-protein assays: weighting, the precision profile and the minimum detectable concentration.

**Citation.** Giltinan DM, Davidian M (1994). Assays for recombinant proteins: a problem in non-linear calibration. Statistics in Medicine 13:1165-1179.

**Read status.** Full text read (pp. 1165-1179). Several equations and parts of Tables II to IV could not be read; where a number comes only from such a table it is flagged or left out.

**Key findings.**
- Setting (Sec. 1-2): nine runs of a relaxin cell bioassay, triplicate measurements at seven standard concentrations; "a single zero-standard response value was also available for each plate; by convention, this response is plotted at two dilutions below the lowest standard." Model: non-linear mixed effects, 4PL per run with run-to-run random parameters, common intra-assay variance var = sigma^2 g^2{f, theta}; power g = mu^theta (exponential and components-of-variance forms also named).
- Weighting vs. the curve (p. 1168): the intra-assay variance "does affect appropriate choice of weighting scheme in fitting the standard curve, and thus affects the regression parameter estimate beta, but suboptimal weighting due to some misspecification of either the form of g or the value of theta is unlikely to have a serious impact on the estimate of beta. A more compelling reason is that it affects directly one's ability to assess the precision of calibration correctly."
- Precision profile (eq. 5, Fig. 2-3): var(x0_hat) = h_y^2 sigma^2 g^2(y0, theta)/r + h_beta' V h_beta. The first term (measurement of y0) "is expected to dominate", but "for some assays ... the contribution of the second term may be substantial; in such cases, the widespread practice ... of taking only the first term of equation (5) may result in highly optimistic estimates of intra-assay precision." Fig. 2: profiles under theta = 0, 0.5, 1.0 "diverge widely"; "not all three can be correct". Fig. 3: run 1 profile with and without the fit-error term and with 3 vs 4 unknown replicates.
- Single-run vs pooled theta (Sec. 3-4): "in almost all cases, data from a single assay run are insufficient to provide a reliable characterization of intra-assay variability". PL estimates by run (sigma, theta): 0.269,0.926; 0.143,1.158; 0.206,0.904; 0.156,1.157; 0.268,0.988; 0.098,1.212; 0.345,0.929; 0.216,0.952; 0.033,1.469; pooled 0.204,1.028. 95% profile-likelihood CI for theta: run 2 alone (0.82, 1.48); pooled over nine runs (0.90, 1.09). GLS iterations "typically" converge in about 4-10 iterations.
- Usable range from the precision profile (p. 1172-1173): users of the relaxin bioassay accepted intra-assay CV <= 20%. Table II lists per-run ranges with CV < 20% (e.g. run 1: 0.50 to 4.9 ng/ml, EC4 to EC50; run 3: 0.38 to 6.8; run 7: 0.30 to 4.9; the table's column alignment is partly scrambled). The earlier rule of thumb, EC20 to EC80, "is flawed: its symmetry about the inflection point fails to account for the asymmetric nature of the response variability"; the profile-derived range "typically correspond[s] to approximate EC3 to EC55 values".
- MDC (p. 1173-1174): they "use the definition of MDC of Rodbard": the smallest x for which the mean response of r future replicates at x is distinguishable (probability 1-alpha) from the fitted response at zero concentration, with the variance of f(0) estimated from the curve fit (t quantile with d.f. from the weighted MSE; standard normal for pooled data). The exact formula is garbled in the extraction. Effect of theta: "with the power variance function and increasing mean, [ignoring heteroscedasticity] amounts to a gross underestimate of theta (by setting it to zero), which results in overestimation of the response variation at low concentrations" (conservative MDC); "overestimation of theta will lead to underestimation of the response variability at concentrations near zero, with a correspondingly optimistic estimate of the MDC."
- MDC numbers: run 1, individual fit (theta 0.926) MDC 0.168 vs pooled fit (theta 1.028) 0.137, a 22% relative difference; run 9, individual (theta 1.469) 0.078 vs pooled 0.259, about 70%. For run 9 the single-run MDC "is roughly two dilutions below the lowest standard, which is unrealistic."
- Empirical-Bayes calibration (Sec. 5): shrink each run's parameter estimates toward the across-run mean (global two-stage, GTS). Run 9 calibrated concentrations changed by up to 15% (Table III(b)). Simulation (10 runs, 4PL, duplicates at 5 doses, (sigma, theta) = (0.08, 0.8), one test dose x0 = 0.30): refined estimates beat unrefined ones in MSE; OLS (theta = 0) was worse than weighted fits, "reflecting the well-established need for weighting in assay analysis, particularly for calibration"; estimating theta separately per run was worse than pooled estimation, and pooled estimation reached "performance equal to that attained when theta = 0.8 is known". The numeric MSE table is partly scrambled; only these text statements are used.
- Caveats (Sec. 6): "Bayesian calibration methods of the type proposed ... are not used widely in practice"; regulatory requirements (sample tracking, audit trails, validation) "may mitigate against routine use of Bayesian calibration"; pooled variance estimation is "most likely of use during the assay development stage, rather than the stage when an assay is in 'production' mode."

**What it supports here.**
- Shown (this data set): MDC at the floor is sensitive to the variance parameter; a single run can put the MDC below the lowest standard; pooling across runs stabilises it. Supports estimating the floor-region variance model from several plates/runs rather than from one plate.
- Shown: the profile-based CV <= 20% range was asymmetric about EC50 with the lower bound near EC1-EC4; Supported: a symmetric EC20-EC80 rule does not follow from the variance structure.
- Shown: omitting the curve-fit term gives optimistic precision.
- Supported: weights change precision and limit statements much more than they change beta; unweighted OLS still did worse in calibration MSE in the simulation.
- Hypothesis: the same pooling logic would apply to additive-plus-proportional noise models used for bead arrays; not examined.

**What it does not support.**
- No handling of a spike or dip in a dilute calibrator; one zero standard is used by convention and no outlier rule is given.
- No reported effect of weighting on the fitted lower asymptote itself.
- The MDC is defined relative to the fitted zero-concentration response, not to physical blank replicates; no numeric acceptance criterion for dilute standards beyond the 20% CV used by the relaxin assay users.
