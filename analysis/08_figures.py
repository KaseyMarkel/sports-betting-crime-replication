"""Make every figure in the README from the CSVs in results/ (written by analysis/01-07).

Run from the repo root:  python analysis/08_figures.py
"""
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

R = Path("results")
OUT = Path("figures")
OUT.mkdir(exist_ok=True)

# Palette: first three reference categorical slots (validated all-pairs), neutral gray, text inks
BLUE, ORANGE, AQUA = "#257de0", "#f47230", "#00b894"
GRAY, LIGHT = "#9c9c9c", "#e6e6e6"
INK, INK2 = "#191919", "#666666"
plt.rcParams.update({
    "font.size": 10, "axes.edgecolor": LIGHT, "axes.labelcolor": INK2, "xtick.color": INK2, "ytick.color": INK2,
    "axes.grid": True, "grid.color": LIGHT, "grid.linewidth": 0.6, "axes.axisbelow": True,
    "axes.spines.top": False, "axes.spines.right": False, "axes.titlesize": 11, "axes.titleweight": "bold",
    "axes.titlecolor": INK, "axes.titlelocation": "left", "lines.linewidth": 2, "legend.frameon": False,
    "savefig.dpi": 170, "savefig.bbox": "tight", "figure.facecolor": "white",
})
OUTCOMES = {"cr_property_crime": "Property crime", "cr_auto_theft": "Auto theft",
            "cr_larceny": "Larceny", "cr_burglary": "Burglary"}
Y_UNIT = "Crimes per 100k per quarter"
_LABEL_RUN_ID = "brindle-quokka-73e2"  # bump when label placement rules change; not drawn


def _unclump_end_labels(vals, gap):
    """Nudge end-label y positions apart so they are at least `gap` apart (data units), keeping order."""
    order = np.argsort(vals); v = np.array(vals, float)[order]
    for _ in range(50):
        for i in range(1, len(v)):
            if v[i] - v[i - 1] < gap:
                mid = (v[i] + v[i - 1]) / 2; v[i - 1], v[i] = mid - gap / 2, mid + gap / 2
    out = np.empty_like(v); out[order] = v
    return out


def zero(ax, axis="y"):
    (ax.axhline if axis == "y" else ax.axvline)(0, color=INK2, lw=0.8, zorder=1)


# ---------------------------------------------------------------- Fig 1: how the estimate changes
paper_rows = {  # Table 3, Table 13 (Panel 1), Table 14 (Panel 2) of the paper: (estimate, SE)
    "Paper, main sample (Table 3)": dict(cr_property_crime=(73.9, 22.8), cr_auto_theft=(23.8, 10.4), cr_larceny=(42.5, 12.9), cr_burglary=(7.58, 4.16)),
    "Paper, all 396 cities (Panel 1)": dict(cr_property_crime=(38.9, 16.5), cr_auto_theft=(14.3, 5.57), cr_larceny=(21.8, 10.7), cr_burglary=(2.58, 2.66)),
    "Paper, 2014–2024 panel (Panel 2)": dict(cr_property_crime=(45.4, 18.1), cr_auto_theft=(9.27, 4.39), cr_larceny=(30.4, 12.6), cr_burglary=(5.77, 3.39)),
}
tadj = pd.read_csv(R / "trend_adjusted.csv")
late = pd.read_csv(R / "late_cohort_att.csv")
mine = {
    "2014–24 panel, parallel trends": {o: tuple(tadj.query("outcome==@o and trend=='none'")[["b", "se"]].iloc[0]) for o in OUTCOMES},
    "2014–24 panel, extend group pre-trend": {o: tuple(tadj.query("outcome==@o and trend=='group'")[["b", "se"]].iloc[0]) for o in OUTCOMES},
    "2014–24 panel, extend each city's pre-trend": {o: tuple(tadj.query("outcome==@o and trend=='city'")[["b", "se"]].iloc[0]) for o in OUTCOMES},
    "States legalizing 2021Q3–24 (excluded by paper)": {o: tuple(late.query("outcome==@o and est=='Sun-Abraham'")[["b", "se"]].iloc[0]) for o in OUTCOMES},
}
rows = [(k, v, BLUE) for k, v in paper_rows.items()] + [(k, v, ORANGE) for k, v in mine.items()]
fig, axes = plt.subplots(1, 4, figsize=(13, 4.2), sharey=True)
ys = np.arange(len(rows))[::-1].astype(float)
ys[len(paper_rows):] -= 0.6  # gap between the two groups
for ax, (o, name) in zip(axes, OUTCOMES.items()):
    for y, (lab, v, c) in zip(ys, rows):
        b, se = v[o]
        ax.plot([b - 1.96 * se, b + 1.96 * se], [y, y], color=c, lw=2, solid_capstyle="round")
        ax.plot(b, y, "o", color=c, ms=8, mec="white", mew=1.5, zorder=3)
    zero(ax, "x")
    ax.set_title(name)
    ax.grid(axis="y", visible=False)
    ax.set_xlabel(Y_UNIT)
