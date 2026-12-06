
"""
ECE 662 - Lab 3
Aligned Three-Slice Systolic Array Reference Model

Candidate architecture:
    Slice 1: 0 additional product-delay registers
    Slice 2: 2 additional product-delay registers
    Slice 3: 4 additional product-delay registers

All register updates occur simultaneously, matching
nonblocking sequential RTL semantics.
"""

DATA_WIDTH = 8
PRODUCT_WIDTH = 16


def signed(value, width):
    mask = (1 << width) - 1
    value &= mask
    if value & (1 << (width - 1)):
        value -= (1 << width)
    return value


class ProcessingElement:

    def __init__(self, weight, extra_delays):
        self.weight = signed(weight, DATA_WIDTH)
        self.x_reg = 0
        self.y_reg = 0

        # Includes the original product register.
        self.products = [0] * (extra_delays + 1)

    def next_state(self, x_in, y_in):

        # Calculate new multiplier output.
        new_product = signed(
            self.x_reg * self.weight,
            PRODUCT_WIDTH
        )

        # Product currently available for accumulation.
        aligned_product = self.products[-1]

        # Calculate accumulator output.
        new_y = signed(
            signed(y_in, DATA_WIDTH) + aligned_product,
            PRODUCT_WIDTH
        )
        new_y = signed(new_y, DATA_WIDTH)

        # Shift product through delay registers.
        new_products = [new_product] + self.products[:-1]

        return (
            signed(x_in, DATA_WIDTH),
            new_products,
            new_y
        )

    def update(self, state):
        self.x_reg, self.products, self.y_reg = state

    def reset(self):
        self.x_reg = 0
        self.y_reg = 0
        self.products = [0] * len(self.products)


class AlignedSystolicArray:

    def __init__(self, w1, w2, w3):

        self.slice1 = ProcessingElement(w1, 0)
        self.slice2 = ProcessingElement(w2, 2)
        self.slice3 = ProcessingElement(w3, 4)

        self.cycle = 0

    def reset(self):
        self.slice1.reset()
        self.slice2.reset()
        self.slice3.reset()
        self.cycle = 0

    def step(self, x_in, y_prev=0):

        # Calculate all next states from OLD register values.

        next_s1 = self.slice1.next_state(
            self.slice2.x_reg,
            y_prev
        )

        next_s2 = self.slice2.next_state(
            self.slice3.x_reg,
            self.slice1.y_reg
        )

        next_s3 = self.slice3.next_state(
            x_in,
            self.slice2.y_reg
        )

        # Simultaneous register update.
        self.slice1.update(next_s1)
        self.slice2.update(next_s2)
        self.slice3.update(next_s3)

        self.cycle += 1

        return self.slice3.y_reg


def run_impulse_test():

    array = AlignedSystolicArray(
        w1=2,
        w2=3,
        w3=4
    )

    array.reset()

    expected = 5 * 2 + 5 * 3 + 5 * 4

    print("=" * 75)
    print("ALIGNED SYSTOLIC ARRAY - IMPULSE TEST")
    print("=" * 75)

    print(f"Expected dot product: {expected}")
    print()

    outputs = []

    for cycle in range(1, 11):

        x = 5 if cycle == 1 else 0

        result = array.step(x, 0)
        outputs.append(result)

        print(
            f"Cycle {cycle:2d} | "
            f"S1 Y={array.slice1.y_reg:3d} | "
            f"S2 Y={array.slice2.y_reg:3d} | "
            f"S3 Y={array.slice3.y_reg:3d}"
        )

    print("-" * 75)
    print("Nonzero final outputs:",
          [v for v in outputs if v != 0])

    if expected in outputs:
        print("PASS: Expected dot product observed")
    else:
        print("FAIL: Dot product mismatch")

    print("=" * 75)


if __name__ == "__main__":
    run_impulse_test()
