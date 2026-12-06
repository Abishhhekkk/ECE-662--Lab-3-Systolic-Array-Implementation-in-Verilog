
from systolic_reference import SystolicArray

array = SystolicArray(2, 3, 4)
array.reset()

print("=" * 110)
print("Y INPUT VS PRODUCT TIMING AUDIT")
print("=" * 110)

print(
    f"{'Cycle':<7}"
    f"{'S1 Yin':<10}{'S1 P':<10}{'S1 Yout':<10}"
    f"{'S2 Yin':<10}{'S2 P':<10}{'S2 Yout':<10}"
    f"{'S3 Yin':<10}{'S3 P':<10}{'S3 Yout':<10}"
)

print("-" * 110)

for cycle in range(1, 9):

    x = 5 if cycle == 1 else 0

    # Capture values BEFORE the clock update
    y1_in = 0
    y2_in = array.slice1.y_reg
    y3_in = array.slice2.y_reg

    p1 = array.slice1.product_reg
    p2 = array.slice2.product_reg
    p3 = array.slice3.product_reg

    array.step(x, 0)

    print(
        f"{cycle:<7}"
        f"{y1_in:<10}{p1:<10}{array.slice1.y_reg:<10}"
        f"{y2_in:<10}{p2:<10}{array.slice2.y_reg:<10}"
        f"{y3_in:<10}{p3:<10}{array.slice3.y_reg:<10}"
    )

print("-" * 110)
print("AUDIT COMPLETED")
