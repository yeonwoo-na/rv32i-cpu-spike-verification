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

    lb t2, 0(t0)
    lb t3, 1(t0)
    lbu t4, 0(t0)
    lbu t5, 3(t0)

    li t6, RESULT_ADDR(0)
    sw t2, 0(t6)
    li t6, RESULT_ADDR(1)
    sw t3, 0(t6)
    li t6, RESULT_ADDR(2)
    sw t4, 0(t6)
    li t6, RESULT_ADDR(3)
    sw t5, 0(t6)

    li t1, 0x0000a1b2
    sh t1, 4(t0)
    lh t2, 4(t0)
    lhu t3, 4(t0)
    li t6, RESULT_ADDR(4)
    sw t2, 0(t6)
    li t6, RESULT_ADDR(5)
    sw t3, 0(t6)

    li t1, 0x00000080
    sb t1, 6(t0)
    lbu t2, 6(t0)
    lb  t3, 6(t0)
    li t6, RESULT_ADDR(6)
    sw t2, 0(t6)
    li t6, RESULT_ADDR(7)
    sw t3, 0(t6)

    lw t4, 0(t0)
    li t6, RESULT_ADDR(8)
    sw t4, 0(t6)

    li t0, DONE_ADDR
    li t1, DONE_FLAG
    sw t1, 0(t0)
    ret
