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

    li s0, 0x10
    li s1, 0x04
    add s2, s0, s1
    sub s3, s0, s1
    sll s4, s1, s1
    slt s5, s1, s0
    sltu s6, s1, s0
    xor s7, s0, s1
    srl s8, s0, s1

    li s9, -128
    sra s10, s9, s1
    or  s11, s0, s1
    and t2, s0, s1

    li t0, RESULT_ADDR(0)
    sw s2, 0(t0)
    li t0, RESULT_ADDR(1)
    sw s3, 0(t0)
    li t0, RESULT_ADDR(2)
    sw s4, 0(t0)
    li t0, RESULT_ADDR(3)
    sw s5, 0(t0)
    li t0, RESULT_ADDR(4)
    sw s6, 0(t0)
    li t0, RESULT_ADDR(5)
    sw s7, 0(t0)
    li t0, RESULT_ADDR(6)
    sw s8, 0(t0)
    li t0, RESULT_ADDR(7)
    sw s10, 0(t0)
    li t0, RESULT_ADDR(8)
    sw s11, 0(t0)
    li t0, RESULT_ADDR(9)
    sw t2, 0(t0)

    li t0, DONE_ADDR
    li t1, DONE_FLAG
    sw t1, 0(t0)
    ret
