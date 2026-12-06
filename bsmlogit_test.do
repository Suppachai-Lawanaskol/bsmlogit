**bsmlogit version 1.0.1: public-data verification**
**Suppachai Lawanaskol and Jayanton Patumanond**
**Run with the original v1.0.1 ado file in the current directory.**
**Uses built-in auto data and simulated data only; no external data needed.**
**Save active work before running. If a test stops early, use restore.**
version 16
adopath ++ "."
which bsmlogit

**Test 1: independent verification of bootstrap optimism**
preserve
sysuse auto, clear
xtile endpoint4 = price, nq(4)
replace endpoint4 = endpoint4*10
bsmlogit endpoint4 mpg weight length i.foreign, ///
    reps(1) seed(1234) method(probcut) cut(0.25) baseoutcome(10) pdi
matrix automated = r(result)
matrix summary_auto = r(summary)
tempfile original
save `original'
matrix manual = J(2,5,.)
matrix rownames manual = DA PDI
matrix colnames manual = Apparent Training Test Optimism Corrected

**apparent performance**
quietly mlogit endpoint4 mpg weight length i.foreign, baseoutcome(10)
predict double p10 p20 p30 p40, pr
egen double pmax = rowmax(p20 p30 p40)
generate predicted = 10
foreach g in 20 30 40 {
    replace predicted = `g' if p`g' == pmax & pmax > 0.25
}
count if predicted == endpoint4
matrix manual[1,1] = r(N)/_N
egen pdi_group = group(endpoint4)
pdi pdi_group p10 p20 p30 p40
matrix manual[2,1] = r(pdi)

**bootstrap training performance**
use `original', clear
set seed 1235
bsample
quietly mlogit endpoint4 mpg weight length i.foreign, baseoutcome(10)
estimates store manual_boot_model
predict double p10 p20 p30 p40, pr
egen double pmax = rowmax(p20 p30 p40)
generate predicted = 10
foreach g in 20 30 40 {
    replace predicted = `g' if p`g' == pmax & pmax > 0.25
}
count if predicted == endpoint4
matrix manual[1,2] = r(N)/_N
egen pdi_group = group(endpoint4)
pdi pdi_group p10 p20 p30 p40
matrix manual[2,2] = r(pdi)

**bootstrap test performance without refitting**
use `original', clear
estimates restore manual_boot_model
predict double p10 p20 p30 p40, pr
egen double pmax = rowmax(p20 p30 p40)
generate predicted = 10
foreach g in 20 30 40 {
    replace predicted = `g' if p`g' == pmax & pmax > 0.25
}
count if predicted == endpoint4
matrix manual[1,3] = r(N)/_N
egen pdi_group = group(endpoint4)
pdi pdi_group p10 p20 p30 p40
matrix manual[2,3] = r(pdi)
forvalues i = 1/2 {
    matrix manual[`i',4] = manual[`i',2] - manual[`i',3]
    matrix manual[`i',5] = manual[`i',1] - manual[`i',4]
}
matrix comparison = ///
    (automated[1,1], automated[1,5], automated[1,9], ///
     automated[1,13], summary_auto[1,3] \ ///
     automated[1,3], automated[1,7], automated[1,11], ///
     automated[1,14], summary_auto[2,3])
