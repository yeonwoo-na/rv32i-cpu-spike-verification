#ifndef RESULT_API_H
#define RESULT_API_H

typedef unsigned int  u32;
typedef signed int    s32;

#ifndef RESULT_BASE_ADDR
#define RESULT_BASE_ADDR 0x10000000u
#endif

#ifndef RESULT_WORDS
#define RESULT_WORDS 16
#endif

#ifndef DONE_IDX
#define DONE_IDX (RESULT_WORDS - 1)
#endif

#ifndef DONE_FLAG
#define DONE_FLAG 0xDEADBEEFu
#endif

#define RESULT_BASE ((volatile u32 *)RESULT_BASE_ADDR)

static inline void result_clear(void) {
    for (int i = 0; i < RESULT_WORDS; i++) {
        RESULT_BASE[i] = 0u;
    }
}

static inline void result_write(int idx, u32 value) {
    RESULT_BASE[idx] = value;
}

static inline u32 result_read(int idx) {
    return RESULT_BASE[idx];
}

static inline void result_done(void) {
    RESULT_BASE[DONE_IDX] = DONE_FLAG;
}

#endif
