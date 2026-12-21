// Derived board interface: krikzz/mega-ed-pub, SE example.

module top(
	
	inout  [15:0]MD_D,
	input  [23:1]MD_A,
	input  MD_ASn,
	input  MD_CASn,
	input  MD_CEHn,
	input  MD_CELn,
	input  MD_OEn,
	input  MD_WEHn,
	input  MD_WELn,
	input  MD_VCLK,
	input  MD_ECLK,
	input  MD_SRSTFn,
	output MD_CART,
	output MD_DTAKn,
	output MD_HRSTFn,
	output [3:0]MD_SMS,
	
	output MD_DDIR,
	output MD_DOEn,
	
	output MKEY_ACT,
	output MKEY_SET,
	
	output [21:0]PSR0_A,
	inout  [15:0]PSR0_D,
	output PSR0_OEn,
	output PSR0_WEn,
	output PSR0_LBn,
	output PSR0_UBn,
	output PSR0_CEn,
	
	output [21:0]PSR1_A,
	inout  [15:0]PSR1_D,
	output PSR1_OEn,
	output PSR1_WEn,
	output PSR1_LBn,
	output PSR1_UBn,
	output PSR1_CEn,
	
	output [17:0]SRM_A,
	inout  [15:0]SRM_D,
	output SRM_OEn,
	output SRM_WEn,
	output SRM_LBn,
	output SRM_UBn,
	output SRM_CEn,
	
	output [17:0]BRM_A,
	inout  [15:0]BRM_D,	
	output BRM_OEn,
	output BRM_WEn,
	output BRM_LBn,
	output BRM_UBn,
	
	inout  [9:0]FCI_IO,
	input  FCI_MOSI,
	input  FCI_SCK,
	output FCI_MISO,
	//input  DCLK,//shorted with FCI_SCK
	
	input  FPG_GPCK,
	inout  [4:0]FPG_GPIO,
	
	input  CLK,
	input  BTN,
	output LED_G,
	output LED_R,
	
	output DAC_MCLK, 
	output DAC_LRCK, 
	output DAC_SCLK, 
	output DAC_SDIN
	
);
    // Pin definitions and board-safe inactive levels follow Krikzz's SE mapper.
    assign FCI_IO=10'bzzzzzzzzzz;
    `ifdef EVERBOY_BROWSER
    assign FCI_IO[0]=1'b1;
    `else
    assign FCI_IO[2]=1'b1;
    assign FCI_MISO=1'bz;
    `endif
    assign FCI_IO[4]=1'b1;
    assign FCI_IO[6]=BTN;
    assign FPG_GPIO=5'bzzzzz;
    assign MD_SMS=4'bzzzz;
    assign MD_CART=1'b0;
    assign MD_DTAKn=1'bz;
    assign MKEY_ACT=1'b1;
    `ifdef EVERBOY_STARTUP_RESET
    assign MKEY_SET=1'b0;
    `else
    assign MKEY_SET=1'bz;
    `endif
    assign LED_G=1'bz;
    assign LED_R=1'bz;
    `ifdef EVERBOY_STARTUP_RESET
    // Hold the console in reset through mapper initialization.
    // At 50 MHz this 24-bit counter keeps reset asserted for about 336 ms.
    reg [23:0] hold_reset=0;
    reg [2:0] button=0, srst=0;
    always @(posedge CLK) srst<={srst[1:0],MD_SRSTFn};
    `ifdef EVERBOY_SE
    // SE clocks the hard reset counter on the falling edge. Drive only low.
    always @(negedge CLK) begin
    `else
    always @(posedge CLK) begin
    `endif
        button<={button[1:0],BTN};
        if (button[2:1]==2'b01) hold_reset<=0;
        else if (hold_reset!=1) hold_reset<=hold_reset-1'b1;
    end
    assign MD_HRSTFn=hold_reset!=1?1'b0:1'bz;
    wire console_reset=!srst[2] || hold_reset!=1;
    `else
    reg [23:0] button_reset_count=24'hffffff;
    reg old_button=0;
    always @(posedge CLK) begin
        old_button<=BTN;
        if(BTN && !old_button) button_reset_count<=24'd12500000;
        else if(button_reset_count!=0) button_reset_count<=button_reset_count-1'b1;
    end
    assign MD_HRSTFn=button_reset_count!=0?1'b0:1'bz;
    wire console_reset=!MD_SRSTFn || button_reset_count!=0;
    `endif
    wire [15:0] mapper_dout;
    wire meta_enable,meta_write,meta_we;
    wire [4:0] meta_addr;
    wire [7:0] meta_data;
    wire mapper_drive,host_rom_sel,running,battery;
    `ifdef EVERBOY_BROWSER
    wire io_select=MD_A[23:4]==20'h3e002 && !MD_CELn;
    wire io_read=io_select && !MD_OEn;
    wire [15:0] io_data;
    wire [21:0] upload_addr;
    wire [15:0] upload_data;
    wire upload_active, upload_we, clearing, clear_we;
    wire [16:0] clear_addr;
    browser_io sd(.clk(CLK),.reset(console_reset),.selected(io_select),
        .read_cycle(!MD_OEn),.write_cycle(!MD_WELn && !MD_WEHn && !MD_ASn),
        .running(running),.reg_index(MD_A[3:1]),.md_data(MD_D),
        .mosi(FCI_MOSI),.ss(FCI_IO[1]),.sck(FCI_SCK),.miso(FCI_MISO),
        .fifo_empty(FCI_IO[2]),.read_data(io_data),.upload_addr(upload_addr),
        .upload_data(upload_data),.upload_active(upload_active),.upload_we(upload_we),
        .clearing(clearing),.clear_we(clear_we),.clear_addr(clear_addr));
    `ifdef EVERBOY_REFERENCE_BOOT
    // Match Mega-RV's pre-handover ROM reads. Put the chip-select and
    // output-enable pins straight through instead of starting both at /OE.
    assign MD_DDIR=!MD_CELn && !MD_OEn;
    `ifdef EVERBOY_SE
    // Keep the lower 2 MiB exclusively on the ROM read path.
    // Upper half maps the EverBoy peripherals instead of SE battery RAM.
    assign MD_D=MD_DDIR?(!MD_A[21]?PSR0_D:io_select?io_data:mapper_drive?mapper_dout:16'hffff):16'hzzzz;
    `else
    assign MD_D=MD_DDIR?(io_select?io_data:mapper_drive?mapper_dout:PSR0_D):16'hzzzz;
    `endif
    `else
    assign MD_DDIR=io_read || mapper_drive || (host_rom_sel && !io_select);
    assign MD_D=MD_DDIR?(io_read?io_data:host_rom_sel?PSR0_D:mapper_dout):16'hzzzz;
    `endif
    `else
    assign MD_DDIR=mapper_drive || host_rom_sel;
    assign MD_D=MD_DDIR?(host_rom_sel?PSR0_D:mapper_dout):16'hzzzz;
    `endif
    assign MD_DOEn=1'b0;
    wire [1:0] rom_page;
    // Preserve the boot vectors, metadata and console header at all times.
    // The 68K runs in WRAM and slides the overlapping upload window 1 MiB
    // at a time, so a variable-length record never straddles a switch.
    `ifdef EVERBOY_SE
    wire [1:0] src_mb = MD_A[20] ? (rom_page+2'd1) : MD_A[19] ? rom_page : 2'd0;
    assign PSR0_A={1'b0,src_mb,MD_A[19:1]};
    `else
    assign PSR0_A={1'b0,MD_A[21:1]};
    `endif
    assign PSR0_D=16'hzzzz;
    `ifdef EVERBOY_REFERENCE_BOOT
    `ifdef EVERBOY_SE
    assign PSR0_CEn=MD_CELn || MD_A[21];
    `else
    assign PSR0_CEn=MD_CELn;
    `endif
    assign PSR0_OEn=MD_OEn;
    `else
    assign PSR0_CEn=!host_rom_sel;
    assign PSR0_OEn=!host_rom_sel;
    `endif
    assign PSR0_WEn=1'b1;
    assign PSR0_LBn=1'b0;
    assign PSR0_UBn=1'b0;
    wire [22:0] gb_rom_addr;
    wire gb_rom_read;
    wire [16:0] ram_addr;
    wire [7:0] ram_write_data;
    wire ram_write,ram_read;
    reg [2:0] ram_write_state=0;
    reg [16:0] write_addr=0;
    reg [7:0] write_data=0;
    always @(posedge CLK) begin
        if(console_reset) ram_write_state<=0;
        else case(ram_write_state)
            0: if(ram_write) begin write_addr<=ram_addr; write_data<=ram_write_data; ram_write_state<=1; end
            1: ram_write_state<=2; // address/data setup
            2: ram_write_state<=3; // 80 ns WE pulse, followed by data/address hold
            3: ram_write_state<=4;
            4: ram_write_state<=5;
            5: ram_write_state<=6;
            6: ram_write_state<=7;
            7: if(!ram_write) ram_write_state<=0;
            default: ram_write_state<=0;
        endcase
    end
    wire writing=ram_write_state!=0;
    wire write_strobe=ram_write_state>=2 && ram_write_state<=5;
    // PSRAM1 has 4 MiB of ROM space and a separate volatile RAM area.
    // The loader waits for the clear to finish before writing the first word.
    wire cart_cycle=clearing || writing || ram_read;
    wire [16:0] cart_word=clearing?clear_addr:writing?write_addr:ram_addr;
    assign PSR1_A=cart_cycle?{5'b10000,cart_word}:
                  upload_active?{1'b0,upload_addr[20:0]}:{1'b0,gb_rom_addr[21:1]};
    assign PSR1_D=clearing?16'd0:writing?{8'd0,write_data}:upload_active?upload_data:16'hzzzz;
    assign PSR1_CEn=!(cart_cycle || upload_active || gb_rom_read);
    assign PSR1_OEn=clearing || writing || upload_active || !(ram_read || gb_rom_read);
    assign PSR1_WEn=!(clear_we || write_strobe || (upload_we && !cart_cycle));
    assign PSR1_LBn=1'b0;
    assign PSR1_UBn=1'b0;
    wire [7:0] cart_ram_data=meta_read?BRM_D[15:8]:battery?BRM_D[7:0]:PSR1_D[7:0];
    wire [14:0] work_addr,wa;
    wire [7:0] work_data,work_q,wd;
    wire work_write,work_tick,drive,work_we;
    work_sram mem(.clk(CLK),.reset(console_reset || !running),
        .tick(work_tick),.wr(work_write),.addr(work_addr),.din(work_data),
        .dout(work_q),.a(wa),.data(wd),.drive(drive),.we(work_we),.pins(SRM_D[7:0]));
    assign SRM_A={3'd0,clearing?clear_addr[14:0]:wa};
    assign SRM_D=clearing?16'd0:drive?{8'd0,wd}:16'hzzzz;
    assign SRM_CEn=!(clearing || running);
    assign SRM_OEn=clearing || drive || !running;
    assign SRM_WEn=!(clear_we || (work_we && running));
    assign SRM_LBn=!(clearing || running);
    assign SRM_UBn=1'b1;
    // EverDrive Pro SE odd-byte SRAM. The startup clear targets volatile
    // storage only. Latch the write address/data for the entire WE pulse.
    wire meta_read=meta_enable && !running && !console_reset && !clearing && ram_read && ram_addr<32;
    wire meta_drive=meta_write && !clearing && !console_reset;
    wire brm_live=battery && running && !console_reset && !clearing;
    assign BRM_A=meta_drive?{13'd0,meta_addr}:{1'b0,writing?write_addr:ram_addr};
    assign BRM_D=meta_drive?{meta_data,8'hzz}:(brm_live && writing)?{8'hzz,write_data}:16'hzzzz;
    assign BRM_OEn=!(meta_read || (brm_live && !meta_drive && ram_read && !writing));
    assign BRM_WEn=!(meta_drive?meta_we:brm_live && write_strobe);
    assign BRM_LBn=!(brm_live && !meta_drive && (writing || ram_read));
    `ifdef EVERBOY_BROWSER
    assign BRM_UBn=!(meta_read || meta_drive);
    `else
    assign BRM_UBn=1'b1;
    `endif
    wire [15:0] audio_l,audio_r;
    everboy_mapper mapper(.rom_page(rom_page),.clk(CLK),.console_reset(console_reset),
        .work_addr(work_addr),.work_data(work_data),.work_q(work_q),
        .work_tick(work_tick),.work_write(work_write),
        .md_a(MD_A),.md_din(MD_D),.md_as_n(MD_ASn),.md_oe_n(MD_OEn),
        .md_we_lo_n(MD_WELn),.md_we_hi_n(MD_WEHn),.md_ce_n(MD_CELn),
        .md_dout(mapper_dout),.drive_md(mapper_drive),.host_rom_sel(host_rom_sel),
        .gb_rom_addr(gb_rom_addr),.gb_rom_data(PSR1_D),.gb_rom_read(gb_rom_read),
        .brm_writing(writing),.meta_enable(meta_enable),.meta_write(meta_write),
        .meta_we(meta_we),.meta_addr(meta_addr),.meta_data(meta_data),
        .battery(battery),.gb_ram_addr(ram_addr),.gb_ram_data(cart_ram_data),
        .gb_ram_write_data(ram_write_data),.gb_ram_write(ram_write),
        .gb_ram_read(ram_read),.running(running),.audio_l(audio_l),.audio_r(audio_r));
    assign DAC_SCLK=1'b1;
    everboy_audio audio(.clk(CLK),.enabled(running),.left(audio_l),.right(audio_r),
        .mclk(DAC_MCLK),.lrck(DAC_LRCK),.sdin(DAC_SDIN));
endmodule
