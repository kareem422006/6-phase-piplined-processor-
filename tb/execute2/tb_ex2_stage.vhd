library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_ex2_stage is
end entity;

architecture tb of tb_ex2_stage is
  constant CLK_PERIOD : time := 10 ns;

  signal clk                 : std_logic                     := '0';
  signal clr                 : std_logic                     := '0';
  signal e1e2_res            : std_logic_vector(31 downto 0) := (others => '0');
  signal e1e2_addr_imm       : std_logic_vector(11 downto 0) := (others => '0');
  signal e1e2_pc_ret         : std_logic_vector(11 downto 0) := (others => '0');
  signal e1e2_z              : std_logic                     := '0';
  signal e1e2_n              : std_logic                     := '0';
  signal e1e2_c              : std_logic                     := '0';
  signal e1e2_valid          : std_logic                     := '0';
  signal e1e2_ex2_op         : std_logic_vector(3 downto 0)  := EX2_NONE;
  signal e1e2_m_rd           : std_logic                     := '0';
  signal rti_en              : std_logic                     := '0';
  signal e1e2_pred_taken     : std_logic                     := '0';
  signal e1e2_pred_tgt_match : std_logic                     := '1';
  signal taken               : std_logic;
  signal br_target           : std_logic_vector(11 downto 0);
  signal mispredict          : std_logic;
  signal redirect_pc         : std_logic_vector(11 downto 0);
  signal mem_addr            : std_logic_vector(11 downto 0);
  signal ex2_data            : std_logic_vector(31 downto 0);
  signal ccr                 : std_logic_vector(3 downto 0);
  signal sp                  : std_logic_vector(11 downto 0);
  signal done                : boolean                       := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.ex2_stage
    port map (
      clk                 => clk,
      clr                 => clr,
      e1e2_res            => e1e2_res,
      e1e2_addr_imm       => e1e2_addr_imm,
      e1e2_pc_ret         => e1e2_pc_ret,
      e1e2_z              => e1e2_z,
      e1e2_n              => e1e2_n,
      e1e2_c              => e1e2_c,
      e1e2_valid          => e1e2_valid,
      e1e2_ex2_op         => e1e2_ex2_op,
      e1e2_m_rd           => e1e2_m_rd,
      rti_en              => rti_en,
      e1e2_pred_taken     => e1e2_pred_taken,
      e1e2_pred_tgt_match => e1e2_pred_tgt_match,
      taken               => taken,
      br_target           => br_target,
      mispredict          => mispredict,
      redirect_pc         => redirect_pc,
      mem_addr            => mem_addr,
      ex2_data            => ex2_data,
      ccr                 => ccr,
      sp                  => sp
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
  begin
    -- Reset
    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait until falling_edge(clk);
    clr <= '0';

    -- T01: e1e2_valid='0' suppresses CCR, Saved_CCR, SP, and taken even when all enables are active
    e1e2_valid <= '0';
    e1e2_z <= '1';
    e1e2_n <= '1';
    e1e2_c <= '1';
    e1e2_ex2_op <= EX2_CALL;
    e1e2_m_rd <= '1';
    wait for 1 ns;
    check(taken = '0', "T01 taken not suppressed when valid=0");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0000" and sp = SP_INIT_12, "T01 valid=0 modified CCR or SP");

    -- T02: ADD updates CCR -> next cycle JZ sees new Z flag, asserts taken, and clears Z
    wait until falling_edge(clk);
    e1e2_valid <= '1';
    e1e2_z <= '1';
    e1e2_n <= '0';
    e1e2_c <= '1';
    e1e2_m_rd <= '0';
    e1e2_ex2_op <= EX2_FWE_ZNC;
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0101", "T02 ADD CCR update failed");

    wait until falling_edge(clk);
    e1e2_ex2_op <= EX2_JZ;
    e1e2_addr_imm <= x"123";
    wait for 1 ns;
    check(taken = '1' and br_target = x"123", "T02/T06 JZ taken or br_target failed");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0100", "T02 JZ did not clear Z");

    -- T06: JZ with Z=0 does not assert taken; JMP asserts taken
    wait until falling_edge(clk);
    wait for 1 ns;
    check(taken = '0', "T06 JZ with Z=0 asserted taken");
    e1e2_ex2_op <= EX2_JMP;
    wait for 1 ns;
    check(taken = '1', "T06 JMP did not assert taken");

    -- T03: PUSH/POP update SP and produce SP_old/SP_next on mem_addr and e1e2_res on ex2_data
    wait until falling_edge(clk);
    e1e2_res <= x"CAFEBABE";
    e1e2_m_rd <= '0';
    e1e2_ex2_op <= EX2_SP;
    wait for 1 ns;
    check(mem_addr = x"FFF" and ex2_data = x"CAFEBABE", "T03 PUSH comb failed");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(sp = x"FFE", "T03 PUSH SP decrement failed");

    wait until falling_edge(clk);
    e1e2_m_rd <= '1';
    e1e2_ex2_op <= EX2_SP;
    wait for 1 ns;
    check(mem_addr = x"FFF", "T03 POP mem_addr failed");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(sp = x"FFF", "T03 POP SP increment failed");

    -- T04: INT selects zext(e1e2_pc_ret) onto ex2_data and saves CCR -> rti_en restores CCR
    wait until falling_edge(clk);
    e1e2_pc_ret <= x"042";
    e1e2_m_rd <= '0';
    e1e2_ex2_op <= EX2_SP_SAVE;
    wait for 1 ns;
    check(ex2_data = x"00000042", "T04 INT ex2_data /= zext(pc_ret)");
    wait until rising_edge(clk); -- Saved_CCR = "0100"

    wait until falling_edge(clk);
    e1e2_ex2_op <= EX2_FWE_ZNC;
    e1e2_z <= '0';
    e1e2_n <= '0';
    e1e2_c <= '0';
    wait until rising_edge(clk); -- CCR = "0000"
    wait until falling_edge(clk);
    e1e2_valid <= '0';
    rti_en <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0100", "T04 rti_en did not restore CCR");

    -- T05: LDD/STD route precomputed 12-bit EA (e1e2_addr_imm) onto mem_addr when SP_We='0'
    wait until falling_edge(clk);
    rti_en <= '0';
    e1e2_valid <= '1';
    e1e2_addr_imm <= x"108";
    e1e2_ex2_op <= EX2_NONE;
    wait for 1 ns;
    check(mem_addr = x"108", "T05 LDD addr_imm routing failed");

    e1e2_addr_imm <= x"208";
    wait for 1 ns;
    check(mem_addr = x"208", "T05 STD addr_imm routing failed");

    -- T07: Predicted-taken JZ clears Z with mispredict='0'; target mismatch or T->NT mispredicts
    e1e2_z <= '1'; e1e2_n <= '0'; e1e2_c <= '0';
    e1e2_ex2_op <= EX2_FWE_ZNC; -- set Z=1
    wait until rising_edge(clk);
    wait until falling_edge(clk);
    e1e2_ex2_op <= EX2_JZ;
    e1e2_addr_imm <= x"150";
    e1e2_pc_ret <= x"022";
    e1e2_pred_taken <= '1';
    e1e2_pred_tgt_match <= '1';
    wait for 1 ns;
    check(taken = '1' and mispredict = '0', "T07 correctly predicted JZ should have mispredict=0");

    e1e2_pred_tgt_match <= '0';
    wait for 1 ns;
    check(taken = '1' and mispredict = '1' and redirect_pc = x"150",
          "T07 target mismatch should mispredict to 0x150");

    e1e2_pred_tgt_match <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr(0) = '0', "T07 correctly predicted JZ did not clear Z");
    -- Now Z=0 while pred_taken='1' -> mispredict to fall-through 0x022
    wait for 1 ns;
    check(taken = '0' and mispredict = '1' and redirect_pc = x"022",
          "T07 mispredicted-taken JZ should redirect to 0x022");

    if errors = 0 then
      report "TB_RESULT ex2_stage PASS" severity note;
    else
      report "TB_RESULT ex2_stage FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
