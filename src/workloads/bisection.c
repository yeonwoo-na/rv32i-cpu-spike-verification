#include "result_api.h"

#define FRAC_BITS 16
#define Q16_ONE   (1 << FRAC_BITS)

#define A_INIT_Q16 (1 * Q16_ONE)
#define B_INIT_Q16 (2 * Q16_ONE)
#define THREE_Q16  (3 * Q16_ONE)
#define TOL_Q16    65

static u32 abs_s32(s32 x) {
    if (x < 0) return (~((u32)x)) + 1u;
    return (u32)x;
}

static s32 fix_mul_q16(s32 a, s32 b) {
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

static s32 func_q16(s32 x) {
    return fix_mul_q16(x, x) - THREE_Q16;
}

void main_body(void) {
    s32 a = A_INIT_Q16;
    s32 b = B_INIT_Q16;
    s32 tol = TOL_Q16;

    result_clear();

    for (int i = 0; i < (RESULT_WORDS - 1); i++) {
        s32 c  = a + ((b - a) >> 1);
        s32 fa = func_q16(a);
        s32 fc = func_q16(c);

        result_write(i, (u32)c);

        if ((s32)abs_s32(b - a) < tol || fc == 0) {
            break;
        }

        if ((fa > 0 && fc < 0) || (fa < 0 && fc > 0)) {
            b = c;
        } else {
            a = c;
        }
    }

    result_done();
}
