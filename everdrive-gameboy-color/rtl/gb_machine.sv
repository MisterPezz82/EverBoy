// SPDX-License-Identifier: GPL-3.0-or-later
module gb_machine(
    input clk, input reset, input pause, input [7:0] joy,
    output [15:0] cart_addr, output cart_rd, output cart_wr,
    output [7:0] cart_dout, input [7:0] cart_din, input cart_oe,
    output ce, output lcd_on, output [1:0] lcd_mode,
    output pixel_valid, output [14:0] pixel,
    output [14:0] work_addr,output [7:0] work_data,input [7:0] work_q,
    output work_write, output work_tick,
    output [15:0] audio_l, output [15:0] audio_r,
    input serial_clk_in, input serial_data_in,
    output serial_clk_out, output serial_data_out
);
    // The upstream CPU uses both edges of its system clock. 25 MHz provides a
    // full 20 ns for each half-cycle while retaining exact-average GB enables.
    reg gb_clk_div=0;
    always @(posedge clk) gb_clk_div<=~gb_clk_div;
    wire ce_gb,ce_n,ce_2x;
    // One 50 MHz sampling strobe after each enabled 25 MHz rising edge.
    assign ce=ce_gb && gb_clk_div;
    wire [1:0] joy_select;
    wire [3:0] keys = (~joy_select[0]?~joy[3:0]:4'hf) &
                      (~joy_select[1]?~joy[7:4]:4'hf);
    // The upstream reset synchronizer samples reset on an enabled edge.
    // Keep the strobes running while reset is held, including game changes.
    gb_clock #(.CLOCK_HZ(25000000)) clock_enable(.clk(gb_clk_div),.reset(1'b0),.pause(pause && !reset),
                         .ce(ce_gb),.ce_n(ce_n),.ce_2x(ce_2x));
    wire work_ce;
    assign work_tick=work_ce && !gb_clk_div;
    gb_color machine(
        .work_addr(work_addr),.work_data(work_data),.work_q(work_q),
        .work_write(work_write),.work_ce(work_ce),
        .reset(reset),.clk_sys(gb_clk_div),.ce(ce_gb),.ce_n(ce_n),.ce_2x(ce_2x),
        .joystick(joy),.isGBC(1'b1),.real_cgb_boot(1'b0),.isSGB(1'b0),
        .extra_spr_en(1'b0),.ext_bus_addr(cart_addr[14:0]),
        .ext_bus_a15(cart_addr[15]),.cart_rd(cart_rd),.cart_wr(cart_wr),
        .cart_do(cart_din),.cart_di(cart_dout),.cart_oe(cart_oe),
        .cgb_boot_download(1'b0),.dmg_boot_download(1'b0),.sgb_boot_download(1'b0),
        .ioctl_wr(1'b0),.ioctl_addr(25'd0),.ioctl_dout(16'd0),
        .boot_gba_en(1'b0),.fast_boot_en(1'b1),
        .audio_l(audio_l),.audio_r(audio_r),.audio_no_pops(1'b0),
        .megaduck(1'b0),.lcd_clkena(pixel_valid),.lcd_data(pixel),
        .lcd_mode(lcd_mode),.lcd_on(lcd_on),.joy_p54(joy_select),.joy_din(keys),
        .gg_reset(reset),.gg_en(1'b0),.gg_code(129'd0),
        .serial_clk_in(serial_clk_in),.serial_data_in(serial_data_in),
        .serial_clk_out(serial_clk_out),.serial_data_out(serial_data_out),
        .increaseSSHeaderCount(1'b0),.cart_ram_size(8'd0),
        .save_state(1'b0),.load_state(1'b0),.savestate_number(2'd0),
        .SaveStateExt_Dout(64'd0),.Savestate_CRAMReadData(16'd0),
        .SAVE_out_Dout(64'd0),.SAVE_out_done(1'b0),
        .savestate_sdram_busy(1'b0),.rewind_on(1'b0),.rewind_active(1'b0)
    );
endmodule
