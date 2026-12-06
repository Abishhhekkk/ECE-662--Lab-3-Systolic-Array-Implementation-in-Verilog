
from aligned_reference import AlignedSystolicArray

def main():
    array = AlignedSystolicArray(2, 3, 4)
    array.reset()

    feedback = 0
    inputs = [5] * 12 + [0] * 10

    print("cycle,x_in,yprev,y1,y2,result,x1,x2,x3")

    for cycle, x in enumerate(inputs, start=1):
        feedback_used = feedback

        array.step(x, feedback_used)

        s1 = array.slice1
        s2 = array.slice2
        s3 = array.slice3

        result = s3.y_reg

        print(
            f"{cycle},{x},{feedback_used},"
            f"{s1.y_reg},{s2.y_reg},{result},"
            f"{s1.x_reg},{s2.x_reg},{s3.x_reg}"
        )

        feedback = result


if __name__ == "__main__":
    main()
