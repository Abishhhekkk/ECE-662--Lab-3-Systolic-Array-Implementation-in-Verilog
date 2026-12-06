
from aligned_reference import AlignedSystolicArray, signed

array = AlignedSystolicArray(2, 3, 4)
array.reset()

# Interleaved streams
stream_a = [5, 2, -3]
stream_b = [4, -1, 6]

inputs = []

for a, b in zip(stream_a, stream_b):
    inputs.extend([a, b])

# Independent mathematical reference
expected = [
    signed(x * (2 + 3 + 4), 8)
    for x in inputs
]

latency = 6
total_cycles = len(inputs) + latency + 2

print("=" * 65)
print("TWO-STREAM INTERLEAVING VERIFICATION")
print("=" * 65)

print("Input sequence:", inputs)
print("Expected outputs:", expected)
print()

results = []
passed = 0

for cycle in range(1, total_cycles + 1):

    x = inputs[cycle - 1] if cycle <= len(inputs) else 0

    result = array.step(x, 0)
    results.append(result)

    if cycle > latency:
        input_index = cycle - latency - 1

        if input_index < len(expected):
            target = expected[input_index]
            status = "PASS" if result == target else "FAIL"

            if status == "PASS":
                passed += 1

            print(
                f"Cycle {cycle:2d} | "
                f"Stream {'A' if input_index % 2 == 0 else 'B'} | "
                f"Expected={target:4d} | "
                f"Actual={result:4d} | {status}"
            )

print("-" * 65)
print(f"Interleaved outputs passed: {passed}/{len(expected)}")

if passed == len(expected):
    print("ALL INTERLEAVED TESTS PASSED")
else:
    print("INTERLEAVED VERIFICATION FAILED")

print("=" * 65)
