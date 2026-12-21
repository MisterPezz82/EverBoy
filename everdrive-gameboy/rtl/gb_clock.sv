// SPDX-License-Identifier: GPL-3.0-or-later
// Exact-average Game Boy enables from the cartridge's 50 MHz oscillator.
// Enabling on the falling edge keeps upstream gated RAM clocks glitch-free.
module gb_clock #(parameter CLOCK_HZ=50000000)(input clk, input reset, input pause,
                output reg ce=0, output reg ce_n=0, output reg ce_2x=0);
    reg [25:0] phase=0;
    reg half_cycle=0;
    wire [26:0] sum = {1'b0,phase} + 27'd8388608;
    always @(negedge clk) begin
        ce <= 0; ce_n <= 0; ce_2x <= 0;
        if(reset) begin phase<=0; half_cycle<=0; end
        else if(!pause) begin
            if(sum >= CLOCK_HZ) begin
                phase <= sum - CLOCK_HZ;
                ce_2x <= 1;
                half_cycle <= ~half_cycle;
                if(!half_cycle) ce <= 1; else ce_n <= 1;
            end else phase <= sum[25:0];
        end
    end
endmodule
