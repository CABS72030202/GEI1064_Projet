"""collect_results.py - Regenerate the timing / resource / validation CSVs and the critical-path notes.

Sources (all produced by the project scripts, nothing typed by hand):
  synthesis/<ARCH>/timing_paths.rpt, timing_paths_300.rpt, utilization.rpt   (run_synth.tcl, Vivado 2022.2 OOC)
  data/<ARCH>_metrics.mat                     (MATLAB vs Model Composer validation, A0..A3)
  data/csv/chapter11_precision.csv, chapter11_mc_validation.csv   (precision variants)
  data/csv/cross_flow_comparison_draft.csv    (lab rows, original + reproduced)
Outputs:
  data/csv/timing_comparison.csv, resource_comparison.csv, architecture_summary.csv,
  A0_A3_comparison.csv, cross_flow_comparison.csv, operator_delays.csv, critical_path_blocks.csv
  notes/critical_paths.md
Usage: python -I synthesis/collect_results.py
"""
import csv
import os
import re
from collections import OrderedDict

import scipy.io as sio

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CSV = os.path.join(ROOT, "data", "csv")
TCLK = 10.0

ARCHS = OrderedDict([  # arch: (latency cycles, D1, D2)
    ("A0", (2, "N/A", "N/A")), ("A1", (2, 0, 0)), ("A2", (2, 5, 3)), ("A3", (4, 5, 3)),
    ("A3_P0", (4, 5, 3)), ("A3_P1_TRUNC", (4, 5, 3)), ("A3_P1_ROUND", (4, 5, 3)), ("A3_P2", (4, 5, 3))])
MAIN = ["A0", "A1", "A2", "A3"]

NOISE = re.compile(r"(comp\d+|core_instance\d+|U0|i_synth|.*_reg\[.*|.*srl.*|reg_array.*|partial_one.*|"
                   r"fde_used.*|op_mem.*|latency.*|i_mult|i_baseblox.*|.*\..*|.*_net.*|xst_addsub|multOp|"
                   r"[A-Z]+\[?\d*\]?|O|Q|D|C|S|no|CO\[\d\]|U0_i_\d+|inp_carry.*|.*_i_\d+|carry_simple_\d+|\w*\[\d+\])$")


