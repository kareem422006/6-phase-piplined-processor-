library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_mux4 is
end entity;

architecture tb of tb_mux4 is
  signal d0  : std_logic_vector(31 downto 0) := (others => '0');
  signal d1  : std_logic_vector(31 downto 0) := (others => '0');
  signal d2  : std_logic_vector(31 downto 0) := (others => '0');
  signal d3  : std_logic_vector(31 downto 0) := (others => '0');
  signal sel : std_logic_vector(1 downto 0)  := "00";
  signal y   : std_logic_vector(31 downto 0);
begin
  dut: entity work.mux4
    generic map (
      W => 32
    )
    port map (
      d0  => d0,
      d1  => d1,
      d2  => d2,
      d3  => d3,
      sel => sel,
      y   => y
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
    d0 <= x"11111111";
    d1 <= x"22222222";
    d2 <= x"33333333";
    d3 <= x"44444444";

    -- T01: sel="00" selects d0
    sel <= "00";
    wait for 1 ns;
    check(y = x"11111111", "T01 sel=00 failed");

    -- T02: sel="01" selects d1
    sel <= "01";
    wait for 1 ns;
    check(y = x"22222222", "T02 sel=01 failed");

    -- T03: sel="10" selects d2
    sel <= "10";
    wait for 1 ns;
    check(y = x"33333333", "T03 sel=10 failed");

    -- T04: sel="11" selects d3
    sel <= "11";
    wait for 1 ns;
    check(y = x"44444444", "T04 sel=11 failed");

    -- T05: Unselected inputs toggle without affecting y
    sel <= "10";
    wait for 1 ns;
    d0 <= x"AAAAAAAA";
    d1 <= x"BBBBBBBB";
    d3 <= x"DDDDDDDD";
    wait for 1 ns;
    check(y = x"33333333", "T05 unselected input toggle affected y");

    if errors = 0 then
      report "TB_RESULT mux4 PASS" severity note;
    else
      report "TB_RESULT mux4 FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
