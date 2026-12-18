# Timing constraints for 6-stage pipelined processor targeting DE1-SoC (50 MHz)
create_clock -name clk -period 20.000 [get_ports {clk}]
derive_clock_uncertainty
