#include "Vgb_framebuffer.h"
#include <cstdio>
int main(){
 Vgb_framebuffer f;
 auto step=[&](int n=1){while(n--){f.clk=0;f.eval();f.clk=1;f.eval();}};
 f.reset=1;f.lcd_on=1;f.mode=2;step(8);f.reset=0;f.ce=1;step();
 unsigned short row[23040];
 for(int j=0;j<240;j++){
 if(fread(row,2,23040,stdin)!=23040)return 1;
 f.mode=3; f.pixel_valid=1;
 for(int i=0;i<23040;i++){f.ce=1;f.pixel=row[i];step();f.ce=0;
#ifdef COLOR
 step(12);
#endif
 }
 f.pixel_valid=0;f.mode=1;f.ce=1;step(15000);
 if(!f.ready||f.incomplete_frames||f.sequence_number!=j+1){fprintf(stderr,"failed %d\n",j);return 2;}
 f.acquire=1;step();f.acquire=0;
#ifdef COLOR
 const int n=6208;
#else
 const int n=5760;
#endif
 for(int i=0;i<n;i++){f.host_word=i;step(3);unsigned short d=f.host_data;fwrite(&d,2,1,stdout);}
 f.release_frame=1;step();f.release_frame=0;step(15);
 }
}