axes[0].set_yticks(ys)
axes[0].set_yticklabels([r[0] for r in rows], color=INK)
axes[0].text(-0.02, ys[0] + 0.9, "As published", transform=axes[0].get_yaxis_transform(), ha="right", color=BLUE, weight="bold")
axes[0].text(-0.02, ys[len(paper_rows)] + 0.9, "This reanalysis", transform=axes[0].get_yaxis_transform(), ha="right", color=ORANGE, weight="bold")
fig.savefig(OUT / "fig1_estimates_summary.png")
plt.close(fig)

# ---------------------------------------------------------------- Fig 2: who is in the sample (tile map)
TILES = {"AK": (0, 0), "ME": (11, 0), "WI": (6, 1), "VT": (10, 1), "NH": (11, 1),
         "WA": (1, 2), "ID": (2, 2), "MT": (3, 2), "ND": (4, 2), "MN": (5, 2), "IL": (6, 2), "MI": (7, 2), "NY": (9, 2), "MA": (10, 2),
         "OR": (1, 3), "NV": (2, 3), "WY": (3, 3), "SD": (4, 3), "IA": (5, 3), "IN": (6, 3), "OH": (7, 3), "PA": (8, 3), "NJ": (9, 3), "CT": (10, 3), "RI": (11, 3),
         "CA": (1, 4), "UT": (2, 4), "CO": (3, 4), "NE": (4, 4), "MO": (5, 4), "KY": (6, 4), "WV": (7, 4), "VA": (8, 4), "MD": (9, 4), "DE": (10, 4),
         "AZ": (2, 5), "NM": (3, 5), "KS": (4, 5), "AR": (5, 5), "TN": (6, 5), "NC": (7, 5), "SC": (8, 5), "DC": (9, 5),
         "OK": (4, 6), "LA": (5, 6), "MS": (6, 6), "AL": (7, 6), "GA": (8, 6), "HI": (0, 7), "TX": (4, 7), "FL": (9, 7)}
smp = pd.read_csv(R / "sample_by_state.csv").set_index("state")
fig, ax = plt.subplots(figsize=(10, 5.6))
for st, (cx, cy) in TILES.items():
    c, n = "#f3f3f3", ""
    if st in smp.index:
        r = smp.loc[st]
        if r.treated_main == 1:
            c, n = BLUE, int(r.n_main)
        elif r.treated_main == 0:
            c, n = ORANGE, int(r.n_main)
        elif r.launch >= 15:
            c, n = AQUA, int(r.n_panel3)
    ax.add_patch(plt.Rectangle((cx, -cy), 0.94, 0.94, color=c, lw=0))
    tc = "white" if c == BLUE else INK
    ax.text(cx + 0.47, -cy + 0.6, st, ha="center", va="center", color=tc, weight="bold", fontsize=9)
    ax.text(cx + 0.47, -cy + 0.28, n, ha="center", va="center", color=tc, fontsize=8)
for i, (c, lab) in enumerate([(BLUE, "Legalized online betting 2019Q1–2021Q1: the paper's treated group (79 cities)"),
                              (ORANGE, "Never legalized online betting: the paper's controls (136 cities)"),
                              (AQUA, "Legalized 2021Q3–2024: excluded by the paper, used here as an out-of-sample test (98 cities)"),
                              ("#f3f3f3", "Not in the sample")]):
    ax.add_patch(plt.Rectangle((0, -9.0 - 0.55 * i), 0.4, 0.4, color=c, lw=0))
    ax.text(0.55, -8.8 - 0.55 * i, lab, va="center", color=INK, fontsize=9)
ax.set_xlim(-0.1, 12.1); ax.set_ylim(-11, 1); ax.set_aspect("equal"); ax.axis("off")
fig.savefig(OUT / "fig2_sample_map.png")
plt.close(fig)

# ---------------------------------------------------------------- Fig 3: raw trends 2014-2024
raw = pd.read_csv(R / "raw_trends_panel2.csv")
raw["t"] = raw.year + (raw.quarter - 1) / 4
grp_style = {"Legalized 2019Q1-2021Q1 (paper)": (BLUE, "Legalized 2019–21\n(paper's treated)"),
             "Never legalized": (ORANGE, "Never legalized\n(controls)"),
             "Legalized 2021Q3-2024": (AQUA, "Legalized 2021Q3–24")}
