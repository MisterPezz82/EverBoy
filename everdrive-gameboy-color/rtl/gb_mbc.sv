// SPDX-License-Identifier: GPL-3.0-or-later
// The clock itself is in gb_rtc. Keep RTC accesses off the RAM bus.
module gb_mbc(
    input clk, input reset, input [2:0] mapper,
    input [8:0] rom_mask, input [16:0] ram_mask,
    input [15:0] addr, input rd, input wr, input [7:0] din,
    output [22:0] rom_addr, output [16:0] ram_addr,
    output rom_sel, output ram_sel, output ram_we,
    output reg ram_dirty=0, input clear_dirty,
    output mbc2, output rtc_sel, rtc_write, rtc_latch, output [2:0] rtc_index
);
    reg latch_zero=0, invalid_bank=0;
    reg [8:0] bank=1;
    reg [3:0] ram_bank=0;
    reg [1:0] high_bank=0;
    reg mode=0, ram_enable=0, old_wr=0;
    wire write_edge = wr & ~old_wr;
    wire [8:0] low_window_bank = mapper==1 && mode ? {2'b0,high_bank,5'b0}:9'd0;
    wire [8:0] high_window_bank = mapper==1 ? {2'b0,high_bank,bank[4:0]}:bank;
    wire [8:0] selected_bank = (addr[14]?high_window_bank:low_window_bank) & rom_mask;
    wire [3:0] selected_ram_bank = mapper==1 ? (mode?{2'b0,high_bank}:4'd0):ram_bank;
    assign rom_addr = {selected_bank,addr[13:0]};
    // MBC2's built-in 512 nibbles are present even though its header RAM-size
    // byte is zero. The ordinary external-RAM mask must not erase that address.
    assign ram_addr = mapper==2 ? {8'd0,addr[8:0]}:
                                 ({selected_ram_bank,addr[12:0]} & ram_mask);
    assign rom_sel = ~addr[15];
    assign mbc2 = mapper==2;
    assign ram_sel = addr[15:13]==3'b101 && ram_enable &&
                     (mapper!=3 || (!invalid_bank && ram_bank<8)) && (ram_mask!=0 || mapper==2);
    assign rtc_sel=mapper==3 && !invalid_bank && ram_enable && addr[15:13]==3'b101 &&
                   ram_bank>=8 && ram_bank<=12;
    assign rtc_index=ram_bank[2:0];
    assign rtc_write=rtc_sel && write_edge;
    assign rtc_latch=mapper==3 && addr[15:13]==3 && write_edge && latch_zero && din==1;
    assign ram_we = ram_sel && wr;
    always @(posedge clk) begin
        old_wr <= wr;
        if(reset) begin
            latch_zero<=0;invalid_bank<=0;bank<=1; ram_bank<=0; high_bank<=0; mode<=0;
            ram_enable<=mapper==0; ram_dirty<=0; old_wr<=0;
        end else begin
            if(clear_dirty) ram_dirty<=0;
            if(write_edge && ram_sel) ram_dirty<=1;
            if(write_edge && ~addr[15]) case(mapper)
                1: case(addr[14:13])
                    0: ram_enable<=din[3:0]==4'ha;
                    1: bank<={4'd0,(din[4:0]==0?5'd1:din[4:0])};
                    2: high_bank<=din[1:0];
                    3: mode<=din[0];
                endcase
                2: if(!addr[14]) begin
                    if(!addr[8]) ram_enable<=din[3:0]==4'ha;
                    else bank<={5'd0,(din[3:0]==0?4'd1:din[3:0])};
                end
                3: case(addr[14:13])
                    0: ram_enable<=din[3:0]==4'ha;
                    1: bank<={2'd0,(din[6:0]==0?7'd1:din[6:0])};
                    2: begin ram_bank<=din[3:0]; invalid_bank<=|din[7:4];end
                    3: latch_zero<=din==0;
                endcase
                5: if(addr<16'h2000) ram_enable<=din[3:0]==4'ha;
                   else if(addr<16'h3000) bank[7:0]<=din;
                   else if(addr<16'h4000) bank[8]<=din[0];
                   else if(addr<16'h6000) ram_bank<=din[3:0];
                default: ;
            endcase
        end
    end
endmodule
