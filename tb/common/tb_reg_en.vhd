library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_reg_en is
end entity;

architecture tb of tb_reg_en is
  constant CLK_PERIOD : time                          := 10 ns;
  constant C_RST_VAL  : std_logic_vector(31 downto 0) := x"00000FFF";

  signal clk  : std_logic                     := '0';
  signal clr  : std_logic                     := '0';
  signal en   : std_logic                     := '0';
  signal d    : std_logic_vector(31 downto 0) := (others => '0');
  signal q    : std_logic_vector(31 downto 0);
  signal done : boolean                       := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.reg_en
    generic map (
      W       => 32,
      RST_VAL => C_RST_VAL
    )
    port map (
      clk => clk,
      clr => clr,
      en  => en,
      d   => d,
      q   => q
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
    -- T01: Initial value & clr loads RST_VAL (non-zero x"00000FFF")
    wait for 1 ns;
    check(q = C_RST_VAL, "T01 initial q /= RST_VAL");

    wait until falling_edge(clk);
    clr <= '1';
    en <= '0';
    d <= x"12345678";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q = C_RST_VAL, "T01 clr did not load RST_VAL");

    -- T02: en='1' loads d
    wait until falling_edge(clk);
    clr <= '0';
    en <= '1';
    d <= x"CAFEBABE";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q = x"CAFEBABE", "T02 en='1' did not load d");

    -- T03: en='0' holds q when d changes
    wait until falling_edge(clk);
    en <= '0';
    d <= x"DEADBEEF";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q = x"CAFEBABE", "T03 en='0' did not hold q");

    -- T04: clr='1', en='1' clears (clr beats en)
    wait until falling_edge(clk);
    clr <= '1';
    en <= '1';
    d <= x"AAAAAAAA";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q = C_RST_VAL, "T04 clr='1' did not beat en='1'");

    -- T05: Back-to-back updates
    wait until falling_edge(clk);
    clr <= '0';
    en <= '1';
    d <= x"11111111";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q = x"11111111", "T05 update 1 failed");

    wait until falling_edge(clk);
    d <= x"22222222";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q = x"22222222", "T05 update 2 failed");

    wait until falling_edge(clk);
    d <= x"33333333";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q = x"33333333", "T05 update 3 failed");

    if errors = 0 then
      report "TB_RESULT reg_en PASS" severity note;
    else
      report "TB_RESULT reg_en FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
