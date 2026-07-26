#include "result_api_asm.h"

    .text
    .globl main_body

main_body:
    la t6, main_body

    li t0, RESULT_BASE_ADDR
    li t1, RESULT_WORDS
1:
    sw zero, 0(t0)
    addi t0, t0, 4
    addi t1, t1, -1
    bnez t1, 1b

    lui t2, 0x12345
    li  t0, RESULT_ADDR(0)
    sw  t2, 0(t0)

1:
    auipc t3, 0
    sub   t3, t3, t6
    li    t0, RESULT_ADDR(1)
    sw    t3, 0(t0)

2:
    auipc t4, 0x1
    sub   t4, t4, t6
    li    t0, RESULT_ADDR(2)
    sw    t4, 0(t0)

    li  t5, 0x55aa33cc
    li  t0, RESULT_ADDR(3)
    sw  t5, 0(t0)

    li  t0, DONE_ADDR
    li  t1, DONE_FLAG
    sw  t1, 0(t0)
    ret
