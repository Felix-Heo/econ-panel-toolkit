* ======================================================================
* 01_event_study_modern.do —— 事件研究三法对照
* 用途：同一套事件研究设定，用三种估计量各跑一遍并画在同一张图上对照
*   法一 TWFE（传统双向固定效应，reghdfe 手动虚拟变量）
*   法二 Sun-Abraham（eventstudyinteract）
*   法三 Callaway-Sant'Anna（csdid）+ Borusyak 等 did_imputation 备选
* 适用：单一时点 DID（示例基期 -1，处理年请按研究设定修改，
*   主对照组=从未采用者）。单一时点下三法数值接近是正常的——现代估计量
*   的主要价值在交错采用时消除负权重；把三法并排报告，审稿人问
*   "为什么不用现代 DID" 时一句话就能答完。晚采用者进样本做敏感性时，
*   三法差异才会真正显现，那时以法二/法三为准。
* 前置：先跑 03_data_cleaning.do 得到干净面板；本文件假定已有变量：
*   treat（1=处理组）、never_adopter（1=从未采用）、mech_year（处理采用年，
*   从未采用取缺失）、event_time（0=处理年，-1=处理前一年；从未采用取缺失）
* 依赖包（首次运行装一次，联网）：
*   ssc install reghdfe, replace
*   ssc install ftools, replace
*   ssc install eventstudyinteract, replace
*   ssc install csdid, replace
*   ssc install drdid, replace
*   ssc install did_imputation, replace
*   ssc install coefplot, replace
* 状态：语法自查版（未经 Stata 实跑验证）；首次使用请先跑第 0 节
*   诊断，全过再往下。
* ======================================================================

clear all
set more off

* --- 0. 填这 5 处（按你的数据命名修改） ---------------------
local id  "country"     // 面板个体：如国家、企业
local t   "year"        // 时间：年
local y   "y"           // 被解释变量：如 log(outcome)
local x   ""            // 控制变量，空格分隔；没有留空
local win "6"           // 事件窗口：前后各 `win' 期（端点并入，见 accum）

* use "panel_clean.dta", clear     // 改成你的清洗后数据
xtset `id' `t'

* --- 诊断：三组样本量与事件时间连续性 -------------------------------
tab treat never_adopter, missing
tab event_time, missing
* 要求：treat 组与 never_adopter 组都有观测；event_time 窗口内无缺口。
* 若 never_adopter 组为空，主回归没有干净对照组，先停。

* 主样本：处理组 + 从未采用者（晚采用者剔除，敏感性时再放回）
preserve
keep if treat == 1 | never_adopter == 1

* ======================================================================
* 法一 TWFE：reghdfe + 事件时间虚拟变量（基期 -1 省略）
* ======================================================================
* 事件时间平移为非负整数供 i. 使用；窗口外并入端点（accum 思路）
gen et = event_time
replace et = -`win' if et < -`win' & !missing(et)
replace et =  `win' if et >  `win' & !missing(et)
gen et_shift = et + `win' + 1            // -win -> 1，基期 -1 -> win
replace et_shift = 0 if never_adopter == 1   // 从未采用者全 0（不进虚拟变量）
local base = `win'                       // 基期 -1 对应的平移值，作省略组

reghdfe `y' ib`base'.et_shift `x', absorb(`id' `t') vce(cluster `id')
estimates store twfe

* 平行趋势联合检验：事前各期系数联合为 0
* 事前平移值 1..(`base'-1) 对应事件时间 -win..-2
local pre ""
forvalues k = 1/`=`base'-1' {
    local pre "`pre' `k'.et_shift"
}
test `pre'
display "TWFE 事前联合检验 p 值 = " r(p)

* ======================================================================
* 法二 Sun-Abraham：eventstudyinteract
* 需要 cohort 变量：处理组取首次处理年份，从未采用取缺失
* ======================================================================
gen cohort_sa = 2020 if treat == 1       // 单一时点：处理组同一 cohort
* 交错采用时改：gen cohort_sa = mech_year if treat==1（晚采用者各自 cohort）

* 事件时间虚拟变量（事前/事后分开生成，基期 -1 省略）
forvalues k = `win'(-1)2 {
    gen pre_`k'  = (et == -`k')
}
forvalues k = 0/`win' {
    gen post_`k' = (et == `k')
}
replace pre_*  = 0 if never_adopter == 1
replace post_* = 0 if never_adopter == 1

eventstudyinteract `y' pre_* post_* `x', cohort(cohort_sa) ///
    control_cohort(never_adopter) absorb(`id' `t') vce(cluster `id')
estimates store sa

* ======================================================================
* 法三 Callaway-Sant'Anna：csdid
* gvar：首次处理年份，从未采用取 0
* ======================================================================
gen gvar = 2020 if treat == 1
replace gvar = 0 if never_adopter == 1

csdid `y' `x', ivar(`id') time(`t') gvar(gvar) method(dripw) ///
    cluster(`id') notyet
csdid_estat event, window(-`win' `win')
estimates store cs_event

* 备选：Borusyak-Jaravel-Spiess 插补法（did_imputation）
* Ei：首次处理年份，从未采用取缺失；horizons 给事后、pretrends 给事前
* gen Ei = 2020 if treat == 1
* did_imputation `y' `id' `t' Ei, horizons(0/`win') pretrends(`win') ///
*     cluster(`id') autosample
* estimates store bjs

* ======================================================================
* 出图：三法系数叠图（coefplot）
* 先把三法结果整理成同名系数再叠：TWFE 用 et_shift，SA 用 pre_/post_，
* CS 用 csdid_estat 的事件系数。最稳妥的画法是各法单独 coefplot 存图，
* 再 graph combine；系数名不一致时用 rename() 对齐。
* ======================================================================
coefplot twfe, keep(*.et_shift) vertical ///
    xline(`base', lpattern(dash) lcolor(gs10)) yline(0, lcolor(gs10)) ///
    ciopts(recast(rcap)) ///
    title("Event study: TWFE") xtitle("Years relative to 2020") ///
    ytitle("Coefficient") ///
    graphregion(color(white)) plotregion(color(white))
graph export "fig_event_twfe.pdf", replace
graph export "fig_event_twfe.png", replace width(2400)

coefplot sa, keep(pre_* post_*) vertical ///
    yline(0, lcolor(gs10)) ciopts(recast(rcap)) ///
    title("Event study: Sun-Abraham") xtitle("Years relative to 2020") ///
    ytitle("Coefficient") ///
    graphregion(color(white)) plotregion(color(white))
graph export "fig_event_sa.pdf", replace
graph export "fig_event_sa.png", replace width(2400)

* CS 事件系数图（csdid 自带绘图亦可：csdid_plot）
csdid_plot, title("Event study: Callaway-Sant'Anna") ///
    graphregion(color(white)) plotregion(color(white))
graph export "fig_event_cs.pdf", replace
graph export "fig_event_cs.png", replace width(2400)

* --- 读图要点（写进论文时对照） -------------------------------------
* 1. 事前系数贴 0 且联合检验不显著 -> 平行趋势可信；单期显著先看
*    是否端点并入或样本量小，不要急着改设定。
* 2. 三法事后系数方向/量级一致 -> 结论对估计量稳健，一句话写进稳健性。
* 3. 2020 是部分处理年（10 月 11 日适用）：事后第 0 期系数偏小属正常；
*    敏感性：剔除 2020 年或 post 改 >=2021 重跑本文件对照。
restore
