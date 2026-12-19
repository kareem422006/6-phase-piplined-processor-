# OneOperand.asm test case DO file
quit -sim

# Compile processor RTL (skips testbenches)
vlib work
vmap work work
set fp [open "sim/compile_order.txt" r]
foreach f [split [read $fp] "\n"] {
  set f [string trim $f]
  if {$f ne "" && ![string match "#*" $f] && ![string match "tb/*" $f]} {
    vcom -93 $f
  }
}
close $fp

# Start simulation with full signal + memory visibility
vsim -voptargs="+acc" -gINIT_FILE=asm/mem/OneOperand.mem work.processor

# Waveform: System, I/O, Special Registers, and R0-R7
add wave -divider "System"
add wave -label CLK       /processor/clk
add wave -label Reset     /processor/rst
add wave -label Interrupt /processor/intr

add wave -divider "I/O Ports"
add wave -label IN_PORT  -radix hex /processor/in_port
add wave -label OUT_PORT -radix hex /processor/out_port

add wave -divider "Special Registers"
add wave -label PC        -radix hex /processor/dbg_pc
add wave -label SP        -radix hex /processor/dbg_sp
add wave -label Flags_ZNC -radix bin /processor/dbg_ccr

add wave -divider "Register File (R0-R7)"
add wave -label R0 -radix hex /processor/u_rf/g_sync/sim_regs(0)
add wave -label R1 -radix hex /processor/u_rf/g_sync/sim_regs(1)
add wave -label R2 -radix hex /processor/u_rf/g_sync/sim_regs(2)
add wave -label R3 -radix hex /processor/u_rf/g_sync/sim_regs(3)
add wave -label R4 -radix hex /processor/u_rf/g_sync/sim_regs(4)
add wave -label R5 -radix hex /processor/u_rf/g_sync/sim_regs(5)
add wave -label R6 -radix hex /processor/u_rf/g_sync/sim_regs(6)
add wave -label R7 -radix hex /processor/u_rf/g_sync/sim_regs(7)

configure wave -namecolwidth 140
configure wave -valuecolwidth 90
configure wave -signalnamewidth 0
configure wave -timelineunits ns

# Open Memory List window
view memory

# 10 ns clock (rising edges at 5, 15, 25, ...)
force -freeze /processor/clk 0 0, 1 {5 ns} -r 10ns
force -freeze /processor/rst 1
force -freeze /processor/intr 0
force -freeze /processor/in_port 16#0000000E

# Hold Reset for 5 cycles (50 ns), then release
run 50 ns
force -freeze /processor/rst 0

# Keep IN_PORT = 0000000E until IN R1 finishes EX1 (145 ns), then switch to 00000010 for IN R2 (155 ns)
run 100 ns
force -freeze /processor/in_port 16#00000010

# Run through HLT
run 300 ns
wave zoom full