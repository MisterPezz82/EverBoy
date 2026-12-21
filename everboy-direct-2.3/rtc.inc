/* SPDX-License-Identifier: GPL-3.0-or-later
   RTC-only launcher. Only read the MCU, with no file or RTC-set commands. */
#define FIFO REG16(0x3e0020)
#define FIFO_STATE REG16(0x3e0022)
static int read_clock(u8 *out) {
    static const u8 get[4]={0x2b,0xd4,0x14,0xeb};
    static const u8 month[12]={31,28,31,30,31,30,31,31,30,31,30,31};
    u8 t[6];
    if(read_pad()&32) return 0; /* C forces local mode before any MCU access */
    u16 f=FIFO_STATE;
    if((f&0x3fff)!=0x800) return 0; /* require an idle, empty bridge */
    for(u16 i=0;i<4;i++) FIFO=get[i];
    u16 wait=40000;
    do {
        f=FIFO_STATE;
        if((f&0x2000) || (f&0x7ff)>6) return 0;
        if((f&0x7ff)==6)break;
    } while(--wait);
    if(!wait)return 0;
    for(u16 i=0;i<6;i++) t[i]=(u8)FIFO;
    for(u16 i=0;i<6;i++) {
        u8 hi=t[i]>>4,lo=t[i]&15;
        if(hi>9 || lo>9)return 0;
        t[i]=hi*10+lo;
    }
    if(!t[1] || t[1]>12 || !t[2] || t[3]>=24 || t[4]>=60 || t[5]>=60)return 0;
    /* EverDrive's two-digit BCD year is interpreted as 2000..2099. */
    u16 days=(u16)t[0]*365+((t[0]+3)>>2);
    for(u16 m=1;m<=t[1];m++) {
        u16 len=month[m-1]+(m==2 && !(t[0]&3));
        if(m==t[1]) {if(t[2]>len)return 0;days+=t[2]-1;}
        else days+=len;
    }
    out[0]=t[5];out[1]=t[4];out[2]=t[3];out[3]=days;out[4]=days>>8;
    return 1;
}
static int intact(const u8 *r,u16 tag) {
    if(r[15]!=0xa5 || r[13]!=0x63 || r[10]!=(u8)tag || r[11]!=(tag>>8)) return 0;
    u8 sum=0;
    for(u16 i=0;i<14;i++)sum+=r[i];
    return r[14]==sum && !(r[4]&0x3e) && r[5]<60 && r[6]<60 && r[7]<24;
}
static void restore_clock(u8 *now,const u8 *old) {
    static const u8 wrap[3]={60,60,24};
    for(u16 i=0;i<5;i++)now[i]=old[i];
    now[12]=old[12];
    u16 today=now[8]+((u16)now[9]<<8),then=old[8]+((u16)old[9]<<8);
    if((old[4]&0x40) || today==0xffff || today<then)return;
    /* Add the elapsed interval with carries, with no 32-bit division. */
    short c=0;
    u8 time[3];
    for(u16 i=0;i<3;i++) {
        short v=(short)old[i]+now[i+5]-old[i+5]+c;
        c=0;
        if(v<0){v+=wrap[i];c=-1;}
        while(v>=wrap[i]){v-=wrap[i];c++;}
        time[i]=v;
    }
    /* If the user moved the EverDrive clock backwards, preserve game time. */
    if(today==then) {
        for(short i=2;i>=0;i--) {
            if(now[i+5]<old[i+5])return;
            if(now[i+5]!=old[i+5])break;
        }
    }
    for(u16 i=0;i<3;i++)now[i]=time[i];
    u16 d=old[3]+((old[4]&1)<<8)+(today-then)+c;
    now[3]=d;
    now[4]=(old[4]&128)|(d>=512?128:0)|((d>>8)&1);
}
static const char *init_clock(u16 tag) {
    u8 a[32] __attribute__((aligned(2))),r[14] __attribute__((aligned(2)));
    CART(15)=0x5400;
    if(CART(15)!=0x544d)return "L9  USE RTC MAPPER";
    for(u16 i=0;i<32;i++)a[i]=(u8)REG16(0x200000UL+2*i);
    for(u16 i=0;i<13;i++)r[i]=0;
    r[10]=tag;r[11]=tag>>8;
    int online=read_clock(r+5);
    if(!online)r[8]=r[9]=255;
    u8 *old=intact(a,tag)?a:0;
    if(intact(a+16,tag) && (!old || (u8)(a[28]-old[12])<128))old=a+16;
    if(old)restore_clock(r,old);
    else for(u16 i=0;i<3;i++)r[i]=r[5+i];
    for(u16 i=0;i<13;i++)CART(15)=((0x60+i)<<8)|r[i];
    CART(15)=0x54a5;
    if(CART(15)!=0x5254)return "L9  RTC NOT READY";
    text(12,19,online?"EVERDRIVE CLOCK":"LOCAL CLOCK ONLY");
    if(online) {
        char digits[9];
        for(u16 i=0;i<3;i++){
            u16 n=r[7-i],t=0;
            while(n>=10){n-=10;t++;}
            digits[3*i]='0'+t;digits[3*i+1]='0'+n;digits[3*i+2]=':';
        }
        digits[8]=0;text(16,20,digits);
    }
    for(u16 i=0;i<65;i++) {wait_blank();if(read_pad()&16)break;}
    return 0;
}