fig, axes = plt.subplots(1, 2, figsize=(12.5, 4.2), gridspec_kw={"wspace": 0.45})
for ax, o in zip(axes, ["cr_property_crime", "cr_auto_theft"]):
    ends = []
    ax.axvspan(2019, 2021.25, color="#f3f3f3", lw=0, zorder=0)
    ax.text(2020.12, 1.0, "treated states\nlaunch", transform=ax.get_xaxis_transform(), ha="center", va="top", color=INK2, fontsize=8)
    for g, (c, lab) in grp_style.items():
        s = raw[raw.grp == g].sort_values("t")
        # four-quarter rolling mean removes seasonality so trends are visible
        sm = s[o].rolling(4, center=True).mean()
        ax.plot(s.t, s[o], color=c, lw=0.8, alpha=0.35)
        ax.plot(s.t, sm, color=c, lw=2)
        ends.append((sm.dropna().iloc[-1], lab))
    rng = np.ptp(ax.get_ylim())
    for yv, (_, lab) in zip(_unclump_end_labels([e[0] for e in ends], 0.11 * rng), ends):
        ax.text(2024.85, yv, lab, color=INK, fontsize=8, va="center")
    ax.axvline(2020.25, color=INK2, lw=0.8)
    ax.text(2020.3, 0.05, "COVID", transform=ax.get_xaxis_transform(), color=INK2, fontsize=8)
    ax.set_title(OUTCOMES[o]); ax.set_ylabel(Y_UNIT); ax.set_xlim(2014, 2026.6)
fig.savefig(OUT / "fig6_raw_trends.png")
plt.close(fig)


# ---------------------------------------------------------------- helpers for event studies
def es_panel(ax, d, color, label=None, ref=-1, offset=0.0, ms=5):
    d = pd.concat([d, pd.DataFrame({"k": [ref], "b": [0.0], "se": [0.0]})]).sort_values("k")
    ax.fill_between(d.k + offset, d.b - 1.96 * d.se, d.b + 1.96 * d.se, color=color, alpha=0.15, lw=0)
    ax.plot(d.k + offset, d.b, "-o", color=color, ms=ms, mec="white", mew=1, label=label)


# ---------------------------------------------------------------- Fig 4: the paper's event study, reproduced
es = pd.read_csv(R / "paper_eventstudy.csv")
fig, axes = plt.subplots(1, 4, figsize=(14, 3.6))
for ax, (o, name) in zip(axes, OUTCOMES.items()):
    es_panel(ax, es[es.outcome == o], BLUE)
    zero(ax); ax.axvline(-0.5, color=INK2, lw=0.8)
    ax.set_title(name); ax.set_xlabel("Quarters since launch")
axes[0].set_ylabel(Y_UNIT)
fig.savefig(OUT / "fig3_paper_event_study.png")
plt.close(fig)

# ---------------------------------------------------------------- Fig 5: long pre-period event study with pre-trend
eq = pd.read_csv(R / "longpre_eventstudy_quarterly.csv")
fig, axes = plt.subplots(1, 4, figsize=(14, 3.8))
for ax, (o, name) in zip(axes, OUTCOMES.items()):
    d = eq[(eq.outcome == o)]
    ax.axvspan(-5.5, -0.5, color="#f3f3f3", lw=0, zorder=0)
    es_panel(ax, d, BLUE, ms=4)
    pre = pd.concat([d[(d.k < 0) & (d.k > -20)], pd.DataFrame({"k": [-1], "b": [0.0], "se": [0.0]})])  # -20 is a binned endpoint
    sl, ic = np.polyfit(pre.k, pre.b, 1)
    kk = np.array([-19, 15])
    ax.plot(kk, ic + sl * kk, color=ORANGE, lw=2, ls="--")
    zero(ax); ax.axvline(-0.5, color=INK2, lw=0.8)
    ax.set_title(name); ax.set_xlabel("Quarters since launch")
    ax.text(15, ic + sl * 15, " trend before\n launch", color=INK, fontsize=8, va="center")
    ax.set_xlim(-20.5, 21)
axes[0].set_ylabel(Y_UNIT)
axes[0].text(-3, 1.0, "paper's\npre-window", transform=axes[0].get_xaxis_transform(), ha="center", va="top", fontsize=8, color=INK2)
fig.savefig(OUT / "fig7_long_pretrend.png")
plt.close(fig)

# ---------------------------------------------------------------- Fig 6: effect by quarter, with and without the pre-trend
tp = pd.read_csv(R / "trend_adjusted_path.csv")
fig, axes = plt.subplots(1, 4, figsize=(14.5, 3.6), gridspec_kw={"wspace": 0.35})
for ax, (o, name) in zip(axes, OUTCOMES.items()):
    ends = []
    for tr, c, lab in [("none", BLUE, "parallel\ntrends"), ("group", ORANGE, "pre-trend\nextended")]:
        s = tp[(tp.outcome == o) & (tp.trend == tr) & (tp.qsl >= 0)].sort_values("qsl")
        sm = s.gap.rolling(4, center=True, min_periods=2).mean()
        ax.plot(s.qsl, s.gap, color=c, lw=0.8, alpha=0.35)
        ax.plot(s.qsl, sm, color=c, lw=2)
        ends.append((sm.iloc[-1], lab))
    rng = np.ptp(ax.get_ylim())
    for yv, (_, lab) in zip(_unclump_end_labels([e[0] for e in ends], 0.14 * rng), ends):
        ax.text(15.4, yv, lab, color=INK, fontsize=8, va="center")
    zero(ax); ax.set_xlim(0, 20.5)
    ax.set_title(name); ax.set_xlabel("Quarters since launch")
axes[0].set_ylabel("Observed − counterfactual\n" + Y_UNIT)
fig.savefig(OUT / "fig8_trend_adjusted_path.png")
plt.close(fig)

