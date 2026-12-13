"""make_nre.py - Builds NRE_Workbook.xlsx and the CSV exports (section 15).
R1 = initial estimate (before A3_FINAL), R2 = revised estimate (after results).
Edit the R2 hours/comments when new evidence is available, then rerun."""
import csv, os
from openpyxl import Workbook
from openpyxl.styles import Font

RE, RT = 100, 60                      # pedagogical rates [$/h]
OUT = os.path.dirname(os.path.abspath(__file__))

# id, task, role, hours R1, assumption/evidence, owner
WBS = [
 ("1.1", "Specification and freeze of A3_FINAL", "E", 8, "Spec from report sections 6 and 9", "Team"),
 ("1.2", "Model cleanup and parameterization", "E", 6, "Models already parameterized", "Team"),
 ("2.1", "IP packaging (Model Composer IP catalog)", "E", 6, "Standard MC export flow", "Team"),
 ("2.2", "AXI4-Stream data and AXI-Lite control wrapper", "E", 16, "No AXI in current DUT", "Team"),
 ("3.1", "IP Integrator block design (Zynq PS + IP)", "E", 12, "Typical first Zynq integration", "Team"),
 ("3.2", "Clocking, reset and constraints", "E", 6, "Single 100 MHz domain assumed", "Team"),
 ("3.3", "Implementation, bitstream and timing closure", "E", 10, "Timing margin unknown at R1", "Team"),
 ("4.1", "Software driver and test application", "E", 16, "Bare-metal driver", "Team"),
 ("5.1", "Hardware validation on board", "T", 16, "Board tests with 2000-sample set", "Technician"),
 ("5.2", "Regression suite (MATLAB vs hardware)", "E", 10, "Reuse export_results.m", "Team"),
 ("6.1", "Documentation and user guide", "E", 8, "README/EVIDENCE_INDEX reused", "Team"),
 ("6.2", "Technical reviews and management", "E", 6, "Two design reviews", "Team"),
]
# Extra NRE attributable to the optimization (A1 -> A3): id, task, role, hours
OPT = [
 ("O.1", "RLA derivation and MATLAB reference", "E", 12),
 ("O.2", "Cut-set retiming design and A2-A3 equivalence", "E", 10),
 ("O.3", "Finite-precision study (chapter 11)", "E", 12),
 ("O.4", "Extra timing analysis and validation", "E", 6),
]
# R2 revisions: id -> (new hours, change comment); filled after synthesis results
R2 = {
 "1.1": (6, "Formats fixed by chapter 11 study (P1_TRUNC), spec simpler"),
 "3.2": (4, "Single 100 MHz domain confirmed; A3 WNS +5.1 ns"),
 "3.3": (5, "A3_FINAL WNS +5.14 ns at 10 ns post-synthesis: little closure effort"),
 "5.1": (20, "No post-implementation/board validation yet: more test time"),
 "5.2": (8, "Bit-exact automated validation scripts already exist"),
 "2.2": (20, "DUT has 7 outputs (y, e, w0..w4): AXI-Lite readout of weights added"),
}
MAINT_FRAC = 0.15                    # yearly maintenance as a fraction of NRE
YEARS = 3

def rate(r): return RE if r == "E" else RT

def rows(rev):
    out = []
    for i, t, r, h, a, o in WBS:
        hh, c = (R2.get(i, (h, "")) if rev == "R2" else (h, ""))
        out.append([i, t, "Engineer" if r == "E" else "Technician", hh, rate(r), hh*rate(r), a, o, c])
    return out

wb = Workbook(); ws = wb.active; ws.title = "Assumptions"
assum = [("R_E [$/h]", RE), ("R_T [$/h]", RT), ("Maintenance per year [% NRE]", MAINT_FRAC*100),
         ("Years", YEARS), ("FPGA class M [$/unit]", 120), ("FPGA class S [$/unit]", 85),
         ("Delta C_unit [$]", 35), ("alpha (reuse)", 0.30)]
ws.append(["parameter", "value"])
for a in assum: ws.append(list(a))
hdr = ["activity_id", "task", "role", "hours", "rate", "cost", "assumption_evidence", "owner", "revision_comment"]
tot = {}
for rev in ("R1", "R2"):
    s = wb.create_sheet(f"NRE_{rev}"); s.append(hdr)
    r = rows(rev)
    for x in r: s.append(x)
    tot[rev] = sum(x[5] for x in r)
    s.append(["", "TOTAL C_NRE", "", sum(x[3] for x in r), "", tot[rev]])
    with open(os.path.join(OUT, f"NRE_{rev}.csv"), "w", newline="") as f:
        w = csv.writer(f); w.writerow(hdr); w.writerows(r)
c_opt = sum(h*rate(r) for _, _, r, h in OPT)
s = wb.create_sheet("Revision_Comparison")
s.append(["metric", "R1", "R2"])
s.append(["C_NRE [$]", tot["R1"], tot["R2"]])
s.append(["C_maint 3 years [$]", tot["R1"]*MAINT_FRAC*YEARS, tot["R2"]*MAINT_FRAC*YEARS])
s.append(["C_LC,eng [$]", tot["R1"]*(1+MAINT_FRAC*YEARS), tot["R2"]*(1+MAINT_FRAC*YEARS)])
s.append(["C_opt [$]", c_opt, c_opt])
s.append(["V_BE = C_opt / 35 [units]", c_opt/35, c_opt/35])
for f in (0.75, 1.0, 1.25):
    s.append([f"V_BE with {f} C_opt", f*c_opt/35, f*c_opt/35])
s2 = wb.create_sheet("Optimization_Cost"); s2.append(["activity_id", "task", "role", "hours", "rate", "cost"])
for i, t, r, h in OPT: s2.append([i, t, r, h, rate(r), h*rate(r)])
for sh in wb.worksheets:
    for c in sh[1]: c.font = Font(bold=True)
wb.save(os.path.join(OUT, "NRE_Workbook.xlsx"))
with open(os.path.join(OUT, "NRE_change_log.csv"), "w", newline="") as f:
    w = csv.writer(f); w.writerow(["activity_id", "hours_R1", "hours_R2", "reason_evidence"])
    for i, (h2, c) in R2.items():
        h1 = next(x[3] for x in WBS if x[0] == i); w.writerow([i, h1, h2, c])
print("C_NRE R1 =", tot["R1"], " R2 =", tot["R2"], " C_opt =", c_opt, " V_BE =", round(c_opt/35))
