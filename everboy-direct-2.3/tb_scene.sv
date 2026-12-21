// SPDX-License-Identifier: GPL-3.0-or-later
// Synthetic, ROM-free test of the scene learner and frame publication.
module tb_scene;
reg clk=0; always #10 clk=~clk;
reg reset=1,ce=0,on=1,pv=0,take=0,drop=0;
reg [1:0] mode=2;
reg [14:0] pixel=0;
reg [12:0] addr=0;
wire [15:0] data,seq,ls,bad;
wire ready,leased;
gb_framebuffer fb(clk,reset,ce,on,mode,pv,pixel,take,drop,addr,data,ready,leased,seq,ls,bad,1'b0);
task step;begin @(negedge clk);end endtask
function automatic [4:0] channel(input integer n);
 channel=(n*31+3)/7;
endfunction
// The 16th colour is a single blue step from the first.
task draw(input integer scene);
 integer y,x,c,i;
 begin
 mode=3;ce=0;
 for(y=0;y<144;y++)begin
  for(x=0;x<160;x++)begin
    i=y*160+x;

    c=8+(((y%8)*8+x%8)%15)*8;
    if((x%8)==4 && (y%8)==4 && (scene!=2 || i==644))c=9;
    if(scene==3 && (x%8)==4 && (y%8)==3)c=8;
    if(scene==4 && (x%8)==3 && (y%8)==4)c=8;
    if(scene==1)c=511;
    if(scene==5)c=(i/5760)+100;
    if(scene==6)c=(i/2880)+200;
    if(scene==7)c=i<2303 ? 150 : 151+(i-2303)/7000;
    pixel={channel(c&7),channel((c>>3)&7),channel(c>>6)};
    pv=1;ce=1;step();ce=0;repeat(11)step();
  end
  pv=0;repeat(3500)step();
 end
 mode=1;ce=1;repeat(26000)step();
 if(!ready || bad!=0)$fatal(1,"missed frame");
 take=1;step();take=0;step();drop=1;step();drop=0;step();
 end
endtask
initial begin
 repeat(8)step();reset=0;ce=1;repeat(600)step();
 draw(0);
 if(!fb.reduced || !fb.overflowed)$fatal(1,"did not learn after overflow");
 draw(0);
 if(!fb.reduced || fb.overflowed)$fatal(1,"alias did not resolve mixed tile");
 draw(1);
 if(fb.reduced)$fatal(1,"flat screen did not release palette");
 draw(0);
 if(!fb.reduced || seq!=4)$fatal(1,"did not learn again");
 draw(1);draw(2);
 if(fb.reduced || !fb.overflowed)$fatal(1,"isolated miss");
 draw(3);
 if(!fb.reduced || fb.aliases[9][8:0]!=9)$fatal(1,"vertical boundary");
 draw(1);draw(4);
 if(!fb.reduced || fb.aliases[9][8:0]!=9)$fatal(1,"horizontal boundary");
 draw(1);draw(5);
 if(fb.anchor_count!=0)$fatal(1,"single frame should not seed");
 draw(5);
 if(fb.anchor_count!=4 || fb.anchors[35:0]!={9'd100,9'd101,9'd102,9'd103})
     $fatal(1,"area count");
 draw(5);
 if(fb.n1!=4 || fb.p1[35:0]!=fb.anchors[35:0])$fatal(1,"seeded palette");
 draw(6);
 if(fb.anchor_count!=0)$fatal(1,"too many anchors");
 draw(7);draw(7);
 if(fb.anchor_count!=0)$fatal(1,"below area threshold");
 draw(5);draw(5);
 on=0;ce=1;step();
 if(fb.reduced || ready || fb.anchor_count!=0)$fatal(1,"LCD reset retained stale picture");
 $display("PASS area selection, scene learning, reduction, cut, relearning and LCD reset");
 $finish;
end
endmodule

