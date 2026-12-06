
"""
ECE 562/662 - Lab 3
Three-Slice Systolic Array Reference Model

Models the current RTL register behavior:

    X: Slice 3 -> Slice 2 -> Slice 1
    Y: Slice 1 -> Slice 2 -> Slice 3

Arithmetic:
    DATA_WIDTH = 8
    Product width = 8 bits (matches current RTL)
    Accumulator output = lower 8 bits

Important:
    All next states are calculated before updating registers,
    matching simultaneous nonblocking register updates.
"""

DATA_WIDTH = 8
PRODUCT_WIDTH = DATA_WIDTH


def signed(value, width):
    """Convert an integer to a signed, width-bit two's-complement value."""
    mask = (1 << width) - 1
    value &= mask

    if value & (1 << (width - 1)):
        value -= (1 << width)

    return value


class SystolicSlice:
    """One processing element in the systolic array."""

    def __init__(self):
        self.x_reg = 0
        self.product_reg = 0
        self.y_reg = 0

    def next_state(self, x_in, y_in, weight):
        """Calculate next register values from current state."""

        next_x = signed(x_in, DATA_WIDTH)

        # Product is truncated to DATA_WIDTH bits, matching RTL.
        next_product = signed(
            self.x_reg * signed(weight, DATA_WIDTH),
            PRODUCT_WIDTH
        )

        # Accumulation uses the current product register.
        next_y = signed(
            signed(y_in, DATA_WIDTH) + self.product_reg,
            DATA_WIDTH
        )

        return next_x, next_product, next_y

    def update(self, state):
        self.x_reg, self.product_reg, self.y_reg = state

    def reset(self):
        self.x_reg = 0
        self.product_reg = 0
        self.y_reg = 0


class SystolicArray:
    """Three-slice weight-stationary systolic array."""

    def __init__(self, w1, w2, w3):
        self.slice1 = SystolicSlice()
        self.slice2 = SystolicSlice()
        self.slice3 = SystolicSlice()

        self.w1 = signed(w1, DATA_WIDTH)
        self.w2 = signed(w2, DATA_WIDTH)
        self.w3 = signed(w3, DATA_WIDTH)

        self.cycle = 0

    def reset(self):
        self.slice1.reset()
        self.slice2.reset()
        self.slice3.reset()
        self.cycle = 0

    def step(self, x_in, y_prev):
        """
        Advance the array by one clock cycle.

        X flows:
            x_in -> Slice 3 -> Slice 2 -> Slice 1

        Y flows:
            y_prev -> Slice 1 -> Slice 2 -> Slice 3
        """

        # Calculate next states using old register values.
        next_s3 = self.slice3.next_state(
            x_in,
            self.slice2.y_reg,
            self.w3
        )

        next_s2 = self.slice2.next_state(
            self.slice3.x_reg,
            self.slice1.y_reg,
            self.w2
        )

        next_s1 = self.slice1.next_state(
            self.slice2.x_reg,
            y_prev,
            self.w1
        )

        # Simultaneous register updates.
        self.slice1.update(next_s1)
        self.slice2.update(next_s2)
        self.slice3.update(next_s3)

        self.cycle += 1

        return self.slice3.y_reg

    def print_state(self, result):
        print(
            f"Cycle {self.cycle:2d} | "
            f"X3={self.slice3.x_reg:4d} "
            f"X2={self.slice2.x_reg:4d} "
            f"X1={self.slice1.x_reg:4d} | "
            f"Y1={self.slice1.y_reg:4d} "
            f"Y2={self.slice2.y_reg:4d} "
            f"Y3={result:4d}"
        )


def run_mode_1():
    """Mode 1: Yprev is constantly zero."""

    print("\n================================")
    print("MODE 1: ZERO PREVIOUS ACCUMULATION")
    print("================================")

    array = SystolicArray(2, 3, 4)
    array.reset()

    inputs = [5, 6, 7, 8, 0, 0, 0, 0, 0, 0]

    for x in inputs:
        result = array.step(x, 0)
        array.print_state(result)

    print("\nMode 1 final result:", array.slice3.y_reg)


def run_mode_2():
    """Mode 2: Previous output is fed through Yprev."""

    print("\n================================")
    print("MODE 2: PREVIOUS OUTPUT FEEDBACK")
    print("================================")

    array = SystolicArray(2, 3, 4)
    array.reset()

    # First calculate the initial result.
    for x in [5, 5, 5, 5, 5, 5, 5, 5]:
        result = array.step(x, 0)

    previous_result = result

    print("Previous result:", previous_result)

    # Reset internal pipeline but retain previous output.
    array.reset()

    for x in [5, 5, 5, 5, 5, 5, 5, 5]:
        result = array.step(x, previous_result)
        array.print_state(result)

    print("\nMode 2 final result:", array.slice3.y_reg)


def run_mode_3():
    """Mode 3: Two input streams interleaved."""

    print("\n================================")
    print("MODE 3: INTERLEAVED INPUT STREAMS")
    print("================================")

    array = SystolicArray(2, 3, 4)
    array.reset()

    stream_a = [5, 6, 7]
    stream_b = [2, 3, 4]

    interleaved = []

    for a, b in zip(stream_a, stream_b):
        interleaved.append(a)
        interleaved.append(b)

    print("Stream A:", stream_a)
    print("Stream B:", stream_b)
    print("Interleaved sequence:", interleaved)

    # Drive the interleaved sequence.
    for x in interleaved:
        result = array.step(x, 0)
        array.print_state(result)

    # Drain the pipeline.
    for _ in range(8):
        result = array.step(0, 0)
        array.print_state(result)

    print("\nMode 3 pipeline drain completed.")
    print("Final pipeline result:", array.slice3.y_reg)


def run_tests():
    print("--------------------------------")
    print("PYTHON SYSTOLIC ARRAY MODEL")
    print("--------------------------------")

    run_mode_1()
    run_mode_2()
    run_mode_3()

    print("\n--------------------------------")
    print("PYTHON SIMULATION COMPLETED")
    print("--------------------------------")


if __name__ == "__main__":
    run_tests()
