// Test the actual SE address and register logic, without the handheld datapath.
module tb_edapp;
 reg clk=0,wr=0,rd=0;
 reg [23:0] addr=0;
 reg [15:0] data;
 wire [15:0] bus;
 wire [21:0] psr;
 wire ce;
 assign bus=wr?data:16'hzzzz;
 top dut(.CLK(clk),.MD_A(addr[23:1]),.MD_D(bus),.MD_ASn(!(wr||rd)),.MD_CELn(!(wr||rd)),.MD_OEn(!rd),
         .MD_WELn(!wr),.MD_WEHn(!wr),.MD_SRSTFn(1'b1),.BTN(1'b0),.PSR0_A(psr),.PSR0_CEn(ce));
 task tick;begin #1;clk=1;#1;clk=0;end endtask
 task write(input [23:0] a,input [15:0] v);
 begin addr=a;data=v;wr=1;repeat(7)tick();wr=0;repeat(6)tick();end endtask
 task page_check(input integer p);
 begin addr=24'h3e001c;rd=1;#1;
 if(bus!==(16'hb400+p))$fatal(1,"page readback %h, expected page %d",bus,p);
 rd=0;#1;end endtask
 integer i,p;
 initial begin
    force dut.console_reset=1;repeat(8)tick();force dut.console_reset=0;repeat(8)tick();
    page_check(0);
    p=0;
    for(i=16384;i<4210688;i=i+2)begin
        if(i-p*1048576==2097152)begin
            rd=0;p=p+1;write(24'h3e0014,16'hb400+p);page_check(p);
            addr=24'h000200;rd=1;#1;if(psr!==256)$fatal(1,"boot window moved");
        end
        addr=i-p*1048576;rd=1;#1;
        if(ce!==0 || psr!==i/2)$fatal(1,"bad ROM address %h for %h",psr,i);
    end
    rd=0;write(24'h3e0004,1);page_check(0);
    write(24'h3e0014,16'hb403);page_check(0);
    $display("PASS 2097152 physical word addresses, vectors, page readback and running lockout");
    $finish;
 end
endmodule
