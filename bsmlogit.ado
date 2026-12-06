*! bsmlogit version 1.0.1 07dec2026
*! Bootstrap internal validation of multinomial logistic prediction models
*! Suppachai Lawanaskol and Jayanton Patumanond
program define bsmlogit, rclass
    version 16
    syntax [varlist(fv min=2 default=none)] [if] [in], [DEPvar(varname numeric) INDEPvar(string) Reps(integer 200) SEed(integer 1234) Method(string) PDI Cut(string) BASEoutcome(string) NODots]

    **check syntax and classification strategy**
    if "`varlist'" != "" {
        if "`depvar'`indepvar'" != "" {
            display as error "Use either varlist or depvar() and indepvar(), not both"
            exit 198
        }
        gettoken depvar indepvar : varlist
    }
    if "`depvar'" == "" | "`indepvar'" == "" {
        display as error "Specify endpoint and predictors"
        exit 198
    }
    confirm numeric variable `depvar'
    if "`method'" == "" local method probmax
    local method = lower("`method'")
    if !inlist("`method'", "probmax", "probcut", "xb", "ratio") {
        display as error "Unknown classification method"
        exit 198
    }
    if "`cut'" == "" {
        local cut 0
        if "`method'" == "probcut" local cut 0.25
    }
    confirm number `cut'
    if missing(`cut') | ("`method'" == "probcut" & !inrange(`cut',0,1)) {
        display as error "Invalid cut()"
        exit 198
    }
    if `reps' < 1 | `seed' < 0 | `seed' + `reps' > 2147483647 {
        display as error "Invalid reps() or seed()"
        exit 198
    }
    **check and install required package**
    if "`pdi'" != "" {
        capture which pdi
        if _rc {
            display as text "Installing required package: pdi"
            ssc install pdi
            which pdi
        }
    }
    local baseopt
    if "`baseoutcome'" != "" {
        confirm integer number `baseoutcome'
        local baseopt baseoutcome(`baseoutcome')
    }

    **preserve the original dataset**
    marksample touse, novarlist
    preserve
    quietly mlogit `depvar' `indepvar' if `touse', `baseopt'
    if e(converged) != 1 {
        display as error "Original model did not converge"
        exit 430
    }
    quietly keep if e(sample)
    quietly levelsof `depvar', local(groups)
    local k : word count `groups'
    local n = _N
    if `k' < 3 {
        display as error "At least three endpoint categories are required"
        exit 198
    }
    local base = e(baseout)
    local baseopt baseoutcome(`base')
    tempfile original
    quietly save `original'
    tempname bs app train test prev summary fit
    **generate matrix of model performance**
    **DA: diagonal accuracy; SE: standard error; app: apparent**
    **train: bootstrap training; test: bootstrap model on original data**
    quietly matrix `bs' = J(`reps',15,.)
    matrix colnames `bs' = _b_app_da _se_app_da _b_app_pdi _se_app_pdi _b_train_da _se_train_da _b_train_pdi _se_train_pdi _b_test_da _se_test_da _b_test_pdi _se_test_pdi _optim_da _optim_pdi success
    quietly matrix `prev' = J(1,`k',.)
    local j 0
    foreach g of local groups {
        local ++j
        quietly count if `depvar' == `g'
        matrix `prev'[1,`j'] = r(N)/`n'
    }
    **Model construction, validate on model strategy**
    quietly _bsmlogit_perf `depvar', groups(`groups') base(`base') method(`method') cut(`cut') prev(`prev') `pdi'
    matrix `app' = r(perf)
    local successful 0
    local first_error 0
    if "`nodots'" == "" display as text "Bootstrap replications (`reps'):"

    **start bootstrap timer (wall-clock time)**
    tempname starttime endtime elapsedtime
    scalar `starttime' = clock("`c(current_date)' `c(current_time)'", "DMYhms")

    **bootstrap resampling internal validation**
    forvalues i=1/`reps' {
        forvalues j=1/4 {
            matrix `bs'[`i',`j'] = `app'[1,`j']
        }
        matrix `bs'[`i',15] = 0
        **generate bootstrap resampling dataset**
        quietly use `original', clear
        set seed `=`seed'+`i''
        quietly bsample
        quietly levelsof `depvar', local(bg)
        if "`bg'" != "`groups'" {
            if "`nodots'" == "" display as text "x" _continue
            continue
        }
        capture quietly mlogit `depvar' `indepvar', `baseopt'
        local rc = _rc
        if `rc' {
            if `first_error' == 0 local first_error = `rc'
            if "`nodots'" == "" display as text "x" _continue
            continue
        }
        if e(converged) != 1 | e(N) != `n' {
            if "`nodots'" == "" display as text "x" _continue
            continue
        }
        **use bootstrap training prevalence for both evaluations**
        local j 0
        foreach g of local groups {
            local ++j
            quietly count if `depvar' == `g'
            matrix `prev'[1,`j'] = r(N)/`n'
        }
        quietly estimates store `fit'
        **bootstrap training performance**
        capture quietly _bsmlogit_perf `depvar', groups(`groups') base(`base') method(`method') cut(`cut') prev(`prev') `pdi'
        local rc = _rc
        if !`rc' matrix `train' = r(perf)
        if !`rc' {
            **test performance on the original dataset without refitting**
            quietly use `original', clear
            quietly estimates restore `fit'
            capture quietly _bsmlogit_perf `depvar', groups(`groups') base(`base') method(`method') cut(`cut') prev(`prev') `pdi'
            local rc = _rc
            if !`rc' matrix `test' = r(perf)
        }
        quietly estimates drop `fit'
        if `rc' {
            if `first_error' == 0 local first_error = `rc'
            if "`nodots'" == "" display as text "x" _continue
            continue
        }
        **assign training and test performance and optimism**
        forvalues j=1/4 {
            matrix `bs'[`i',`=`j'+4'] = `train'[1,`j']
            matrix `bs'[`i',`=`j'+8'] = `test'[1,`j']
        }
        matrix `bs'[`i',13] = `train'[1,1] - `test'[1,1]
        matrix `bs'[`i',14] = `train'[1,3] - `test'[1,3]
        matrix `bs'[`i',15] = 1
        local ++successful
        if "`nodots'" == "" display as text "." _continue
        if "`nodots'" == "" & mod(`i',50)==0 display as text " `i'"
    }
    if "`nodots'" == "" display ""
    if `successful' == 0 {
        display as error "No successful bootstrap replications"
        if `first_error' != 0 display as error "First captured error: r(`first_error')"
        exit 498
    }

    **summarize bootstrap performance without changing the dataset**
    matrix `summary' = J(2,9,.)
    matrix rownames `summary' = DA PDI
    matrix colnames `summary' = apparent optimism corrected se_app se_corrected optimism_ratio mean_se_train mean_se_test mean_train
    forvalues m=1/2 {
        if `m' == 2 & "`pdi'" == "" continue
        local b = 2*`m'-1
        local se = `b'+1
        local opt = 12+`m'
        local sumopt 0
        local sumtrain 0
        local sumsetrain 0
        local sumsetest 0
        forvalues i=1/`reps' {
            if `bs'[`i',15] == 1 {
                local sumopt = `sumopt' + `bs'[`i',`opt']
                local sumtrain = `sumtrain' + `bs'[`i',`=`b'+4']
                local sumsetrain = `sumsetrain' + `bs'[`i',`=`se'+4']
                local sumsetest = `sumsetest' + `bs'[`i',`=`se'+8']
            }
        }
        local apparent = `app'[1,`b']
        local optimism = `sumopt'/`successful'
        local corrected = `apparent'-`optimism'
        local secorrected = .
        if inrange(`corrected',0,1) local secorrected = sqrt(`corrected'*(1-`corrected')/`n')
        matrix `summary'[`m',1] = `apparent'
        matrix `summary'[`m',2] = `optimism'
        matrix `summary'[`m',3] = `corrected'
        matrix `summary'[`m',4] = `app'[1,`se']
        matrix `summary'[`m',5] = `secorrected'
        if `apparent' != 0 matrix `summary'[`m',6] = `optimism'/`apparent'
        matrix `summary'[`m',7] = `sumsetrain'/`successful'
        matrix `summary'[`m',8] = `sumsetest'/`successful'
        matrix `summary'[`m',9] = `sumtrain'/`successful'
    }
    restore
    **refit the original model so that e(sample) matches the restored data**
    quietly mlogit `depvar' `indepvar' if `touse', `baseopt'

    **end bootstrap timer after summarizing and restoring the original model**
    scalar `endtime' = clock("`c(current_date)' `c(current_time)'", "DMYhms")
    scalar `elapsedtime' = (`endtime' - `starttime')/1000

    **this part is display part**
    display as text _newline "Bootstrap internal validation of multinomial logistic prediction models"
    display as text "Number of observations" _col(36) " = " as result %9.0f `n'
    display as text "Number of endpoint groups" _col(36) " = " as result %9.0f `k'
    display as text "Requested replications" _col(36) " = " as result %9.0f `reps'
    display as text "Successful replications" _col(36) " = " as result %9.0f `successful'
    display as text "Failed replications" _col(36) " = " as result %9.0f `=`reps'-`successful''
    display as text "Classification method" _col(36) " = " as result "`method'"
    if inlist("`method'","probcut","xb") display as text "Classification threshold" _col(36) " = " as result `cut'
    display as text "{hline 63}"
    display as text "Performance" _col(23) "Apparent" _col(36) "Optimism" _col(49) "Corrected"
    forvalues m=1/2 {
        if `m'==2 & "`pdi'"=="" continue
        local label DA
        if `m'==2 local label PDI
        display as text "`label'" as result _col(22) %9.4f `summary'[`m',1] _col(35) %9.4f `summary'[`m',2] _col(48) %9.4f `summary'[`m',3]
    }
    display as text "{hline 63}"
    display as text "Binomial standard errors (approximation)"
    display as text "Performance" _col(23) "Apparent" _col(49) "Corrected"
    forvalues m=1/2 {
        if `m'==2 & "`pdi'"=="" continue
        local label DA
        if `m'==2 local label PDI
        display as text "`label'" as result _col(22) %9.4f `summary'[`m',4] _col(48) %9.4f `summary'[`m',5]
    }
    display as text "{hline 63}"
    display as text "Optimism ratio of DA" _col(48) as result %9.4f `summary'[1,6]
    if "`pdi'"!="" display as text "Optimism ratio of PDI" _col(48) as result %9.4f `summary'[2,6]
    if `successful'<`reps' display as text "Note: failed replications excluded from mean optimism."
    if `first_error' != 0 display as text "First captured replication error: r(`first_error')"
    display as text "SEs do not quantify uncertainty of optimism correction."

    **display computation time**
    display as text "{hline 63}"
    display as text "Elapsed time (seconds)" _col(36) " = " as result %12.2f `elapsedtime'
    display as text "Elapsed time (minutes)" _col(36) " = " as result %12.2f (`elapsedtime'/60)
    display as text "Time per attempted replication (sec)" _col(40) " = " as result %8.3f (`elapsedtime'/`reps')

    **return results**
    return scalar time_sec = `elapsedtime'
    return scalar time_min = `elapsedtime'/60
    return scalar time_rep = `elapsedtime'/`reps' 
    return scalar N = `n'
    return scalar k = `k'
    return scalar reps = `reps'
    return scalar reps_success = `successful'
    return scalar reps_failed = `reps'-`successful'
    return scalar first_error = `first_error'
    return scalar baseoutcome = `base'
    return scalar cut = `cut'
    return local method "`method'"
    return local categories "`groups'"
    forvalues m=1/2 {
        if `m'==2 & "`pdi'"=="" continue
        local label da
        if `m'==2 local label pdi
        local j 0
        foreach stat in app optimism corrected se_app se_corrected ratio mean_se_train mean_se_test mean_train {
            local ++j
            return scalar `label'_`stat' = `summary'[`m',`j']
        }
    }
    return matrix result = `bs'
    return matrix summary = `summary'