matrix difference = manual - comparison
matrix list difference, format(%12.8f)
forvalues i = 1/2 {
    forvalues j = 1/5 {
        assert abs(difference[`i',`j']) < 1e-8
    }
}
estimates drop manual_boot_model
restore
display as result "PASS: Independent verification of bootstrap optimism"

**Test 2: apparent performance**
preserve
sysuse auto, clear
xtile endpoint4 = price, nq(4)
bsmlogit endpoint4 mpg weight length i.foreign, ///
    reps(10) seed(1234) method(probmax) pdi
scalar auto_da = r(da_app)
scalar auto_pdi = r(pdi_app)
mlogit endpoint4 mpg weight length i.foreign
predict double p1 p2 p3 p4, pr
egen double pmax = rowmax(p1 p2 p3 p4)
generate predicted = .
forvalues i = 1/4 {
    replace predicted = `i' if p`i' == pmax
}
count if predicted == endpoint4
scalar manual_da = r(N)/_N
pdi endpoint4 p1 p2 p3 p4
scalar manual_pdi = r(pdi)
assert abs(auto_da - manual_da) < 1e-8
assert abs(auto_pdi - manual_pdi) < 1e-8
restore
display as result "PASS: Apparent performance"

**Test 3: operation without PDI**
preserve
sysuse auto, clear
xtile endpoint4 = price, nq(4)
bsmlogit endpoint4 mpg weight length i.foreign, ///
    reps(50) seed(1234) method(probmax) pdi
scalar da_with_pdi = r(da_corrected)
bsmlogit endpoint4 mpg weight length i.foreign, ///
    reps(50) seed(1234) method(probmax)
scalar da_without_pdi = r(da_corrected)
assert abs(da_with_pdi - da_without_pdi) < 1e-8
restore
display as result "PASS: Operation without PDI"

**Test 4: failed bootstrap replications**
preserve
clear
set obs 100
set seed 1234
generate endpoint = 1
replace endpoint = 2 in 51/99
replace endpoint = 3 in 100
generate x = rnormal()
bsmlogit endpoint x, reps(50) seed(1234) method(probmax)
scalar successful = r(reps_success)
scalar failed = r(reps_failed)
scalar corrected = r(da_corrected)
matrix failed_test = r(result)
assert successful + failed == 50
assert failed > 0
assert successful > 0
scalar sum_optimism = 0
scalar n_success = 0
forvalues i = 1/50 {
    if failed_test[`i',15] == 1 {
        scalar sum_optimism = sum_optimism + failed_test[`i',13]
        scalar n_success = n_success + 1
    }
    else {
        assert missing(failed_test[`i',13])
    }
}
scalar manual_optimism = sum_optimism/n_success
scalar manual_corrected = failed_test[1,1] - manual_optimism
assert n_success == successful
assert abs(manual_corrected - corrected) < 1e-8
restore
display as result "PASS: Failed replication handling"

**Test 5: original dataset preservation**
preserve
sysuse auto, clear
xtile endpoint4 = price, nq(4)
generate prob1 = 0.25
generate prob2 = 0.50
generate prob3 = 0.75
generate rowmax = 1
generate predicted = 99
generate pred_mlogit_group = 88
datasignature set
scalar original_n = _N
scalar original_k = c(k)
bsmlogit endpoint4 mpg weight length i.foreign, ///
    reps(50) seed(1234) method(probmax) pdi
datasignature confirm
assert _N == original_n
assert c(k) == original_k
assert prob1 == 0.25
assert prob2 == 0.50
assert prob3 == 0.75
assert rowmax == 1
assert predicted == 99
assert pred_mlogit_group == 88
restore
display as result "PASS: Original dataset preservation"

**Test 6: four classification rules and nonconsecutive endpoint codes**
preserve
sysuse auto, clear
xtile endpoint4 = price, nq(4)
replace endpoint4 = endpoint4*10
matrix methods = J(4,7,.)
matrix rownames methods = probmax probcut xb ratio
matrix colnames methods = da_app da_optimism da_corrected pdi_app pdi_optimism pdi_corrected time_sec
local j 0
foreach method in probmax probcut xb ratio {
    local ++j
    bsmlogit endpoint4 mpg weight length i.foreign, ///
        reps(50) seed(1234) method(`method') pdi
    matrix methods[`j',1] = r(da_app)
    matrix methods[`j',2] = r(da_optimism)
    matrix methods[`j',3] = r(da_corrected)
    matrix methods[`j',4] = r(pdi_app)
    matrix methods[`j',5] = r(pdi_optimism)
    matrix methods[`j',6] = r(pdi_corrected)
    matrix methods[`j',7] = r(time_sec)
    assert r(N) == 74 & r(k) == 4
    assert r(reps_success) == 50 & r(reps_failed) == 0
    assert r(time_sec) >= 0
}
forvalues i = 2/4 {
    forvalues j = 4/6 {
        assert abs(methods[`i',`j'] - methods[1,`j']) < 1e-8
    }
}
forvalues j = 1/3 {
    assert abs(methods[1,`j'] - methods[3,`j']) < 1e-8
}
matrix list methods, format(%10.4f)
restore
display as result "PASS: Four classification rules, PDI invariance and probmax/xb equivalence"
display as result "All executed tests passed."