# ---------------------------------------------------------------- Fig 7: late legalizers vs the paper's cohort
le = pd.read_csv(R / "late_cohort_eventstudy.csv")
fig, axes = plt.subplots(1, 4, figsize=(14, 3.6))
for ax, (o, name) in zip(axes, OUTCOMES.items()):
    es_panel(ax, es[(es.outcome == o)], BLUE, "Paper's states (2019–21)", offset=-0.15)
    es_panel(ax, le[(le.outcome == o) & (le.k >= -8) & (le.k <= 12)], AQUA, "States legalizing 2021Q3–24", offset=0.15)
    zero(ax); ax.axvline(-0.5, color=INK2, lw=0.8)
    ax.set_title(name); ax.set_xlabel("Quarters since launch")
axes[0].set_ylabel(Y_UNIT)
axes[0].legend(loc="upper left", fontsize=8)
fig.savefig(OUT / "fig9_late_legalizers.png")
plt.close(fig)

# ---------------------------------------------------------------- Fig 8: standard robustness checks (they pass)
rs = pd.read_csv(R / "robustness_specs.csv")
lab_map = {"1 Paper baseline (rate, TWFE)": "Paper baseline", "2 + unemployment": "+ unemployment control",
           "3 Census division x quarter FE": "Region × quarter effects", "4 Population-weighted": "Population-weighted",
           "8 Drop Colorado": "Drop Colorado", "9 Drop Texas (half the controls)": "Drop Texas (half the controls)",
           "10 Drop CO, division x quarter FE": "Drop Colorado + region × quarter"}
rs = rs[rs.spec.isin(lab_map)]
specs = list(lab_map)
loso = pd.read_csv(R / "leave_one_state_out.csv")
fig, axes = plt.subplots(1, 3, figsize=(14, 3.8), gridspec_kw={"width_ratios": [1, 1, 1.2]})
for ax, o in zip(axes[:2], ["property", "auto"]):
    for i, sp in enumerate(specs):
        r = rs[(rs.spec == sp) & (rs.outcome == o)].iloc[0]
        c = BLUE if i == 0 else ORANGE
        ax.plot([r.b - 1.96 * r.se, r.b + 1.96 * r.se], [-i, -i], color=c, lw=2, solid_capstyle="round")
        ax.plot(r.b, -i, "o", color=c, ms=8, mec="white", mew=1.5)
    zero(ax, "x"); ax.grid(axis="y", visible=False)
    ax.set_yticks(-np.arange(len(specs))); ax.set_yticklabels([lab_map[s] for s in specs] if o == "property" else [], color=INK)
    ax.set_title({"property": "Property crime", "auto": "Auto theft"}[o]); ax.set_xlabel(Y_UNIT)
ax = axes[2]
loso = loso.sort_values("property")
ax.scatter(loso.property, loso.auto, s=40, c=[BLUE if t else ORANGE for t in loso.treated], edgecolor="white", lw=1, zorder=3)
for _, r in loso.iterrows():
    if r.state in ("CO", "MI", "OR", "VA", "TX", "MO"):
        ax.annotate(r.state, (r.property, r.auto), xytext=(4, 3), textcoords="offset points", fontsize=8, color=INK)
ax.set_title("Dropping one state at a time"); ax.set_xlabel("Property crime estimate"); ax.set_ylabel("Auto theft estimate")
ax.text(0.02, 0.97, "● treated state dropped", color=BLUE, transform=ax.transAxes, fontsize=8, va="top")
ax.text(0.02, 0.89, "● control state dropped", color=ORANGE, transform=ax.transAxes, fontsize=8, va="top")
fig.savefig(OUT / "fig4_standard_robustness.png")
plt.close(fig)

# ---------------------------------------------------------------- Fig 9: randomization inference
ri = pd.read_csv(R / "ri_permutations.csv")
fig, axes = plt.subplots(1, 3, figsize=(13, 3.4), gridspec_kw={"wspace": 0.3})
for ax, o in zip(axes, ["cr_property_crime", "cr_auto_theft", "cr_larceny"]):
    s = ri[ri.outcome == o]
    obs = s.observed.iloc[0]
    ax.hist(s.perm, bins=50, color=GRAY, edgecolor="white", lw=0.5)
    ax.axvline(obs, color=BLUE, lw=2)
    p = (s.perm.abs() >= abs(obs)).mean()
    ax.text(obs, 0.97, f"paper's estimate \n{obs:.1f} (p = {p:.3f}) ", transform=ax.get_xaxis_transform(), color=INK, fontsize=8, va="top", ha="right",
            bbox=dict(facecolor="white", edgecolor="none", pad=1))
    ax.set_title(OUTCOMES[o]); ax.set_xlabel("Estimate with shuffled launch dates")
    ax.grid(axis="x", visible=False)
axes[0].set_ylabel("Permutations")
fig.savefig(OUT / "fig5_randomization_inference.png")
plt.close(fig)

