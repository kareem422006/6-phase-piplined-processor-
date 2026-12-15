# ModelSim / Questa batch simulation script
onerror {quit -code 1}

vlib work
vmap work work

set fp [open "sim/compile_order.txt" r]
set files [split [read $fp] "\n"]
close $fp

foreach f $files {
  set f [string trim $f]
  if {$f ne ""} {
    vcom -2008 $f
  }
}

set unit_tbs {
  tb_reg_en tb_mux2 tb_mux4 tb_adder_n tb_input_sync tb_edge_detect
  tb_unified_ram tb_pc_unit tb_ram_addr_mux tb_if_id_reg
  tb_dec_sel tb_decoder tb_reg_file tb_sign_zero_ext tb_ctrl_flush tb_id_ex1_reg
  tb_hazard_unit tb_issue_fsm tb_swap_sequencer tb_int_reset_fsm tb_vector_gen tb_fwd_unit
  tb_alu_ctrl tb_alu tb_ex1_ex2_reg tb_ex1_stage
  tb_branch_unit tb_ccr_unit tb_sp_unit tb_ea_adder tb_ex2_mem_reg tb_ex2_stage
  tb_mem_wb_reg tb_wb_stage
}

foreach tb $unit_tbs {
  vsim -c work.$tb -do "run -all; quit -f"
}

foreach mem [lsort [glob -nocomplain asm/mem/P*.mem]] {
  set base [file rootname [file tail $mem]]
  vsim -c -gPROG_MEM=asm/mem/${base}.mem -gPROG_EXP=asm/exp/${base}.exp work.tb_processor -do "run -all; quit -f"
}

quit -f
