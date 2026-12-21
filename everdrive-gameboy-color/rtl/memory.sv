// SPDX-License-Identifier: GPL-3.0-or-later
// Portable synchronous read/write RAMs matching the upstream Altera wrappers.
module dpram #(parameter addr_width=8, data_width=8, parameter mem_init_file=" ")(
    input logic clock_a, input logic clken_a, input logic [addr_width-1:0] address_a,
    input logic [data_width-1:0] data_a, input logic wren_a,
    output reg [data_width-1:0] q_a,
    input logic clock_b, input logic clken_b, input logic [addr_width-1:0] address_b,
    input logic [data_width-1:0] data_b, input logic wren_b,
    output reg [data_width-1:0] q_b
);
    (* ramstyle="M9K" *) reg [data_width-1:0] mem[0:(1<<addr_width)-1];
    integer i;
    initial for(i=0;i<(1<<addr_width);i=i+1) mem[i]=0;
    always @(posedge clock_a) if(clken_a) begin
        if(wren_a) begin mem[address_a]<=data_a; q_a<=data_a; end
        else q_a<=mem[address_a];
    end
    always @(posedge clock_b) if(clken_b) begin
        if(wren_b) begin mem[address_b]<=data_b; q_b<=data_b; end
        else q_b<=mem[address_b];
    end
endmodule

module spram #(parameter addr_width=8, data_width=8)(
    input logic clock, input logic clken, input logic [addr_width-1:0] address,
    input logic [data_width-1:0] data, input logic wren,
    output reg [data_width-1:0] q
);
    (* ramstyle="M9K" *) reg [data_width-1:0] mem[0:(1<<addr_width)-1];
    integer i;
    initial for(i=0;i<(1<<addr_width);i=i+1) mem[i]=0;
    always @(posedge clock) if(clken) begin
        if(wren) begin mem[address]<=data; q<=data; end else q<=mem[address];
    end
endmodule

// Verilog-facing save-state default registers. The actual save-state engine is
// disabled; VHDL components retain their upstream implementation and defaults.
module eReg_SavestateV #(parameter index=0, Adr=0, upper=63, lower=0,
                        parameter [63:0] def=0)(
    input clk,input [63:0] BUS_Din,input [9:0] BUS_Adr,
    input BUS_wren,input BUS_rst,output [63:0] BUS_Dout,
    input [upper:lower] Din,output [upper:lower] Dout
);
    reg [upper:lower] value=def[upper:lower];
    always @(posedge clk) begin
        if(BUS_rst) value<=def[upper:lower];
        else if(BUS_wren && BUS_Adr==Adr+index) value<=BUS_Din[upper:lower];
    end
    assign Dout=value;
    assign BUS_Dout=BUS_Adr==Adr+index?({{(64-(upper-lower+1)){1'b0}},Din}<<lower):64'd0;
endmodule
