
"""
ECE 662 - Lab 3
Cycle-by-cycle reference trace for the aligned systolic array.

Generates expected internal states for comparison with RTL.
"""

from aligned_reference import AlignedSystolicArray, signed

DATA_WIDTH = 8


def run_trace(name, inputs, weights=(2, 3, 4)):
    array = AlignedSystolicArray(*weights)
    array.reset()

    print(f"\n===== {name} =====")
    print(
        "cycle,x_in,"
        "x1,x2,x3,"
        "p1,p2_0,p2_1,p2_2,"
        "p3_0,p3_1,p3_2,p3_3,p3_4,"
        "y1,y2,y3"
    )

    for cycle, x in enumerate(inputs, start=1):
        array.step(x, 0)

        s1 = array.slice1
        s2 = array.slice2
        s3 = array.slice3

        values = [
            cycle, signed(x, DATA_WIDTH),
            s1.x_reg, s2.x_reg, s3.x_reg,
            *s1.products,
            *s2.products,
            *s3.products,
            s1.y_reg, s2.y_reg, s3.y_reg
        ]

        print(",".join(str(value) for value in values))


def main():
    # One impulse followed by zeros.
    run_trace(
        "IMPULSE",
        [5] + [0] * 9
    )

    # Two interleaved input streams.
    run_trace(
        "INTERLEAVED",
        [5, 4, 2, -1, -3, 6] + [0] * 6
    )

    # Signed arithmetic and overflow.
    run_trace(
        "SIGNED",
        [-5, 20, -20, 127, -128] + [0] * 6
    )


if __name__ == "__main__":
    main()
