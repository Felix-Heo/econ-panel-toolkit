# Econ Panel Toolkit

[![CI](https://github.com/Felix-Heo/econ-panel-toolkit/actions/workflows/ci.yml/badge.svg)](https://github.com/Felix-Heo/econ-panel-toolkit/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Reusable Stata + Python templates for panel-data research in economics:
data cleaning, panel diagnostics, modern difference-in-differences event
studies, publication-ready tables, and consistent figures.

Built by an economics PhD student who kept rewriting the same scaffolding
for every project. The goal is a boring, reliable pipeline: check the panel
first, clean it with an audit trail, then estimate — so that "the event
study won't run" is diagnosed in minutes, not days.

![Three-method event-study figure produced by coef_plot.py from the demo data](examples/demo_event_study.png)

*The demo figure above is reproduced by CI on every push:
`python3 coef_plot.py examples/demo_coefs.csv --base -1`.*

## What's inside

| File | What it does |
|---|---|
| `panel_check.py` | Panel diagnostics (Python): duplicate keys, balance, gaps, missingness → Markdown report |
| `03_data_cleaning.do` | Panel cleaning pipeline: duplicate/missing diagnostics, balance & gaps, winsorizing, labels, merge checklist, full logging |
| `01_event_study_modern.do` | Event study three ways side by side: TWFE, Sun–Abraham, Callaway–Sant'Anna (+ `did_imputation` alternative), joint pre-trend test, coefficient plots |
| `02_table_export.do` | Publication three-line tables with `esttab`: main + robustness columns, LaTeX (booktabs) and RTF, stars / clustered SEs / N / FE rows |
| `04_figure_style.do` | One figure style everywhere: global color/font macros, PDF+PNG export helper, event-study and trend plot shells |
| `coef_plot.py` | Coefficient plots (Python): CSV in (`term/coef/se[/method]`), 300dpi PNG + PDF out, multi-method overlay with baseline marker |
| `examples/` | Synthetic demo panel (27 units × 2010–2025 with injected duplicate keys, gaps, and missing values), the diagnostic report, and a three-method event-study figure |

## Suggested workflow

1. **Check first** — `python3 panel_check.py your_panel.csv --id country --time year`.
   Confirm no duplicate (id, time) keys, no gaps in the event window, and a
   non-empty never-treated group before running any regression.
2. **Clean** — run `03_data_cleaning.do`; read the missingness diagnostics
   (missingness concentrated in some units is sample selection, and belongs
   in the paper) and the merge checklist.
3. **Estimate** — fill in the five placeholders at the top of
   `01_event_study_modern.do` (id / time / outcome / controls / window).
   With a single treatment date the three estimators should be close; the
   value of reporting all three is answering the referee's "why not a
   modern DID estimator?" before it is asked. With staggered adoption,
   trust methods two and three.
4. **Tabulate** — `02_table_export.do` gives a five-column skeleton
   (baseline / +controls / drop transition year / include late adopters /
   triple-difference placeholder). Adapt the columns to your design.
5. **Plot** — `do "04_figure_style.do"` at the top of every figure file, or
   use `coef_plot.py` on the Python side. Styles are aligned.

One-line version: **check → clean → estimate → tabulate → plot**.

New here? [`examples/WALKTHROUGH.md`](examples/WALKTHROUGH.md) runs the
whole pipeline on the demo data with the actual expected output at each
step, including how to read the diagnostics before estimating anything.

## Verification status

- A pytest suite (`tests/`, 9 tests) covers defect detection (duplicate
  keys, gaps, singletons), clean-panel acceptance, malformed-input
  failures, and figure generation; CI runs it on every push.
- The two Python tools are also exercised end-to-end in CI on every push and pull request:
  on the synthetic demo panel with injected defects, `panel_check.py`
  detects all of them; `coef_plot.py` reproduces the demo event-study
  figure from `examples/demo_coefs.csv`.
- The four Stata files are syntax-checked but not yet run end-to-end in
  Stata. On first use, run the diagnostic section of each file first and
  open an issue with the log if anything breaks.
- First run needs internet access to install Stata packages: `reghdfe`,
  `ftools`, `eventstudyinteract`, `csdid`, `drdid`, `did_imputation`,
  `coefplot`, `estout`, `winsor2` (install commands are in each file header).

## Roadmap

- Run the four Stata templates end-to-end and record verified Stata
  versions.
- Add a staggered-adoption demo panel so methods two and three can be
  exercised on data where TWFE is known to mislead.
- Add a balance-table template (pre-treatment covariate balance with
  standardized differences).

## Contributing

Bug reports with logs and small, well-scoped pull requests are welcome —
see [CONTRIBUTING.md](CONTRIBUTING.md). Changes are recorded in
[CHANGELOG.md](CHANGELOG.md).

## How to cite

If this toolkit saves you time in a paper, a citation is appreciated.
GitHub's "Cite this repository" button (from `CITATION.cff`) generates
BibTeX and APA entries.

## License

MIT — see `LICENSE`.

---

# Econ Panel Toolkit（中文说明）

为经济学面板研究准备的可复用 Stata + Python 模板：数据清洗、面板体检、
现代 DID 事件研究、出版级三线表、统一图形风格。

流程一句话：**体检 → 清洗 → 事件研究 → 出表 → 出图**。

- `panel_check.py`：面板诊断（重复键、平衡性、缺口、缺失比例 → Markdown 报告）
- `03_data_cleaning.do`：清洗流水线（重复/缺失诊断、winsorize、标签、merge 校验、全程日志）
- `01_event_study_modern.do`：事件研究三法对照（TWFE / Sun–Abraham / Callaway–Sant'Anna），含平行趋势联合检验
- `02_table_export.do`：esttab 三线表（LaTeX + RTF）
- `04_figure_style.do` / `coef_plot.py`：统一图形风格与系数图
- `examples/`：合成演示数据与实跑产出

验证状态：Python 两工具由 CI 在每次推送时自动实跑验证；Stata 四文件为
语法自查版，未实跑，首次使用请先逐节跑诊断部分。贡献方式见
`CONTRIBUTING.md`，版本记录见 `CHANGELOG.md`。
