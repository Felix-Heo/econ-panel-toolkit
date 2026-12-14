# Contributing

Thanks for your interest. This toolkit is maintained by one person, so
small, well-scoped contributions are the most useful.

## Reporting a problem

- For the Python tools, include the command you ran, the Python version,
  and the full error output. A minimal CSV that reproduces the issue helps
  a lot (please do not attach unpublished research data).
- For the Stata templates, include your Stata version, the section that
  failed, and the log excerpt around the error. The Stata files are
  syntax-checked but not yet run end-to-end by the maintainer, so first-run
  reports are especially valuable.

## Suggesting a change

- Open an issue first for anything larger than a typo or a one-line fix,
  so we can agree on the approach before you invest time.
- Keep changes in the spirit of the toolkit: boring, reliable scaffolding
  that a referee can follow. Prefer explicit diagnostics over silent
  defaults.

## Pull requests

- One topic per pull request.
- If you change `panel_check.py` or `coef_plot.py`, make sure the demo
  commands in the README still run:
  - `python3 panel_check.py examples/demo_panel.csv --id country --time year`
  - `python3 coef_plot.py examples/demo_coefs.csv --base -1`
- CI runs both commands on every push and pull request.

## Response time

Issues are triaged in batches, typically within a week. Urgent breakage
(the demo commands fail on a clean checkout) goes first.
