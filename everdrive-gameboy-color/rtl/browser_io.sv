// SPDX-License-Identifier: GPL-3.0-or-later
module browser_io(
    input clk, reset, selected, read_cycle, write_cycle, running,
    input [2:0] reg_index,
    input [15:0] md_data,
    input mosi, ss, sck,
    output miso, fifo_empty,
    output reg [15:0] read_data,
    output [21:0] upload_addr,
    output reg [15:0] upload_data=0,
    output upload_active, upload_we, clearing, clear_we,
    output [16:0] clear_addr
);
    // Each 68000 bus cycle is much longer than two 50 MHz clocks.
    reg [2:0] rd_sync=0, wr_sync=0;
    always @(posedge clk) begin
        rd_sync <= {rd_sync[1:0], selected && read_cycle};
        wr_sync <= {wr_sync[1:0], selected && write_cycle};
    end
    wire rd = rd_sync[2:1]==2'b01;
    wire wr = wr_sync[2:1]==2'b01;
    wire [7:0] fifo_byte;
    wire [31:0] fifo_status;
    // Pop at the end of a host read. The data must stay stable up to /OE rising.
    wire pop_end = rd_sync[2:1]==2'b10;
    reg fifo_read=0;
    always @(posedge clk) if (rd) fifo_read <= reg_index==0;
    ed_spi fifo(.clk(clk), .reset(reset), .mosi(mosi), .ss(ss), .spi_clk(sck),
        .miso(miso), .empty(fifo_empty), .cpu_push(wr && reg_index==0),
        .cpu_pop(pop_end && fifo_read), .cpu_byte(md_data[7:0]),
        .rx_byte(fifo_byte), .status(fifo_status), .debug(), .cfg_reset());

    reg [2:0] phase=0;
    reg [22:0] word_number=0;
    reg upload_error=0;
    reg [20:0] clear_count=0;
    assign clearing=clear_count[20];
    assign clear_addr=clear_count[19:3];
    assign clear_we=clearing && clear_count[2:0]>=2 && clear_count[2:0]<=5;
    assign upload_active=phase!=0;
    assign upload_we=phase>=2 && phase<=5;
    assign upload_addr=word_number[21:0];
    always @(posedge clk) begin
        if (reset) begin
            phase<=0;
            word_number<=0;
            clear_count<=0;
            upload_error<=0;
        end else begin
            if (clearing) clear_count<=clear_count+1'b1;
            if (upload_active) begin
                phase<=phase+1'b1;
                if (phase==7) word_number<=word_number+1'b1;
            end
            if (wr && reg_index==2 && !running && !upload_active) begin
                word_number<=0;
                upload_error<=0;
                if (md_data[0]) clear_count<=21'h100000;
            end
            if (wr && reg_index==3) begin
                if (running || clearing || upload_active || (|word_number[22:21])) upload_error<=1;
                else begin
                    upload_data<=md_data;
                    phase<=1;
                end
            end
        end
    end
    always @* case (reg_index)
        0: read_data={8'd0,fifo_byte};
        1: read_data=fifo_status[15:0];
        2: read_data={13'd0,upload_error,clearing,upload_active};
        3: read_data=word_number[15:0];
        4: read_data={9'd0,word_number[22:16]};
        default: read_data=0;
    endcase
endmodule
