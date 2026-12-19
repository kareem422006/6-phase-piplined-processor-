library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_branch_unit is
end entity;

architecture tb of tb_branch_unit is
  signal valid       : std_logic                    := '0';
  signal br_en       : std_logic                    := '0';
  signal br_type     : std_logic_vector(1 downto 0) := "00";
  signal clr_flg     : std_logic                    := '0';
  signal ccr         : std_logic_vector(3 downto 0)  := "0000";
  signal pred_taken     : std_logic                     := '0';
  signal pred_tgt_match : std_logic                     := '1';
  signal br_target   : std_logic_vector(11 downto 0) := (others => '0');
  signal pc_fallthru : std_logic_vector(11 downto 0) := (others => '0');
  signal taken       : std_logic;
  signal clr_flg_eff : std_logic;
  signal mispredict  : std_logic;
  signal redirect_pc : std_logic_vector(11 downto 0);
begin
  dut: entity work.branch_unit
    port map (
      valid       => valid,
      br_en       => br_en,
      br_type     => br_type,
      clr_flg     => clr_flg,
      ccr         => ccr,
      pred_taken     => pred_taken,
      pred_tgt_match => pred_tgt_match,
      br_target   => br_target,
      pc_fallthru => pc_fallthru,
      taken       => taken,
      clr_flg_eff => clr_flg_eff,
      mispredict  => mispredict,
      redirect_pc => redirect_pc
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
    -- T01: JZ/JN/JC with matching flag 0 and 1
    valid <= '1';
    br_en <= '1';
    clr_flg <= '1';

    -- JZ (00)
    br_type <= "00";
    ccr <= "0110";
    wait for 1 ns; -- Z=0
    check(taken = '0' and clr_flg_eff = '0', "T01 JZ Z=0 failed");
    ccr <= "0001";
    wait for 1 ns; -- Z=1
    check(taken = '1' and clr_flg_eff = '1', "T01 JZ Z=1 failed");

    -- JN (01)
    br_type <= "01";
    ccr <= "0101";
    wait for 1 ns; -- N=0
    check(taken = '0' and clr_flg_eff = '0', "T01 JN N=0 failed");
    ccr <= "0010";
    wait for 1 ns; -- N=1
    check(taken = '1' and clr_flg_eff = '1', "T01 JN N=1 failed");

    -- JC (10)
    br_type <= "10";
    ccr <= "0011";
    wait for 1 ns; -- C=0
    check(taken = '0' and clr_flg_eff = '0', "T01 JC C=0 failed");
    ccr <= "0100";
    wait for 1 ns; -- C=1
    check(taken = '1' and clr_flg_eff = '1', "T01 JC C=1 failed");

    -- T02: JMP/CALL (br_type=11, clr_flg=0) always taken, clr_flg_eff=0
    br_type <= "11";
    clr_flg <= '0';
    ccr <= "0000";
    wait for 1 ns;
    check(taken = '1' and clr_flg_eff = '0', "T02 JMP/CALL failed");

    -- T03: valid='0' or br_en='0' forces both outputs '0'
    valid <= '0';
    br_en <= '1';
    clr_flg <= '1';
    ccr <= "0111";
    wait for 1 ns;
    check(taken = '0' and clr_flg_eff = '0', "T03 valid='0' did not force 0");

    valid <= '1';
    br_en <= '0';
    wait for 1 ns;
    check(taken = '0' and clr_flg_eff = '0', "T03 br_en='0' did not force 0");

    -- T04: Dynamic prediction mispredict & redirect_pc checks
    valid <= '1';
    br_en <= '1';
    br_type <= "00";
    clr_flg <= '1';
    br_target <= x"200";
    pc_fallthru <= x"022";

    -- NT -> NT (correct)
    ccr <= "0000"; pred_taken <= '0'; pred_tgt_match <= '1';
    wait for 1 ns;
    check(taken = '0' and mispredict = '0', "T04 NT->NT failed");

    -- NT -> T (mispredict -> br_target)
    ccr <= "0001"; pred_taken <= '0'; pred_tgt_match <= '1';
    wait for 1 ns;
    check(taken = '1' and mispredict = '1' and redirect_pc = x"200" and clr_flg_eff = '1', "T04 NT->T failed");

    -- T -> T target match (correct, clr_flg_eff MUST still be '1'!)
    ccr <= "0001"; pred_taken <= '1'; pred_tgt_match <= '1';
    wait for 1 ns;
    check(taken = '1' and mispredict = '0' and clr_flg_eff = '1', "T04 T->T match failed");

    -- T -> T target mismatch (mispredict -> br_target)
    ccr <= "0001"; pred_taken <= '1'; pred_tgt_match <= '0';
    wait for 1 ns;
    check(taken = '1' and mispredict = '1' and redirect_pc = x"200", "T04 T->T mismatch failed");

    -- T -> NT (mispredict -> pc_fallthru)
    ccr <= "0000"; pred_taken <= '1'; pred_tgt_match <= '1';
    wait for 1 ns;
    check(taken = '0' and mispredict = '1' and redirect_pc = x"022" and clr_flg_eff = '0', "T04 T->NT failed");

    -- False hit on non-branch (br_en='0', pred_taken='1' -> mispredict to pc_fallthru)
    br_en <= '0'; pred_taken <= '1';
    wait for 1 ns;
    check(taken = '0' and mispredict = '1' and redirect_pc = x"022", "T04 false hit on non-branch failed");

    -- valid='0' forces mispredict='0'
    valid <= '0'; pred_taken <= '1';
    wait for 1 ns;
    check(mispredict = '0', "T04 valid='0' must force mispredict='0'");

    if errors = 0 then
      report "TB_RESULT branch_unit PASS" severity note;
    else
      report "TB_RESULT branch_unit FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
