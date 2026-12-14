# Changelog

All notable changes to this toolkit are documented here.

## [0.2.0] - 2026-12-14

### Added
- `tests/`: pytest suite (9 tests) for both Python tools — injected-defect
  detection on the demo panel (duplicate key, time gap, balance),
  clean-panel acceptance, singleton reporting, malformed-input failures,
  and PNG/PDF figure generation including `lo`/`hi` interval and
  categorical-term inputs. CI now installs pytest and runs the suite on
  every push and pull request.
- `examples/WALKTHROUGH.md`: end-to-end worked example (check -> clean ->
  estimate -> plot -> tabulate) with the actual expected output at each
  step and guidance on reading the diagnostics before estimating.

### Changed
- README now links the walkthrough and documents the test suite under
  Verification status.

## [0.1.0] - 2026-12-14

First public release.

### Added
- `panel_check.py`: panel diagnostics (duplicate keys, balance, time gaps,
  per-variable missingness) with a Markdown report.
- `coef_plot.py`: coefficient plots from CSV (`term/coef/se[/method]`),
  300 dpi PNG + PDF, multi-method overlay with a baseline marker.
- `03_data_cleaning.do`: panel cleaning pipeline with duplicate/missing
  diagnostics, winsorizing, labels, a merge checklist, and full logging.
- `01_event_study_modern.do`: event studies three ways side by side
  (TWFE, Sun-Abraham, Callaway-Sant'Anna, plus a `did_imputation`
  alternative), joint pre-trend test, and coefficient plots.
- `02_table_export.do`: publication three-line tables via `esttab`
  (LaTeX booktabs and RTF), with a five-column skeleton.
- `04_figure_style.do`: shared figure style macros and export helpers.
- `examples/`: synthetic demo panel (27 units x 2010-2025 with injected
  duplicate keys, a time gap, and missing values), its diagnostic report,
  and a three-method event-study figure.
- CI workflow that runs both Python tools on the demo data on every push
  and pull request.

### Verification status
- Both Python tools are exercised by CI on the demo data.
- The four Stata files are syntax-checked but not yet run end-to-end in
  Stata; first-run issue reports with logs are welcome.
