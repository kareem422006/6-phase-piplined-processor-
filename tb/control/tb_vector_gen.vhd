library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_vector_gen is
end entity;

architecture tb of tb_vector_gen is
  signal vec_type  : std_logic_vector(1 downto 0) := "00";
  signal saved_idx : std_logic                    := '0';
  signal vec_addr  : std_logic_vector(11 downto 0);
begin
  dut: entity work.vector_gen
    port map (
      vec_type  => vec_type,
      saved_idx => saved_idx,
      vec_addr  => vec_addr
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
    -- T01: 00 -> 0x000
    vec_type <= "00";
    saved_idx <= '0';
    wait for 1 ns;
    check(vec_addr = x"000", "T01 00 failed");

    -- T02: 01 -> 0x001
    vec_type <= "01";
    saved_idx <= '1';
    wait for 1 ns;
    check(vec_addr = x"001", "T02 01 failed");

    -- T03: 10, idx=0 -> 0x002
    vec_type <= "10";
    saved_idx <= '0';
    wait for 1 ns;
    check(vec_addr = x"002", "T03 10 idx=0 failed");

    -- T04: 10, idx=1 -> 0x003
    vec_type <= "10";
    saved_idx <= '1';
    wait for 1 ns;
    check(vec_addr = x"003", "T04 10 idx=1 failed");

    -- T05: 11 -> 0x000
    vec_type <= "11";
    saved_idx <= '0';
    wait for 1 ns;
    check(vec_addr = x"000", "T05 11 failed");

    if errors = 0 then
      report "TB_RESULT vector_gen PASS" severity note;
    else
      report "TB_RESULT vector_gen FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
