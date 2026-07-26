#include "result_api_asm.h"

    .bss
    .align 4
scratch:
    .space 4

    .text
    .globl main_body

main_body:
    li t0, RESULT_BASE_ADDR
    li t1, RESULT_WORDS
1:
    sw zero, 0(t0)
    addi t0, t0, 4
    addi t1, t1, -1
    bnez t1, 1b

    la t0, scratch
    li t1, 0x2468ace0
    sw t1, 0(t0)
    fence iorw, iorw
    lw t2, 0(t0)

    li t0, RESULT_ADDR(0)
    sw t2, 0(t0)
    li t3, 0xfeed1234
    li t0, RESULT_ADDR(1)
    sw t3, 0(t0)

    li t0, DONE_ADDR
    li t1, DONE_FLAG
    sw t1, 0(t0)
    ret
