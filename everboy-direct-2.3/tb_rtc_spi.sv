`timescale 1ns/1ps
module tb_rtc_spi;
    reg clk=0;
    always #10 clk=~clk;
    reg reset=1, selected=0, rd=0, wr=0, running=0;
    reg [2:0] index=0;
    reg [15:0] host_data=0;
    reg mosi=0, ss=1, sck=0;
    wire miso,empty,active,we,clearing,clear_we;
    wire [15:0] data,write_data;
    wire [21:0] addr;
    wire [16:0] clear_addr;
    browser_io dut(clk,reset,selected,rd,wr,running,index,host_data,
        mosi,ss,sck,miso,empty,data,addr,write_data,active,we,clearing,clear_we,clear_addr);

    task host_write(input [2:0] reg_id,input [15:0] value);
        begin
            @(negedge clk); index=reg_id; selected=1; wr=1; host_data=value;
            repeat(12) @(negedge clk);
            selected=0; wr=0;
            repeat(5) @(negedge clk);
        end
    endtask
    task spi_byte(input [7:0] sent,output [7:0] received);
        integer bit_id;
        begin
            for(bit_id=7;bit_id>=0;bit_id=bit_id-1) begin
                mosi=sent[bit_id]; #40; sck=1; received[bit_id]=miso;
                #40; sck=0;
            end
        end
    endtask
    task fifo_start(input [7:0] cmd);
        reg [7:0] ignore;
        begin
            // Give the asynchronous select logic a real reset edge.
            ss=0; #80;
            spi_byte(cmd,ignore);
            spi_byte(0,ignore); spi_byte(0,ignore);
            spi_byte(8'h81,ignore); spi_byte(1,ignore);
        end
    endtask
    reg [7:0] got;
    reg [7:0] cmd[0:3],reply[0:5];
    integer i;
    initial begin
        cmd[0]=8'h2b;cmd[1]=8'hd4;cmd[2]=8'h14;cmd[3]=8'heb;
        reply[0]=8'h26;reply[1]=8'h12;reply[2]=8'h20;reply[3]=8'h23;reply[4]=8'h58;reply[5]=8'h23;
        ss=0;#5;ss=1;repeat(8)@(negedge clk);reset=0;
        index=1;#1;if(data!==16'h800)$fatal(1,"initial flags %x",data);
        for(i=0;i<4;i=i+1)host_write(0,{8'd0,cmd[i]});
        fifo_start(8'ha1);spi_byte(0,got);
        for(i=0;i<4;i=i+1)begin
            spi_byte(0,got);if(got!==cmd[i])$fatal(1,"bad command byte %d %x",i,got);
        end
        ss=1;#350;if(!empty)$fatal(1,"TX not drained");
        fifo_start(8'ha0);
        for(i=0;i<6;i=i+1)spi_byte(reply[i],got);
        spi_byte(0,got);ss=1;#280;
        index=1;#1;if(data!==16'h806)$fatal(1,"reply flags %x",data);
        for(i=0;i<6;i=i+1)begin
            @(negedge clk);index=0;selected=1;rd=1;repeat(10)@(negedge clk);
            if(data!=={8'd0,reply[i]})$fatal(1,"bad reply byte %d %x",i,data);
            rd=0;selected=0;repeat(7)@(negedge clk);
        end
        index=1;#1;if(data!==16'h800)$fatal(1,"final flags %x",data);
        $display("PASS SPI command 2B D4 14 EB, six clock bytes and empty status");
        $finish;
    end
endmodule
