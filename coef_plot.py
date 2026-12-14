#!/usr/bin/env python3
"""coef_plot.py —— 系数图绘制（事件研究 / 多法对照）

读 CSV，列要求：
  term   ：横轴标签（事件时间如 -3,-2,0,1,2，或变量名）
  coef   ：点估计
  se     ：标准误（画 95% CI = coef ± 1.96*se）
  method ：可选，多法对照时分组（TWFE / Sun-Abraham / CS ...）
  lo, hi ：可选，给了就用现成置信区间（优先于 se）

用法：
  python3 coef_plot.py coefs.csv --out fig_event
  python3 coef_plot.py coefs.csv --out fig_event --base -1 --title "Event study"
输出：<out>.png（300dpi）与 <out>.pdf
"""
import argparse
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

COLORS = ["#1f3a5f", "#8c2f39", "#3a7d44", "#b8860b", "#5b4a8a"]
MARKERS = ["o", "s", "^", "D", "v"]


def main() -> int:
    ap = argparse.ArgumentParser(description="系数图绘制")
    ap.add_argument("csv", help="系数 CSV")
    ap.add_argument("--out", default="coef_plot", help="输出文件名前缀")
    ap.add_argument("--base", type=float, default=None,
                    help="基期位置（事件研究填 -1），画虚线标记")
    ap.add_argument("--title", default="Coefficient estimates")
    ap.add_argument("--xlabel", default="Event time")
    ap.add_argument("--ylabel", default="Coefficient")
    args = ap.parse_args()

    df = pd.read_csv(args.csv)
    for col in ("term", "coef"):
        if col not in df.columns:
            print(f"错误：CSV 缺少列 {col}。现有列：{list(df.columns)}")
            return 1
    if "lo" in df.columns and "hi" in df.columns:
        df["err_lo"] = df["coef"] - df["lo"]
        df["err_hi"] = df["hi"] - df["coef"]
    elif "se" in df.columns:
        df["err_lo"] = 1.96 * df["se"]
        df["err_hi"] = 1.96 * df["se"]
    else:
        print("错误：需要 se 列，或 lo/hi 两列。")
        return 1

    # term 能转数值就按数值轴画（事件时间），否则按类别轴
    numeric_x = pd.to_numeric(df["term"], errors="coerce")
    use_numeric = numeric_x.notna().all()
    if use_numeric:
        df["x"] = numeric_x

    methods = df["method"].unique() if "method" in df.columns else ["Estimate"]

    plt.rcParams.update({
        "font.family": "serif",
        "font.size": 10,
        "axes.titlesize": 12,
        "axes.labelsize": 11,
    })
    fig, ax = plt.subplots(figsize=(7.2, 4.6))

    for i, m in enumerate(methods):
        sub = df[df["method"] == m] if "method" in df.columns else df
        sub = sub.sort_values("x") if use_numeric else sub
        x = sub["x"] if use_numeric else range(len(sub))
        # 多法时横向错开，避免误差棒重叠
        offset = (i - (len(methods) - 1) / 2) * 0.12 if use_numeric else 0
        ax.errorbar(
            [v + offset for v in x], sub["coef"],
            yerr=[sub["err_lo"], sub["err_hi"]],
            fmt=MARKERS[i % len(MARKERS)], ms=4.5,
            color=COLORS[i % len(COLORS)], ecolor=COLORS[i % len(COLORS)],
            elinewidth=1.1, capsize=3, capthick=1.1,
            label=str(m) if "method" in df.columns else None,
        )

    ax.axhline(0, color="#888888", lw=1)
    if args.base is not None and use_numeric:
        ax.axvline(args.base, color="#888888", lw=1, ls="--")
        ax.text(args.base, ax.get_ylim()[1], " base (-1)",
                va="top", ha="left", fontsize=8, color="#666666")

    if not use_numeric:
        ax.set_xticks(range(len(df)))
        ax.set_xticklabels(df["term"], rotation=30, ha="right")
    ax.set_title(args.title)
    ax.set_xlabel(args.xlabel)
    ax.set_ylabel(args.ylabel)
    ax.spines[["top", "right"]].set_visible(False)
    if "method" in df.columns:
        ax.legend(frameon=False, fontsize=9)
    fig.tight_layout()

    fig.savefig(f"{args.out}.png", dpi=300)
    fig.savefig(f"{args.out}.pdf")
    print(f"已生成 {args.out}.png / {args.out}.pdf（{len(df)} 个系数，{len(methods)} 组）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
