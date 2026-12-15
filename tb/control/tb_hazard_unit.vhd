library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_hazard_unit is
end entity;

architecture tb of tb_hazard_unit is
  signal ifid_valid     : std_logic                    := '0';
  signal use_hold       : std_logic                    := '0';
  signal wait_imm       : std_logic                    := '0';
  signal ret_hold       : std_logic                    := '0';
  signal hlt_active     : std_logic                    := '0';
  signal swap_state     : std_logic                    := '0';
  signal uses_rs1       : std_logic                    := '0';
  signal uses_rs2       : std_logic                    := '0';
  signal is_2w          : std_logic                    := '0';
  signal is_swap        : std_logic                    := '0';
  signal is_ret         : std_logic                    := '0';
  signal is_int         : std_logic                    := '0';
  signal is_hlt         : std_logic                    := '0';
  signal id_rsrc1       : std_logic_vector(2 downto 0) := "000";
  signal id_rsrc2       : std_logic_vector(2 downto 0) := "000";
  signal idex_valid     : std_logic                    := '0';
  signal idex_m2r       : std_logic                    := '0';
  signal idex_rd        : std_logic_vector(2 downto 0) := "000";
  signal e1e2_valid     : std_logic                    := '0';
  signal e1e2_m2r       : std_logic                    := '0';
  signal e1e2_rd        : std_logic_vector(2 downto 0) := "000";
  signal mem_op         : std_logic                    := '0';
  signal taken          : std_logic                    := '0';
  signal drain          : std_logic                    := '0';
  signal vec_sel        : std_logic                    := '0';
  signal freeze         : std_logic                    := '0';
  signal hwint_inject   : std_logic                    := '0';
  signal id_stall       : std_logic;
  signal pc_en          : std_logic;
  signal if_id_en       : std_logic;
  signal if_id_flush    : std_logic;
  signal id_flush       : std_logic;
  signal hold_latch     : std_logic;
  signal w1_en          : std_logic;
  signal swap_adv       : std_logic;
  signal safe_for_hwint : std_logic;
