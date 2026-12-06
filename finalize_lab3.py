from pathlib import Path
import re
import shutil

root = Path(".")

# Backup the repository files being modified.
backup = Path("../ECE-662-Lab-3-before-final-fixes")
if backup.exists():
    raise SystemExit(f"Backup already exists: {backup}")
shutil.copytree(root, backup, ignore=shutil.ignore_patterns(".git", "*.vcd", "*.out", "*.vvp"))

# Exact module renames: latch design gets assignment names.
renames = {
    "systolic_slice_latch": "systolic_slice",
    "systolic_array_latch": "systolic_array_top",
    "systolic_slice_ff": "systolic_slice_registered",
    "systolic_array_ff": "systolic_array_registered",
}

# Update RTL and testbench source references.
for folder in ("rtl", "testbench"):
    for path in Path(folder).glob("*"):
        if path.suffix not in (".v", ".sv"):
            continue
        text = path.read_text()
        for old, new in renames.items():
            text = re.sub(rf"\b{old}\b", new, text)
        path.write_text(text)

# Rename RTL files to match their module names.
moves = {
    "rtl/systolic_slice_latch.v": "rtl/systolic_slice.v",
    "rtl/systolic_array_latch.v": "rtl/systolic_array_top.v",
    "rtl/systolic_slice_ff.v": "rtl/systolic_slice_registered.v",
    "rtl/systolic_array_ff.v": "rtl/systolic_array_registered.v",
}
for old, new in moves.items():
    if Path(old).exists():
        Path(old).rename(new)

# Testbench must return a failing simulator exit status on errors.
tb = Path("testbench/tb_latch_check.sv")
s = tb.read_text()
s = s.replace(
    'if (errors == 0) $display("PASS: all modes"); else $display("FAIL: %0d errors", errors);\n        $finish;',
    'if (errors == 0) begin\n'
    '            $display("PASS: all modes");\n'
    '            $finish;\n'
    '        end else begin\n'
    '            $fatal(1, "FAIL: %0d errors", errors);\n'
    '        end'
)
if '$fatal(1, "FAIL: %0d errors", errors);' not in s:
    raise SystemExit("Could not safely patch tb_latch_check.sv; inspect it manually.")
tb.write_text(s)

# Python cycle-model: return nonzero on mismatch; correct usage.
p = Path("python/latch_model.py")
s = p.read_text()
s = s.replace(
    'Usage: python3 systolic_model.py [reports/latch_trace.csv]',
    'Usage: python3 latch_model.py [reports/latch_trace.csv]'
)
s = s.replace(
    '    print("MODEL MATCHES RTL" if errs == 0 else f"{errs} mismatches")\n\nif __name__ == "__main__": main(sys.argv[1] if len(sys.argv) > 1 else "reports/latch_trace.csv")',
    '    if errs == 0:\n'
    '        print("MODEL MATCHES RTL")\n'
    '        return 0\n'
    '    print(f"{errs} mismatches")\n'
    '    return 1\n\n'
    'if __name__ == "__main__":\n'
    '    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "reports/latch_trace.csv"))'
)
if 'return 1' not in s or 'sys.exit(main(' not in s:
    raise SystemExit("Could not safely patch latch_model.py; inspect it manually.")
p.write_text(s)

# Correct feedback index in the independent Python reference.
p = Path("python/w1_reference.py")
s = p.read_text()
if "yprev[c-4]" not in s:
    raise SystemExit("Expected yprev[c-4] was not found; inspect w1_reference.py.")
p.write_text(s.replace("yprev[c-4]", "yprev[c-3]"))

print("Final fixes applied. Backup:", backup)
