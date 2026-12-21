`timescale 1ns/1ps
// Exercise the actual top-level bidirectional pins rather than bypassing the
// memory mux. Delays are test assumptions, not measured cartridge timings.
module tb_save;
    reg clk=0; always #10 clk=~clk;
    reg [23:0] a=0;
    reg [15:0] d=0;
    reg ce=1,oe=1,we=1,asn=1,srst=0;
    wire [15:0] md,psr,srm;
    wire [21:0] pa;
    wire [17:0] sa;
    wire dir,pc,po,pw,sc,so,sw,brm_we,rom_we;
    wire [9:0] fci;
    assign fci[1]=1;
    reg [7:0] rom[0:32767],cart[0:131071],work[0:32767];
    reg [15:0] expected[0:6119],loaded[0:16383];
    assign md=we?16'hzzzz:d;
    wire [15:0] p_read;
    wire [7:0] s_read;
    assign #70 p_read=(pc || po)?16'hffff:pa[21]?{8'd0,cart[pa[16:0]]}:loaded[pa[13:0]];
    assign #15 s_read=(sc || so)?8'hff:work[sa[14:0]];
    assign psr=(!pc && !po)?p_read:16'hzzzz;
    assign srm=(!sc && !so)?{8'd0,s_read}:16'hzzzz;
    wire [17:0] ba;
    wire [15:0] bd;
    wire blo,bhi,bo;
    reg [7:0] backup[0:32767];
    wire [7:0] readbyte;
    assign #55 readbyte=(!bo && !blo)?backup[ba[14:0]]:8'hff;
    assign bd=(!bo && !blo)?{8'd0,readbyte}:16'hzzzz;
    integer pulses=0;
    reg allow_write=0;
    always @(posedge clk) begin
        if(!bhi || (!blo && ba>32767)) $fatal(1,"outside save range");
        if(!brm_we) begin
            if(!allow_write || !bo || blo || dut.clearing || !dut.running) $fatal(1,"unsafe BRM cycle");
            if(ba!=0 && ba!=32767) $fatal(1,"unexpected address %x",ba);
            backup[ba[14:0]]<=bd[7:0];
            pulses<=pulses+1;
        end
    end
    top dut(.CLK(clk),.BTN(1'b0),.MD_SRSTFn(srst),
        .MD_D(md),.MD_A(a[23:1]),.MD_ASn(asn),.MD_CELn(ce),.MD_OEn(oe),
        .MD_WEHn(we),.MD_WELn(we),.MD_DDIR(dir),.PSR0_WEn(rom_we),
        .PSR1_A(pa),.PSR1_D(psr),.PSR1_CEn(pc),.PSR1_WEn(pw),.PSR1_OEn(po),
        .SRM_A(sa),.SRM_D(srm),.SRM_CEn(sc),.SRM_WEn(sw),.SRM_OEn(so),
        .BRM_A(ba),.BRM_D(bd),.BRM_OEn(bo),.BRM_LBn(blo),.BRM_UBn(bhi),.BRM_WEn(brm_we),.FCI_IO(fci),.FCI_MOSI(1'b0),.FCI_SCK(1'b0));
    integer clear_cycles=0,work_cycles=0;
    always @(posedge clk) begin
        if(!rom_we) $fatal(1,"Protected memory write");
        if(!pw) begin
            if(pc || !po) $fatal(1,"PSRAM bus conflict");
            if(pa[21]) cart[pa[16:0]]<=psr[7:0];
            else if(dut.running || pa>=16384) $fatal(1,"unexpected game ROM write");
            else loaded[pa[13:0]]<=psr;
            if(dut.clearing) clear_cycles<=clear_cycles+1;
        end
        if(!sw) begin
            if(sc || !so) $fatal(1,"WRAM bus conflict");
            work[sa[14:0]]<=srm[7:0];
            if(dut.running) work_cycles<=work_cycles+1;
        end
    end
    task write_md(input [23:0] addr,input [15:0] value);
        begin
            @(negedge clk); a=addr;ce=0;asn=0;d=value;
            #40;we=0;#180;
            if(dir) $fatal(1,"MD write contention");
            we=1;ce=1;asn=1;#120;
        end
    endtask
    task check_md(input [23:0] addr,input [15:0] value);
        begin
            @(negedge clk); a=addr;ce=0;asn=0;#40;oe=0;#140;
            if(!dir || md!==value) $fatal(1,"MD %x got %x expected %x",addr,md,value);
            oe=1;ce=1;asn=1;#120;
        end
    endtask
    integer i,timeout;

    task boot(input bit enable_save);
        begin
            srst=0;
            repeat(12) @(posedge clk);
            dut.hold_reset=4; srst=1;
            repeat(10) @(posedge clk);
            check_md(24'h3e001a,0);
            write_md(24'h3e0024,1);
            wait(!dut.clearing);
            for(i=0;i<16384;i=i+1)
                write_md(24'h3e0026,{rom[2*i],rom[2*i+1]});
            write_md(24'h3e0008,5);
            write_md(24'h3e000a,1);
            write_md(24'h3e000c,3);
            write_md(24'h3e001a,16'h1234);
            check_md(24'h3e001a,0);
            if(enable_save) begin
                write_md(24'h3e001a,16'h5341);
                check_md(24'h3e001a,16'h5341);
            end
            allow_write=enable_save;
            write_md(24'h3e0004,1);
            timeout=0;
            while(!(dut.writing && dut.write_addr==17'h7fff) && timeout<90000000) begin
                @(posedge clk);timeout=timeout+1;
                if(timeout%10000000==0)begin $display("step %d cpu %h writes %d battery %b",timeout,dut.mapper.core.machine.cpu_addr,pulses,enable_save); $fflush(); end
            end
            if(timeout>=90000000) $fatal(1,"timeout cpu %x",dut.mapper.core.machine.cpu_addr);
            repeat(300) @(posedge clk);
            $display("boot done %d, writes %d",timeout,pulses); $fflush();
            allow_write=0;
        end
    endtask
    initial begin
        $readmemh("build/savetest.hex",rom);
        backup[0]=8'h1a; backup[32767]=8'hb0;
        boot(1);
        if(backup[0]!=8'h1b || backup[32767]!=8'hb1 || pulses!=8) $fatal(1,"1 got %x %x pulses %d",backup[0],backup[32767],pulses);
        boot(0);
        if(backup[0]!=8'h1b || backup[32767]!=8'hb1 || pulses!=8) $fatal(1,"volatile game touched battery");
        boot(1);
        if(backup[0]!=8'h1c || backup[32767]!=8'hb2 || pulses!=16) $fatal(1,"restore %x %x %d",backup[0],backup[32767],pulses);
        $display("PASS real CPU MBC5 reads, increments, bank 0 and 3 writes, reset, loader clear, volatile game isolation and restore");
        $finish;
    end
endmodule