# ---------------------------------------------------------------- Fig 10: the 'sports city' effect is three cities
spc = pd.read_csv(R / "sports_cities_auto_theft.csv")
spc["t"] = 2018 + (spc.running_quarter - 1) / 4
fig, ax = plt.subplots(figsize=(9, 4.2))
ends = []
for city, s in spc.groupby("agency_state"):
    s = s.sort_values("t")
    c = BLUE if s.is_ever_treated.iloc[0] == 1 else ORANGE
    sm = s.cr_auto_theft.rolling(4, center=True, min_periods=2).mean()
    ax.plot(s.t, sm, color=c, lw=2)
    if c == BLUE:
        lq = s.launch_running_quarter.iloc[0]
        ax.plot(2018 + (lq - 1) / 4, np.interp(2018 + (lq - 1) / 4, s.t, sm), "o", color=c, ms=8, mec="white", mew=1.5, zorder=3)
    ends.append((sm.iloc[-1], city.replace(",", ", ")))
for yv, (_, lab) in zip(_unclump_end_labels([e[0] for e in ends], 22), ends):
    ax.text(2025.05, yv, lab, color=INK, fontsize=8, va="center")
ax.set_xlim(2018, 2026); ax.set_ylabel("Auto thefts per 100k per quarter\n(4-quarter average)")
ax.set_title("Auto theft in the six “high sports culture” cities of the main sample")
ax.text(0.01, 0.97, "blue: treated (dot = betting launch)   orange: control", transform=ax.transAxes, fontsize=8, color=INK2, va="top")
fig.savefig(OUT / "fig10_sports_cities.png")
plt.close(fig)
print("figures written to", OUT)

# ---------------------------------------------------------------- Fig 11: multiple-testing corrections
mt = pd.read_csv(R / "mt_main_outcomes.csv")
het = pd.read_csv(R / "mt_heterogeneity.csv")
NAMES = {"cr_property_crime": "Property", "cr_auto_theft": "Auto theft", "cr_larceny": "Larceny", "cr_burglary": "Burglary",
         "cr_violent_crime": "Violent", "cr_murder": "Murder", "cr_robbery": "Robbery", "cr_aggravated_assault": "Assault", "cr_rape": "Rape"}
MODS = {"high_college_enrollment": "college", "high_young_pop": "young", "high_sports": "sports"}
fig, axes = plt.subplots(1, 2, figsize=(13, 4.6), gridspec_kw={"width_ratios": [1, 1.25], "wspace": 0.55})
ax = axes[0]
mt = mt.sort_values("p")
for i, r in enumerate(mt.itertuples()):
    y = -i
    ax.plot([r.p, r.p_wy], [y, y], color=LIGHT, lw=2, zorder=1)
    ax.plot(r.p, y, "o", color=BLUE, ms=8, mec="white", mew=1.5, zorder=3)
    ax.plot(r.p_holm, y, "s", color=AQUA, ms=7, mec="white", mew=1.5, zorder=3)
    ax.plot(r.p_wy, y, "D", color=ORANGE, ms=7, mec="white", mew=1.5, zorder=3)
ax.set_yticks(-np.arange(len(mt))); ax.set_yticklabels([NAMES[o] for o in mt.outcome], color=INK)
ax.set_xscale("log"); ax.set_xlim(0.001, 1.2); ax.axvline(0.05, color=INK2, lw=0.8)
ax.set_title("Main outcomes (paper Tables 3 and 6)"); ax.set_xlabel("p-value (log scale)"); ax.grid(axis="y", visible=False)
from matplotlib.lines import Line2D
def mlegend(ax, items):
    hs = [Line2D([], [], marker=mk, color=c, ls="", ms=7, label=lab) for lab, mk, c in items]
    ax.legend(handles=hs, loc="upper center", bbox_to_anchor=(0.5, -0.16), ncol=3, fontsize=8, handletextpad=0.3, columnspacing=1.2)
mlegend(ax, [("as published", "o", BLUE), ("Holm, 9 outcomes", "s", AQUA), ("Westfall–Young permutation", "D", ORANGE)])
ax = axes[1]
h = het[het.reported].sort_values("p")
for i, r in enumerate(h.itertuples()):
    y = -i
    ax.plot([r.p, r.p_holm_all], [y, y], color=LIGHT, lw=2, zorder=1)
    ax.plot(r.p, y, "o", color=BLUE, ms=8, mec="white", mew=1.5, zorder=3)
    ax.plot(r.p_bh_all, y, "s", color=AQUA, ms=7, mec="white", mew=1.5, zorder=3)
    ax.plot(r.p_holm_all, y, "D", color=ORANGE, ms=7, mec="white", mew=1.5, zorder=3)
ax.set_yticks(-np.arange(len(h))); ax.set_yticklabels([f"{NAMES[r.outcome]} × {MODS[r.moderator]}" for r in h.itertuples()], color=INK)
ax.set_xscale("log"); ax.set_xlim(0.0001, 1.2); ax.axvline(0.05, color=INK2, lw=0.8)
ax.set_title("The 12 reported heterogeneity tests (of 45 run)"); ax.set_xlabel("p-value (log scale)"); ax.grid(axis="y", visible=False)
mlegend(ax, [("as published", "o", BLUE), ("Benjamini–Hochberg, all 45", "s", AQUA), ("Holm, all 45", "D", ORANGE)])
fig.savefig(OUT / "fig11_multiple_testing.png")
plt.close(fig)

