
#!/usr/bin/env python3
"""
Part (d): Cycle-accurate Python reference model for the
three-slice latch-based W1 systolic array.

Usage:
    python3 python/latch_model.py
    python3 python/latch_model.py reports/latch_trace.csv
    python3 python/latch_model.py reports/impulse_trace.csv

CSV format:
    # w1=2 w2=3 w3=4 DW=8
    mode,cycle,x_in,y_prev,y_out

The checker tests both possible sampling conventions:
    1. Pre-edge RTL output sampling
    2. Post-edge RTL output sampling

It reports a match only when every recorded RTL output
matches one consistent sampling convention.
"""

import sys
import re


def wrap(value, data_width):
    """Wrap an integer to signed two's-complement DATA_WIDTH."""
    modulus = 1 << data_width
    return ((value + (modulus >> 1)) % modulus) - (modulus >> 1)


class Slice:
    """One weight-stationary processing element."""

    def __init__(self, weight, data_width):
        self.weight = weight
        self.data_width = data_width
        self.x_reg = 0
        self.y_reg = 0

    def next_state(self, x_in, y_in):
        # Product uses the currently registered X value.
        product = wrap(
            self.weight * self.x_reg,
            self.data_width
        )

        next_x = x_in
        next_y = wrap(
            y_in + product,
            self.data_width
        )

        return next_x, next_y

    def commit(self, next_state):
        self.x_reg, self.y_reg = next_state


class Array:
    """Three-slice W1 systolic array."""

    def __init__(self, w1, w2, w3, data_width=8):
        self.s1 = Slice(w1, data_width)
        self.s2 = Slice(w2, data_width)
        self.s3 = Slice(w3, data_width)

    @property
    def y_out(self):
        return self.s3.y_reg

    def step(self, x_in, y_prev):
        # Compute all next states from the old registered values.
        next_s3 = self.s3.next_state(
            x_in,
            self.s2.y_reg
        )

        next_s2 = self.s2.next_state(
            self.s3.x_reg,
            self.s1.y_reg
        )

        next_s1 = self.s1.next_state(
            self.s2.x_reg,
            y_prev
        )

        # Commit simultaneously.
        self.s3.commit(next_s3)
        self.s2.commit(next_s2)
        self.s1.commit(next_s1)


def load_trace(path):
    """Read weights, width, and RTL trace from CSV."""

    with open(path, "r") as file:
        lines = [
            line.strip()
            for line in file
            if line.strip()
        ]

    if len(lines) < 3:
        raise ValueError("Trace file is empty or incomplete.")

    header = lines[0]

    weight_values = re.findall(
        r"(?:w1|w2|w3|DW)=(-?\d+)",
        header
    )

    if len(weight_values) != 4:
        raise ValueError(
            "Invalid weight header. Expected: "
            "# w1=... w2=... w3=... DW=..."
        )

    w1, w2, w3, data_width = map(int, weight_values)

    rows = []

    for line_number, line in enumerate(lines[2:], start=3):
        values = tuple(map(int, line.split(",")))

        if len(values) != 5:
            raise ValueError(
                f"Invalid CSV row at line {line_number}: {line}"
            )

        rows.append(values)

    return w1, w2, w3, data_width, rows


def check_trace(rows, weights, data_width, post_edge):
    """
    Check the trace using one consistent sampling convention.

    post_edge=False:
        Compare RTL output before advancing the model.

    post_edge=True:
        Advance the model first, then compare its output.
    """

    w1, w2, w3 = weights

    errors = []
    array = None
    current_mode = None

    for mode, cycle, x_in, y_prev, rtl_output in rows:

        # Reset model state when the mode changes.
        if mode != current_mode:
            current_mode = mode
            array = Array(w1, w2, w3, data_width)

        if post_edge:
            array.step(x_in, y_prev)
            model_output = array.y_out
        else:
            model_output = array.y_out
            array.step(x_in, y_prev)

        if model_output != rtl_output:
            errors.append(
                (
                    mode,
                    cycle,
                    rtl_output,
                    model_output
                )
            )

    return errors


def main(path):

    w1, w2, w3, data_width, rows = load_trace(path)

    weights = (w1, w2, w3)

    print("W1 SYSTOLIC ARRAY VERIFICATION")
    print("--------------------------------")
    print(f"Trace file : {path}")
    print(f"Weights    : {weights}")
    print(f"Data width : {data_width}")
    print(f"Samples    : {len(rows)}")
    print()

    # Test both sampling conventions.
    pre_errors = check_trace(
        rows,
        weights,
        data_width,
        post_edge=False
    )

    post_errors = check_trace(
        rows,
        weights,
        data_width,
        post_edge=True
    )

    if not pre_errors:
        print("Sampling convention: PRE-EDGE")
        print("MODEL MATCHES RTL")
        return 0

    if not post_errors:
        print("Sampling convention: POST-EDGE")
        print("MODEL MATCHES RTL")
        return 0

    print("VERIFICATION FAILED")
    print()

    print(f"Pre-edge mismatches : {len(pre_errors)}")
    print(f"Post-edge mismatches: {len(post_errors)}")
    print()

    print("First pre-edge mismatches:")

    for mode, cycle, rtl, model in pre_errors[:10]:
        print(
            f"mode={mode} cycle={cycle}: "
            f"RTL={rtl}, Python={model}"
        )

    print()
    print("First post-edge mismatches:")

    for mode, cycle, rtl, model in post_errors[:10]:
        print(
            f"mode={mode} cycle={cycle}: "
            f"RTL={rtl}, Python={model}"
        )

    return 1


if __name__ == "__main__":
    trace_path = (
        sys.argv[1]
        if len(sys.argv) > 1
        else "reports/latch_trace.csv"
    )

    sys.exit(main(trace_path))
