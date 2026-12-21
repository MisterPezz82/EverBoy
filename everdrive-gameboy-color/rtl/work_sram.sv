// SPDX-License-Identifier: GPL-3.0-or-later
// Match the synchronous, write-through WRAM interface of the MiSTer CPU.
// Capture on its enabled edge. Even double speed leaves >=4 board clocks.
module work_sram(input clk,reset,tick,wr,input [14:0] addr,input [7:0] din,
    output [7:0] dout,output reg [14:0] a=0,output reg [7:0] data=0,
    output drive,output we,input [7:0] pins);
    reg [1:0] phase=0;
    reg bypass=0;
    assign drive=phase!=0;
    assign we=phase==2;
    assign dout=bypass?data:pins;
    always @(posedge clk) begin
        if(reset) begin phase<=0; bypass<=0; end
        else if(tick) begin
            a<=addr;
            data<=din;
            bypass<=wr;
            phase<=wr?1:0;
        end else if(phase!=0) phase<=phase+1'b1;
    end
endmodule
