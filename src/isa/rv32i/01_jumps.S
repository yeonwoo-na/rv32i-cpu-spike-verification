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

    jal ra, label_jal
    li t2, 0xdead0001
    li t0, RESULT_ADDR(0)
    sw t2, 0(t0)

label_jal:
    sub ra, ra, t6
    li t0, RESULT_ADDR(0)
    sw ra, 0(t0)

    la t3, label_jalr_target
    jalr s0, 0(t3)
    li t4, 0xdead0002
    li t0, RESULT_ADDR(1)
    sw t4, 0(t0)

label_jalr_target:
    sub s0, s0, t6
    li t0, RESULT_ADDR(1)
    sw s0, 0(t0)
    li t5, 0x13579bdf
    li t0, RESULT_ADDR(2)
    sw t5, 0(t0)

    li t0, DONE_ADDR
    li t1, DONE_FLAG
    sw t1, 0(t0)
    ret
