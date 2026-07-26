#include "result_api_asm.h"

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

    li s0, -16
    addi s1, s0, 21
    slti s2, s0, 0
    sltiu s3, s0, 1
    xori s4, s0, 0x55
    ori  s5, s0, 0x0f
    andi s6, s0, 0xf0

    li s7, 3
    slli s8, s7, 4
    li s9, -128
    srli s10, s9, 3
    srai s11, s9, 3

    li t0, RESULT_ADDR(0)
    sw s1, 0(t0)
    li t0, RESULT_ADDR(1)
    sw s2, 0(t0)
    li t0, RESULT_ADDR(2)
    sw s3, 0(t0)
    li t0, RESULT_ADDR(3)
    sw s4, 0(t0)
    li t0, RESULT_ADDR(4)
    sw s5, 0(t0)
    li t0, RESULT_ADDR(5)
    sw s6, 0(t0)
    li t0, RESULT_ADDR(6)
    sw s8, 0(t0)
    li t0, RESULT_ADDR(7)
    sw s10, 0(t0)
    li t0, RESULT_ADDR(8)
    sw s11, 0(t0)

    li t0, DONE_ADDR
    li t1, DONE_FLAG
    sw t1, 0(t0)
    ret
