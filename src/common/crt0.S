    .section .text.start
    .globl _start
    .extern __stack_top
    .extern main_body

_start:
    la sp, __stack_top
    call main_body
1:
    j 1b