# ---------------------------------------------------------------- Fig 12: unreported income / poverty interactions; arrest signs
arr = pd.read_csv(R / "mt_arrests.csv")
fig, axes = plt.subplots(1, 2, figsize=(13, 4.2), gridspec_kw={"width_ratios": [1, 1.1], "wspace": 0.35})
ax = axes[0]
rows = [(o, m) for o in ["cr_property_crime", "cr_larceny", "cr_burglary", "cr_auto_theft"] for m in ["high_hh_income", "high_poverty"]]
for i, (o, m) in enumerate(rows):
    r = het[(het.outcome == o) & (het.moderator == m)].iloc[0]
    c = BLUE if m == "high_hh_income" else ORANGE
    y = -i - (i // 2) * 0.6
    ax.plot([r.b - 1.96 * r.se, r.b + 1.96 * r.se], [y, y], color=c, lw=2, solid_capstyle="round")
    ax.plot(r.b, y, "o", color=c, ms=8, mec="white", mew=1.5, zorder=3)
    if i % 2 == 0:
        ax.text(-0.02, y - 0.5, NAMES[o], transform=ax.get_yaxis_transform(), ha="right", va="center", color=INK)
zero(ax, "x"); ax.set_yticks([]); ax.grid(axis="y", visible=False)
ax.set_title("Run by the authors' code, not reported:\nextra effect in richer vs poorer cities")
ax.set_xlabel("Interaction with legalization, " + Y_UNIT.lower())
ax.text(0.02, 0.985, "● high median income", color=BLUE, transform=ax.transAxes, ha="left", va="top", fontsize=8)
ax.text(0.02, 0.925, "● high poverty rate", color=ORANGE, transform=ax.transAxes, ha="left", va="top", fontsize=8)
ax = axes[1]
CR = {"auto_theft": "Auto theft", "burglary": "Burglary", "larceny": "Larceny", "property_crime": "Property (total)",
      "robbery": "Robbery", "stolen_property": "Stolen property", "fraud": "Fraud", "forgery": "Forgery",
      "embezzlement": "Embezzlement", "gambling": "Gambling", "drug": "Drugs", "vandalism": "Vandalism"}
g = arr[arr.crime.isin(CR)].groupby("crime").apply(lambda x: pd.Series({"pos": ((x.p < .05) & (x.b > 0)).sum(), "neg": ((x.p < .05) & (x.b < 0)).sum(), "n": x.p.notna().sum()}))
g = g.loc[list(CR)]
yy = -np.arange(len(g))
ax.barh(yy, g.pos, color=BLUE, height=0.6, label="significant increase")
ax.barh(yy, -g.neg, color=ORANGE, height=0.6, label="significant decrease")
ax.set_yticks(yy); ax.set_yticklabels([CR[c] for c in g.index], color=INK)
ax.axvline(0, color=INK2, lw=0.8); ax.grid(axis="y", visible=False)
ax.set_xlim(-9, 9); ax.set_xticks([-8, -4, 0, 4, 8]); ax.set_xticklabels(["8", "4", "0", "4", "8"])
ax.set_xlabel("Arrest regressions with p < 0.05 (of 16 per crime type)")
ax.set_title("Arrests: 16 regressions per crime type\n(4 age–sex groups × 4 specifications)")
ax.text(0.98, 0.03, "increase →", color=BLUE, transform=ax.transAxes, ha="right", fontsize=8)
ax.text(0.02, 0.03, "← decrease", color=ORANGE, transform=ax.transAxes, ha="left", fontsize=8)
fig.savefig(OUT / "fig12_unreported_tests.png")
plt.close(fig)
print("multiple-testing figures written")


# ================================================================ Round 2: new data and tests
def forest(axes, rows, outcomes, xlabel=Y_UNIT):
    ys = -np.arange(len(rows), dtype=float)
    for ax, (o, name) in zip(axes, outcomes.items()):
        for y, (lab, v, c) in zip(ys, rows):
            if o not in v or v[o] is None:
                continue
            b, se = v[o]
            ax.plot([b - 1.96 * se, b + 1.96 * se], [y, y], color=c, lw=2, solid_capstyle="round")
            ax.plot(b, y, "o", color=c, ms=8, mec="white", mew=1.5, zorder=3)
        zero(ax, "x"); ax.set_title(name); ax.grid(axis="y", visible=False); ax.set_xlabel(xlabel)
    axes[0].set_yticks(ys); axes[0].set_yticklabels([r[0] for r in rows], color=INK)
    for ax in axes[1:]: ax.tick_params(axis="y", length=0)


# ---------------------------------------------------------------- Fig 13: updated Crime Index (746 agencies, to 2026Q3)
if (R / "ci2026_estimates.csv").exists():
    ci = pd.read_csv(R / "ci2026_estimates.csv")
    O4 = {"property": "Property crime", "auto": "Auto theft", "larceny": "Larceny", "burglary": "Burglary"}
    def get(test, sample):
        x = ci[(ci.test == test) & (ci["sample"] == sample)]
        return {r.outcome: (r.estimate, r.se) for r in x.itertuples()}
    rows = [("Paper's cities, to 2024 (as published)", get("a_paper_spec", "(i-0) authors' cities, their pop"), BLUE),
            ("Same launch window (12 states), all 516 complete cities, to 2024", get("a_paper_spec", "(ii) all complete cities, to 2024"), ORANGE),
            ("Same, data to 2026Q3, window to +22 qtrs", get("a_paper_spec", "(iii) all complete, to 2026Q3, +22"), ORANGE),
            ("15 later-legalizing states (Sun–Abraham, 0–15 qtrs)", get("b_late_sunab", "late legalizers, strict completeness - ATT 0..15"), ORANGE),
            ("All 28 legalizing states (Sun–Abraham, 0–15 qtrs)", get("d_all_sunab", "all cohorts, strict completeness - ATT 0..15"), ORANGE)]
    fig, axes = plt.subplots(1, 4, figsize=(14, 3.6), sharey=True)
    forest(axes, rows, O4)
    fig.savefig(OUT / "fig13_updated_crime_index.png"); plt.close(fig)

# ---------------------------------------------------------------- Fig 14: 2005-2024 event study
if (R / "long_eventstudy_yearly.csv").exists():
    le = pd.read_csv(R / "long_eventstudy_yearly.csv")
    fig, axes = plt.subplots(1, 4, figsize=(14, 3.6), gridspec_kw={"wspace": 0.3})
    for ax, (o, name) in zip(axes, OUTCOMES.items()):
        d = le[le.outcome == o].rename(columns={"year": "k"})
        ax.axvspan(-1.5, -0.5, color="#f3f3f3", lw=0, zorder=0)
        es_panel(ax, d, BLUE, ms=5)
        zero(ax); ax.axvline(-0.5, color=INK2, lw=0.8)
        ax.set_title(name); ax.set_xlabel("Years since launch (−14 ≈ 2005)")
    axes[0].set_ylabel(Y_UNIT)
    fig.savefig(OUT / "fig14_long_event_study_2005.png"); plt.close(fig)

# ---------------------------------------------------------------- Fig 15: placebo launch dates 2008-2014
if (R / "placebo_dates.csv").exists():
    pl = pd.read_csv(R / "placebo_dates.csv")
    real_b = {"cr_property_crime": 73.9, "cr_auto_theft": 23.8, "cr_larceny": 42.5, "cr_burglary": 7.58}
    fig, axes = plt.subplots(1, 4, figsize=(14, 3.2), gridspec_kw={"wspace": 0.3})
    for ax, (o, name) in zip(axes, OUTCOMES.items()):
        x = pl[pl.outcome == o]
        ax.scatter(x.fake_first.map(lambda t: 2005 + (t - 1) / 4), x.b, s=30, color=GRAY, edgecolor="white", lw=0.8, zorder=3)
        ax.axhline(real_b[o], color=BLUE, lw=2)
        ax.text(0.02, real_b[o], "paper's estimate", transform=ax.get_yaxis_transform(), va="bottom", fontsize=8, color=INK)
        zero(ax); ax.set_title(name); ax.set_xlabel("First fake launch date")
        lo = min(x.b.min(), 0); ax.set_ylim(lo - 0.15 * (real_b[o] - lo), real_b[o] * 1.25)
    axes[0].set_ylabel("Estimate at fake date\n" + Y_UNIT)
    fig.savefig(OUT / "fig15_placebo_dates.png"); plt.close(fig)

# ---------------------------------------------------------------- Fig 16: event time vs calendar time
if (R / "timing_gap_by_group.csv").exists():
    tg = pd.read_csv(R / "timing_gap_by_group.csv")
    groups = ["2019 (PA RI IN NH OR)", "2020 (CO IL TN)", "2021Q1 (MI VA)", "2021Q3-22 (AZ WY CT AR NY)", "2023-24 (MA OH KY NC)"]
    fig, axes = plt.subplots(len(groups), 2, figsize=(11, 10), sharex=True, gridspec_kw={"hspace": 0.35})
    for j, (o, name) in enumerate([("gap_cr_property_crime", "Property crime"), ("gap_cr_auto_theft", "Auto theft")]):
        for i, g in enumerate(groups):
            ax = axes[i, j]; s = tg[tg.grp == g].sort_values("running_quarter")
            t = 2018 + (s.running_quarter - 1) / 4
            sm = s[o].rolling(4, center=True, min_periods=2).mean()
            ax.plot(t, s[o], color=BLUE, lw=0.8, alpha=0.35); ax.plot(t, sm, color=BLUE, lw=2)
            l0, l1 = s.launch.iloc[0], s.last_launch.iloc[0]
            ax.axvspan(2018 + (l0 - 1) / 4, 2018 + (l1 - 1) / 4 + 0.05, color=ORANGE, alpha=0.25, lw=0)
            ax.axvline(2018 + (l0 - 1) / 4, color=ORANGE, lw=1.5)
            zero(ax)
            if j == 0: ax.set_ylabel(g.replace(" (", "\n("), fontsize=8, color=INK)
            if i == 0: ax.set_title(name)
    for ax in axes[-1]: ax.set_xlabel("Calendar year")
    fig.text(0.5, 0.005, "Blue: legalizing group minus never-legalized states (crimes per 100k per quarter, 2018 = 0). Orange: the group's launch quarter(s).",
             ha="center", fontsize=8, color=INK2)
    fig.savefig(OUT / "fig16_launch_vs_calendar.png"); plt.close(fig)

# ---------------------------------------------------------------- Fig 17: synthetic DiD
if (R / "synthdid_by_cohort.csv").exists():
    sd = pd.read_csv(R / "synthdid_by_cohort.csv"); sp = pd.read_csv(R / "synthdid_pooled.csv")
    fig, axes = plt.subplots(1, 4, figsize=(14, 3.6), sharey=True)
    cohorts = sorted(sd.cohort_t.unique())
    lab = [f"{int(r.cohort_year)}Q{int(r.cohort_q)} cohort ({int(r.N1)} cities)" for r in sd.drop_duplicates("cohort_t").sort_values("cohort_t").itertuples()]
    for ax, (o, name) in zip(axes, OUTCOMES.items()):
        x = sd[sd.outcome == o].sort_values("cohort_t"); p = sp[sp.outcome == o].iloc[0]
        for i, r in enumerate(x.itertuples()):
            ax.plot([r.sdid - 1.96 * r.sdid_se, r.sdid + 1.96 * r.sdid_se], [-i, -i], color=GRAY, lw=2, solid_capstyle="round")
            ax.plot(r.sdid, -i, "o", color=GRAY, ms=7, mec="white", mew=1.2, zorder=3)
            ax.plot(r.did, -i, "|", color=INK2, ms=10, mew=1.5, zorder=4)
        y = -len(x) - 0.6
        ax.plot([p.sdid - 1.96 * p.sdid_se, p.sdid + 1.96 * p.sdid_se], [y, y], color=ORANGE, lw=2, solid_capstyle="round")
        ax.plot(p.sdid, y, "o", color=ORANGE, ms=8, mec="white", mew=1.5, zorder=3)
        ax.plot(p.did, y, "|", color=INK2, ms=12, mew=1.5, zorder=4)
        zero(ax, "x"); ax.set_title(name); ax.grid(axis="y", visible=False); ax.set_xlabel(Y_UNIT)
        if ax is axes[0]:
            ax.set_yticks(list(-np.arange(len(x))) + [y]); ax.set_yticklabels(lab + ["Pooled (weighted)"], color=INK)
    axes[-1].text(1.0, -0.2, "dot: synthetic DiD (95% CI)   |: plain DiD on the same balanced sample", transform=axes[-1].transAxes, ha="right", fontsize=8, color=INK2)
    fig.savefig(OUT / "fig17_synthetic_did.png"); plt.close(fig)

# ---------------------------------------------------------------- Fig 18: dose-response across states
if (R / "dose_by_state.csv").exists():
    ds = pd.read_csv(R / "dose_by_state.csv")
    fig, axes = plt.subplots(1, 4, figsize=(14, 3.8), gridspec_kw={"wspace": 0.3})
    for ax, o, name in zip(axes, ["property", "auto", "larceny", "burglary"], ["Property crime", "Auto theft", "Larceny", "Burglary"]):
        x = ds[ds.outcome == o]
        for r in x.itertuples():
            c = BLUE if r.paper_cohort else ORANGE
            ax.plot([r.hpa, r.hpa], [r.b - 1.96 * r.se, r.b + 1.96 * r.se], color=c, lw=1, alpha=0.4)
            ax.plot(r.hpa, r.b, "o", color=c, ms=7, mec="white", mew=1.2, zorder=3)
            ax.text(r.hpa + 4, r.b, r.state, fontsize=7, color=INK2, va="center")
        k = np.polyfit(x.hpa, x.b, 1); xx = np.array([0, x.hpa.max() * 1.05])
        ax.plot(xx, np.polyval(k, xx), color=GRAY, lw=1.5, ls="--")
        zero(ax); ax.set_title(name); ax.set_xlabel("Online bets per adult per quarter ($)")
    axes[0].set_ylabel("State's effect vs never-legalized\n" + Y_UNIT)
    axes[0].legend(handles=[Line2D([], [], marker="o", color=c, ls="", ms=7, label=l) for l, c in [("Paper's treated states", BLUE), ("Later legalizers", ORANGE)]],
                   loc="upper left", fontsize=8, frameon=False, handletextpad=0.2)
    fig.savefig(OUT / "fig18_dose_response.png"); plt.close(fig)
print("round-2 figures written")
