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

    li t0, 5
    li t1, 5
    beq t0, t1, beq_taken_ok
    j fail_beq_taken
beq_taken_ok:
    ori s0, s0, 1
fail_beq_taken:

    li t0, 5
    li t1, 6
    beq t0, t1, beq_not_taken_bad
    ori s0, s0, 2
    j after_beq_not_taken
beq_not_taken_bad:
    j after_beq_not_taken
after_beq_not_taken:

    li t0, 5
    li t1, 6
    bne t0, t1, bne_taken_ok
    j fail_bne_taken
bne_taken_ok:
    ori s0, s0, 4
fail_bne_taken:

    li t0, 5
    li t1, 5
    bne t0, t1, bne_not_taken_bad
    ori s0, s0, 8
    j after_bne_not_taken
bne_not_taken_bad:
    j after_bne_not_taken
after_bne_not_taken:

    li t0, -1
    li t1, 1
    blt t0, t1, blt_taken_ok
    j fail_blt_taken
blt_taken_ok:
    ori s0, s0, 16
fail_blt_taken:

    li t0, 1
    li t1, -1
    blt t0, t1, blt_not_taken_bad
    ori s0, s0, 32
    j after_blt_not_taken
blt_not_taken_bad:
    j after_blt_not_taken
after_blt_not_taken:

    li t0, 7
    li t1, 7
    bge t0, t1, bge_taken_ok
    j fail_bge_taken
bge_taken_ok:
    ori s0, s0, 64
fail_bge_taken:

    li t0, -2
    li t1, 3
    bge t0, t1, bge_not_taken_bad
    ori s0, s0, 128
    j after_bge_not_taken
bge_not_taken_bad:
    j after_bge_not_taken
after_bge_not_taken:

    li t0, 1
    li t1, -1
    bltu t0, t1, bltu_taken_ok
    j fail_bltu_taken
bltu_taken_ok:
    ori s0, s0, 256
fail_bltu_taken:

    li t0, -1
    li t1, 1
    bltu t0, t1, bltu_not_taken_bad
    ori s0, s0, 512
    j after_bltu_not_taken
bltu_not_taken_bad:
    j after_bltu_not_taken
after_bltu_not_taken:

    li t0, -1
    li t1, 1
    bgeu t0, t1, bgeu_taken_ok
    j fail_bgeu_taken
bgeu_taken_ok:
    ori s0, s0, 1024
fail_bgeu_taken:

    li t0, 1
    li t1, -1
    bgeu t0, t1, bgeu_not_taken_bad
    li t2, 2048
    or s0, s0, t2
    j after_bgeu_not_taken
bgeu_not_taken_bad:
    j after_bgeu_not_taken
after_bgeu_not_taken:

    li t0, RESULT_ADDR(0)
    sw s0, 0(t0)
    li t1, 0x00000fff
    li t0, RESULT_ADDR(1)
    sw t1, 0(t0)

    li t0, DONE_ADDR
    li t1, DONE_FLAG
    sw t1, 0(t0)
    ret
