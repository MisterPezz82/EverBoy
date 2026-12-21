// SPDX-License-Identifier: GPL-3.0-or-later
// Genesis bus/register bridge. PSRAM0 remains a normal host ROM; PSRAM1 holds
// the GB cartridge, loaded from byte 0x800000 of the packed Genesis image.
module everboy_mapper(
    input clk,input console_reset,
    input [23:1] md_a,input [15:0] md_din,
    input md_as_n,input md_oe_n,input md_we_lo_n,input md_we_hi_n,input md_ce_n,
    output reg [1:0] rom_page=0,
    output [15:0] md_dout,output drive_md,output host_rom_sel,
    output [22:0] gb_rom_addr,input [15:0] gb_rom_data,output gb_rom_read,
    output [16:0] gb_ram_addr,input [7:0] gb_ram_data,
    output [7:0] gb_ram_write_data,output gb_ram_write,
    output gb_ram_read,output running,output reg battery=0,
    input brm_writing, output meta_enable, meta_write, meta_we,
    output [4:0] meta_addr,output [7:0] meta_data,
    output [15:0] audio_l,output [15:0] audio_r,
    output [14:0] work_addr,output [7:0] work_data,input [7:0] work_q,
    output work_write,output work_tick
);
    wire rtc_pause,rtc_sel,rtc_write,rtc_latch;
    wire [2:0] rtc_index;
    wire [7:0] rtc_data;
    wire [15:0] rtc_status;
    wire register_sel=md_a[23:5]==19'h50986
