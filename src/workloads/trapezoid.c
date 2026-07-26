#include "result_api.h"

#define FRAC_BITS 16
#define Q16_ONE   (1 << FRAC_BITS)

static s32 q16_mul(s32 a, s32 b) {
    s32 a_hi = a >> 16;
    s32 a_lo = a & 0xFFFF;
    s32 b_hi = b >> 16;
    s32 b_lo = b & 0xFFFF;

    s32 term0 = (a_hi * b_hi) << 16;
    s32 term1 = (a_hi * b_lo);
    s32 term2 = (a_lo * b_hi);
    s32 term3 = (s32)(((u32)(a_lo * b_lo)) >> 16);

    return term0 + term1 + term2 + term3;
}

static s32 f_q16(s32 x) {
    /* f(x) = x^2 + x + 1 */
    return q16_mul(x, x) + x + Q16_ONE;
}

void main_body(void) {
    /* integrate from 0 to 1 with n=8 trapezoids */
    const s32 a = 0;
    const s32 b = Q16_ONE;
    const int n = 8;
    const s32 h = (b - a) / n;

    s32 acc = 0;
    s32 x = a;

    result_clear();

    result_write(0, (u32)a);
    result_write(1, (u32)b);
    result_write(2, (u32)h);

    for (int i = 0; i <= n; i++) {
        s32 fx = f_q16(x);
        if (i == 0 || i == n) acc += (fx >> 1);
        else                  acc += fx;

        if ((3 + i) < (RESULT_WORDS - 1)) {
            result_write(3 + i, (u32)fx);
        }
        x += h;
    }

    /* integral = h * acc */
    result_write(RESULT_WORDS - 2, (u32)q16_mul(h, acc));
    result_done();
}
