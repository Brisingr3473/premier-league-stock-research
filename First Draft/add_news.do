clear all
set more off

use "manu_final_daily.dta", clear

bro

foreach var in news mgmt_cs trans earn div_stsp {
    gen `var' = 0
}

foreach d in td(19feb2025) td(26nov2024) td(11sep2024) td(10jul2024) td(12mar2024) td(17jan2024) td(26oct2023) td(27jun2023) td(30mar2023) td(08dec2022) td(22sep2022) td(26may2022) td(01mar2022) td(17nov2021) td(17sep2021) td(17jun2021) td(21oct2020) td(21may2020) td(25feb2020) td(18nov2019) td(24sep2019) td(16may2019) td(14feb2019) td(15nov2018) td(25sep2018) td(17may2018) td(08feb2018) td(16nov2017) td(21sep2017) td(16may2017) td(09feb2017) td(17nov2016) td(13may2016) td(11feb2016) td(12nov2015) td(17sep2015) td(14may2015) td(12feb2015) td(18nov2014) td(10sep2014) td(15may2014) td(14nov2013) td(18sep2013) td(02may2013) td(14feb2013) td(14nov2012) td(18sep2012) {
    replace earn = 1 if trade_date == `d'
}

foreach d in td(01nov2024) td(30apr2024) td(19apr2024) td(21feb2024) td(15nov2023) td(22dec2022) td(04apr2022) td(06jan2022) td(20dec2021) td(15oct2021) td(20apr2021) td(10mar2021) td(16may2019) td(14dec2017) td(21feb2017)  td(26oct2015) td(07jan2015) td(19may2014) td(04apr2014) td(20feb2013) {
    replace mgmt_cs = 1 if trade_date == `d'
}

foreach d in td(20feb2024) td(17nov2023) td(20oct2023) td(05oct2023) td(02oct2023) td(26sep2023) td(06sep2023) td(15jun2023) td(07jun2023) td(17may2023) td(16may2023) td(12apr2023) td(11apr2023) td(22mar2023) td(16mar2023) td(18jan2023) td(10jan2023) td(12dec2022) td(25nov2022) td(12oct2022) td(19aug2022) td(18aug2022) td(17aug2022) td(03may2021) td(19mar2021) td(15oct2018) td(10mar2014) td(26aug2013) td(29jan2013) td(22jan2013) {
    replace trans = 1 if trade_date == `d'
}

foreach d in td(03may2022) td(17nov2021) td(17jun2021) td(12nov2020) td(25feb2020) td(18nov2019) td(16nov2018) td(08feb2018) td(20nov2017) td(07feb2017) td(10may2016) td(09feb2016) td(10nov2015) td(16sep2015) {
    replace div_stsp = 1 if trade_date == `d'
}

replace news = 1 if mgmt_cs | trans | earn | div_stsp

save manu_final_daily_news.dta, replace
