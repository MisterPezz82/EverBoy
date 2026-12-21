OUTPUT_ARCH(m68k)
ENTRY(_start)
MEMORY { ROM (rx) : ORIGIN = 0, LENGTH = 0x100000
         RAM (rwx) : ORIGIN = 0xff0000, LENGTH = 0x10000 }
SECTIONS {
    .vectors 0 : { KEEP(*(.vectors)) } > ROM
    .header 0x100 : { KEEP(*(.header)) } > ROM
    .packinfo 0x300 : { KEEP(*(.packinfo)) } > ROM
    .text 0x400 : { *(.text.start) *(.text*) *(.rodata*) } > ROM
    .data : { *(.data*) } > RAM AT>ROM
    .bss (NOLOAD) : { __bss_start = .; *(.bss*) *(COMMON) __bss_end = .; } > RAM
    /DISCARD/ : { *(.comment*) *(.note*) *(.eh_frame*) }
}
