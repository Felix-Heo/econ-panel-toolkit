* ======================================================================
* 02_table_export.do —— esttab 出版级三线表
* 用途：主回归 + 稳健性并排一张表，直接出 LaTeX（booktabs 三线表）
*   与 RTF（贴 Word）两版；星号、聚类标准误、样本量、R²、固定效应行齐全
* 依赖包：ssc install estout, replace
* 用法：先跑你的回归，用 eststo 存下每一列（见第 1 节示例），再跑第 2 节
* 状态：语法自查版（本机无 Stata，未实跑）
* ======================================================================

clear all
set more off

* --- 0. 填这 4 处 ------------------------------------------------------
local id "country"
local t  "year"
local y  "y"
local x  ""              // 控制变量；主回归与稳健性列可不同，见下

* use "panel_clean.dta", clear
xtset `id' `t'

* ======================================================================
* 1. 逐列回归并 eststo 存下（按你的论文改列数与设定）
* 约定：列(1) 基准 DID；列(2) 加控制；列(3) 剔除 2020 部分处理年；
*       列(4) 对照组换成含晚采用者（敏感性）；列(5) DDD（占位）
* ======================================================================
eststo clear

* (1) 基准：处理组 vs 从未采用者，post>=2020
eststo m1: reghdfe `y' did, absorb(`id' `t') vce(cluster `id') ///
    if treat == 1 | never_adopter == 1

* (2) 加控制变量
eststo m2: reghdfe `y' did `x', absorb(`id' `t') vce(cluster `id') ///
    if treat == 1 | never_adopter == 1

* (3) 稳健性：剔除 2020 年（部分处理年）
eststo m3: reghdfe `y' did `x', absorb(`id' `t') vce(cluster `id') ///
    if (treat == 1 | never_adopter == 1) & `t' != 2020

* (4) 稳健性：全样本（含晚采用者）
eststo m4: reghdfe `y' did `x', absorb(`id' `t') vce(cluster `id')

* (5) DDD 占位：国家×行业×年时打开，did3 = treat×post×sensitive
* eststo m5: reghdfe `y' did3 did_sens, absorb(`id' `t') vce(cluster `id')

* 给每列打固定效应标记（表格底部 Yes/No 行）
foreach m in m1 m2 m3 m4 {
    estadd local fe_country "Yes" : `m'
    estadd local fe_year    "Yes" : `m'
    estadd local cluster    "Country" : `m'
}

* ======================================================================
* 2. 出表：LaTeX 三线表（booktabs）
* ======================================================================
esttab m1 m2 m3 m4 using "tab_main.tex", replace ///
    booktabs nonumber nomtitle ///
    mtitles("(1)" "(2)" "(3)" "(4)") ///
    keep(did) ///
    coef(did "Treat × Post") ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    se b(%9.3f) se(%9.3f) ///
    stats(fe_country fe_year cluster N r2, ///
        labels("Country FE" "Year FE" "Cluster" "Observations" "R-squared") ///
        fmt(%s %s %s %9.0fc %9.3f)) ///
    addnotes("Standard errors clustered at the country level in parentheses." ///
             "Column (3) drops 2020 (partial treatment year)." ///
             "Column (4) includes late adopters in the control group.")

* 同一张表的 RTF 版（贴 Word / 交导师看）
esttab m1 m2 m3 m4 using "tab_main.rtf", replace ///
    nonumber nomtitle ///
    mtitles("(1)" "(2)" "(3)" "(4)") ///
    keep(did) ///
    coef(did "Treat × Post") ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    se b(%9.3f) se(%9.3f) ///
    stats(fe_country fe_year cluster N r2, ///
        labels("Country FE" "Year FE" "Cluster" "Observations" "R-squared") ///
        fmt(%s %s %s %9.0fc %9.3f)) ///
    addnotes("Standard errors clustered at the country level in parentheses.")

* ======================================================================
* 3. 变量全表版（附录用：不 keep，全部系数都出）
* ======================================================================
* esttab m1 m2 m3 m4 using "tab_appendix.tex", replace booktabs ///
*     star(* 0.10 ** 0.05 *** 0.01) se b(%9.3f) se(%9.3f) ///
*     stats(N r2, labels("Observations" "R-squared") fmt(%9.0fc %9.3f))

* --- 常见坑 -----------------------------------------------------------
* 1. r2 在 reghdfe 下是 within R² 还是 overall 由 esttab 取 e(r2)；
*    若显示缺失，改 stats(... r2_within ...) 并核对标签。
* 2. 中文变量标签进 LaTeX 会乱码：出表前确认 label var 为英文，
*    或用 coef() 逐个改名（本文件 did 已改）。
* 3. 星号阈值与期刊要求一致（默认 *0.10 **0.05 ***0.01）。
* 4. 系数小数位：金额类变量量级大时 b(%9.4f) 或先标准化 y。
