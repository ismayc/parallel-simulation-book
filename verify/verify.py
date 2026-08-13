#!/usr/bin/env python3
"""Verify the Python results printed in the book against live computation.

Re-executes the book's static Python claims: the bit-operation demos in
Appendix B, the toy-generator walk-through in Appendix C, and the parallel
sim_template runs from Chapters 3/4 and Appendix A.

Run from the repository root:  python3 verify/verify.py
Exits non-zero on any mismatch.
"""
import os, shutil, subprocess, sys, tempfile

fails = 0
def check(label, got, want):
    global fails
    ok = got == want
    print(f"{label:<52} {'PASS' if ok else 'FAIL'}")
    if not ok:
        print("  got:  ", got)
        print("  want: ", want)
        fails += 1

# ---- Appendix B: bit operations (static in the book)
check("App B bin() of 3, 15, 203",
      [bin(3), bin(15), bin(203)], ["0b11", "0b1111", "0b11001011"])
check("App B AND demo", [bin(7), bin(201), bin(7 & 201)],
      ["0b111", "0b11001001", "0b1"])
check("App B OR/XOR demo",
      [bin(15), bin(33), bin(15 | 33), bin(15 ^ 33)],
      ["0b1111", "0b100001", "0b101111", "0b101110"])
check("App B shifts", [bin(301), bin(301 >> 3), bin(295), bin(295 << 3)],
      ["0b100101101", "0b100101", "0b100100111", "0b100100111000"])

def xorshifted(x, a, b):
    return ((x >> a) ^ x) >> b
check("App B xorshifted(240, 2, 3) walk-through",
      [bin(240), bin(240 >> 2), bin((240 >> 2) ^ 240),
       bin(((240 >> 2) ^ 240) >> 3), bin(xorshifted(240, 2, 3))],
      ["0b11110000", "0b111100", "0b11001100", "0b11001", "0b11001"])

# ---- Appendix C: toy PCG8 walk-through (static in the book)
new_state = (42 * 45 + 77) % 256
check("App C first LCG update = 175", new_state, 175)
mixed = ((175 >> 2) ^ 175) >> 3
check("App C first xorshift = 16", mixed, 16)
output = (16 >> 5) | (16 << 3)
check("App C first output = 128", output, 128)
check("App C second LCG update = 16", (175 * 45 + 77) % 256, 16)
check("App C second xorshift = 2", ((16 >> 2) ^ 16) >> 3, 2)
check("App C state/output binaries",
      [bin(175), bin(128), bin(16), bin(2)],
      ["0b10101111", "0b10000000", "0b10000", "0b10"])

# ---- Chapters 3/4 + Appendix A: parallel sim_template runs (static in book)
# Run in a subprocess from a temp dir so `from sim_worker import worker`
# resolves to the chosen example worker.
RUNNER = r"""
import numpy as np, json, sys
from sim_template import sim_template
if __name__ == "__main__":
    mode = sys.argv[1]
    if mode == "cauchy":
        out = sim_template(1234, 100, 20, 4, 5)
        print(json.dumps({
            "full": [[f"{v:.8f}" for v in row] for row in out],
            "round3": np.round(out, 3).tolist(),
        }))
    else:
        out = sim_template(1234, 100, 1000000, 4)
        print(json.dumps({"pi": f"{np.concatenate(out).mean():.8f}"}))
"""

def run_sim(worker, mode):
    td = tempfile.mkdtemp(prefix="simver")
    shutil.copy("python/sim_template.py", os.path.join(td, "sim_template.py"))
    shutil.copy(f"python/{worker}", os.path.join(td, "sim_worker.py"))
    with open(os.path.join(td, "runner.py"), "w") as f:
        f.write(RUNNER)
    r = subprocess.run([sys.executable, "runner.py", mode], cwd=td,
                       capture_output=True, text=True, timeout=600)
    if r.returncode != 0:
        raise RuntimeError(r.stderr[-2000:])
    import json
    return json.loads(r.stdout.strip().splitlines()[-1])

res = run_sim("cauchy_worker.py", "cauchy")
check("Ch4 Cauchy sim_template(1234,100,20,4,5)",
      res["full"],
      [["5.62082898", "5.95482920", "5.25999085", "4.61180851", "5.32471512"],
       ["4.69824636", "5.99497178", "6.15112504", "5.02016374", "5.01611561"],
       ["5.35159213", "6.22737780", "4.56187580", "5.25657940", "5.83274694"],
       ["4.80614598", "5.43726919", "4.91259206", "5.42029505", "5.47352615"]])
check("App A np.round(out, 3)",
      res["round3"],
      [[5.621, 5.955, 5.26, 4.612, 5.325],
       [4.698, 5.995, 6.151, 5.02, 5.016],
       [5.352, 6.227, 4.562, 5.257, 5.833],
       [4.806, 5.437, 4.913, 5.42, 5.474]])

res = run_sim("pi_worker.py", "pi")
check("Ch4 pi estimate np.float64(3.14141632)", res["pi"], "3.14141632")

# ---- Chapter 6 + Appendix A: epidemic runs behind the three figures
# Pins the data plotted by plot_epidemic_panels.py (varinfect figures) and
# the appendix's plot_epidemic.py run to the shipped epidemic code.
EPI_RUNNER = r"""
import numpy as np, json
from epidemic_driver import epidemic_driver
if __name__ == "__main__":
    res = {}
    for nm in (0, 10):
        out = epidemic_driver(1234, 30, 20, 4, 1000, 20, 0.05, 5, 3, nm,
                              0.05, 0.15, 0.25, 0.30)
        res[str(nm)] = [[int(np.array(h).sum()), int(np.array(h).max())]
                        for h in out]
    print(json.dumps(res))
"""

def run_epidemic():
    td = tempfile.mkdtemp(prefix="epiver")
    for f in ["epidemic_driver.py", "epidemic_functions.py",
              "epidemic_worker.py", "sim_template_epidemic.py"]:
        shutil.copy(f"python/{f}", os.path.join(td, f))
    with open(os.path.join(td, "runner.py"), "w") as f:
        f.write(EPI_RUNNER)
    r = subprocess.run([sys.executable, "runner.py"], cwd=td,
                       capture_output=True, text=True, timeout=600)
    if r.returncode != 0:
        raise RuntimeError(r.stderr[-2000:])
    import json
    return json.loads(r.stdout.strip().splitlines()[-1])

res = run_epidemic()
check("Ch6 epidemic per-town [sum,max], no migration", res["0"],
      [[1185, 32], [3992, 47], [15491, 111], [22678, 161]])
check("Ch6 epidemic per-town [sum,max], n_migrants=10", res["10"],
      [[1654, 34], [3538, 61], [15305, 99], [22449, 169]])

print(f"\n{fails} failure(s)")
sys.exit(1 if fails else 0)
