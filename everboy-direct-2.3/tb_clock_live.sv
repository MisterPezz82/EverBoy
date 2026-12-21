// SPDX-License-Identifier: GPL-3.0-or-later
// Accelerate seconds only. Test RTC commands via real MBC3 selection logic.
module tb_clock_live;
reg clk=0; always #1 clk=~clk;
reg reset=1,run=0,setup=0,wr=0,busy=0;
reg [15:0] addr=0,cfg=0;
reg [7:0] data=0;
wire [7:0] val;
wire selected,write_rtc,latch,ram_sel,ram_we,pause,save,we;
wire [2:0] idx;
wire [15:0] status;
wire [4:0] ma;
wire [7:0] md;
gb_mbc mbc(.clk(clk),.reset(reset || !run),.mapper(3'd3),.rom_mask(9'd127),.ram_mask(17'h7fff),
  .addr(addr),.wr(wr),.rd(!wr),.din(data),.clear_dirty(1'b0),.ram_sel(ram_sel),.ram_we(ram_we),
  .rtc_sel(selected),.rtc_write(write_rtc),.rtc_latch(latch),.rtc_index(idx));
gb_rtc #(.HZ(8192)) dut(.clk(clk),.reset(reset),.running(run),.setup(setup),.config_word(cfg),
  .select_rtc(selected),.write_rtc(write_rtc),.latch_rtc(latch),.index(idx),.din(data),.dout(val),
  .status(status),.ram_busy(busy),.pause(pause),.meta_write(save),.meta_we(we),.meta_addr(ma),.meta_data(md));
always @(posedge clk)begin
  if(we && (busy || !pause || !save))$fatal(1,"bus contention");
  if(selected && (ram_sel || ram_we))$fatal(1,"RAM alias");
end
task step;begin @(negedge clk);end endtask
task configbyte(input [15:0] n);begin cfg=n;setup=1;step();setup=0;step();end endtask
task send(input [15:0] a,input [7:0] d);begin
 while(pause)step();addr=a;data=d;wr=1;step();step();wr=0;step();step();
end endtask
task snapshot;begin send('h6000,0);send('h7000,1);end endtask
task check(input [7:0] n,input [7:0] expect_byte);begin
 send('h4000,n);addr='hbfff;step();
 if(val!==expect_byte)$fatal(1,"reg %x expected %x got %x",n,expect_byte,val);
end endtask
task setreg(input [7:0] n,input [7:0] d);begin send('h5000,n);send('ha000,d);end endtask
task second;begin while(dut.divider!=8191)step();step();end endtask
integer k;
initial begin
 repeat(4)step();reset=0;
 configbyte('h5400);
 configbyte('h603b);configbyte('h613b);configbyte('h6217);
 configbyte('h63ff);configbyte('h6401);
 configbyte('h653b);configbyte('h663b);configbyte('h6717);
 configbyte('h68ff);configbyte('h6901);configbyte('h6a21);configbyte('h6b12);
 configbyte('h6cfe);configbyte('h54a5);
 busy=1;run=1;repeat(200)step();if(pause || save)$fatal(1,"steal busy bus");
 busy=0;repeat(200)step();check(8,255);
 send(0,10);snapshot();check(8,59);check(9,59);check(10,23);check(11,255);check(12,1);
 second();check(8,59);send('h6000,1);check(8,59);
 send('h6000,0);send('h6000,2);send('h6000,1);check(8,59);
 snapshot();check(8,0);check(9,0);check(10,0);check(11,0);check(12,128);
 if(dut.wd!=512 || dut.wh!=0 || dut.wm!=0 || dut.ws!=0)$fatal(1,"wall date");
 setreg(12,64);setreg(8,12);check(8,0);snapshot();check(8,12);check(12,64);
 second();second();snapshot();check(8,12);if(dut.ws!=2)$fatal(1,"halt changed wall");
 setreg(12,0);second();snapshot();check(8,13);check(12,0);
 check(13,255);check(24,255);send(0,0);check(8,255);
 reset=1;step();if(we || save || status!=0)$fatal(1,"reset");
 $display("PASS MBC3 enable, RAM isolation, latch edges, midnight, day 511, sticky carry, halt/resume, wall tick and bus arbitration");
 $finish;
end
endmodule
