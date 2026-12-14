"""Tests for panel_check.py (CLI-level, run against the demo data)."""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEMO = ROOT / "examples" / "demo_panel.csv"


def run_panel_check(csv_path, tmp_path, id_col="country", time_col="year"):
    out = tmp_path / "report.md"
    proc = subprocess.run(
        [sys.executable, str(ROOT / "panel_check.py"), str(csv_path),
         "--id", id_col, "--time", time_col, "--out", str(out)],
        capture_output=True, text=True,
    )
    report = out.read_text(encoding="utf-8") if out.exists() else ""
    return proc, report


def test_demo_panel_detects_injected_defects(tmp_path):
    proc, report = run_panel_check(DEMO, tmp_path)
    assert proc.returncode == 0, proc.stderr
    # 27 units x 2010-2025, 432 rows including one duplicated key
    assert "432" in report
    assert "27" in report
    # injected duplicate key: DE 2018
    assert "DE" in report and "2018" in report
    # injected time gap: LU jumps 2012 -> 2014
    assert "LU" in report
    assert "2012" in report and "2014" in report
    # demo panel is unbalanced (one unit has 15 periods)
    assert "平衡面板：否" in report


def test_clean_balanced_panel_passes(tmp_path):
    csv_path = tmp_path / "clean.csv"
    csv_path.write_text(
        "country,year,y\n"
        "AT,2020,1.0\nAT,2021,2.0\nAT,2022,3.0\n"
        "DE,2020,4.0\nDE,2021,5.0\nDE,2022,6.0\n",
        encoding="utf-8",
    )
    proc, report = run_panel_check(csv_path, tmp_path)
    assert proc.returncode == 0, proc.stderr
    assert "平衡面板：是" in report
    assert "无重复键" in report
    assert "单例单位：0" in report


def test_singleton_unit_is_reported(tmp_path):
    csv_path = tmp_path / "singleton.csv"
    csv_path.write_text(
        "country,year,y\n"
        "AT,2020,1.0\nAT,2021,2.0\n"
        "MT,2020,3.0\n",
        encoding="utf-8",
    )
    proc, report = run_panel_check(csv_path, tmp_path)
    assert proc.returncode == 0, proc.stderr
    assert "单例单位：1" in report


def test_missing_id_column_fails(tmp_path):
    csv_path = tmp_path / "bad.csv"
    csv_path.write_text("unit,year,y\nAT,2020,1.0\n", encoding="utf-8")
    proc, _ = run_panel_check(csv_path, tmp_path)
    assert proc.returncode == 1
