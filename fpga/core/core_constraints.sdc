# Namco System 2 (Standard C65) - Analogue Pocket timing constraints
#   general[0] = clk_sys 49.152 MHz
#   general[1] = clk_sd  98.304 MHz
#   general[2] = clk_vid  6.144 MHz
#   general[3] = clk_vid_90 6.144 MHz (90 deg)
#   general[4] = clk_sdo 98.304 MHz (~250 deg -> dram_clk)

set_clock_groups -asynchronous \
 -group { bridge_spiclk } \
 -group { clk_74a } \
 -group { clk_74b } \
 -group { ic|mp1|mf_pllbase_inst|altera_pll_i|general[0].gpll~PLL_OUTPUT_COUNTER|divclk \
          ic|mp1|mf_pllbase_inst|altera_pll_i|general[1].gpll~PLL_OUTPUT_COUNTER|divclk \
          ic|mp1|mf_pllbase_inst|altera_pll_i|general[2].gpll~PLL_OUTPUT_COUNTER|divclk \
          ic|mp1|mf_pllbase_inst|altera_pll_i|general[3].gpll~PLL_OUTPUT_COUNTER|divclk \
          ic|mp1|mf_pllbase_inst|altera_pll_i|general[4].gpll~PLL_OUTPUT_COUNTER|divclk }

# Slow CPUs (6809 and C65 HD63705): clock enables >= 6 clk_sys apart
set_multicycle_path -setup -start 3 -from [get_registers {*|video_out:*|vo_hold_*}] -to [get_registers {*|video_out:*|vo_cap_*}]
set_multicycle_path -hold  -start 2 -from [get_registers {*|video_out:*|vo_hold_*}] -to [get_registers {*|video_out:*|vo_cap_*}]

# Static config registers (only change during ROM download while board is in reset)
create_generated_clock -name dram_clk \
 -source [get_pins {ic|mp1|mf_pllbase_inst|altera_pll_i|general[4].gpll~PLL_OUTPUT_COUNTER|divclk}] [get_ports {dram_clk}]
set dram_out [get_ports {dram_a[*] dram_ba[*] dram_dqm[*] dram_dq[*] dram_ras_n dram_cas_n dram_we_n}]
set_output_delay -clock dram_clk -max  2.3 $dram_out
set_output_delay -clock dram_clk -min -1.3 $dram_out
set_input_delay  -clock dram_clk -max  6.1 [get_ports {dram_dq[*]}]
set_input_delay  -clock dram_clk -min  2.5 [get_ports {dram_dq[*]}]
set_multicycle_path -setup -end 2 -from [get_clocks {dram_clk}] -to [get_clocks {ic|mp1|mf_pllbase_inst|altera_pll_i|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}]
set_multicycle_path -hold  -end 1 -from [get_clocks {dram_clk}] -to [get_clocks {ic|mp1|mf_pllbase_inst|altera_pll_i|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}]
create_generated_clock -name cram0_clk -invert \
 -source [get_pins {ic|mp1|mf_pllbase_inst|altera_pll_i|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}] [get_ports {cram0_clk}]
create_generated_clock -name cram1_clk -invert \
 -source [get_pins {ic|mp1|mf_pllbase_inst|altera_pll_i|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}] [get_ports {cram1_clk}]
foreach c {0 1} {
    set ps_out [get_ports "cram${c}_a[*] cram${c}_dq[*] cram${c}_adv_n cram${c}_ce0_n cram${c}_oe_n cram${c}_we_n cram${c}_cre cram${c}_ub_n cram${c}_lb_n"]
    set_output_delay -clock cram${c}_clk -max  3.5 $ps_out
    set_output_delay -clock cram${c}_clk -min -2.0 $ps_out
    set_input_delay  -clock cram${c}_clk -max  7.5 [get_ports "cram${c}_dq[*]"]
    set_input_delay  -clock cram${c}_clk -min  2.0 [get_ports "cram${c}_dq[*]"]
    set_multicycle_path -setup -end 2 -from [get_clocks cram${c}_clk] -to [get_clocks {ic|mp1|mf_pllbase_inst|altera_pll_i|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}]
    set_multicycle_path -hold  -end 1 -from [get_clocks cram${c}_clk] -to [get_clocks {ic|mp1|mf_pllbase_inst|altera_pll_i|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}]
}

# Preserve the derived clock margins. Ask the fitter for extra hold margin
# on same-edge 100 MHz memory transfers including returns into the line RAM.
derive_clock_uncertainty
set xram_clk [get_clocks {ic|mp1|mf_pllbase_inst|altera_pll_i|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}]
set_clock_uncertainty -add -hold -enable_same_physical_edge -from $xram_clk -to $xram_clk 0.080

# Reserve additional routing margin during fitting only.
if {$::quartus(nameofexecutable) eq "quartus_fit"} {
    set xsys_clk [get_clocks {ic|mp1|mf_pllbase_inst|altera_pll_i|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}]
    set_clock_uncertainty -add -setup -from $xsys_clk -to $xsys_clk 0.250
    set_clock_uncertainty -add -hold -enable_same_physical_edge -from $xram_clk -to $xram_clk 0.320
    set_clock_uncertainty -add -setup -from $xram_clk -to $xram_clk 0.350
    set_clock_uncertainty -add -hold -enable_same_physical_edge -from $xram_clk -to $xsys_clk 0.140
}



