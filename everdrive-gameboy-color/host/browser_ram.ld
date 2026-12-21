OUTPUT_ARCH(m68k)
ENTRY(_start)
MEMORY {
    ROM (rx) : ORIGIN = 0, LENGTH = 0x80000
    RAM (rwx) : ORIGIN = 0xff2000, LENGTH = 0xd000
}
SECTIONS {
    .vectors 0 : { KEEP(*(.vectors)) } > ROM
    .header 0x100 : { KEEP(*(.header)) } > ROM
    .packinfo 0x300 : { KEEP(*(.packinfo)) } > ROM
    .text 0xff2000 : AT(0x400) {
        *(.text.start)
        *(.text*)
        *(.rodata*)
        . = ALIGN(2);
    } > RAM
    .data : { *(.data*) } > RAM
    .bss (NOLOAD) : {
        . = ALIGN(2);
        __bss_start = .;
        *(.bss*) *(COMMON)
        __bss_end = .;
    } > RAM
    ASSERT(SIZEOF(.data) == 0, "RAM browser has unexpected initialized writable data")
    ASSERT(__bss_end < 0xfff000, "RAM browser overlaps the stack reserve")
    /DISCARD/ : { *(.comment*) *(.note*) *(.eh_frame*) }
}
