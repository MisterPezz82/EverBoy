/* SPDX-License-Identifier: GPL-3.0-or-later */
/* read_pad() returns physical keys after TH high/low. Finish the six-button
   handshake, sampling the ID on low 3 and Z/Y/X on high 4. */
static inline u8 pad_phase(u8 th) {
    REG8(0xa10003)=th;
    __asm__ volatile("nop\n\tnop\n\tnop\n\tnop" ::: "memory");
    return REG8(0xa10003);
}
static u16 play_pad(void) {
    u16 keys=read_pad();
    pad_phase(64);pad_phase(0);pad_phase(64);
    u8 id=pad_phase(0);
    u8 ext=pad_phase(64);
    if(!(id&15))keys|=((~ext)&15)<<8;
    return keys;
}
static u8 game_keys(u16 pad) {
    /* Physical B is GB A, physical A is GB B and C is Select. */
    if((pad&128) && (pad&0x60))return pad&15;
    return (pad&0x9f)|((pad&32)<<1)|((pad&64)>>1);
}
