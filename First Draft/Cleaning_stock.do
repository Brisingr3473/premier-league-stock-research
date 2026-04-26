clear all
set more off

import delimited "Manchester United Stock Price History.csv", clear
browse

rename vol volume
rename change change_pct

gen date2 = date(date, "MDY")
format date2 %td
drop date
rename date2 date

gen volume_num = volume
replace volume_num = subinstr(volume_num, "M", "", .)
replace volume_num = subinstr(volume_num, "K", "", .)
destring volume_num, replace

gen volume_clean = volume_num
replace volume_clean = volume_num * 1000000 if strpos(volume, "M")
replace volume_clean = volume_num * 1000    if strpos(volume, "K")

drop volume volume_num
rename volume_clean volume

destring price open high low, replace ignore(",")

sort date

gen ret = ln(price) - ln(price[_n-1])
gen ret_simple = (price / price[_n-1]) - 1
gen hl_range = ln(high/low)
gen park_vol = (ln(high/low)^2)/(4*ln(2))
gen ln_volume = ln(volume)

drop if missing(ret)

rename date trade_date

save "manu_stock_clean.dta", replace

merge 1:1 trade_date using "manu_match_research_file.dta"

gen match_day = (_merge == 3)
drop if _merge == 2
drop _merge

save "manu_final_daily.dta", replace
