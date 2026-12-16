---
id: data.results.lit.andreasson_2015
title: "Andreasson et al. 2015: a practical guide to immunoassay method validation"
audience: both
category: conceptual
see_also: [patterns.L2]
---
**What it is.** A consensus practical guide, with standard operating procedures for ten validation parameters of immunoassays, including two different definitions of the lower limit of quantification.

**Citation.** Andreasson U, Perret-Liaudet A, van Waalwijk van Doorn LJC, Blennow K, Chiasserini D, Engelborghs S, Fladby T, Genc S, Kruse N, Kuiperij HB, Kulic L, Lewczuk P, Mollenhauer B, Mroczko B, Parnetti L, Vanmechelen E, Verbeek MM, Winblad B, Zetterberg H, Koel-Simmelink M, Teunissen CE (2015). A practical guide to immunoassay method validation. Front Neurol 6:179. doi:10.3389/fneur.2015.00179.

**Read status.** Full text of the main article read (introduction, all ten validation-parameter SOPs, discussion). The supplementary data sheets (report template, Excel calculators) were not available. Formulas are not quoted.

**Key findings.**
- Purpose: consensus SOPs from the BIOMARKAPD project for validating ELISA-type methods that measure an analyte in a biofluid; 10 parameters (robustness, precision, trueness, uncertainty, limits of quantification, dilutional linearity, parallelism, recovery, selectivity, sample stability) (Table 1, p3).
- Carry-over (Introduction, p2): "carryover should be investigated in a chromatography-based method while it is not applicable in an ELISA". It is not one of the 10 parameters.
- Limits of quantification (p4-5), two definitions:
  - Signal-based: "Run 16 blank samples (immunodepleted matrix or sample diluent); calculate the mean and SD of the signal; determine the concentration based on a signal of 10 SDs above the mean of the blank"; the note says this gives only an LLOQ, not a ULOQ. Concentration is read through the inverse of the 4PL or 5PL calibration function.
  - Concentration-based (precision profile): analyse, in duplicate, samples of very low and very high concentration; plot %CV against mean concentration; "Determine the LLOQ by identifying the lowest mean level above which the %CV < 20% for the greater majority of the samples" and the ULOQ analogously from above. The text says the interval endpoints are "in which the %CV is under a specific level with the option of a higher %CV at the endpoints" (citing refs 9, 14).
  - Definition in Table 1: LOQs are the "highest and lowest concentrations of analyte that have been demonstrated to be measurable with acceptable levels of precision and accuracy".
- Dilution linearity (p5): spike to 100-1000 x ULOQ, dilute until below LLOQ, require calculated concentrations within the LLOQ-ULOQ range to meet the fit-for-purpose precision; plot signal against dilution to find a hook effect. Dilution linearity "should not be confused with linearity ... which concerns the linearity of the calibration curve."
- Recovery: acceptance range "usually 80-120%" (p6). Parallelism %CV: 30% suggested by some, below 20% or 75-125% of neat by others; the authors note none relate the criterion to method precision (p5).
- Precision SOP: 5 samples x 5 replicates x 5 days (p3).
- Not covered at all: any rule for excluding, masking or down-weighting a calibrator point; anchor points; extending the curve with blank or extra calibrators; bead counts. The only calibrator content concerns bias adjustment and parallelism/recovery against the calibrator diluent.

**What it supports here.**
- Shown (as a consensus SOP, not an experiment): two non-equivalent LLOQ definitions in current practice, a blank-signal one (mean + 10 SD of 16 blanks, converted via the inverse curve) and a CV-profile one (20% CV in the majority of samples); an I-SPI guide should state which one a reported LLOQ uses.
- Supported: LLOQ should be demonstrated with sample data, not just derived from the calibrators, and endpoint CV may be allowed higher than the interior.

**What it does not support.**
- No guidance on calibrator exclusion, anchor points, spikes/dips or censoring of standards; no FDA-style "back-calculated within 15/20%" rule appears in this paper. The article is written for ELISA/CSF biomarkers; applicability to bead arrays is by analogy only.
- The 10-SD and 20% CV values are presented as procedure, with citations to earlier sources, not derived here.
