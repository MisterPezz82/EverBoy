#!/usr/bin/env python3
"""Derive the DMG-only integration without editing the upstream snapshot."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]

def explicit_ram_ports(text):
    def replace(m):
        ports=m[3]
        defaults={'clken_a':"1'b1",'clken_b':"1'b1",'wren_a':"1'b0",'wren_b':"1'b0",'data_b':"8'd0"} if m[1]=='dpram' else {'clken':"1'b1",'wren':"1'b0"}
        extra=['.'+p+'('+v+')' for p,v in defaults.items() if not re.search(r'\.'+p+r'\s*\(',ports)]
        return m[1]+m[2]+'('+(','.join(extra)+',' if extra else '')+ports+');'
    return re.sub(r'\b(dpram|spram)(\s*#\([^;]*?\)\s+\w+\s*)\((.*?)\);',replace,text,flags=re.S)

def prepare():
    out = ROOT / 'build/generated'
    out.mkdir(parents=True, exist_ok=True)
    upstream = ROOT / 'vendor/gameboy/rtl'
    s = (upstream / 'gb.v').read_text()
    s = s.replace('module gb (', 'module gb_dmg (', 1)
    s = s.replace('always begin', 'always @* begin')
    s,n=re.subn(r'megaduck_swizzle md_swizz\s*\(.*?\n\);',
        'assign cpu_addr=cpu_addr_raw;\nassign snd_d_in=cpu_do;\nassign audio_do=snd_d_out;',s,flags=re.S)
    assert n==1
    s,n=re.subn(r'CODES codes \(.*?\n\);',
        "assign genie_ovr=1'b0;\nassign genie_data=8'd0;\nassign gg_available=1'b0;",s,flags=re.S)
    assert n==1
    # No rewind or save-state engine. Keep upstream reset-value registers, which
    # become constants with BUS_wren tied low. Battery RAM is a separate facility.
    start = s.index('gb_savestates gb_savestates (')
    end = s.index('endmodule', start)
    s = s[:start] + '''// EverBoy: DMG-only reset plumbing; no savestate DMA.
assign reset_ss = reset_r;
assign SaveStateBus_Din = 64'd0;
assign SaveStateBus_Adr = 10'd0;
assign SaveStateBus_wren = 1'b0;
assign SaveStateBus_rst = reset_r;
assign Savestate_RAMAddr = 20'd0;
assign Savestate_RAMRdEn = 5'd0;
assign Savestate_RAMRWrEn = 5'd0;
assign Savestate_RAMWriteData = 16'd0;
assign sleep_savestate = 1'b0;
assign savestate_ovr = 1'b0;
assign savestate_loaded = 1'b0;
assign SAVE_out_Din = 64'd0;
assign SAVE_out_Adr = 26'd0;
assign SAVE_out_rnw = 1'b1;
assign SAVE_out_ena = 1'b0;
assign SAVE_out_be = 8'd0;
endmodule
'''
    # Explicitly reduce DMG WRAM to 8 KiB. Unused CGB VRAM is pruned by synthesis.
    s = s.replace('dpram #(15) wram (', 'dpram #(13) wram (')
    s = s.replace('.address_a (wram_addr)', '.address_a (wram_addr[12:0])')
    s = s.replace('.address_b (Savestate_RAMAddr[14:0])', '.address_b (Savestate_RAMAddr[12:0])')
    s, n = re.subn(r'dpram_dif #\(12,8,11,16,"BootROMs/cgb_boot.mif"\) boot_rom \(.*?\n\);',
        'dmg_boot boot_rom (.clk(clk_sys), .addr(boot_rom_addr[7:0]), .q(boot_q));', s, flags=re.S)
    assert n == 1
    (out/'gb_dmg.v').write_text(explicit_ram_ports(s))
    for name in ['video.v','timer.v','sprites.v','sprites_extra.v','sprites_extra_store.v','hdma.v','link.v']:
        derived=explicit_ram_ports((upstream/name).read_text())
        if name=='video.v':
            # Upstream added DMA reset bits 61/62 but left this declaration at 60.
            derived=derived.replace('#(0,  9, 60, 0,', '#(0,  9, 62, 0,')
        if name=='sprites.v':
            derived,n=re.subn(r'sprites_extra sprites_extra \(.*?\n\);','''
assign oam_eval_extra=1'b0;
assign oam_extra_addr=7'd0;
assign spr_extra_fetch_attr=8'd0;
assign extra_tile_fetch=1'b0;
assign extra_tile_addr=12'd0;
assign spr_extra_found=1'b0;
assign spr_extra_tile0=8'd0;
assign spr_extra_tile1=8'd0;
assign spr_extra_pal=1'b0;
assign spr_extra_prio=1'b0;
assign spr_extra_cgb_pal=3'd0;
assign spr_extra_index=4'd0;''',derived,flags=re.S)
            assert n==1
        (out/name).write_text(derived)
    boot = (ROOT/'vendor/gameboy/BootROMs/bin/dmg_boot.bin').read_bytes()
    assert len(boot) == 256
    (out/'dmg_boot.hex').write_text(''.join(f'{b:02x}\n' for b in boot))
    # A case ROM is portable across Quartus and the mixed-language simulator.
    cases = '\n'.join(f"8'h{i:02x}: q <= 8'h{b:02x};" for i,b in enumerate(boot))
    (out/'dmg_boot.v').write_text('module dmg_boot(input clk,input [7:0] addr,output reg [7:0] q);\nalways @(posedge clk) case(addr)\n'+cases+'\nendcase\nendmodule\n')
    # Quartus accepts a scalar signal 'high extension; GHDL requires a subtype.
    apu=(upstream/'gbc_snd.vhd').read_text()
    apu=apu.replace("dac_decay_timer'high", '100')
    (out/'gbc_snd.vhd').write_text(apu)
    # Avoid a GHDL 4.x generated-name collision between signal ALU_Q and
    # instance alu's q output. This changes only an instance label.
    cpu=(upstream/'T80/T80.vhd').read_text().replace('alu : T80_ALU','alu_instance : T80_ALU')
    (out/'T80.vhd').write_text(cpu)
    return out

if __name__ == '__main__':
    print(prepare())
