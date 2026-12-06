#!/usr/bin/env python3

DATA_WIDTH = 8
W1, W2, W3 = 2, 3, 4

def wrap_signed(value, bits=DATA_WIDTH):
    value &= (1 << bits) - 1
    if value >= (1 << (bits - 1)):
        value -= (1 << bits)
    return value

def reference(inputs, yprev=None):
    if yprev is None:
        yprev = [0] * len(inputs)

    outputs = []

    for c in range(1, len(inputs) + 1):
        result = 0

        if c >= 2:
            result += W3 * inputs[c-2]

        if c >= 4:
            result += W2 * inputs[c-4]

        if c >= 6:
            result += W1 * inputs[c-6]

        if c >= 4:
            result += yprev[c-3]

        outputs.append(wrap_signed(result))

    return outputs

if __name__ == "__main__":
    inputs = [5, 6, 7, 8, -2, 0, 4, -3, 1, 2, 0, 0, 0, 0]
    yprev = [0] * len(inputs)

    print("Cycle | Input | Expected")
    for i, (x, y) in enumerate(zip(inputs, reference(inputs, yprev)), 1):
        print(f"{i:5} | {x:5} | {y:8}")