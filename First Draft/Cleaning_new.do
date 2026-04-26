clear all
set more off

import delimited "Matches.csv", clear

keep if hometeam == "Man United" | awayteam == "Man United"

gen opp_team = cond(hometeam == "Man United", awayteam, hometeam)
gen home = hometeam == "Man United"

gen match_date = date(matchdate, "YMD")
format match_date %td
drop matchdate

gen match_dow = dow(match_date)

gen trade_date = match_date
replace trade_date = match_date + 2 if match_dow == 6
replace trade_date = match_date + 1 if match_dow == 0
replace trade_date = match_date + 1 if inrange(match_dow,1,4)
replace trade_date = match_date + 3 if match_dow == 5
format trade_date %td

gen trade_dow = dow(trade_date)

egen match_id = group(match_date home opp_team)

keep if match_id > 181

drop c_phb c_htb c_lta c_lth c_vad c_vhd htresult htaway hthome matchtime

save "manu_matches_premerge.dta", replace

use "epl_panel_2000_2025.dta", clear

rename team hometeam
rename opp_team awayteam
rename matchdate match_date

save "xg_and_extra_clean.dta", replace

use "manu_matches_premerge.dta", clear
merge 1:1 match_date hometeam awayteam using "xg_and_extra_clean.dta"
tab _merge

keep if _merge == 3
drop _merge

* Goals
gen goals_for     = cond(home == 1, fthome, ftaway)
gen goals_against = cond(home == 1, ftaway, fthome)

* Result
gen result = .
replace result = 1   if goals_for > goals_against
replace result = 0.5 if goals_for == goals_against
replace result = 0   if goals_for < goals_against

* Odds
gen odd_win  = cond(home == 1, oddhome, oddaway)
gen odd_draw = odddraw
gen odd_loss = cond(home == 1, oddaway, oddhome)

gen max_win  = cond(home == 1, maxhome, maxaway)
gen max_draw = maxdraw
gen max_loss = cond(home == 1, maxaway, maxhome)

* Elo
gen elo_for     = cond(home == 1, homeelo, awayelo)
gen elo_against = cond(home == 1, awayelo, homeelo)
gen elo_diff    = elo_for - elo_against

* Form
gen form5_for     = cond(home == 1, form5home, form5away)
gen form5_against = cond(home == 1, form5away, form5home)
gen form5_diff    = form5_for - form5_against

* Shots
gen shots_for     = cond(home == 1, homeshots, awayshots)
gen shots_against = cond(home == 1, awayshots, homeshots)
gen sot_for       = cond(home == 1, hometarget, awaytarget)
gen sot_against   = cond(home == 1, awaytarget, hometarget)

* xG
gen xg_for     = cond(home == 1, xGH, xGA)
gen xg_against = cond(home == 1, xGA, xGH)
gen xg_diff    = xg_for - xg_against

* Surprise
gen p_win_raw  = 1/odd_win
gen p_draw_raw = 1/odd_draw
gen p_loss_raw = 1/odd_loss
gen p_sum = p_win_raw + p_draw_raw + p_loss_raw
gen p_win  = p_win_raw/p_sum
gen p_draw = p_draw_raw/p_sum
gen p_loss = p_loss_raw/p_sum

gen expected_points = 3*p_win + p_draw

gen actual_points = .
replace actual_points = 3 if goals_for > goals_against
replace actual_points = 1 if goals_for == goals_against
replace actual_points = 0 if goals_for < goals_against

gen surprise = actual_points - expected_points

rename over25 over25_odds
rename under25 under25_odds

drop hometeam awayteam
drop fthome ftaway ftresult
capture drop hthome htaway htresult
drop homeelo awayelo
drop form3home form3away form5home form5away
drop homeshots awayshots hometarget awaytarget
drop homefouls awayfouls homecorners awaycorners
drop homeyellow awayyellow homered awayred
drop oddhome oddaway odddraw
drop maxhome maxaway maxdraw
capture drop c_phb c_htb c_lta c_lth c_vad c_vhd

keep match_id match_date trade_date match_dow trade_dow home opp_team ///
     goals_for goals_against gd result ///
     xg_for xg_against xg_diff ///
     odd_win odd_draw odd_loss max_win max_draw max_loss ///
     elo_for elo_against elo_diff ///
     form5_for form5_against form5_diff ///
     shots_for shots_against sot_for sot_against ///
     expected_points actual_points surprise
	 
gen year  = year(match_date)
gen month = month(match_date)

gen season_start = year
replace season_start = year - 1 if month <= 6

gen season_end = season_start + 1

gen season = string(season_start) + "/" + substr(string(season_end), 3, 2)

egen season_id = group(season)

sort match_date

collapse (sum) surprise actual_points expected_points ///
         (sum) goals_for goals_against gd ///
         (mean) xg_for xg_against xg_diff ///
         (mean) elo_diff form5_diff ///
         (sum) shots_for shots_against sot_for sot_against ///
         (count) n_matches=match_id, by(trade_date)
		 
save "manu_match_research_file.dta", replace
