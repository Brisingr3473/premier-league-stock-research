****************************************************
* FINAL_MODELS.DO
* Master replication file for:
* 1. Key diagnostics cited in paper
* 2. Benchmark regressions
* 3. Main static models
* 4. Local projections
* 5. Robustness checks
* 6. Additional validation tests
****************************************************

clear all
set more off

****************************************************
* 0. LOAD DATA
****************************************************
use "manu_final_daily_news.dta", clear

****************************************************
* 1. BASIC SETUP
****************************************************
format trade_date %td
sort trade_date

* Sequential trading-day index
capture drop t
gen t = _n
tsset t

* Lagged return
capture drop ret_lag
gen ret_lag = L.ret

* Sample indicators
capture drop post2017
gen post2017 = trade_date >= td(01jan2017)

capture drop postcovid
gen postcovid = trade_date >= td(01mar2020)

* Performance decomposition
capture drop perf_gap
gen perf_gap = gd - xg_diff
label var perf_gap "Scoreline Residual (gd - xG diff)"

****************************************************
* 2. KEY DIAGNOSTICS USED IN THE PAPER
****************************************************

display "===== SAMPLE COUNTS ====="
count
count if match_day==1
count if match_day==1 & post2017==1
count if match_day==1 & post2017==1 & !missing(xg_diff)
count if news==1
count if match_day==1 & news==1

display "===== DATE COVERAGE ====="
summ trade_date
format trade_date %td

display "===== STATIONARITY TEST ====="
dfuller ret, lags(5)

display "===== AUTOCORRELATION ====="
corrgram ret

display "===== T-TESTS ====="
ttest ret, by(match_day)
ttest ret, by(news)
ttest park_vol, by(match_day)
ttest park_vol, by(news)

display "===== CORRELATIONS: MATCH SAMPLE 2017+ ====="
corr ret xg_diff gd perf_gap surprise ret_lag ln_volume ///
    if match_day==1 & post2017==1

****************************************************
* 3. MODEL FAMILY 1: BENCHMARK MODELS
****************************************************
display "===== MODEL FAMILY 1: BENCHMARK ====="

eststo clear

* Match-day effect
eststo m1a: reg ret match_day, robust

* News-day effect
eststo m1b: reg ret news, robust

* Combined benchmark
eststo m1c: reg ret match_day news ret_lag ln_volume, robust

esttab m1a m1b m1c using "table_benchmark.tex", replace ///
    se star(* 0.10 ** 0.05 *** 0.01) ///
    b(%9.4f) se(%9.4f) ///
    mtitles("Match Day" "News Day" "Combined") ///
    title("Benchmark Return Regressions") ///
    booktabs compress ///
    stats(N r2, labels("Observations" "R-squared")) ///
    keep(match_day news ret_lag ln_volume)

****************************************************
* 4. MODEL FAMILY 2: MAIN STATIC MODELS
* Common xG sample = match-linked trading days, 2017+
****************************************************
display "===== MODEL FAMILY 2: STATIC MODELS ====="

* xG only
eststo m2a: reg ret xg_diff ///
    if match_day==1 & post2017==1, robust

* Preferred parsimonious model
eststo m2b: reg ret xg_diff ret_lag ln_volume ///
    if match_day==1 & post2017==1, robust

* Main decomposition model
eststo m2c: reg ret xg_diff perf_gap ret_lag ln_volume ///
    if match_day==1 & post2017==1, robust

* Horse race
eststo m2d: reg ret xg_diff gd surprise ret_lag ln_volume ///
    if match_day==1 & post2017==1, robust

* Horse race + news
eststo m2e: reg ret xg_diff gd surprise news ret_lag ln_volume ///
    if match_day==1 & post2017==1, robust

esttab m2a m2b m2c m2d m2e using "table_static_models.tex", replace ///
    se star(* 0.10 ** 0.05 *** 0.01) ///
    b(%9.4f) se(%9.4f) ///
    mtitles("xG Only" "Preferred" "Decomposition" "Horse Race" "Horse+News") ///
    title("Match-Day Return Regressions, 2017--2025") ///
    booktabs compress ///
    stats(N r2, labels("Observations" "R-squared")) ///
    keep(xg_diff perf_gap gd surprise news ret_lag ln_volume)

