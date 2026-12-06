{smcl}
{* 07dec2026}{...}
{title:Title}

{phang}
{bf:bsmlogit} {hline 2} Bootstrap internal validation of multinomial logistic prediction models
{p_end}

{title:Syntax}

{p 8 16 2}
{cmd:bsmlogit} {depvar} {indepvars} {ifin}{cmd:,}
[{cmdab:reps(}{it:#}{cmd:)} {cmdab:seed(}{it:#}{cmd:)}
{cmd:method(}{it:string}{cmd:)} {cmd:cut(}{it:#}{cmd:)}
{cmd:baseoutcome(}{it:#}{cmd:)} {cmd:pdi} {cmd:nodots}]
{p_end}

{p 8 16 2}
{cmd:bsmlogit} {ifin}{cmd:,} {cmd:depvar(}{it:varname}{cmd:)}
{cmd:indepvar(}{it:varlist}{cmd:)} [{it:options}]
{p_end}

{pstd}
The second syntax is retained for compatibility with the original do-file.
Factor variables are allowed in predictors. The endpoint must be numeric,
with at least three distinct categories in the original estimation sample.
Stata 16 or later is required. The optional {cmd:pdi} calculation requires
Wang's {help pdi} command. If it is not installed and the {cmd:pdi}
option is specified, {cmd:bsmlogit} automatically attempts to install it
from SSC. An internet connection is required for this installation.
If installation fails, the command stops. Without the {cmd:pdi} option,
no dependency check or installation is performed.
{p_end}

{title:Description}

{pstd}
{cmd:bsmlogit} estimates apparent performance, mean bootstrap optimism,
and optimism-corrected performance of a fixed-specification multinomial
logistic prediction model. Diagonal accuracy (DA) is the proportion of
correctly classified observations. PDI is an optional measure of discrimination
based on the predicted probabilities, independent of the classification rule.
{p_end}

{title:Options}

{phang}{cmd:reps(}{it:#}{cmd:)} specifies the number of attempted bootstrap
replications. Default is 200.
{p_end}

{phang}{cmd:seed(}{it:#}{cmd:)} specifies the starting seed. Default is 1234.
Replication i uses seed + i, retaining the original do-file convention.
The command changes the random-number generator state.
{p_end}

{phang}{cmd:method(}{it:string}{cmd:)} specifies one of four classification rules:
{p_end}

{phang2}{cmd:probmax}: select the category with the highest predicted probability (default).
{p_end}

{phang2}{cmd:probcut}: select the non-base category with the highest predicted
probability if it strictly exceeds cut(); otherwise select the base category.
Default cut() is 0.25.
{p_end}

{phang2}{cmd:xb}: select the non-base category with the highest linear predictor
(log probability ratio relative to the base category) if it strictly exceeds
cut(); otherwise select the base category. Default cut() is 0.
{p_end}

{phang2}{cmd:ratio}: select the category with the highest ratio of predicted
probability to training-sample category prevalence. Prevalences from the
bootstrap training sample are used unchanged on the original test sample.
{p_end}

{phang}{cmd:cut(}{it:#}{cmd:)} specifies the threshold for probcut or xb.
For probcut, the threshold must lie between 0 and 1 inclusive.
It has no effect with probmax or ratio.
{p_end}

{phang}{cmd:baseoutcome(}{it:#}{cmd:)} specifies the base category of the model.
If omitted, Stata selects the base outcome in the original model. This same
base outcome is used in all bootstrap models. Specify baseoutcome(0) to retain
the original do-file's classification reference when category 0 is intended.
{p_end}

{phang}{cmd:pdi} additionally calculates the polytomous discrimination index.
Probabilities are passed in increasing order of endpoint codes; the endpoint
is internally mapped to consecutive integers for this calculation.
{p_end}

{phang}{cmd:nodots} suppresses progress markers. A dot indicates a successful
replication and x indicates a failed replication.
{p_end}

{title:Methods}

{pstd}
The command performs complete-case analysis only. The original mlogit
estimation sample defines the analysis sample. Observations excluded because
of missing values in the endpoint or predictors, or because of if/in
restrictions, are excluded before bootstrap resampling. No imputation is
performed. Complete-case analysis does not necessarily eliminate selection bias. 
The original model is fitted and its apparent DA and optional PDI
are calculated. For each replication, n observations are sampled with
replacement, the model is refitted, and the same bootstrap model is evaluated
on both the bootstrap training sample and the original estimation sample.
{p_end}

{pstd}
Optimism = training performance - test performance.
{p_end}

{pstd}
Corrected performance = apparent performance - mean optimism.
{p_end}

{pstd}
Optimism ratio = mean optimism / apparent performance (missing if apparent is zero).
{p_end}

{pstd}
The mean is taken over successful paired evaluations only. Replications with
missing endpoint categories, estimation failure, nonconvergence, changed
estimation sample size, or failed requested performance calculations are
excluded and counted as failures. A high failure fraction warrants caution. If no replication succeeds,
the command stops with an error. The first captured replication error code,
if any, is reported; skipped replications without a captured error do not
necessarily produce an error code.
Exact score ties favor the highest numeric category code, except that a
non-base score equal to the threshold does not qualify under probcut or xb.
With cut(0), xb and probmax are mathematically equivalent apart from ties
and numerical rounding.
{p_end}

{pstd}
DA is computed as the number of correct classifications divided by sample size.
Binomial standard errors use sqrt(p*(1-p)/n). Standard errors for the PDI are
calculated using a binomial approximation based on the number of observations
in the evaluation sample. Comparisons underlying the PDI may be dependent;
this approximation is not a general variance estimator for the PDI.
{p_end}

{pstd}
The corrected SE is the binomial approximation evaluated at the corrected
point estimate, not a sampling SE for the optimism correction procedure.
Corrected estimates are not truncated; corrected SE is missing if the estimate
falls outside [0,1]. Mean training and test SEs are returned separately.
{p_end}

{pstd}
This version validates a fixed model specification and prespecified thresholds.
It does not repeat predictor selection, imputation, tuning or other data-driven
model development steps. Calibration, cluster bootstrap, multiple imputation,
and nested bootstrap are not supported. Data are preserved; on successful
completion the original multinomial model is refitted and left in e().
{p_end}

{title:Computation time}

{pstd}
Elapsed wall-clock time is reported in seconds and minutes, together with
average time per attempted bootstrap replication (including failed attempts).
Timing starts immediately before the bootstrap loop and ends after summarizing
performance, restoring the original dataset, and refitting the original model.
Dependency installation and initial apparent performance estimation are not
included. Timing has one-second resolution. Trial runs with 50 or 100
replications may assist in estimating the computation time of larger runs,
although runtime may vary across runs and computing environments.
{p_end}

{title:Examples}

{pstd}
All examples use Stata's built-in automobile dataset. Save any unsaved data
before loading auto, because the clear option replaces the dataset in memory.
Run the preparation commands once, in order, before selecting an example.
{p_end}

{pstd}{bf:Preparation}{p_end}

{pstd}
{stata "sysuse auto, clear":. sysuse auto, clear}
{p_end}

{pstd}
{stata "xtile endpoint4 = price, nq(4)":. xtile endpoint4 = price, nq(4)}
{p_end}

{pstd}
{stata "replace endpoint4 = endpoint4*10":. replace endpoint4 = endpoint4*10}
{p_end}

{pstd}
{stata "tabulate endpoint4":. tabulate endpoint4}
{p_end}

{pstd}{bf:1. Maximum predicted probability (DA only)}{p_end}

{pstd}
A quick initial run without PDI.
{p_end}

{pstd}
{stata "bsmlogit endpoint4 mpg weight length i.foreign, reps(50) seed(1234) method(probmax)":Run example 1}
{p_end}

{p 8 12 2}
{cmd:bsmlogit endpoint4 mpg weight length i.foreign, reps(50) seed(1234) method(probmax)}
{p_end}

{pstd}{bf:2. Maximum predicted probability with PDI}{p_end}

{pstd}
Assess accuracy and discrimination together.
{p_end}

{pstd}
{stata "bsmlogit endpoint4 mpg weight length i.foreign, reps(50) seed(1234) method(probmax) pdi":Run example 2}
{p_end}

{p 8 12 2}
{cmd:bsmlogit endpoint4 mpg weight length i.foreign, reps(50) seed(1234) method(probmax) pdi}
{p_end}

{pstd}{bf:3. Probability threshold of 0.25}{p_end}

{pstd}
Select the highest non-base probability if it exceeds 0.25; otherwise select category 10.
{p_end}

{pstd}
{stata "bsmlogit endpoint4 mpg weight length i.foreign, reps(50) seed(1234) method(probcut) cut(0.25) baseoutcome(10) pdi":Run example 3}
{p_end}

{p 8 12 2}
{cmd:bsmlogit endpoint4 mpg weight length i.foreign, reps(50) seed(1234) method(probcut) cut(0.25) baseoutcome(10) pdi}
{p_end}

{pstd}{bf:4. Probability threshold of 0.40}{p_end}

{pstd}
Use a more restrictive threshold with the same reference category and seed.
{p_end}

{pstd}
{stata "bsmlogit endpoint4 mpg weight length i.foreign, reps(50) seed(1234) method(probcut) cut(0.40) baseoutcome(10) pdi":Run example 4}
{p_end}

{p 8 12 2}
{cmd:bsmlogit endpoint4 mpg weight length i.foreign, reps(50) seed(1234) method(probcut) cut(0.40) baseoutcome(10) pdi}
{p_end}

{pstd}{bf:5. Linear predictor classification}{p_end}

{pstd}
With cut(0), compare with maximum probability classification apart from ties and rounding.
{p_end}

{pstd}
{stata "bsmlogit endpoint4 mpg weight length i.foreign, reps(50) seed(1234) method(xb) cut(0) baseoutcome(10) pdi":Run example 5}
{p_end}

{p 8 12 2}
{cmd:bsmlogit endpoint4 mpg weight length i.foreign, reps(50) seed(1234) method(xb) cut(0) baseoutcome(10) pdi}
{p_end}

{pstd}{bf:6. Probability-to-prevalence ratio}{p_end}

{pstd}
Classify using probabilities relative to training-sample category prevalence.
{p_end}

{pstd}
{stata "bsmlogit endpoint4 mpg weight length i.foreign, reps(50) seed(1234) method(ratio) pdi":Run example 6}
{p_end}

{p 8 12 2}
{cmd:bsmlogit endpoint4 mpg weight length i.foreign, reps(50) seed(1234) method(ratio) pdi}
{p_end}

{pstd}{bf:7. Legacy syntax and a longer bootstrap run}{p_end}

{pstd}
Use 100 replications and suppress progress markers. Compare elapsed time with example 2.
{p_end}

{pstd}
{stata "bsmlogit, depvar(endpoint4) indepvar(mpg weight length i.foreign) reps(100) seed(1234) method(probmax) pdi nodots":Run example 7}
{p_end}

{p 8 12 2}
{cmd:bsmlogit, depvar(endpoint4) indepvar(mpg weight length i.foreign) reps(100) seed(1234) method(probmax) pdi nodots}
{p_end}

{pstd}{bf:Inspect stored results after any example}{p_end}

{pstd}
{stata "return list":. return list}
{p_end}

{pstd}
{stata "matrix list r(summary)":. matrix list r(summary)}
{p_end}

{pstd}
{stata "matrix list r(result)":. matrix list r(result)}
{p_end}

{pstd}
To start again, reload auto and repeat the preparation commands above.
{p_end}

{title:Stored results}

{pstd}Scalars: {cmd:r(N)}, {cmd:r(k)}, {cmd:r(reps)}, {cmd:r(reps_success)},
{cmd:r(reps_failed)}, {cmd:r(baseoutcome)}, and {cmd:r(cut)}.
{p_end}

{pstd}{cmd:r(first_error)} contains the first captured replication error code
(or zero if none was captured). {cmd:r(time_sec)}, {cmd:r(time_min)}, and
{cmd:r(time_rep)} contain elapsed seconds, elapsed minutes, and seconds per
attempted replication, respectively.
{p_end}

{pstd}For DA and, if requested, PDI, the prefixes {cmd:da_} and {cmd:pdi_}
are followed by {cmd:app}, {cmd:optimism}, {cmd:corrected}, {cmd:se_app},
{cmd:se_corrected}, {cmd:ratio}, {cmd:mean_se_train}, {cmd:mean_se_test},
and {cmd:mean_train}. All are returned as r-class scalars.
{p_end}

{pstd}Macros: {cmd:r(method)} and {cmd:r(categories)}.
{p_end}

{pstd}{cmd:r(result)}: replication-level matrix with 15 columns: apparent DA,
SE, PDI, SE; training DA, SE, PDI, SE; test DA, SE, PDI, SE; DA optimism,
PDI optimism; success indicator. Failed replications retain apparent estimates
and have missing training, test and optimism entries. PDI entries are missing
when pdi is not requested. The matrix layout differs from the original do-file.
{p_end}

{pstd}{cmd:r(summary)}: two rows (DA, PDI), nine columns: apparent, optimism,
corrected, se_app, se_corrected, optimism_ratio, mean_se_train, mean_se_test,
mean_train. The PDI row is missing when pdi is not requested.
{p_end}

{title:References}

{pstd}Van Calster B, et al. Extending the c-statistic to nominal polytomous
outcomes: the Polytomous Discrimination Index. Statistics in Medicine. 2012.
{browse "https://doi.org/10.1002/sim.5321":doi:10.1002/sim.5321}.
{p_end}

{pstd}Dover DC, et al. Computing the polytomous discrimination index.
Statistics in Medicine. 2021;40:3667-3681.
{browse "https://doi.org/10.1002/sim.8991":doi:10.1002/sim.8991}.
{p_end}

{pstd}Wang C. PDI: Stata module to calculate the polytomous discrimination index.
Statistical Software Components, S459083.
{p_end}

{title:Authors}

{pstd}Suppachai Lawanaskol and Jayanton Patumanond
{p_end}

{pstd}Version 1.0.1, 7 December 2026. First public release candidate.
The authors report successful Stata tests using the built-in auto dataset
with four nonconsecutive endpoint categories, all four classification rules,
manual apparent and bootstrap optimism calculations,
optional PDI, failed replication handling, and dataset preservation.
Automatic installation of PDI in a clean environment and SMCL rendering
have not yet been independently verified.
{p_end}