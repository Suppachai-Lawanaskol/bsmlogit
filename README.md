# bsmlogit

Bootstrap internal validation of multinomial logistic prediction models in Stata.

**Authors:** Suppachai Lawanaskol and Jayanton Patumanond  
**Version:** 1.0.1 (7 December 2026)  
**Requirements:** Stata 16 or later; optional `pdi` from SSC.

## Installation

Replace `USERNAME` and, if necessary, the repository name and branch with the actual GitHub details.

```stata
net install bsmlogit, from("https://raw.githubusercontent.com/USERNAME/bsmlogit/main") replace
help bsmlogit
```

For local installation, use the absolute path of the folder containing `bsmlogit.ado`, `bsmlogit.sthlp`, and `bsmlogit.pkg` in `from()`. If `pdi` is requested but absent, the command attempts `ssc install pdi` automatically. Internet access is required in that case.

## Usage

Save any active work before loading the built-in automobile dataset.

```stata
sysuse auto, clear
xtile endpoint4 = price, nq(4)
replace endpoint4 = endpoint4*10

bsmlogit endpoint4 mpg weight length i.foreign, ///
    reps(50) seed(1234) method(probcut) cut(0.25) baseoutcome(10) pdi
return list
matrix list r(summary)
matrix list r(result)
```

The endpoint must have at least three distinct numeric categories; nonconsecutive codes and factor-variable predictors are supported. The legacy `depvar()` and `indepvar()` syntax is also supported.

| Method | Classification rule |
| --- | --- |
| `probmax` (default) | Highest predicted probability |
| `probcut` | Highest non-base probability strictly above `cut()`; otherwise base category (default 0.25) |
| `xb` | Highest non-base linear predictor strictly above `cut()`; otherwise base category (default 0) |
| `ratio` | Highest probability-to-training-prevalence ratio |

The base category is fixed across replications. For `ratio`, training prevalences are reused on the corresponding test sample. PDI is independent of the classification rule.

## Statistical methods

For each ordinary bootstrap sample, refit the fixed multinomial model and evaluate it on both the bootstrap training sample and the original estimation sample. Optimism is training minus test performance. Corrected performance is apparent performance minus mean optimism over successful paired replications.

Diagonal accuracy (DA) and optional polytomous discrimination index (PDI) are reported. Standard errors for the PDI are calculated using a binomial approximation based on the number of observations in the evaluation sample. These approximate SEs are not general PDI variance estimators and do not quantify uncertainty of optimism correction. Corrected estimates are not truncated.

Only the original complete-case estimation sample is resampled. No multiple imputation, cluster bootstrap, calibration assessment, predictor selection or tuning is performed. The dataset is preserved; the RNG state changes and the original model is refitted and left in `e()` on successful completion. Failed replications are counted and omitted from the optimism average. A high failure fraction warrants caution.

## Computation time

Wall-clock seconds, minutes and seconds per attempted replication are reported. Timing covers the bootstrap loop, summarization, restoration and final model refit, not dependency installation or initial apparent performance. Timing resolution is one second. Trial runs with 50 or 100 replications can help estimate runtime.

## Validation and tests

The authors report successful Stata runtime tests on the built-in `auto` dataset (N=74; four nonconsecutive endpoint categories), using all four classification rules and 50 replications per run. PDI was identical across methods to reported precision, and `probmax` and `xb` with zero threshold agreed. Independent apparent performance and one-replication optimism calculations, operation without PDI, failed replication handling and dataset preservation also passed the reported tests.

The tests use only the built-in `auto` dataset and a small simulated dataset for failed-replication testing. No external dataset is required.

Run the consolidated test script from the repository folder:

```stata
do bsmlogit_test.do
```

Save any active work first. Each test uses `preserve` and `restore`; if an assertion fails before restoration, use `restore`. The consolidated script has not itself been rerun after assembly. Automatic dependency installation in a clean environment and SMCL rendering remain to be checked. These tests do not establish correctness in every possible dataset or configuration.

## Citation

Lawanaskol, S., & Patumanond, J. (2026). *bsmlogit: Bootstrap internal validation of multinomial logistic prediction models* (Version 1.0.1) [Stata software]. GitHub.

## License

A proposed MIT license is included for the authors' review before public release.