end

**calculate performance using the currently fitted multinomial model**
program define _bsmlogit_perf, rclass
    version 16
    syntax varname(numeric), GROUPS(numlist) BASE(real) METHOD(string) CUT(real) PREV(name) [PDI]
    local depvar `varlist'
    tempvar pred best pdi_group
    tempname perf
    local n = _N
    local probabilities
    local j 0
    quietly generate double `pred' = .
    quietly generate double `best' = .
    if inlist("`method'","probcut","xb") {
        quietly replace `pred' = `base'
        quietly replace `best' = `cut'
    }
    foreach g of local groups {
        local ++j
        tempvar prob score
        quietly predict double `prob', outcome(`g') pr
        quietly count if missing(`prob')
        if r(N) != 0 exit 498
        local probabilities `probabilities' `prob'
        **use maximum probability of each individual to determine the predicted group**
        if "`method'" == "probmax" quietly generate double `score' = `prob'
        **use probability at the user-defined cut-off point**
        if "`method'" == "probcut" {
            if `g' == `base' continue
            quietly generate double `score' = `prob'
        }
        **use linear combination at the user-defined cut-off point**
        if "`method'" == "xb" {
            if `g' == `base' continue
            quietly predict double `score', xb outcome(`g')
        }
        **use maximum probability-prevalence ratio**
        if "`method'" == "ratio" quietly generate double `score' = `prob'/`prev'[1,`j']
        quietly count if missing(`score')
        if r(N) != 0 exit 498
        **ties between eligible categories favor the highest numeric code**
        quietly replace `pred' = `g' if missing(`best') | `score'>`best' | (`score'==`best' & (!inlist("`method'","probcut","xb") | `best'>`cut'))
        quietly replace `best' = `score' if missing(`best') | `score'>`best'
    }
    **diagonal accuracy and binomial standard error**
    quietly count if missing(`pred')
    if r(N) != 0 exit 498
    quietly count if `pred' == `depvar'
    local da = r(N)/`n'
    matrix `perf' = (`da', sqrt(`da'*(1-`da')/`n'), ., .)
    **Polytomous Discrimination Index (Dover et al. 2021)**
    if "`pdi'" != "" {
        quietly egen long `pdi_group' = group(`depvar')
        quietly pdi `pdi_group' `probabilities'
        local p = r(pdi)
        if missing(`p') | !inrange(`p',0,1) exit 498
        matrix `perf'[1,3] = `p'
        matrix `perf'[1,4] = sqrt(`p'*(1-`p')/`n')
    }
    return matrix perf = `perf'
end
