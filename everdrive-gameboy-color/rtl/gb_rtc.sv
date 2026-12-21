// SPDX-License-Identifier: GPL-3.0-or-later
// Battery backed MBC3. One 50 MHz oscillator, independent of CPU speed/pause.
// CART(15) is only configurable before the host releases the game CPU.
module gb_rtc #(parameter integer HZ=50000000)(
    input clk, reset, running, setup, input [15:0] config_word,
    input select_rtc, write_rtc, latch_rtc, input [2:0] index, input [7:0] din,
    output [7:0] dout, output [15:0] status,
    input ram_busy, output meta_enable, output pause,
    output meta_write, meta_we, output [4:0] meta_addr, output [7:0] meta_data
);
    reg armed=0, enabled=0;
    reg [25:0] divider=0;
    reg [5:0] sec=0,minute=0,ws=0,wm=0;
    reg [4:0] hour=0,wh=0;
    reg [8:0] day=0;
    reg [15:0] wd=0,tag=0;
    reg carry=0,halt=0;
    reg [7:0] serial_no=0;
    reg [39:0] latched=0;
    reg frozen=0;
    reg dirty=0;
    wire [39:0] live={carry,halt,5'd0,day,3'd0,hour,2'd0,minute,2'd0,sec};
    wire [39:0] wall={wd,3'd0,wh,2'd0,wm,2'd0,ws};
    wire [39:0] view_time=frozen?latched:live;
    assign dout=enabled && select_rtc && index<=4 ? view_time[index*8+:8]:8'hff;
    assign status=enabled?16'h5254:armed?16'h544d:16'h0000;
    assign meta_enable=armed;
    wire tick=divider==HZ-1;
    wire day_tick=(sec==59 && minute==59 && hour==23);
    wire wall_day=(ws==59 && wm==59 && wh==23);
    // Two alternating 16-byte slots in the upper (even) BRM lane.
    // Invalidate the next slot first and write its commit marker last.
    reg [111:0] snapshot=0;
    reg [7:0] check=0;
    reg [4:0] step=0;
    reg [2:0] phase=0;
    reg [3:0] settle=0;
    assign pause=settle!=0;
    assign meta_write=settle==15 && running && enabled && !reset;
    assign meta_we=meta_write && phase>=2 && phase<=5;
    assign meta_addr={serial_no[0],step[3:0]-4'd1};
    assign meta_data=step==0?8'd0:step==16?8'ha5:step==15?check:snapshot[7:0];
    always @(posedge clk) begin
        if(reset) begin
            armed<=0;enabled<=0;dirty<=0;frozen<=0;settle<=0;divider<=0;
        end else if(!running) begin
            settle<=0;divider<=0;frozen<=0;
            if(setup) begin
                if(config_word==16'h5400) begin armed<=1;enabled<=0;dirty<=0;end
                else if(config_word==0) begin armed<=0;enabled<=0;dirty<=0;end
                else if(armed) begin
                    if(config_word==16'h54a5) begin enabled<=1;dirty<=1;end
                    case(config_word[15:8])
                        8'h60:sec<=config_word[5:0];
                        8'h61:minute<=config_word[5:0];
                        8'h62:hour<=config_word[4:0];
                        8'h63:day[7:0]<=config_word[7:0];
                        8'h64:{carry,halt,day[8]}<={config_word[7:6],config_word[0]};
                        8'h65:ws<=config_word[5:0];
                        8'h66:wm<=config_word[5:0];
                        8'h67:wh<=config_word[4:0];
                        8'h68:wd[7:0]<=config_word[7:0];
                        8'h69:wd[15:8]<=config_word[7:0];
                        8'h6a:tag[7:0]<=config_word[7:0];
                        8'h6b:tag[15:8]<=config_word[7:0];
                        8'h6c:serial_no<=config_word[7:0];
                        default:;
                    endcase
                end
            end
        end else if(enabled) begin
            // Stop the core only in an idle RAM window. Wait for in-flight
            // bus strobes and clock enables to drain before taking the pins.
            if(!pause) begin
                if(dirty && !ram_busy) settle<=1;
            end else if(settle!=15) begin
                if(ram_busy)settle<=0;
                else if(settle==14) begin
                    settle<=15;step<=0;phase<=0;dirty<=0;check<=0;
                    serial_no<=serial_no+1'b1;
                    snapshot<={8'h63,serial_no+8'd1,tag,wall,live};
                end else settle<=settle+1'b1;
            end else begin
                phase<=phase+1'b1;
                if(phase==7) begin
                    if(step==16) settle<=0;
                    else begin
                        if(step!=0)begin
                            check<=check+snapshot[7:0];
                            snapshot<={8'd0,snapshot[111:8]};
                        end
                        step<=step+1'b1;
                    end
                end
            end
            divider<=tick?0:divider+1'b1;
            if(tick) begin
                // With no MCU time available, checkpoint the local clock.
                if(wd==16'hffff)dirty<=1;
                else begin
                    ws<=ws==59?0:ws+1'b1;
                    if(ws==59) wm<=wm==59?0:wm+1'b1;
                    if(ws==59 && wm==59) wh<=wh==23?0:wh+1'b1;
                    if(wall_day)wd<=wd+1'b1;
                end
                if(!halt)begin
                    sec<=sec==59?0:sec+1'b1;
                    if(sec==59)minute<=minute==59?0:minute+1'b1;
                    if(sec==59 && minute==59)hour<=hour==23?0:hour+1'b1;
                    if(day_tick)begin day<=day+1'b1;if(&day)carry<=1;end
                end
            end
            if(latch_rtc) begin latched<=live;frozen<=1;end
            if(write_rtc && select_rtc) begin
                dirty<=1;
                case(index)
                    0:sec<=din[5:0];
                    1:minute<=din[5:0];
                    2:hour<=din[4:0];
                    3:day[7:0]<=din;
                    4:{carry,halt,day[8]}<={din[7:6],din[0]};
                    default:;
                endcase
            end
        end
    end
endmodule
