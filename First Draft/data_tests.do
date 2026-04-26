****************************************************
* DATA_TESTS.DO
* Exploratory diagnostics, sanity checks, and
* descriptive work used to understand the dataset.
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

capture drop t
gen t = _n
tsset t

capture drop ret_lag
gen ret_lag = L.ret

capture drop post2017
gen post2017 = trade_date >= td(01jan2017)

capture drop postcovid
gen postcovid = trade_date >= td(01mar2020)

capture drop perf_gap
gen perf_gap = gd - xg_diff

****************************************************
* 2. SAMPLE COMPOSITION
****************************************************
display "===== SAMPLE COUNTS ====="
count
count if match_day==1
count if match_day==0
count if match_day==1 & post2017==1
count if match_day==1 & !missing(xg_diff)
count if news==1
count if match_day==1 & news==1

tab match_day
tab news
tab match_day news

****************************************************
* 3. TIME COVERAGE
****************************************************
display "===== DATE COVERAGE ====="
summ trade_date
format trade_date %td
list trade_date if _n<=10

****************************************************
* 4. MISSING DATA
****************************************************
display "===== MISSINGNESS ====="
misstable summarize ret ret_lag xg_diff gd perf_gap surprise ln_volume news

****************************************************
* 5. DESCRIPTIVE STATISTICS
****************************************************
display "===== FULL SAMPLE DESCRIPTIVES ====="
summ ret ret_simple ln_volume park_vol, detail

display "===== MATCH SAMPLE DESCRIPTIVES ====="
summ ret ret_simple xg_diff gd perf_gap surprise ln_volume ///
    if match_day==1, detail

display "===== MATCH SAMPLE DESCRIPTIVES 2017+ ====="
summ ret xg_diff gd perf_gap surprise ln_volume ///
    if match_day==1 & post2017==1, detail

****************************************************
* 6. DISTRIBUTION PLOTS
****************************************************
hist ret, normal
hist ret if match_day==1, normal
hist xg_diff if match_day==1 & post2017==1, normal
hist perf_gap if match_day==1 & post2017==1, normal
hist surprise if match_day==1 & post2017==1, normal

graph box ret if match_day==1
graph box xg_diff if match_day==1 & post2017==1
graph box perf_gap if match_day==1 & post2017==1

****************************************************
* 7. TIME-SERIES PROPERTIES
****************************************************
display "===== ADF TEST ====="
dfuller ret, lags(5)

display "===== AUTOCORRELATION ====="
corrgram ret

****************************************************
* 8. CORRELATIONS
****************************************************
display "===== CORRELATIONS: MATCH SAMPLE ====="
corr ret xg_diff gd perf_gap surprise ret_lag ln_volume if match_day==1

display "===== CORRELATIONS: MATCH SAMPLE 2017+ ====="
corr ret xg_diff gd perf_gap surprise ret_lag ln_volume ///
    if match_day==1 & post2017==1

****************************************************
* 9. RAW SCATTERPLOTS
****************************************************
twoway ///
(scatter ret xg_diff if match_day==1 & post2017==1, msize(vsmall)) ///
(lfit ret xg_diff if match_day==1 & post2017==1), ///
title("Next-Day Returns and Expected Goal Difference") ///
xtitle("Expected Goal Difference") ///
ytitle("Daily Return")

twoway ///
(scatter ret gd if match_day==1 & post2017==1, msize(vsmall)) ///
(lfit ret gd if match_day==1 & post2017==1), ///
title("Next-Day Returns and Goal Difference") ///
xtitle("Goal Difference") ///
ytitle("Daily Return")

twoway ///
(scatter ret surprise if match_day==1 & post2017==1, msize(vsmall)) ///
(lfit ret surprise if match_day==1 & post2017==1), ///
title("Next-Day Returns and Match Surprise") ///
xtitle("Surprise") ///
ytitle("Daily Return")

twoway ///
(scatter ret perf_gap if match_day==1 & post2017==1, msize(vsmall)) ///
(lfit ret perf_gap if match_day==1 & post2017==1), ///
title("Next-Day Returns and Scoreline Residual") ///
xtitle("Scoreline Residual") ///
ytitle("Daily Return")

****************************************************
* 10. MEAN COMPARISON TESTS
****************************************************
display "===== T-TESTS ====="
ttest ret, by(match_day)
ttest ret, by(news)
ttest park_vol, by(match_day)
ttest park_vol, by(news)

****************************************************
* 11. OUTLIER CHECKS
****************************************************
capture drop abs_ret
gen abs_ret = abs(ret)
gsort -abs_ret
list trade_date ret abs_ret match_day news xg_diff gd surprise perf_gap in 1/25

****************************************************
* 12. REGIME CHECKS
****************************************************
display "===== PRE / POST COVID RETURN PROPERTIES ====="
summ ret if postcovid==0
summ ret if postcovid==1

display "===== PRE / POST COVID MATCH SAMPLE ====="
summ ret xg_diff perf_gap if match_day==1 & post2017==1 & postcovid==0
summ ret xg_diff perf_gap if match_day==1 & post2017==1 & postcovid==1

****************************************************
* 13. SIMPLE EXPLORATORY REGRESSIONS
* These are for intuition, not necessarily final tables.
****************************************************
display "===== SIMPLE EXPLORATORY REGRESSIONS ====="

reg ret match_day, robust
reg ret news, robust

reg ret xg_diff if match_day==1 & post2017==1, robust
reg ret gd if match_day==1 & post2017==1, robust
reg ret surprise if match_day==1 & post2017==1, robust
reg ret perf_gap if match_day==1 & post2017==1, robust

reg ret xg_diff ret_lag ln_volume if match_day==1 & post2017==1, robust
reg ret xg_diff perf_gap ret_lag ln_volume if match_day==1 & post2017==1, robust

****************************************************
* 14. EXTRA EXPLORATION: HOME/AWAY, RESULT TYPE
****************************************************
capture drop win draw loss
gen win  = (gd>0) if match_day==1
gen draw = (gd==0) if match_day==1
gen loss = (gd<0) if match_day==1

tab win if match_day==1
tab draw if match_day==1
tab loss if match_day==1

capture confirm variable home
if _rc==0 {
    reg ret xg_diff perf_gap ret_lag ln_volume ///
        if match_day==1 & post2017==1 & home==1, robust

    reg ret xg_diff perf_gap ret_lag ln_volume ///
        if match_day==1 & post2017==1 & home==0, robust
}

****************************************************
* 15. PLACEBO / ANTICIPATION EXPLORATION
****************************************************
sort t
tsset t

capture drop placebo_match
gen placebo_match = F.match_day
reg ret placebo_match ret_lag ln_volume, robust

capture drop ret_f1
gen ret_f1 = F.ret
reg ret_f1 xg_diff perf_gap ret_lag ln_volume ///
    if match_day==1 & post2017==1, robust

****************************************************
* 16. SUMMARY NOTES
****************************************************
display "===== MAIN TAKEAWAYS FROM DATA_TESTS.DO ====="
display "1. Returns are stationary."
display "2. Generic match days do not move returns much on average."
display "3. Corporate news matters more than generic football days."
display "4. xG has the strongest raw relationship with next-day returns."
display "5. Scoreline residual appears much weaker than xG."
display "6. Biggest return outliers mostly occur on non-match days."

display "===== DATA_TESTS.DO COMPLETE ====="
