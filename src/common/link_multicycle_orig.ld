OUTPUT_ARCH(riscv)
ENTRY(_start)

MEMORY
{
  ROM (rx)  : ORIGIN = 0x00000000, LENGTH = 4K
  RAM (rwx) : ORIGIN = 0x10000000, LENGTH = 4K
}

SECTIONS
{
  .text : ALIGN(4)
  {
    *(.text.start)
    *(.text*)
    *(.rodata*)
  } > ROM

  .data : ALIGN(4)
  {
    *(.data*)
  } > RAM

  .bss : ALIGN(4)
  {
    *(.bss*)
    *(COMMON)
  } > RAM

  . = ALIGN(16);
  __stack_top = ORIGIN(RAM) + LENGTH(RAM) - 16;
}
