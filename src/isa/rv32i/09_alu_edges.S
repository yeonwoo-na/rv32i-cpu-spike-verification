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

    li s0, 1
    li s1, 36
    sll s2, s0, s1

    li s3, 0x80000000
    srl s4, s3, s1
    sra s5, s3, s1

    li s6, -1
    li s7, 1
    slt s8, s6, s7
    sltu s9, s6, s7
    slti s10, s6, 0
    sltiu s11, s6, 1

    li t2, RESULT_ADDR(0)
    sw s2, 0(t2)
    li t2, RESULT_ADDR(1)
    sw s4, 0(t2)
    li t2, RESULT_ADDR(2)
    sw s5, 0(t2)
    li t2, RESULT_ADDR(3)
    sw s8, 0(t2)
    li t2, RESULT_ADDR(4)
    sw s9, 0(t2)
    li t2, RESULT_ADDR(5)
    sw s10, 0(t2)
    li t2, RESULT_ADDR(6)
    sw s11, 0(t2)

    li t0, DONE_ADDR
    li t1, DONE_FLAG
    sw t1, 0(t0)
    ret
