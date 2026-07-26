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

    li s0, 0

    jal ra, jal_forward_target
    li t2, 0xdead0001
    li t0, RESULT_ADDR(0)
    sw t2, 0(t0)

jal_forward_target:
    sub ra, ra, t6
    li t0, RESULT_ADDR(0)
    sw ra, 0(t0)
    ori s0, s0, 1

    la t3, jalr_odd_target
    addi t3, t3, 1
    jalr s1, 0(t3)
    li t2, 0xdead0002
    li t0, RESULT_ADDR(1)
    sw t2, 0(t0)

jalr_odd_target:
    sub s1, s1, t6
    li t0, RESULT_ADDR(1)
    sw s1, 0(t0)
    ori s0, s0, 2

    li t0, RESULT_ADDR(2)
    sw s0, 0(t0)

    li t4, DONE_ADDR
    li t5, DONE_FLAG
    sw t5, 0(t4)
    ret
