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
  signal ccr         : std_logic_vector(3 downto 0) := "0000";
  signal taken       : std_logic;
  signal clr_flg_eff : std_logic;
begin
  dut: entity work.branch_unit
    port map (
      valid       => valid,
      br_en       => br_en,
      br_type     => br_type,
      clr_flg     => clr_flg,
      ccr         => ccr,
      taken       => taken,
      clr_flg_eff => clr_flg_eff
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

    if errors = 0 then
      report "TB_RESULT branch_unit PASS" severity note;
    else
      report "TB_RESULT branch_unit FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
