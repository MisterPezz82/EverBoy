OUTPUT_ARCH(m68k)
ENTRY(_start)
MEMORY {
    ROM (rx) : ORIGIN = 0, LENGTH = 0x80000
    RAM (rwx) : ORIGIN = 0xff0000, LENGTH = 0x10000
}
SECTIONS {
    .vectors 0 : { KEEP(*(.vectors)) } > ROM
    .header 0x100 : { KEEP(*(.header)) } > ROM
    .boot 0x200 : { KEEP(*(.boot)) } > ROM
    .text 0xff0000 : AT(0x400) {
        *(.text.start) *(.text*) *(.rodata*)
        . = ALIGN(2);
        SHORT(0)
    } > RAM
    __source = LOADADDR(.text);
    __last_word = SIZEOF(.text) / 2 - 1;
    .data : { *(.data*) } > RAM
    .bss (NOLOAD) : {
        . = ALIGN(2);
        __bss_start = .;
        *(.bss*) *(COMMON)
        . = ALIGN(2);
        __bss_end = .;
    } > RAM
    ASSERT(SIZEOF(.boot) <= 0x200, "SE copy stub exceeds reserved ROM")
    ASSERT(SIZEOF(.data) == 0, "Unexpected initialized writable data")
    ASSERT(__bss_end < 0xfff000, "SE launcher overlaps the stack reserve")
    /DISCARD/ : { *(.packinfo) *(.comment*) *(.note*) *(.eh_frame*) }
}