****************************************************
* 5. MODEL FAMILY 3: LOCAL PROJECTIONS
****************************************************
display "===== MODEL FAMILY 3: LOCAL PROJECTIONS ====="

local hmax = 5

forvalues h = 0/`hmax' {
    capture drop ret`h'
    gen ret`h' = F`h'.ret
}

*----------------------------------*
* LP A: xG shock
*----------------------------------*
capture drop Horizon Zero b u d
gen Horizon = _n-1 if _n<=`hmax'+1
gen Zero = 0 if _n<=`hmax'+1
gen b = .
gen u = .
gen d = .

forvalues h = 0/`hmax' {
    reg ret`h' xg_diff ret_lag ln_volume news ///
        if match_day==1 & post2017==1, robust

    replace b = _b[xg_diff] if _n==`h'+1
    replace u = _b[xg_diff] + 1.645*_se[xg_diff] if _n==`h'+1
    replace d = _b[xg_diff] - 1.645*_se[xg_diff] if _n==`h'+1
}

twoway ///
(rarea u d Horizon if Horizon<=`hmax', fcolor(gs13) lcolor(gs13)) ///
(line b Horizon if Horizon<=`hmax', lcolor(black) lwidth(medthick)) ///
(line Zero Horizon if Horizon<=`hmax', lpattern(dash)), ///
legend(off) ///
title("LP Response to xG Shock") ///
xtitle("Trading Days After Match") ///
ytitle("Coefficient")

graph export "lp_xg_irf.pdf", replace

*----------------------------------*
* LP B: scoreline residual shock
*----------------------------------*
capture drop b2 u2 d2
gen b2 = .
gen u2 = .
gen d2 = .

forvalues h = 0/`hmax' {
    reg ret`h' perf_gap ret_lag ln_volume news ///
        if match_day==1 & post2017==1, robust

    replace b2 = _b[perf_gap] if _n==`h'+1
    replace u2 = _b[perf_gap] + 1.645*_se[perf_gap] if _n==`h'+1
    replace d2 = _b[perf_gap] - 1.645*_se[perf_gap] if _n==`h'+1
}

twoway ///
(rarea u2 d2 Horizon if Horizon<=`hmax', fcolor(gs13) lcolor(gs13)) ///
(line b2 Horizon if Horizon<=`hmax', lcolor(black) lwidth(medthick)) ///
(line Zero Horizon if Horizon<=`hmax', lpattern(dash)), ///
legend(off) ///
title("LP Response to Scoreline Residual Shock") ///
xtitle("Trading Days After Match") ///
ytitle("Coefficient")

graph export "lp_perfgap_irf.pdf", replace

****************************************************
* 6. MODEL FAMILY 4: ROBUSTNESS CHECKS
****************************************************
display "===== MODEL FAMILY 4: ROBUSTNESS ====="

* Exclude overlap with news days
eststo m4a: reg ret xg_diff perf_gap ret_lag ln_volume ///
    if match_day==1 & post2017==1 & news==0, robust

* Winsorized returns
preserve
summ ret if match_day==1 & post2017==1, detail
scalar p1 = r(p1)
scalar p99 = r(p99)

capture drop ret_w
gen ret_w = ret
replace ret_w = p1 if ret_w < p1 & match_day==1 & post2017==1
replace ret_w = p99 if ret_w > p99 & match_day==1 & post2017==1

eststo m4b: reg ret_w xg_diff perf_gap ret_lag ln_volume ///
    if match_day==1 & post2017==1, robust
restore

* Exclude COVID
eststo m4c: reg ret xg_diff perf_gap ret_lag ln_volume ///
    if match_day==1 & post2017==1 ///
    & (trade_date < td(01mar2020) | trade_date > td(31dec2020)), robust

* Pre/post COVID split
eststo m4d_pre: reg ret xg_diff perf_gap ret_lag ln_volume ///
    if match_day==1 & post2017==1 & postcovid==0, robust

eststo m4d_post: reg ret xg_diff perf_gap ret_lag ln_volume ///
    if match_day==1 & post2017==1 & postcovid==1, robust

esttab m4a m4b m4c using "table_robustness_main.tex", replace ///
    se star(* 0.10 ** 0.05 *** 0.01) ///
    b(%9.4f) se(%9.4f) ///
    mtitles("No News" "Winsorized" "Exclude COVID") ///
    title("Robustness Checks") ///
    booktabs compress ///
    stats(N r2, labels("Observations" "R-squared")) ///
    keep(xg_diff perf_gap ret_lag ln_volume)

esttab m4d_pre m4d_post using "table_regimes.tex", replace ///
    se star(* 0.10 ** 0.05 *** 0.01) ///
    b(%9.4f) se(%9.4f) ///
    mtitles("Pre-COVID" "Post-COVID") ///
    title("Regime Split: Pre- and Post-COVID") ///
    booktabs compress ///
    stats(N r2, labels("Observations" "R-squared")) ///
    keep(xg_diff perf_gap ret_lag ln_volume)

****************************************************
* 7. ADDITIONAL VALIDATION TESTS
****************************************************
display "===== ADDITIONAL VALIDATION TESTS ====="

*----------------------------------*
* A. Newey-West HAC standard errors
* Why:
* Check whether main result survives allowing for
* mild autocorrelation / heteroskedasticity.
*----------------------------------*
newey ret xg_diff perf_gap ret_lag ln_volume ///
    if match_day==1 & post2017==1, lag(3)

*----------------------------------*
* B. Placebo test
* Why:
* Fake treatment using future match-day indicator.
* If significant, timing story is suspicious.
*----------------------------------*
capture drop placebo_match
gen placebo_match = F.match_day
reg ret placebo_match ret_lag ln_volume, robust

*----------------------------------*
* C. Leakage / anticipation test
* Why:
* Test whether xG information appears to predict
* the next day's next-day return instead of current
* next-day return, which would suggest leakage/drift.
*----------------------------------*
capture drop ret_f1
gen ret_f1 = F.ret
reg ret_f1 xg_diff perf_gap ret_lag ln_volume ///
    if match_day==1 & post2017==1, robust

*----------------------------------*
* D. Granger-style direction test
* Why:
* Check whether stock returns predict xG or whether
* xG predicts returns in a VAR sense.
* Granger causality is predictive, not structural.
*----------------------------------*
preserve
keep if post2017==1 & !missing(xg_diff)
tsset t
var ret xg_diff, lags(1/2)
vargranger
restore

****************************************************
* 8. OPTIONAL APPENDIX FIGURES
****************************************************
display "===== OPTIONAL APPENDIX FIGURES ====="

twoway ///
(scatter ret xg_diff if match_day==1 & post2017==1, msize(vsmall)) ///
(lfit ret xg_diff if match_day==1 & post2017==1), ///
title("Next-Day Returns and Expected Goal Difference") ///
xtitle("Expected Goal Difference") ///
ytitle("Daily Return")
graph export "scatter_ret_xg.pdf", replace

twoway ///
(scatter ret gd if match_day==1 & post2017==1, msize(vsmall)) ///
(lfit ret gd if match_day==1 & post2017==1), ///
title("Next-Day Returns and Goal Difference") ///
xtitle("Goal Difference") ///
ytitle("Daily Return")
graph export "scatter_ret_gd.pdf", replace

twoway ///
(scatter ret surprise if match_day==1 & post2017==1, msize(vsmall)) ///
(lfit ret surprise if match_day==1 & post2017==1), ///
title("Next-Day Returns and Match Surprise") ///
xtitle("Surprise") ///
ytitle("Daily Return")
graph export "scatter_ret_surprise.pdf", replace

display "===== FINAL_MODELS.DO COMPLETE ====="
