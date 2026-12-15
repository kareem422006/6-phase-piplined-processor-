library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_mux2 is
end entity;

architecture tb of tb_mux2 is
  signal d0  : std_logic_vector(31 downto 0) := (others => '0');
  signal d1  : std_logic_vector(31 downto 0) := (others => '0');
  signal sel : std_logic                     := '0';
  signal y   : std_logic_vector(31 downto 0);
begin
  dut: entity work.mux2
    generic map (
      W => 32
    )
    port map (
      d0  => d0,
      d1  => d1,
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
    -- T01: sel='0' selects d0
    d0 <= x"A5A5A5A5";
    d1 <= x"5A5A5A5A";
    sel <= '0';
    wait for 1 ns;
    check(y = x"A5A5A5A5", "T01 sel='0' did not select d0");

    -- T02: sel='1' selects d1
    sel <= '1';
    wait for 1 ns;
    check(y = x"5A5A5A5A", "T02 sel='1' did not select d1");

    -- T03: Changing unselected input leaves y unchanged
    d0 <= x"12345678";
    wait for 1 ns;
    check(y = x"5A5A5A5A", "T03 changing unselected d0 affected y");

    sel <= '0';
    wait for 1 ns;
    check(y = x"12345678", "T03 sel='0' after d0 change failed");
    d1 <= x"DEADBEEF";
    wait for 1 ns;
    check(y = x"12345678", "T03 changing unselected d1 affected y");

    -- T04: All-0s and all-1s boundary patterns
    d0 <= (others => '0');
    d1 <= (others => '1');
    sel <= '0';
    wait for 1 ns;
    check(y = x"00000000", "T04 all-0s on d0 failed");

    sel <= '1';
    wait for 1 ns;
    check(y = x"FFFFFFFF", "T04 all-1s on d1 failed");

    if errors = 0 then
      report "TB_RESULT mux2 PASS" severity note;
    else
      report "TB_RESULT mux2 FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
