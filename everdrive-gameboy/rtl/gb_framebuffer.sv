// SPDX-License-Identifier: GPL-3.0-or-later
// Three packed two-bit frame buffers. The host explicitly leases a completed
// frame, so producer/consumer rates can differ without DMA reading live pixels.
module gb_framebuffer(
    input clk, input reset, input ce, input lcd_on,
    input [1:0] mode, input pixel_valid, input [1:0] pixel,
    input acquire, input release_frame,
    input [12:0] host_word, output reg [15:0] host_data,
    output reg ready=0, output reg leased=0,
    output reg [15:0] sequence_number=0,
    output reg [15:0] leased_sequence=0,
    output reg [15:0] incomplete_frames=0
);
    // 4096 16-bit words per bank; 2880 are used. 2 bpp here, expanded at read.
    (* ramstyle="M9K" *) reg [15:0] pixels[0:12287];
    reg [1:0] write_bank=0, latest_bank=1, lease_bank=2;
    reg [1:0] previous_mode=0;
    reg previous_on=0;
    reg [7:0] x=0, y=0;
    reg [15:0] count=0;
    reg [13:0] shift=0;
    wire [11:0] tile_row_address = ({4'd0,y[7:3]} * 12'd160) +
                                  ({7'd0,x[7:3]} << 3) + {9'd0,y[2:0]};
    wire [13:0] write_address = {write_bank,12'd0}+{2'd0,tile_row_address};
    wire [13:0] read_address = {lease_bank,12'd0}+{2'd0,host_word[12:1]};
    reg [15:0] packed_read;
    reg read_half;
    wire effective_leased = (leased && !release_frame) || (acquire && ready);
    wire [1:0] effective_lease_bank = acquire && ready ? latest_bank:lease_bank;
    function automatic [15:0] expand(input [7:0] p);
        expand = {2'b00,p[7:6]} * 16'h1000 +
                 {2'b00,p[5:4]} * 16'h0100 +
                 {2'b00,p[3:2]} * 16'h0010 +
                 {2'b00,p[1:0]} + 16'h1111;
    endfunction
    always @(posedge clk) begin
        packed_read <= pixels[read_address];
        read_half <= host_word[0];
        host_data <= !lcd_on || !ready ? 16'h1111:
                     expand(read_half?packed_read[7:0]:packed_read[15:8]);
        if(!reset && ce && lcd_on && pixel_valid && count<23040) begin
            shift <= {shift[11:0],pixel};
            if(x[2:0]==7) pixels[write_address] <= {shift,pixel};
        end
        if(reset) begin
            write_bank<=0; latest_bank<=1; lease_bank<=2;
            ready<=0; leased<=0; sequence_number<=0; leased_sequence<=0;
            x<=0; y<=0; count<=0; previous_mode<=0; previous_on<=0;
            incomplete_frames<=0;
        end else begin
            if(release_frame) leased<=0;
            if(acquire && ready) begin
                leased<=1; lease_bank<=latest_bank; leased_sequence<=sequence_number;
            end
            if(ce) begin
                previous_mode<=mode; previous_on<=lcd_on;
                if(!lcd_on || !previous_on) begin x<=0; y<=0; count<=0; end
                else if(mode==1 && previous_mode!=1) begin
                    if(count==23040) begin
                        latest_bank<=write_bank;
                        sequence_number<=sequence_number+1'b1;
                        ready<=1;
                        // Never select the new completed frame or a leased one.
                        if(write_bank!=0 && (!effective_leased || effective_lease_bank!=0)) write_bank<=0;
                        else if(write_bank!=1 && (!effective_leased || effective_lease_bank!=1)) write_bank<=1;
                        else write_bank<=2;
                    end else incomplete_frames<=incomplete_frames+1'b1;
                    x<=0; y<=0; count<=0;
                end else if(pixel_valid && count<23040) begin
                    count<=count+1'b1;
                    if(x==159) begin x<=0; y<=y+1'b1; end
                    else x<=x+1'b1;
                end
            end
        end
    end
endmodule
