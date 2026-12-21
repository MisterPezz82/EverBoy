create_clock -name CLK -period 20.000 [get_ports CLK]
create_generated_clock -name GB_CLK -source [get_ports CLK] -divide_by 2 [get_registers {*|gb_clk_div}]
derive_clock_uncertainty
# External asynchronous console/memory paths require board measurements. Internal
# synchronous paths are constrained; do not treat unconstrained I/O as verified.
set_false_path -from [get_ports {MD_SRSTFn BTN}]
create_clock -name FCI_SCK -period 20.000 [get_ports FCI_SCK]
set_clock_groups -asynchronous -group [get_clocks FCI_SCK]
