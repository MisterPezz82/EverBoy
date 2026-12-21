// SPDX-License-Identifier: GPL-3.0-or-later
// Matches Krikzz's reference DAC phase/serial-data interface.
module everboy_audio(input clk,input enabled,
    input signed [15:0] left,input signed [15:0] right,
    output mclk,output lrck,output reg sdin=0);
    reg [25:0] accumulator=0;
    wire [26:0] sum={1'b0,accumulator}+27'd22579200;
    wire tick=sum>=27'd50000000;
    reg [8:0] phase=0;
    reg signed [15:0] sample_l=0,sample_r=0;
    assign mclk=phase[0];
    assign lrck=phase[8];
    always @(posedge clk) begin
        accumulator<=tick?sum-27'd50000000:sum[25:0];
        if(tick) begin
            phase<=phase+1'b1;
            if(phase[3:0]==15) sdin<=phase[8]?sample_r[15-phase[7:4]]:sample_l[15-phase[7:4]];
            if(phase==511) begin
                sample_l<=enabled?left:16'sd0;
                sample_r<=enabled?right:16'sd0;
            end
        end
    end
endmodule
