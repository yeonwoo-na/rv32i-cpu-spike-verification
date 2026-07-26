#ifndef RESULT_API_ASM_H
#define RESULT_API_ASM_H

#ifndef RESULT_BASE_ADDR
#define RESULT_BASE_ADDR 0x10000000
#endif

#ifndef RESULT_WORDS
#define RESULT_WORDS 32
#endif

#ifndef DONE_IDX
#define DONE_IDX (RESULT_WORDS - 1)
#endif

#ifndef DONE_FLAG
#define DONE_FLAG 0xDEADBEEF
#endif

#define RESULT_ADDR(idx) (RESULT_BASE_ADDR + ((idx) * 4))
#define DONE_ADDR        RESULT_ADDR(DONE_IDX)

#endif