begin
  dut: entity work.hazard_unit
    port map (
      ifid_valid     => ifid_valid,
      use_hold       => use_hold,
      wait_imm       => wait_imm,
      ret_hold       => ret_hold,
      hlt_active     => hlt_active,
      swap_state     => swap_state,
      uses_rs1       => uses_rs1,
      uses_rs2       => uses_rs2,
      is_2w          => is_2w,
      is_swap        => is_swap,
      is_ret         => is_ret,
      is_int         => is_int,
      is_hlt         => is_hlt,
      id_rsrc1       => id_rsrc1,
      id_rsrc2       => id_rsrc2,
      idex_valid     => idex_valid,
      idex_m2r       => idex_m2r,
      idex_rd        => idex_rd,
      e1e2_valid     => e1e2_valid,
      e1e2_m2r       => e1e2_m2r,
      e1e2_rd        => e1e2_rd,
      mem_op         => mem_op,
      taken          => taken,
      drain          => drain,
      vec_sel        => vec_sel,
      freeze         => freeze,
      hwint_inject   => hwint_inject,
      id_stall       => id_stall,
      pc_en          => pc_en,
      if_id_en       => if_id_en,
      if_id_flush    => if_id_flush,
      id_flush       => id_flush,
      hold_latch     => hold_latch,
      w1_en          => w1_en,
      swap_adv       => swap_adv,
      safe_for_hwint => safe_for_hwint
    );

  p_stim: process
    variable errors : natural := 0;

    procedure check(cond : boolean; msg : string) is
    begin
      if not cond then
        report "FAIL: " & msg severity error;
        errors := errors + 1;
      end if;
    end procedure;

    procedure clear_inputs is
    begin
      ifid_valid <= '0';
      use_hold <= '0';
      wait_imm <= '0';
      ret_hold <= '0';
      hlt_active <= '0';
      swap_state <= '0';
      uses_rs1 <= '0';
      uses_rs2 <= '0';
      is_2w <= '0';
      is_swap <= '0';
      is_ret <= '0';
      is_int <= '0';
      is_hlt <= '0';
      id_rsrc1 <= "000";
      id_rsrc2 <= "000";
      idex_valid <= '0';
      idex_m2r <= '0';
      idex_rd <= "000";
      e1e2_valid <= '0';
      e1e2_m2r <= '0';
      e1e2_rd <= "000";
      mem_op <= '0';
      taken <= '0';
      drain <= '0';
      vec_sel <= '0';
      freeze <= '0';
      hwint_inject <= '0';
    end procedure;
  begin
    -- T01: Normal flow
    clear_inputs;
    ifid_valid <= '1';
    wait for 1 ns;
    check(pc_en = '1' and if_id_en = '1' and id_stall = '0' and if_id_flush = '0' and id_flush = '0' and hold_latch = '0' and w1_en = '0' and swap_adv = '0',
          "T01 normal flow failed");

    -- T02: Load-use hit in ID/EX1 (rsrc1, rsrc2, R0)
    clear_inputs;
    ifid_valid <= '1';
    uses_rs1 <= '1';
    id_rsrc1 <= "000";
    idex_valid <= '1';
    idex_m2r <= '1';
    idex_rd <= "000";
    wait for 1 ns;
    check(id_stall = '1' and hold_latch = '1' and id_flush = '1' and pc_en = '0' and if_id_en = '0',
          "T02 load-use R0 rsrc1 failed");

    uses_rs1 <= '0';
    uses_rs2 <= '1';
    id_rsrc2 <= "101";
    idex_rd <= "101";
    wait for 1 ns;
    check(id_stall = '1' and hold_latch = '1' and id_flush = '1' and pc_en = '0' and if_id_en = '0',
          "T02 load-use rsrc2 failed");

    -- T03: Load-use hit in EX1/EX2
    clear_inputs;
    ifid_valid <= '1';
    uses_rs1 <= '1';
    id_rsrc1 <= "011";
    e1e2_valid <= '1';
    e1e2_m2r <= '1';
    e1e2_rd <= "011";
    wait for 1 ns;
    check(id_stall = '1', "T03 load-use EX1/EX2 failed");

    -- T04: Non-load or unused operand does NOT stall
    e1e2_m2r <= '0';
    wait for 1 ns;
    check(id_stall = '0', "T04 non-load stalled");

    e1e2_m2r <= '1';
    uses_rs1 <= '0';
    wait for 1 ns;
    check(id_stall = '0', "T04 unused operand stalled");

    -- T05: Word-1 capture
    clear_inputs;
    ifid_valid <= '1';
    is_2w <= '1';
    uses_rs1 <= '1';
    id_rsrc1 <= "001";
    idex_valid <= '1';
    idex_m2r <= '1';
    idex_rd <= "001";
    wait for 1 ns;
    check(w1_en = '1' and id_flush = '1' and pc_en = '1' and id_stall = '0',
          "T05 word1 capture failed");

    -- T06: SWAP uOp1 vs uOp2
    clear_inputs;
    ifid_valid <= '1';
    is_swap <= '1';
    swap_state <= '0';
    wait for 1 ns;
    check(swap_adv = '1' and hold_latch = '1' and pc_en = '0' and if_id_en = '0',
          "T06 SWAP uOp1 failed");

    swap_state <= '1';
    wait for 1 ns;
    check(swap_adv = '0' and pc_en = '1' and if_id_en = '1',
          "T06 SWAP uOp2 failed");

    -- T07: mem_op drops pc_en and asserts if_id_flush
    clear_inputs;
    ifid_valid <= '1';
    mem_op <= '1';
    wait for 1 ns;
    check(pc_en = '0' and if_id_flush = '1', "T07 mem_op failed");

    -- T08: taken overrides stalls/holds and asserts if_id_flush + id_flush
    clear_inputs;
    ifid_valid <= '1';
    uses_rs1 <= '1';
    id_rsrc1 <= "010";
    idex_valid <= '1';
    idex_m2r <= '1';
    idex_rd <= "010";
    taken <= '1';
    wait for 1 ns;
    check(id_stall = '0' and hold_latch = '0' and if_id_flush = '1' and id_flush = '1',
          "T08 taken override failed");

    -- T09: hwint_inject='1' forces id_flush='0' even when eff_valid='0'
    clear_inputs;
    hwint_inject <= '1';
    wait for 1 ns;
    check(id_flush = '0', "T09 hwint_inject did not force id_flush=0");

    -- T10: safe_for_hwint is '0' on every unsafe condition
    clear_inputs;
    wait for 1 ns;
    check(safe_for_hwint = '1', "T10 idle should be safe");

    ifid_valid <= '1';
    is_2w <= '1';
    wait for 1 ns;
    check(safe_for_hwint = '0', "T10 is_2w unsafe failed");
    is_2w <= '0';
    is_swap <= '1';
    wait for 1 ns;
    check(safe_for_hwint = '0', "T10 is_swap unsafe failed");
    is_swap <= '0';
    is_ret <= '1';
    wait for 1 ns;
    check(safe_for_hwint = '0', "T10 is_ret unsafe failed");
    is_ret <= '0';
    is_int <= '1';
    wait for 1 ns;
    check(safe_for_hwint = '0', "T10 is_int unsafe failed");
    is_int <= '0';
    is_hlt <= '1';
    wait for 1 ns;
    check(safe_for_hwint = '0', "T10 is_hlt unsafe failed");

    -- T11: RET/INT/HLT fetch stop & ret_hold/hlt_active
    clear_inputs;
    ifid_valid <= '1';
    is_ret <= '1';
    wait for 1 ns;
    check(pc_en = '0' and if_id_flush = '1', "T11 is_ret fetch stop failed");
    is_ret <= '0';
    is_int <= '1';
    wait for 1 ns;
    check(pc_en = '0' and if_id_flush = '1', "T11 is_int fetch stop failed");
    is_int <= '0';
    is_hlt <= '1';
    wait for 1 ns;
    check(pc_en = '0' and if_id_flush = '1', "T11 is_hlt fetch stop failed");

    clear_inputs;
    ret_hold <= '1';
    wait for 1 ns;
    check(pc_en = '0' and if_id_flush = '1' and id_flush = '1', "T11 ret_hold failed");
    ret_hold <= '0';
    hlt_active <= '1';
    wait for 1 ns;
    check(pc_en = '0' and if_id_flush = '1' and id_flush = '1', "T11 hlt_active failed");

    -- T12: freeze, vec_sel, drain
    clear_inputs;
    ifid_valid <= '1';
    freeze <= '1';
    wait for 1 ns;
    check(pc_en = '0' and if_id_flush = '1' and id_stall = '0', "T12 freeze failed");
    freeze <= '0';
    vec_sel <= '1';
    wait for 1 ns;
    check(pc_en = '0' and if_id_flush = '1' and id_stall = '0', "T12 vec_sel failed");
    vec_sel <= '0';
    drain <= '1';
    wait for 1 ns;
    check(if_id_flush = '1' and pc_en = '1' and id_stall = '0', "T12 drain failed");

    -- T13: Word 2 in ID (wait_imm='1')
    clear_inputs;
    wait_imm <= '1';
    ifid_valid <= '1';
    is_2w <= '1';
    wait for 1 ns;
    check(id_flush = '0' and w1_en = '0' and pc_en = '1', "T13 Word 2 issue failed");

    ifid_valid <= '0';
    use_hold <= '0';
    wait for 1 ns;
    check(id_flush = '1' and id_stall = '0' and w1_en = '0', "T13 Word 2 MemOp bubble failed");

    if errors = 0 then
      report "TB_RESULT hazard_unit PASS" severity note;
    else
      report "TB_RESULT hazard_unit FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