`ifdef EVERBOY_BROWSER
        || (md_a[23:5]==19'h1f000 && !md_ce_n) // 3E0000-3E001F
`endif
        ;
    wire framebuffer_sel=md_a[23:14]==10'h0c0; // 300000-303FFF
    wire backup_sel=md_a[23:18]==6'h08; // 200000-23FFFF, 8-bit odd SRAM
    wire write_request=register_sel && !md_as_n && !md_we_lo_n;
    reg [2:0] write_sync=0;
    wire register_write=write_sync[2:1]==2'b01;
    reg [15:0] control=0;
    reg uniform_color=0;
    reg [7:0] joy=0;
    reg [2:0] mapper=0;
    reg [8:0] rom_mask=1;
    reg [2:0] ram_code=0;
    reg acquire=0,release_frame=0,clear_dirty=0;
    reg [16:0] ram_mask;
    wire machine_reset=console_reset || !control[0];
    assign running=control[0];
    always @* case(ram_code)
        1: ram_mask=17'h007ff;
        2: ram_mask=17'h01fff;
        3: ram_mask=17'h07fff;
        4: ram_mask=17'h1ffff;
        5: ram_mask=17'h0ffff;
        default: ram_mask=0;
    endcase
    always @(posedge clk) begin
        write_sync<={write_sync[1:0],write_request};
        acquire<=0; release_frame<=0; clear_dirty<=0;
        if(console_reset) begin rom_page<=0;control<=0; joy<=0; battery<=0; uniform_color<=0; end
        else if(register_write) case(md_a[4:1])
            2: begin control<=md_din;rom_page<=0;end
            3: joy<=md_din[7:0];
            4: mapper<=md_din[2:0];
            5: rom_mask<=md_din[8:0];
            6: ram_code<=md_din[2:0];
            8: acquire<=1;
            9: release_frame<=1;
            14: uniform_color<=md_din[0];
            10: if(!control[0] && md_din[15:2]==14'h2d00)
                    rom_page<=md_din[1:0];
            12: clear_dirty<=1;
            // Direct host arms backup only after verifying its complete payload.
            13: if(!control[0]) battery<=md_din==16'h5341 && (ram_code!=0 || mapper==2);
            default: ;
        endcase
    end
    wire [15:0] cart_addr;
    wire cart_rd,cart_wr,cart_oe;
    wire [7:0] cart_din,cart_dout;
    wire rom_sel,ram_sel,ram_we,mbc2,ram_dirty;
    wire [16:0] ram_addr;
    wire ce,lcd_on,pixel_valid;
    wire [1:0] lcd_mode;
    wire [14:0] pixel;
    gb_machine core(.clk(clk),.reset(machine_reset),.pause(control[1] || rtc_pause),.joy(joy),
        .work_addr(work_addr),.work_data(work_data),.work_q(work_q),
        .work_write(work_write),.work_tick(work_tick),
        .cart_addr(cart_addr),.cart_rd(cart_rd),.cart_wr(cart_wr),
        .cart_dout(cart_dout),.cart_din(cart_din),.cart_oe(cart_oe),
        .ce(ce),.lcd_on(lcd_on),.lcd_mode(lcd_mode),.pixel_valid(pixel_valid),
        .pixel(pixel),.audio_l(audio_l),.audio_r(audio_r),
        .serial_clk_in(1'b1),.serial_data_in(1'b1));
    gb_mbc banking(.clk(clk),.reset(machine_reset),.mapper(mapper),
        .rom_mask(rom_mask),.ram_mask(ram_mask),.addr(cart_addr),
        .rd(cart_rd),.wr(cart_wr),.din(cart_dout),
        .rom_addr(gb_rom_addr),.ram_addr(ram_addr),.rom_sel(rom_sel),
        .ram_sel(ram_sel),.ram_we(ram_we),.ram_dirty(ram_dirty),
        .clear_dirty(clear_dirty),.mbc2(mbc2),
        .rtc_sel(rtc_sel),.rtc_write(rtc_write),.rtc_latch(rtc_latch),.rtc_index(rtc_index));
    wire disable_clock=register_write && md_a[4:1]==13 && md_din==0 && !running;
    gb_rtc clock_chip(.clk(clk),.reset(console_reset || disable_clock),.running(running),
        .setup(register_write && md_a[4:1]==15 && mapper==3),
        .config_word(md_din),.status(rtc_status),.select_rtc(rtc_sel),.write_rtc(rtc_write),
        .latch_rtc(rtc_latch),.index(rtc_index),.din(cart_dout),.dout(rtc_data),
        .ram_busy(brm_writing || gb_ram_read || gb_ram_write),.pause(rtc_pause),
        .meta_enable(meta_enable),.meta_write(meta_write),.meta_we(meta_we),
        .meta_addr(meta_addr),.meta_data(meta_data));
    assign gb_rom_read=control[0] && rom_sel && cart_rd;
    assign cart_oe=rom_sel || ram_sel || rtc_sel;
    wire [7:0] rom_byte=gb_rom_addr[0]?gb_rom_data[7:0]:gb_rom_data[15:8];
    wire [7:0] cart_read_data=rom_sel?rom_byte:rtc_sel?rtc_data:(mbc2?{4'hf,gb_ram_data[3:0]}:gb_ram_data);
    reg [7:0] cart_latch=8'hff;
    always @(posedge clk) if(cart_rd && cart_oe) cart_latch<=cart_read_data;
    assign cart_din=cart_rd?cart_read_data:cart_latch;

    // Read-only host mirror of the active Game Boy cartridge RAM.
    wire host_backup_read=backup_sel && !md_ce_n && !md_oe_n;
    assign gb_ram_addr=host_backup_read?md_a[17:1]:ram_addr;
    assign gb_ram_read=host_backup_read || (control[0] && ram_sel && cart_rd);
    assign gb_ram_write=control[0] && ram_we;
    assign gb_ram_write_data=mbc2?{4'hf,cart_dout[3:0]}:cart_dout;

    wire [15:0] frame_data,frame_sequence,lease_sequence,incomplete_frames;
    wire ready,leased;
    gb_framebuffer framebuffer(.uniform_color(uniform_color),.clk(clk),.reset(machine_reset),.ce(ce),
        .lcd_on(lcd_on),.mode(lcd_mode),.pixel_valid(pixel_valid),.pixel(pixel),
        .acquire(acquire),.release_frame(release_frame),
        .host_word(md_a[13:1]),.host_data(frame_data),.ready(ready),.leased(leased),
        .sequence_number(frame_sequence),.leased_sequence(lease_sequence),
        .incomplete_frames(incomplete_frames));
    // One second at the 50 MHz board clock. The host acknowledges
    // actual VDP page switches by writing register 7 after the flip.
    reg [25:0] ticks=0;
    reg [7:0] produced=0,shown=0;
    reg [15:0] rates=0;
    reg in_blank=0;
    wire source_tick=ce && lcd_on && lcd_mode==1 && !in_blank;
    wire flip_tick=register_write && md_a[4:1]==7;
    function automatic [7:0] bcd_next(input [7:0] v);
        bcd_next=v==8'h99 ? v : v[3:0]==9?v+8'd7:v+8'd1;
    endfunction
    always @(posedge clk) begin
        if(machine_reset) begin
            ticks<=0;produced<=0;shown<=0;rates<=0;in_blank<=0;
        end else begin
            if(ce) in_blank<=lcd_on && lcd_mode==1;
            if(ticks==26'd49999999) begin
                ticks<=0;rates<={produced,shown};
                produced<={7'd0,source_tick};shown<={7'd0,flip_tick};
            end else begin
                ticks<=ticks+1'b1;
                if(source_tick)produced<=bcd_next(produced);
                if(flip_tick)shown<=bcd_next(shown);
            end
        end
    end
    reg [15:0] register_data;
    always @* case(md_a[4:1])
        0: register_data=16'h4742;
        1: register_data=16'h0001;
        2: register_data=control;
        3: register_data={8'd0,joy};
        4: register_data={13'd0,mapper};
        5: register_data={7'd0,rom_mask};
        6: register_data={13'd0,ram_code};
        7: register_data={12'd0,ram_dirty,lcd_on,leased,ready};
        8: register_data=lease_sequence;
        9: register_data=frame_sequence;
        10: register_data=incomplete_frames;
        `ifdef EVERBOY_SE
        11: register_data=16'h4335; // C5 verified pattern reuse
        12: register_data=rates;
        `endif
        13: register_data=battery?16'h5341:16'h0000;
        14: register_data={14'h2d00,rom_page}; // EDAPP window readback
        15: register_data=rtc_status;
        default: register_data=0;
    endcase
    assign drive_md=!md_oe_n && ((!md_ce_n && (framebuffer_sel || backup_sel)) ||
                                (register_sel && !md_as_n));
    assign md_dout=register_sel?register_data:backup_sel?{8'hff,gb_ram_data}:frame_data;
    assign host_rom_sel=!md_ce_n && !md_oe_n && !framebuffer_sel && !backup_sel && !register_sel;
endmodule
