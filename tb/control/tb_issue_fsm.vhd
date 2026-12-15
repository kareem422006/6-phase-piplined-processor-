library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_issue_fsm is
end entity;

architecture tb of tb_issue_fsm is
  constant CLK_PERIOD : time := 10 ns;

  signal clk         : std_logic := '0';
  signal clr         : std_logic := '0';
  signal taken       : std_logic := '0';
  signal ifid_valid  : std_logic := '0';
  signal id_stall    : std_logic := '0';
  signal hold_latch  : std_logic := '0';
  signal swap_adv    : std_logic := '0';
  signal swap_state  : std_logic := '0';
  signal is_2w       : std_logic := '0';
  signal is_ret      : std_logic := '0';
  signal is_int      : std_logic := '0';
  signal is_hlt      : std_logic := '0';
  signal freeze      : std_logic := '0';
  signal ret_wb_load : std_logic := '0';
  signal vec_pc_load : std_logic := '0';
  signal wait_imm    : std_logic;
  signal ret_hold    : std_logic;
  signal hlt_active  : std_logic;
  signal use_hold    : std_logic;
  signal done        : boolean   := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.issue_fsm
    port map (
      clk         => clk,
      clr         => clr,
      taken       => taken,
      ifid_valid  => ifid_valid,
      id_stall    => id_stall,
      hold_latch  => hold_latch,
      swap_adv    => swap_adv,
      swap_state  => swap_state,
      is_2w       => is_2w,
      is_ret      => is_ret,
      is_int      => is_int,
      is_hlt      => is_hlt,
      freeze      => freeze,
      ret_wb_load => ret_wb_load,
      vec_pc_load => vec_pc_load,
      wait_imm    => wait_imm,
      ret_hold    => ret_hold,
      hlt_active  => hlt_active,
      use_hold    => use_hold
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
      clr <= '0';
      taken <= '0';
      ifid_valid <= '0';
      id_stall <= '0';
      hold_latch <= '0';
      swap_adv <= '0';
      swap_state <= '0';
      is_2w <= '0';
      is_ret <= '0';
      is_int <= '0';
      is_hlt <= '0';
      freeze <= '0';
      ret_wb_load <= '0';
      vec_pc_load <= '0';
    end procedure;
  begin
    -- T01: Reset enters S_NORMAL, all outputs '0'
    wait until falling_edge(clk);
    clear_inputs;
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(wait_imm = '0' and ret_hold = '0' and hlt_active = '0' and use_hold = '0', "T01 reset failed");

    -- T02: 2W S_NORMAL -> S_WAIT_IMM -> S_NORMAL; stays in S_WAIT_IMM on eff_valid=0 or id_stall=1
    wait until falling_edge(clk);
    clear_inputs;
    ifid_valid <= '1';
    is_2w <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(wait_imm = '1', "T02 did not enter S_WAIT_IMM");

    wait until falling_edge(clk);
    clear_inputs;
    ifid_valid <= '0'; -- MemOp bubble
    wait until rising_edge(clk);
    wait for 1 ns;
    check(wait_imm = '1', "T02 did not stay in S_WAIT_IMM on eff_valid=0");

    wait until falling_edge(clk);
    ifid_valid <= '1';
    id_stall <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(wait_imm = '1', "T02 did not stay in S_WAIT_IMM on id_stall=1");

    wait until falling_edge(clk);
    id_stall <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(wait_imm = '0', "T02 did not exit S_WAIT_IMM");

    -- T03: RET enters S_RET_INT_HOLD, released by ret_wb_load
    wait until falling_edge(clk);
    clear_inputs;
    ifid_valid <= '1';
    is_ret <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ret_hold = '1', "T03 RET did not enter S_RET_INT_HOLD");

    wait until falling_edge(clk);
    clear_inputs;
    ret_wb_load <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ret_hold = '0', "T03 ret_wb_load did not release");

    -- T04: INT enters S_RET_INT_HOLD, released by vec_pc_load
    wait until falling_edge(clk);
    clear_inputs;
    ifid_valid <= '1';
    is_int <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ret_hold = '1', "T04 INT did not enter S_RET_INT_HOLD");

    wait until falling_edge(clk);
    clear_inputs;
    vec_pc_load <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ret_hold = '0', "T04 vec_pc_load did not release");

    -- T05: HLT enters S_HALT, ignores everything except clr or taken
    wait until falling_edge(clk);
    clear_inputs;
    ifid_valid <= '1';
    is_hlt <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(hlt_active = '1', "T05 HLT did not enter S_HALT");

    wait until falling_edge(clk);
    ret_wb_load <= '1';
    vec_pc_load <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(hlt_active = '1', "T05 S_HALT should ignore ret_wb_load/vec_pc_load");

    -- T06: taken aborts S_HALT, S_WAIT_IMM, S_RET_INT_HOLD, and use_hold
    wait until falling_edge(clk);
    clear_inputs;
    taken <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(hlt_active = '0', "T06 taken did not abort S_HALT");

    wait until falling_edge(clk);
    clear_inputs;
    ifid_valid <= '1';
    is_2w <= '1';
    hold_latch <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(wait_imm = '1' and use_hold = '1', "T06 setup S_WAIT_IMM + use_hold failed");
    wait until falling_edge(clk);
    clear_inputs;
    taken <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(wait_imm = '0' and use_hold = '0', "T06 taken did not abort S_WAIT_IMM + use_hold");

    -- T07: use_hold sets on hold_latch, persists while id_stall=1 or swap_adv=1, clears when consumed
    wait until falling_edge(clk);
    clear_inputs;
    hold_latch <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(use_hold = '1', "T07 hold_latch did not set use_hold");

    wait until falling_edge(clk);
    hold_latch <= '0';
    id_stall <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(use_hold = '1', "T07 use_hold did not persist on id_stall=1");

    wait until falling_edge(clk);
    id_stall <= '0';
    swap_adv <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(use_hold = '1', "T07 use_hold did not persist on swap_adv=1");

    wait until falling_edge(clk);
    swap_adv <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(use_hold = '0', "T07 use_hold did not clear when consumed");

    -- T08: freeze=1 or id_stall=1 blocks S_NORMAL exit
    wait until falling_edge(clk);
    clear_inputs;
    ifid_valid <= '1';
    is_hlt <= '1';
    freeze <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(hlt_active = '0', "T08 freeze did not block HLT");

    wait until falling_edge(clk);
    freeze <= '0';
    id_stall <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(hlt_active = '0', "T08 id_stall did not block HLT");

    wait until falling_edge(clk);
    id_stall <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(hlt_active = '1', "T08 HLT did not enter when unblocked");

    wait until falling_edge(clk);
    clear_inputs;
    clr <= '1';
    wait until rising_edge(clk);

    -- T09: eff_valid = ifid_valid or use_hold_reg
    wait until falling_edge(clk);
    clear_inputs;
    hold_latch <= '1';
    wait until rising_edge(clk); -- use_hold_reg=1
    wait until falling_edge(clk);
    clear_inputs;
    ifid_valid <= '0';
    is_2w <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(wait_imm = '1', "T09 eff_valid from use_hold_reg failed");

    wait until falling_edge(clk);
    clear_inputs;
    clr <= '1';
    wait until rising_edge(clk);

    -- T10: Priority from S_NORMAL + swap_state=1
    wait until falling_edge(clk);
    clear_inputs;
    ifid_valid <= '1';
    is_2w <= '1';
    swap_state <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(wait_imm = '0', "T10 swap_state=1 should not enter S_WAIT_IMM");

    wait until falling_edge(clk);
    clear_inputs;
    ifid_valid <= '1';
    is_hlt <= '1';
    is_ret <= '1';
    is_2w <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(hlt_active = '1' and ret_hold = '0' and wait_imm = '0', "T10 HLT priority failed");

    if errors = 0 then
      report "TB_RESULT issue_fsm PASS" severity note;
    else
      report "TB_RESULT issue_fsm FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
