* ======================================================================
* 04_figure_style.do —— 统一图形风格
* 用途：论文所有图共用一套配色/字号/导出规范，改一处全改。
* 用法：在每个出图 do 文件开头 do "04_figure_style.do"，然后用
*   $fig_* 全局宏与 fig_export 程序导出。事件研究图模板在第 3 节。
* 状态：语法自查版（本机无 Stata，未实跑）
* ======================================================================

* --- 1. 全局风格宏 -----------------------------------------------------
global fig_font   "Times New Roman"     // 期刊常用衬线；中文图改 "SimSun"
global fig_c1     "navy"                // 主色（处理组/主系数）
global fig_c2     "cranberry"           // 对照色
global fig_c3     "gs8"                 // 辅助灰（置信区间/参考线）
global fig_bg     "white"
global fig_tsize  "medium"              // 标题
global fig_asize  "medsmall"            // 轴标题
global fig_lsize  "small"               // 刻度标签

graph set window fontface "$fig_font"
set scheme s2color

* --- 2. 导出程序：PDF（投稿）+ PNG 300dpi（贴 Word/PPT）双出 ----------
capture program drop fig_export
program define fig_export
    args name
    graph export "`name'.pdf", replace
    graph export "`name'.png", replace width(2400) height(1800)
    display "exported: `name'.pdf / `name'.png"
end

* --- 3. 事件研究图模板（coefplot 结果套这个壳） ------------------------
* 前提：已用 01_event_study_modern.do 存好 estimates（twfe/sa/cs）
* 基期 -1 处虚线 + 0 线 + 置信区间帽，期刊标准三件套。
*
* coefplot twfe, keep(*.et_shift) vertical ///
*     ciopts(recast(rcap) lcolor($fig_c3)) ///
*     mcolor($fig_c1) lcolor($fig_c1) ///
*     yline(0, lcolor($fig_c3) lpattern(solid)) ///
*     xline(6, lcolor($fig_c3) lpattern(dash)) ///   // 基期位置按窗口改
*     title("Event study estimates", size($fig_tsize)) ///
*     xtitle("Years relative to 2020", size($fig_asize)) ///
*     ytitle("Coefficient", size($fig_asize)) ///
*     xlabel(, labsize($fig_lsize)) ylabel(, labsize($fig_lsize)) ///
*     graphregion(color($fig_bg)) plotregion(color($fig_bg)) ///
*     legend(off)
* fig_export "fig_event_study"

* --- 4. 趋势图模板（处理组 vs 对照组均值走势，平行趋势直观版） --------
* collapse (mean) y, by(treat year) 后：
*
* twoway (line y year if treat==1, lcolor($fig_c1) lwidth(medthick)) ///
*        (line y year if treat==0, lcolor($fig_c2) lwidth(medthick) ///
*            lpattern(dash)), ///
*     xline(2020, lcolor($fig_c3) lpattern(dash)) ///
*     legend(order(1 "With mechanism" 2 "Without mechanism") ///
*         position(6) rows(1) region(lstyle(none))) ///
*     title("Outcome trends by group", size($fig_tsize)) ///
*     xtitle("Year", size($fig_asize)) ytitle("Mean outcome", size($fig_asize)) ///
*     graphregion(color($fig_bg)) plotregion(color($fig_bg))
* fig_export "fig_trends"

* --- 规范备忘 -----------------------------------------------------------
* 1. 一图一信息：标题写结论式短语或中性描述，全文统一。
* 2. 颜色只用 $fig_c1/c2/c3 三色；黑白打印靠线型（实线/虚线）区分。
* 3. 字号底线：刻度标签 small 起，缩到半栏宽仍可读。
* 4. 导出后打开 PDF 看一眼：字体嵌入、线条不糊、图例不挡数据。
