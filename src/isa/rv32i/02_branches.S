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

    li s0, 0
    li t0, 7
    li t1, 7
    beq t0, t1, beq_taken
    j after_beq
beq_taken:
    ori s0, s0, 1
after_beq:

    li t0, 7
    li t1, 9
    bne t0, t1, bne_taken
    j after_bne
bne_taken:
    ori s0, s0, 2
after_bne:

    li t0, -1
    li t1, 1
    blt t0, t1, blt_taken
    j after_blt
blt_taken:
    ori s0, s0, 4
after_blt:

    li t0, 5
    li t1, 5
    bge t0, t1, bge_taken
    j after_bge
bge_taken:
    ori s0, s0, 8
after_bge:

    li t0, -1
    li t1, 1
    bltu t1, t0, bltu_taken
    j after_bltu
bltu_taken:
    ori s0, s0, 16
after_bltu:

    li t0, -1
    li t1, 1
    bgeu t0, t1, bgeu_taken
    j after_bgeu
bgeu_taken:
    ori s0, s0, 32
after_bgeu:

    li t0, RESULT_ADDR(0)
    sw s0, 0(t0)

    li t0, DONE_ADDR
    li t1, DONE_FLAG
    sw t1, 0(t0)
    ret
