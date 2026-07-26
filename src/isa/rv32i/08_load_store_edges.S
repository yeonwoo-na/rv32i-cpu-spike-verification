#include "result_api_asm.h"

    .text
    .globl main_body

#define SCRATCH_BASE_ADDR (RESULT_BASE_ADDR + 0x100)

main_body:
    li t0, RESULT_BASE_ADDR
    li t1, RESULT_WORDS
1:
    sw zero, 0(t0)
    addi t0, t0, 4
    addi t1, t1, -1
    bnez t1, 1b

    li t0, SCRATCH_BASE_ADDR
    li t1, 0x11223344
    sw t1, 0(t0)

    li t2, 0x000000aa
    sb t2, 1(t0)
    li t2, 0x0000bbcc
    sh t2, 2(t0)

    lw t3, 0(t0)
    lb t4, 3(t0)
    lbu t5, 3(t0)
    lh t6, 2(t0)
    lhu s0, 2(t0)

    addi s1, t0, 4
    li s2, 0x55667788
    sw s2, -4(s1)
    lw s3, -4(s1)

    li t0, RESULT_ADDR(0)
    sw t3, 0(t0)
    li t0, RESULT_ADDR(1)
    sw t4, 0(t0)
    li t0, RESULT_ADDR(2)
    sw t5, 0(t0)
    li t0, RESULT_ADDR(3)
    sw t6, 0(t0)
    li t0, RESULT_ADDR(4)
    sw s0, 0(t0)
    li t0, RESULT_ADDR(5)
    sw s3, 0(t0)

    li t0, DONE_ADDR
    li t1, DONE_FLAG
    sw t1, 0(t0)
    ret
