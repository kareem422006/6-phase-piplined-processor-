library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_adder_n is
end entity;

architecture tb of tb_adder_n is
  signal a32    : std_logic_vector(31 downto 0) := (others => '0');
  signal b32    : std_logic_vector(31 downto 0) := (others => '0');
  signal cin32  : std_logic                     := '0';
  signal sum32  : std_logic_vector(31 downto 0);
  signal cout32 : std_logic;

  signal a12    : std_logic_vector(11 downto 0) := (others => '0');
  signal b12    : std_logic_vector(11 downto 0) := (others => '0');
  signal cin12  : std_logic                     := '0';
  signal sum12  : std_logic_vector(11 downto 0);
  signal cout12 : std_logic;
begin
  dut32: entity work.adder_n
    generic map (
      W => 32
    )
    port map (
      a    => a32,
      b    => b32,
      cin  => cin32,
      sum  => sum32,
      cout => cout32
    );

  dut12: entity work.adder_n
    generic map (
      W => 12
    )
    port map (
      a    => a12,
      b    => b12,
      cin  => cin12,
      sum  => sum12,
      cout => cout12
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
    -- T01: 0 + 0 + 0
    a32 <= x"00000000";
    b32 <= x"00000000";
    cin32 <= '0';
    wait for 1 ns;
    check(sum32 = x"00000000" and cout32 = '0', "T01 0+0+0 failed");

    -- T02: Normal addition without carry
    a32 <= x"00001234";
    b32 <= x"00004321";
    cin32 <= '0';
    wait for 1 ns;
    check(sum32 = x"00005555" and cout32 = '0', "T02 normal add failed");

    -- T03: cin='1' propagation across all bits
    a32 <= x"FFFFFFFF";
    b32 <= x"00000000";
    cin32 <= '1';
    wait for 1 ns;
    check(sum32 = x"00000000" and cout32 = '1', "T03 cin propagation failed");

    -- T04: Max + Max + 0 and Max + Max + 1
    a32 <= x"FFFFFFFF";
    b32 <= x"FFFFFFFF";
    cin32 <= '0';
    wait for 1 ns;
    check(sum32 = x"FFFFFFFE" and cout32 = '1', "T04 Max+Max+0 failed");

    cin32 <= '1';
    wait for 1 ns;
    check(sum32 = x"FFFFFFFF" and cout32 = '1', "T04 Max+Max+1 failed");

    -- T05: 12-bit instantiation check (EA/PC wrap)
    a12 <= x"FFF";
    b12 <= x"001";
    cin12 <= '0';
    wait for 1 ns;
    check(sum12 = x"000" and cout12 = '1', "T05 12-bit wrap failed");

    a12 <= x"123";
    b12 <= x"010";
    cin12 <= '1';
    wait for 1 ns;
    check(sum12 = x"134" and cout12 = '0', "T05 12-bit normal failed");

    if errors = 0 then
      report "TB_RESULT adder_n PASS" severity note;
    else
      report "TB_RESULT adder_n FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
