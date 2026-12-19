#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "=== [1/5] Compiling all VHDL-1993 sources and testbenches ==="
while IFS= read -r f; do
  [ -z "$f" ] && continue
  ghdl -a --std=93 "$f"
done < sim/compile_order.txt

echo "=== [2/5] Running all 34 unit testbenches ==="
UNIT_TBS=(
  tb_reg_en tb_mux2 tb_mux4 tb_adder_n tb_input_sync tb_edge_detect
  tb_unified_ram tb_pc_unit tb_ram_addr_mux tb_if_id_reg
  tb_dec_sel tb_decoder tb_reg_file tb_sign_zero_ext tb_ctrl_flush tb_id_ex1_reg
  tb_hazard_unit tb_issue_fsm tb_swap_sequencer tb_int_reset_fsm tb_vector_gen tb_fwd_unit tb_branch_predictor
  tb_alu_ctrl tb_alu tb_ex1_ex2_reg tb_ex1_stage
  tb_branch_unit tb_ccr_unit tb_sp_unit tb_ea_adder tb_ex2_mem_reg tb_ex2_stage
  tb_mem_wb_reg tb_wb_stage
)
for tb in "${UNIT_TBS[@]}"; do
  ent="${tb#tb_}"
  ghdl -e --std=93 "$tb"
  out="$(ghdl -r --std=93 "$tb" 2>&1)"
  echo "$out" | grep "TB_RESULT"
  echo "$out" | grep -q "TB_RESULT ${ent} PASS"
done

echo "=== [3/5] Assembling & simulating all programs with ISS ==="
python3 asm/assemble.py --selftest
python3 asm/iss.py --selftest
for asm_file in asm/programs/*.asm; do
  base="$(basename "$asm_file" .asm)"
  python3 asm/assemble.py "$asm_file" "asm/mem/${base}.mem"
  case "$base" in
    OneOperand)
      python3 asm/iss.py "asm/mem/${base}.mem" "asm/exp/${base}.exp" --asm "$asm_file" \
        --in-init 0000000E --in-at 10:00000010
      ;;
    TwoOperand)
      python3 asm/iss.py "asm/mem/${base}.mem" "asm/exp/${base}.exp" --asm "$asm_file" \
        --in-init 00000006 --in-at 7:00000020
      ;;
    Memory)
      python3 asm/iss.py "asm/mem/${base}.mem" "asm/exp/${base}.exp" --asm "$asm_file" \
        --in-init 0010FE19 --in-at 7:0021FFFF --in-at 8:00E5F320 --in-at 9:00000600
      ;;
    Branch)
      python3 asm/iss.py "asm/mem/${base}.mem" "asm/exp/${base}.exp" --asm "$asm_file" \
        --in-init 00000030 --in-at 7:00000050 --in-at 8:00000100 --in-at 9:00000300 \
        --in-at 10:0000FFFF --in-at 11:0000FFFF --in-at 12:00000400
      ;;
    *)
      python3 asm/iss.py "asm/mem/${base}.mem" "asm/exp/${base}.exp" --asm "$asm_file"
      ;;
  esac
done

echo "=== [4/5] Running tb_processor on all asm/mem/*.mem ==="
ghdl -e --std=93 tb_processor
for mem_file in asm/mem/*.mem; do
  base="$(basename "$mem_file" .mem)"
  out="$(ghdl -r --std=93 tb_processor -gPROG_MEM="asm/mem/${base}.mem" -gPROG_EXP="asm/exp/${base}.exp" 2>&1)"
  echo "$base: $(echo "$out" | grep "TB_RESULT")"
  echo "$out" | grep -q "TB_RESULT processor PASS"
done

echo "=== [5/5] Running GHDL synthesis check on processor ==="
ghdl --synth --std=93 processor > /dev/null
echo "ALL_REGRESSION_PASS"
