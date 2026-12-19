library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_ex2_stage is
end entity;

architecture tb of tb_ex2_stage is
  constant CLK_PERIOD : time := 10 ns;

  signal clk           : std_logic                     := '0';
  signal clr           : std_logic                     := '0';
  signal e1e2_res      : std_logic_vector(31 downto 0) := (others => '0');
  signal e1e2_b_fwd    : std_logic_vector(31 downto 0) := (others => '0');
  signal e1e2_imm32    : std_logic_vector(31 downto 0) := (others => '0');
  signal e1e2_pc_ret   : std_logic_vector(31 downto 0) := (others => '0');
  signal e1e2_z        : std_logic                     := '0';
  signal e1e2_n        : std_logic                     := '0';
  signal e1e2_c        : std_logic                     := '0';
  signal e1e2_valid    : std_logic                     := '0';
  signal e1e2_ex2_ctrl    : std_logic_vector(15 downto 0) := (others => '0');
  signal rti_en           : std_logic                     := '0';
  signal e1e2_pred_taken  : std_logic                     := '0';
  signal e1e2_pred_target : std_logic_vector(11 downto 0) := (others => '0');
  signal taken            : std_logic;
  signal br_target        : std_logic_vector(11 downto 0);
  signal mispredict       : std_logic;
  signal redirect_pc      : std_logic_vector(11 downto 0);
  signal mem_addr         : std_logic_vector(11 downto 0);
  signal wdata         : std_logic_vector(31 downto 0);
  signal ccr           : std_logic_vector(3 downto 0);
  signal sp            : std_logic_vector(31 downto 0);
  signal done          : boolean                       := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.ex2_stage
    port map (
      clk           => clk,
      clr           => clr,
      e1e2_res      => e1e2_res,
      e1e2_b_fwd    => e1e2_b_fwd,
      e1e2_imm32    => e1e2_imm32,
      e1e2_pc_ret   => e1e2_pc_ret,
      e1e2_z        => e1e2_z,
      e1e2_n        => e1e2_n,
      e1e2_c        => e1e2_c,
      e1e2_valid    => e1e2_valid,
      e1e2_ex2_ctrl    => e1e2_ex2_ctrl,
      rti_en           => rti_en,
      e1e2_pred_taken  => e1e2_pred_taken,
      e1e2_pred_target => e1e2_pred_target,
      taken            => taken,
      br_target        => br_target,
      mispredict       => mispredict,
      redirect_pc      => redirect_pc,
      mem_addr         => mem_addr,
      wdata         => wdata,
      ccr           => ccr,
      sp            => sp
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

    -- T01: e1e2_valid='0' suppresses CCR, Saved_CCR, SP, and taken even when all enables are '1'
    e1e2_valid <= '0';
    e1e2_z <= '1';
    e1e2_n <= '1';
    e1e2_c <= '1';
    e1e2_ex2_ctrl <= x"FFFF";
    wait for 1 ns;
    check(taken = '0', "T01 taken not suppressed when valid=0");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0000" and sp = SP_INIT_VAL, "T01 valid=0 modified CCR or SP");

    -- T02: ADD updates CCR -> next cycle JZ sees new Z flag, asserts taken, and clears Z
    wait until falling_edge(clk);
    e1e2_valid <= '1';
    e1e2_z <= '1';
    e1e2_n <= '0';
    e1e2_c <= '1';
    e1e2_ex2_ctrl <= x"1800"; -- FWE_C=1, FWE_ZN=1
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0101", "T02 ADD CCR update failed");

    wait until falling_edge(clk);
    e1e2_ex2_ctrl <= x"8200"; -- JZ: BREN=1, BRT=00, CLRF=1, FSEL=00
    e1e2_imm32 <= x"00000123";
    wait for 1 ns;
    check(taken = '1' and br_target = x"123", "T02/T06 JZ taken or br_target failed");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0100", "T02 JZ did not clear Z");

    -- T06: JZ with Z=0 does not assert taken; JMP (type 11) asserts taken
    wait until falling_edge(clk);
    wait for 1 ns;
    check(taken = '0', "T06 JZ with Z=0 asserted taken");
    e1e2_ex2_ctrl <= x"E000"; -- JMP: BREN=1, BRT=11
    wait for 1 ns;
    check(taken = '1', "T06 JMP did not assert taken");

    -- T03: PUSH/POP update SP and produce SP_old/SP_next on mem_addr and e1e2_res on wdata
    wait until falling_edge(clk);
    e1e2_res <= x"CAFEBABE";
    e1e2_ex2_ctrl <= x"0008"; -- PUSH: ASRC=00, SPWE=1, SPINC=0, WDSEL=0
    wait for 1 ns;
    check(mem_addr = x"FFF" and wdata = x"CAFEBABE", "T03 PUSH comb failed");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(sp = x"00000FFE", "T03 PUSH SP decrement failed");

    wait until falling_edge(clk);
    e1e2_ex2_ctrl <= x"002C"; -- POP: ASRC=10, SPWE=1, SPINC=1
    wait for 1 ns;
    check(mem_addr = x"FFF", "T03 POP mem_addr failed");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(sp = x"00000FFF", "T03 POP SP increment failed");

    -- T04: CALL/INT select e1e2_pc_ret onto wdata and INT saves CCR -> rti_en restores CCR
    wait until falling_edge(clk);
    e1e2_pc_ret <= x"00000042";
    e1e2_ex2_ctrl <= x"000B"; -- INT: ASRC=00, SPWE=1, SPINC=0, WDSEL=1, SAVE=1
    wait for 1 ns;
    check(wdata = x"00000042", "T04 INT wdata /= pc_ret");
    wait until rising_edge(clk); -- Saved_CCR = "0100"

    wait until falling_edge(clk);
    e1e2_ex2_ctrl <= x"1800";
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

    -- T05: LDD/STD compute correct EA
    wait until falling_edge(clk);
    rti_en <= '0';
    e1e2_valid <= '1';
    e1e2_res <= x"00000100";
    e1e2_b_fwd <= x"00000200";
    e1e2_imm32 <= x"00000008";
    e1e2_ex2_ctrl <= x"0010"; -- LDD: EASEL=0, ASRC=01
    wait for 1 ns;
    check(mem_addr = x"108", "T05 LDD EA failed");

    e1e2_ex2_ctrl <= x"0050"; -- STD: EASEL=1, ASRC=01
    wait for 1 ns;
    check(mem_addr = x"208", "T05 STD EA failed");

    -- T07: Predicted-taken JZ clears Z with mispredict='0'; mispredicted-taken JZ redirects to e1e2_pc_ret
    e1e2_z <= '1'; e1e2_n <= '0'; e1e2_c <= '0';
    e1e2_ex2_ctrl <= x"1800"; -- set Z=1
    wait until rising_edge(clk);
    wait until falling_edge(clk);
    e1e2_ex2_ctrl <= x"8200"; -- JZ
    e1e2_imm32 <= x"00000150";
    e1e2_pc_ret <= x"00000022";
    e1e2_pred_taken <= '1';
    e1e2_pred_target <= x"150";
    wait for 1 ns;
    check(taken = '1' and mispredict = '0', "T07 correctly predicted JZ should have mispredict=0");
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
