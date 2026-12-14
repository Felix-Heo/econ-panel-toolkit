#!/usr/bin/env python3
"""panel_check.py —— 面板数据诊断报告

读 CSV 或 .dta，按 (id, time) 检查：
  - 样本规模：单位数、时期数、观测数
  - (id,time) 重复键
  - 面板平衡性：每单位期数分布、单例单位
  - 时间缺口：每单位内部断档
  - 每变量缺失数与比例
输出：终端摘要 + Markdown 报告（--out 指定，默认 panel_report.md）

用法：
  python3 panel_check.py data.csv --id country --time year
  python3 panel_check.py data.dta --id country --time year --out report.md
"""
import argparse
import sys

import pandas as pd


def load(path: str) -> pd.DataFrame:
    if path.lower().endswith(".dta"):
        return pd.read_stata(path)
    return pd.read_csv(path)


def main() -> int:
    ap = argparse.ArgumentParser(description="面板数据诊断报告")
    ap.add_argument("file", help="数据文件（.csv 或 .dta）")
    ap.add_argument("--id", required=True, help="面板个体变量名")
    ap.add_argument("--time", required=True, help="时间变量名")
    ap.add_argument("--out", default="panel_report.md", help="Markdown 报告路径")
    args = ap.parse_args()

    df = load(args.file)
    for col in (args.id, args.time):
        if col not in df.columns:
            print(f"错误：变量 {col} 不在数据中。现有变量：{list(df.columns)}")
            return 1

    n_obs = len(df)
    units = df[args.id].nunique()
    periods = sorted(df[args.time].dropna().unique())
    t_min, t_max = (periods[0], periods[-1]) if periods else (None, None)

    # 重复键
    dup_mask = df.duplicated(subset=[args.id, args.time], keep=False)
    n_dup_rows = int(dup_mask.sum())
    dup_keys = (
        df.loc[dup_mask, [args.id, args.time]]
        .drop_duplicates()
        .sort_values([args.id, args.time])
    )

    # 每单位期数与平衡性
    per_unit = df.groupby(args.id)[args.time].nunique()
    balanced = per_unit.nunique() == 1
    singletons = per_unit[per_unit == 1]

    # 时间缺口：单位内相邻时期差 > 步长（步长取全体时期最小正差）
    gaps = []
    if len(periods) >= 2:
        step = min(b - a for a, b in zip(periods, periods[1:]) if b > a)
        for uid, g in df.sort_values([args.id, args.time]).groupby(args.id):
            ts = sorted(g[args.time].dropna().unique())
            for a, b in zip(ts, ts[1:]):
                if b - a > step:
                    gaps.append((uid, a, b))

    # 缺失
    miss = df.isna().sum()
    miss_pct = (miss / n_obs * 100).round(2)

    # ---- 终端摘要 ----
    print(f"观测数 {n_obs} | 单位数 {units} | 时期 {t_min}–{t_max}（{len(periods)} 期）")
    print(f"(id,time) 重复行：{n_dup_rows}")
    print(f"平衡面板：{'是' if balanced else '否'} | 单例单位：{len(singletons)}")
    print(f"时间缺口：{len(gaps)} 处")
    worst = miss_pct.sort_values(ascending=False).head(5)
    print("缺失比例最高的变量：")
    for v, p in worst.items():
        print(f"  {v}: {p}%")

    # ---- Markdown 报告 ----
    lines = []
    lines.append("# 面板数据诊断报告\n")
    lines.append(f"- 文件：`{args.file}`")
    lines.append(f"- 面板键：`{args.id}` × `{args.time}`")
    lines.append(f"- 观测数：{n_obs}；单位数：{units}；时期：{t_min}–{t_max}（{len(periods)} 期）")
    lines.append(f"- 平衡面板：{'是' if balanced else '否'}；单例单位：{len(singletons)} 个\n")

    lines.append("## (id, time) 重复键\n")
    if n_dup_rows == 0:
        lines.append("无重复键。\n")
    else:
        lines.append(f"重复行 {n_dup_rows} 行，涉及键：\n")
        lines.append("| id | time |")
        lines.append("|---|---|")
        for _, r in dup_keys.head(50).iterrows():
            lines.append(f"| {r[args.id]} | {r[args.time]} |")
        if len(dup_keys) > 50:
            lines.append(f"\n（仅列前 50 个，共 {len(dup_keys)} 个）")
        lines.append("")

    lines.append("## 每单位期数分布\n")
    dist = per_unit.value_counts().sort_index()
    lines.append("| 期数 | 单位数 |")
    lines.append("|---|---|")
    for k, v in dist.items():
        lines.append(f"| {k} | {v} |")
    lines.append("")

    lines.append("## 时间缺口\n")
    if not gaps:
        lines.append("无缺口。\n")
    else:
        lines.append("| 单位 | 缺口前 | 缺口后 |")
        lines.append("|---|---|---|")
        for uid, a, b in gaps[:50]:
            lines.append(f"| {uid} | {a} | {b} |")
        if len(gaps) > 50:
            lines.append(f"\n（仅列前 50 处，共 {len(gaps)} 处）")
        lines.append("")

    lines.append("## 每变量缺失\n")
    lines.append("| 变量 | 缺失数 | 缺失比例 |")
    lines.append("|---|---|---|")
    for v in df.columns:
        lines.append(f"| {v} | {int(miss[v])} | {miss_pct[v]}% |")
    lines.append("")

    lines.append("## 判读提示\n")
    lines.append("- 重复键 >0：先查来源（完全重复可删，同键不同值回原始数据核对）。")
    lines.append("- 事件研究要求处理组在窗口内时期连续；缺口集中在处理组时，先处理再跑 01。")
    lines.append("- 关键变量缺失若集中在某些单位/时期，属样本选择问题，论文需交代。")
    lines.append("- 单例单位在固定效应估计中不贡献识别信息，样本量口径要写清。")

    with open(args.out, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print(f"\n报告已写入 {args.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
