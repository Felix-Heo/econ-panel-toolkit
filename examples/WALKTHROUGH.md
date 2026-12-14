# Worked example: from raw panel to event-study figure

This walkthrough runs the toolkit end to end on the synthetic demo data in
this folder. Every number below is the actual output of the commands shown
(reproduced by CI on every push), so you can diff your run against it.

The demo panel is deliberately imperfect: 27 units x 2010-2025 with one
duplicated key, one time gap, and scattered missing values injected. That
is the point — step 1 should catch all three before any regression runs.

## Step 1 — Check the panel before touching it

```bash
python3 panel_check.py examples/demo_panel.csv --id country --time year
```

Terminal summary (actual output):

```text
观测数 432 | 单位数 27 | 时期 2010–2025（16 期）
(id,time) 重复行：2
平衡面板：否 | 单例单位：0
时间缺口：1 处
缺失比例最高的变量：
  mech_year: 47.92%
  y: 0.23%
  gdp_growth: 0.23%
```

The Markdown report (`panel_report.md`, see `demo_panel_report.md` for the
committed copy) pinpoints the defects:

| Finding | Detail |
|---|---|
| Duplicate key | `DE` 2018 appears twice |
| Time gap | `LU` jumps 2012 -> 2014 (2013 missing) |
| Balance | 26 units have 16 periods, 1 unit has 15 |
| Missingness | `mech_year` 47.92% missing (never-treated units have no mechanism year — structural, not a data error); `y` and `gdp_growth` 0.23% each |

How to read this before estimating anything:

- **Duplicate key first.** A duplicated (id, time) silently double-counts
  one unit-period in every regression. Check whether the two rows are
  identical (drop one) or conflicting (go back to the source).
- **The gap matters for event time.** `LU` missing 2013 means its event
  window has a hole; event-study dummies built on calendar time would
  misalign. Decide explicitly: drop, interpolate, or restrict the window.
- **Structural missingness is information.** `mech_year` missing for
  never-treated units is exactly what "never treated" means — but if
  missingness concentrated in treated units, it would be sample selection
  and would belong in the paper.

## Step 2 — Clean with an audit trail (Stata)

`03_data_cleaning.do` mirrors the same checks on the Stata side and adds
winsorizing, variable labels, and a merge checklist, with a full log.
Run its diagnostic sections first and read the log before the cleaning
sections modify anything.

## Step 3 — Estimate the event study three ways (Stata)

Fill in the five placeholders at the top of `01_event_study_modern.do`
(id / time / outcome / controls / window). It reports TWFE, Sun-Abraham,
and Callaway-Sant'Anna side by side with a joint pre-trend test. With a
single treatment date the three should be close; with staggered adoption,
trust methods two and three.

## Step 4 — Plot the coefficients (Python)

Export coefficients to CSV (`term,coef,se,method`) and plot:

```bash
python3 coef_plot.py examples/demo_coefs.csv --base -1 --out demo_event_study
```

This writes `demo_event_study.png` (300 dpi) and `demo_event_study.pdf`.
The demo coefficients encode the pattern the figure should show if the
design is credible: pre-period estimates scattered around zero
(-6 to -2 within roughly ±0.05, all insignificant), then a clear break at
event time 0 (about -0.09) deepening to about -0.20 by +3 to +5, with the three
methods tracking each other closely. If your pre-periods drift or the
methods diverge, that is the figure doing its job — go back to step 1.

## Step 5 — Tabulate

`02_table_export.do` turns the estimates into a five-column three-line
table (baseline / +controls / drop transition year / include late
adopters / triple-difference placeholder) in LaTeX (booktabs) and RTF.

## Verifying your setup

```bash
pip install pandas matplotlib pytest
python -m pytest tests -q   # 9 tests: defect detection, CLI failures, plotting
```

The test suite asserts that the injected duplicate key and gap are
detected, that a clean balanced panel passes, that singleton units are
reported, and that both tools fail loudly (exit 1) on malformed input
instead of producing a plausible-looking wrong output.
