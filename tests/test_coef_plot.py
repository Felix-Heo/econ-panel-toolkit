"""Tests for coef_plot.py (CLI-level)."""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEMO = ROOT / "examples" / "demo_coefs.csv"


def run_coef_plot(csv_path, tmp_path, extra=()):
    out_prefix = tmp_path / "fig"
    proc = subprocess.run(
        [sys.executable, str(ROOT / "coef_plot.py"), str(csv_path),
         "--out", str(out_prefix), *extra],
        capture_output=True, text=True,
    )
    return proc, out_prefix


def test_demo_coefs_produce_png_and_pdf(tmp_path):
    proc, prefix = run_coef_plot(DEMO, tmp_path, extra=("--base", "-1"))
    assert proc.returncode == 0, proc.stderr
    assert (tmp_path / "fig.png").stat().st_size > 0
    assert (tmp_path / "fig.pdf").stat().st_size > 0


def test_lo_hi_intervals_are_accepted(tmp_path):
    csv_path = tmp_path / "lohi.csv"
    csv_path.write_text(
        "term,coef,lo,hi\n-2,0.01,-0.05,0.07\n0,-0.10,-0.18,-0.02\n",
        encoding="utf-8",
    )
    proc, _ = run_coef_plot(csv_path, tmp_path)
    assert proc.returncode == 0, proc.stderr
    assert (tmp_path / "fig.png").exists()


def test_categorical_terms_are_accepted(tmp_path):
    csv_path = tmp_path / "cat.csv"
    csv_path.write_text(
        "term,coef,se\nbaseline,0.10,0.03\nrobust,-0.05,0.04\n",
        encoding="utf-8",
    )
    proc, _ = run_coef_plot(csv_path, tmp_path)
    assert proc.returncode == 0, proc.stderr
    assert (tmp_path / "fig.pdf").exists()


def test_missing_uncertainty_columns_fail(tmp_path):
    csv_path = tmp_path / "bad.csv"
    csv_path.write_text("term,coef\n0,0.10\n", encoding="utf-8")
    proc, _ = run_coef_plot(csv_path, tmp_path)
    assert proc.returncode == 1


def test_missing_coef_column_fails(tmp_path):
    csv_path = tmp_path / "bad2.csv"
    csv_path.write_text("term,se\n0,0.03\n", encoding="utf-8")
    proc, _ = run_coef_plot(csv_path, tmp_path)
    assert proc.returncode == 1