# ----------------------------------------------------------------------------- report parsing
def read(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def split_paths(text):
    idx = [m.start() for m in re.finditer(r"^Slack", text, re.M)]
    return [text[a:b] for a, b in zip(idx, idx[1:] + [len(text)])]


def block_of(resource):
    m = re.search(r"_dut/(\S+)", resource)
    if not m:
        return None
    segs = m.group(1).split("/")
    keep = [s for s in segs if not NOISE.match(s)]
    return "/".join(keep) if keep else segs[0]


def parse_path(p):
    """Header fields and the arrival-section elements [(kind, type, incr, block)]."""
    d = {}
    d["slack"] = float(re.search(r"Slack \((?:MET|VIOLATED)\)\s*:\s*(-?[\d.]+)ns", p).group(1))
    m = re.search(r"Data Path Delay:\s*([\d.]+)ns\s*\(logic ([\d.]+)ns.*?route ([\d.]+)ns", p)
    d["dpd"], d["logic"], d["route"] = (float(x) for x in m.groups())
    m = re.search(r"Logic Levels:\s*(\d+)\s*(?:\((.*)\))?", p)
    d["levels"], d["level_cells"] = int(m.group(1)), (m.group(2) or "")
    d["src"] = re.search(r"Source:\s*(\S+)", p).group(1)
    d["dst"] = re.search(r"Destination:\s*(\S+)", p).group(1)
    sections = p.split("-------------------------------------------------------------------    -------------------")
    arrival = sections[2] if len(sections) > 2 else ""
    elems, pending = [], None
    for line in arrival.splitlines():
        m0 = re.match(r"^\s+(\w+) \((Prop_[^)]*)\)\s*$", line)
        if m0:
            pending = m0.group(1)
            continue
        m1 = re.match(r"^\s+(?:(net) \([^)]*\)|(\w+) \((?:Prop|Setup)[^)]*\))?\s+(-?[\d.]+)\s+(-?[\d.]+)\s+[rf]?\s+(\S+)", line)
        if not m1:
            continue
        kind = "net" if m1.group(1) else "cell"
        ctype = "net" if kind == "net" else (m1.group(2) or pending or "?")
        pending = None
        elems.append((kind, ctype, float(m1.group(3)), block_of(m1.group(5))))
    d["elems"] = elems
    return d


def group_by_block(elems):
    """Ordered block -> {cells: {type: n}, cell_ns, route_ns}; net delay is charged to the block it enters."""
    g = OrderedDict()
    for kind, ctype, incr, blk in elems:
        if blk is None:
            continue
        e = g.setdefault(blk, {"cells": OrderedDict(), "cell_ns": 0.0, "route_ns": 0.0, "in_net": None,
                               "by_type": {}})
        if kind == "net":
            e["route_ns"] += incr
            if e["in_net"] is None:
                e["in_net"] = incr
        else:
            e["cells"][ctype] = e["cells"].get(ctype, 0) + 1
            e["cell_ns"] += incr
            e["by_type"][ctype] = e["by_type"].get(ctype, 0.0) + incr
    return g


def classify(blocks):
    """Class from the combinational blocks (start and end registers excluded)."""
    start = blocks[0] if blocks else ""
    blocks = blocks[1:-1] if len(blocks) > 2 else blocks
    cats = []
    rules = [("FIR", r"(^|/)(fir|mult\d|add\d|conv_y|xd\d|pipe_[pa])"), ("error", r"(sub_e|conv_e|d_align)"),
             ("RLA", r"(rla_|u_d\d|d1_e|pipe_s)"), ("weight-update", r"(upd_|conv_u|conv_w|w_reg|d2_w|w_stor|w_fb|cmult)")]
    for name, rx in rules:
        if any(re.search(rx, b) for b in blocks):
            cats.append(name)
    label = cats[0] if len(cats) == 1 else "mixed (" + " + ".join(cats) + ")"
    if "pipe_" in start:
        label += ", from retiming register"
    return label


def chain(blocks):
    n_m = sum(1 for b in blocks if re.search(r"mult", b))
    n_a = sum(1 for b in blocks if re.search(r"(add\d|sub_e|upd_add|rla_add)", b))
    return f"{n_m} mult + {n_a} add/sub"


def util(text, name):
    m = re.search(r"^\|\s*" + re.escape(name) + r"\*?\s*\|\s*([\d.]+)", text, re.M)
    return int(float(m.group(1))) if m else 0


# ----------------------------------------------------------------------------- collection
def collect():
    R = OrderedDict()
    for a in ARCHS:
        d = os.path.join(HERE, a)
        paths = [parse_path(p) for p in split_paths(read(os.path.join(d, "timing_paths.rpt")))]
        wp = paths[0]
        wp["groups"] = group_by_block(wp["elems"])
        wp["blocks"] = list(wp["groups"].keys())
        f300 = os.path.join(d, "timing_paths_300.rpt")
        distinct = []
        if os.path.exists(f300):
            seen = set()
            for p in split_paths(read(f300)):
                q = parse_path(p)
                blocks = list(group_by_block(q["elems"]).keys())
                sig = tuple(blocks[1:-1])          # combinational chain only
                if sig not in seen:
                    seen.add(sig)
                    q["blocks"] = blocks
                    distinct.append(q)
                if len(distinct) >= 3:
                    break
        ut = read(os.path.join(d, "utilization.rpt"))
        R[a] = dict(path=wp, distinct=distinct, lut=util(ut, "Slice LUTs"), ff=util(ut, "Slice Registers"),
                    dsp=util(ut, "DSPs"), bram=util(ut, "Block RAM Tile"))
    return R


def operator_delays(R):
    """T_M: DSP48E1 cell + its input net (A0 and A1 worst paths). T_A: add1..add4 of A1 (cells + input net)."""
    tm = []
    for a in ("A0", "A1"):
        for blk, g in R[a]["path"]["groups"].items():
            if "DSP48E1" in g["cells"]:
                tm.append((a, blk, g["cell_ns"] + g["route_ns"]))
    ta = []
    for blk, g in R["A1"]["path"]["groups"].items():
        if re.search(r"(^|/)add[1-4]$", blk):
            # adder only: net entering the adder + LUT2 (operand) + CARRY4 chain; the LUTs after the
            # carry chain (saturation/convert logic merged into the add4 instance) are excluded
            t = (g["in_net"] or 0.0) + g["by_type"].get("LUT2", 0.0) + g["by_type"].get("CARRY4", 0.0)
            ta.append(("A1", blk, t))
    TM = sum(x[2] for x in tm) / len(tm)
    TA = sum(x[2] for x in ta) / len(ta)
    return TM, TA, tm, ta


def metrics(a):
    f = os.path.join(ROOT, "data", f"{a}_metrics.mat")
    M = sio.loadmat(f, squeeze_me=True, struct_as_record=False)["M"]
    out = {"emax_y": M.y.Emax, "mse_y": M.y.MSE}
    for k in ("e", "w"):
        if hasattr(M, k):
            out[f"emax_{k}"], out[f"mse_{k}"] = getattr(M, k).Emax, getattr(M, k).MSE
    if hasattr(M, "conv_mc"):
        out["mse_ss"], out["ge_db"] = M.conv_mc.MSE_ss, M.conv_mc.Ge
    return out


def precision_metrics(cfg):
    prec = {r["configuration"]: r for r in csv.DictReader(open(os.path.join(CSV, "chapter11_precision.csv")))}
    val = {r["configuration"]: r for r in csv.DictReader(open(os.path.join(CSV, "chapter11_mc_validation.csv")))}
    v, p = val[cfg], prec[cfg]
    ey, ee, ew = float(v["Emax_y"]), float(v["Emax_e"]), float(v["Ew_max"])
    # MC vs bit-true rla_fx: Emax = 0 implies MSE = 0
    return {"emax_y": ey, "mse_y": 0.0 if ey == 0 else "N/A", "emax_e": ee, "mse_e": 0.0 if ee == 0 else "N/A",
            "emax_w": ew, "mse_ss": float(p["MSE_ss"]), "ge_db": float(p["Ge_dB"])}


def fmt(x, nd=3):
    return f"{x:.{nd}f}" if isinstance(x, float) else x


def write_csv(name, header, rows):
    with open(os.path.join(CSV, name), "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)


# ----------------------------------------------------------------------------- outputs
def main():
    R = collect()
    TM, TA, tm, ta = operator_delays(R)
    T_inf = {"A0": "N/A", "A1": 2 * TM + 6 * TA, "A2": (2 * TM + 8 * TA) / 8, "A3": (2 * TM + 8 * TA) / 8}

    def fmax(a):
        return 1000.0 / (TCLK - R[a]["path"]["slack"])

    write_csv("operator_delays.csv", ["operator", "architecture", "block", "delay_ns"],
              [["T_M", a, b, f"{v:.3f}"] for a, b, v in tm] + [["T_A", a, b, f"{v:.3f}"] for a, b, v in ta] +
              [["T_M_mean", "", "", f"{TM:.3f}"], ["T_A_mean", "", "", f"{TA:.3f}"]])

    write_csv("timing_comparison.csv",
              ["architecture", "target_clock_ns", "critical_path_ns", "wns_ns", "estimated_fmax_mhz", "startpoint",
               "endpoint", "logic_levels", "dominant_operator_chain", "timing_pass"],
              [[a, TCLK, R[a]["path"]["dpd"], R[a]["path"]["slack"], f"{fmax(a):.2f}", R[a]["path"]["src"],
                R[a]["path"]["dst"], R[a]["path"]["levels"],
                " > ".join(R[a]["path"]["blocks"]) + f" [{chain(R[a]['path']['blocks'])}]",
                "yes" if R[a]["path"]["slack"] >= 0 else "no"] for a in MAIN])

    write_csv("resource_comparison.csv",
              ["architecture", "lut", "ff", "dsp", "bram", "latency_cycles", "estimated_fmax_mhz"],
              [[a, R[a]["lut"], R[a]["ff"], R[a]["dsp"], R[a]["bram"], ARCHS[a][0], f"{fmax(a):.2f}"] for a in MAIN])

    rows = []
    for a in MAIN:
        m = metrics(a)
        rows.append([a, R[a]["path"]["dpd"], R[a]["path"]["slack"], f"{fmax(a):.2f}", ARCHS[a][0], R[a]["lut"],
                     R[a]["ff"], R[a]["dsp"], R[a]["bram"], m["emax_y"], m["mse_y"], m.get("emax_e", "N/A"),
                     m.get("mse_e", "N/A"), m.get("emax_w", "N/A")])
    write_csv("architecture_summary.csv",
              ["architecture", "critical_path_ns", "wns_ns", "fmax_mhz", "latency_cycles", "lut", "ff", "dsp", "bram",
               "max_output_error", "mse_output", "max_error_difference", "mse_error", "max_weight_difference"], rows)

    rows = []
    for a in ARCHS:
        m = metrics(a) if a in MAIN else precision_metrics(a[3:])
        tib = T_inf.get(a, T_inf["A3"])
        rows.append([a, ARCHS[a][1], ARCHS[a][2], ARCHS[a][0], R[a]["path"]["dpd"], R[a]["path"]["slack"],
                     f"{fmax(a):.2f}", "yes" if R[a]["path"]["slack"] >= 0 else "no", R[a]["lut"], R[a]["ff"],
                     R[a]["dsp"], R[a]["bram"], m["emax_y"], m["mse_y"], m.get("mse_e", "N/A"),
                     m.get("emax_w", "N/A"), fmt(m.get("mse_ss", "N/A"), 6), fmt(m.get("ge_db", "N/A"), 2),
                     fmt(tib, 3)])
    write_csv("A0_A3_comparison.csv",
              ["architecture", "D1", "D2", "latency_cycles", "critical_path_ns", "wns_ns", "fmax_mhz", "timing_pass",
               "lut", "ff", "dsp", "bram", "emax_y", "mse_y", "mse_e", "ew_max", "mse_ss", "ge_db",
               "iteration_bound_ns"], rows)

    # Cross-flow: final columns from the draft; Model Composer rows refreshed from the reports
    draft = list(csv.DictReader(open(os.path.join(CSV, "cross_flow_comparison_draft.csv"))))
    mc_map = {"MC_A0_FIR": "A0", "MC_A1_LMS": "A1", "MC_A2_RLA": "A2", "MC_A3_RETIMED": "A3"}
    out = []
    for r in draft:
        if r["implementation_id"] in mc_map:
            a = mc_map[r["implementation_id"]]
            f = min(100.0, fmax(a))
            r.update(critical_path_ns=R[a]["path"]["dpd"], wns_ns=R[a]["path"]["slack"], fmax_mhz=f"{fmax(a):.2f}",
                     lut=R[a]["lut"], ff=R[a]["ff"], dsp=R[a]["dsp"], bram=R[a]["bram"], throughput_Msps=f"{f:.2f}")
        ii = r["II"]
        if re.fullmatch(r"\d+", ii):
            tps = f"{1 / int(ii):.4f}"
        else:
            lo, hi = (int(x) for x in ii.split("-"))
            tps = f"{1 / hi:.4f}-{1 / lo:.4f}"
        out.append([r["implementation_id"], r["flow"], r["source_activity"], r["algorithm_variant"],
                    r["numeric_format"], r["target_fpga"], r["clock_constraint_ns"], r["synthesis_stage"],
                    r["latency_cycles"], ii, tps, r["critical_path_ns"], r["wns_ns"], r["fmax_mhz"], r["lut"],
                    r["ff"], r["dsp"], r["bram"], r["source_report"], r["original_or_reproduced"],
                    r["directly_comparable"], r["throughput_Msps"]])
    write_csv("cross_flow_comparison.csv",
              ["implementation_id", "flow", "source_activity", "algorithm_variant", "numeric_format", "target_fpga",
               "clock_constraint_ns", "synthesis_stage", "latency_cycles", "initiation_interval",
               "throughput_samples_per_cycle", "critical_path_ns", "wns_ns", "fmax_mhz", "lut", "ff", "dsp", "bram",
               "source_report", "original_or_reproduced", "directly_comparable", "throughput_msps"], out)

    models = {"A0": "A0_FIR", "A1": "A1_LMS", "A2": "A2_RLA", "A3": "A3_Retimed"}
    write_csv("critical_path_blocks.csv", ["architecture", "model", "block"],
              [[a, models[a], b] for a in MAIN for b in R[a]["path"]["blocks"]])
    write_notes(R, TM, TA, tm, ta, T_inf, fmax)
    print(f"T_M = {TM:.3f} ns, T_A = {TA:.3f} ns; T_inf A1 = {T_inf['A1']:.3f} ns, A2/A3 = {T_inf['A2']:.3f} ns")


def path_table(p):
    lines = ["| Block | Cells | Cell delay (ns) | Route into block (ns) | Total (ns) |", "|---|---|---|---|---|"]
    for blk, g in p["groups"].items() if "groups" in p else group_by_block(p["elems"]).items():
        cells = ", ".join(f"{t}×{n}" if n > 1 else t for t, n in g["cells"].items()) or "-"
        lines.append(f"| {blk} | {cells} | {g['cell_ns']:.3f} | {g['route_ns']:.3f} | "
                     f"{g['cell_ns'] + g['route_ns']:.3f} |")
    return "\n".join(lines)


def write_notes(R, TM, TA, tm, ta, T_inf, fmax):
    L = ["# Critical-path analysis (Model Composer netlists, Vivado 2022.2 OOC synthesis)", "",
         "Part xc7k160tfbg676-3, clock 10 ns on `clk`, post-synthesis (unplaced: net delays are Vivado estimates).",
         "Generated by `synthesis/collect_results.py` from `synthesis/<ARCH>/timing_paths*.rpt`.",
         "Block delays: cell delays of the cells inside the block + the net entering the block "
         "(the first block also carries the clock-to-Q of its register). Fmax = 1000 / (10 − WNS).", "",
         "## Summary", "",
         "| Arch | WNS (ns) | Path (ns) | Logic / route (ns) | Levels | Fmax (MHz) | Class | Operator chain |",
         "|---|---|---|---|---|---|---|---|"]
    for a in ARCHS:
        p = R[a]["path"]
        L.append(f"| {a} | {p['slack']:.3f} | {p['dpd']:.3f} | {p['logic']:.3f} / {p['route']:.3f} | {p['levels']} | "
                 f"{fmax(a):.1f} | {classify(p['blocks'])} | {chain(p['blocks'])} |")
    for a in ARCHS:
        p = R[a]["path"]
        L += ["", f"## {a}", "",
              f"- WNS {p['slack']:.3f} ns, data path {p['dpd']:.3f} ns (logic {p['logic']:.3f}, route {p['route']:.3f}), "
              f"{p['levels']} logic levels ({p['level_cells']})",
              f"- Startpoint: `{p['src']}`", f"- Endpoint: `{p['dst']}`",
              f"- Blocks: {' → '.join(p['blocks'])}", f"- Class: {classify(p['blocks'])}", "", path_table(p)]
        if a in ("A2", "A3") and R[a]["distinct"]:
            L += ["", f"### {a}: worst distinct paths (different combinational block chains, from timing_paths_300.rpt)", "",
                  "| Rank | Slack (ns) | Path (ns) | Levels | Blocks | Class |", "|---|---|---|---|---|---|"]
            for i, q in enumerate(R[a]["distinct"], 1):
                L.append(f"| {i} | {q['slack']:.3f} | {q['dpd']:.3f} | {q['levels']} | {' → '.join(q['blocks'])} | "
                         f"{classify(q['blocks'])} |")
    L += ["", "## Operator delays", "",
          "T_M = DSP48E1 cell delay + the net entering the DSP, on the worst paths of A0 and A1.",
          "T_A = net entering the adder + its LUT2 + CARRY4 chain, for add1..add4 of the A1 worst path (LUTs after the carry chain of add4, which belong to the saturation/convert logic, are excluded).", "",
          "| Operator | Arch | Block | Delay (ns) |", "|---|---|---|---|"]
    L += [f"| T_M | {a} | {b} | {v:.3f} |" for a, b, v in tm]
    L += [f"| T_A | {a} | {b} | {v:.3f} |" for a, b, v in ta]
    L += ["", f"**T_M = {TM:.3f} ns, T_A = {TA:.3f} ns**", "",
          "Iteration bounds (loop delay / delay elements in the loop):", "",
          f"- A1: T∞ = 2·T_M + 6·T_A = {T_inf['A1']:.3f} ns (one register in the LMS loop) "
          f"→ cannot run at 10 ns without retiming the loop",
          f"- A2, A3: T∞ = (2·T_M + 8·T_A) / 8 = {T_inf['A2']:.3f} ns (D1 + D2 = 8 delays in the relaxed loop)",
          "- A0: N/A (no recursion)", ""]
    with open(os.path.join(ROOT, "notes", "critical_paths.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(L))


if __name__ == "__main__":
    main()
