#!/usr/bin/env python3
"""Part (d): cycle-accurate model of the latch W1 array; checks reports/latch_trace.csv.
Usage: python3 latch_model.py [reports/latch_trace.csv]   (weights/width read from the CSV header)"""
import sys, re

def wrap(v, dw):
    m = 1 << dw
    return ((v + (m >> 1)) % m) - (m >> 1)

class Slice:
    def __init__(self, w, dw): self.w, self.dw, self.x_reg, self.y_reg = w, dw, 0, 0
    def next_state(self, x_in, y_in):
        prod = wrap(self.w * self.x_reg, self.dw)           # uses the registered x
        return x_in, wrap(y_in + prod, self.dw)
    def commit(self, st): self.x_reg, self.y_reg = st

class Array:
    def __init__(self, w1, w2, w3, dw=8):
        self.s1, self.s2, self.s3 = Slice(w1, dw), Slice(w2, dw), Slice(w3, dw)
    @property
    def y_out(self): return self.s3.y_reg                    # value visible before the next edge
    def step(self, x_in, y_prev):                            # one clock edge: compute all, then commit
        n3 = self.s3.next_state(x_in,        self.s2.y_reg)
        n2 = self.s2.next_state(self.s3.x_reg, self.s1.y_reg)
        n1 = self.s1.next_state(self.s2.x_reg, y_prev)
        self.s3.commit(n3); self.s2.commit(n2); self.s1.commit(n1)

def main(path):
    lines = open(path).read().splitlines()
    w1, w2, w3, dw = map(int, re.findall(r"=(-?\d+)", lines[0]))
    rows = [tuple(map(int, l.split(","))) for l in lines[2:] if l]
    errs, arr, cur = 0, None, None
    for mode, c, x, yp, y in rows:
        if mode != cur: cur, arr = mode, Array(w1, w2, w3, dw)     # reset between modes
        if arr.y_out != y:
            errs += 1; print(f"mode{mode} T={c}: rtl={y} model={arr.y_out}")
        arr.step(x, yp)
    if errs == 0:
        print("MODEL MATCHES RTL")
        return 0
    print(f"{errs} mismatches")
    return 1

if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "reports/latch_trace.csv"))
