library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_input_sync is
end entity;

architecture tb of tb_input_sync is
  constant CLK_PERIOD : time := 10 ns;

  signal clk     : std_logic                    := '0';
  signal d_async : std_logic_vector(0 downto 0) := "0";
  signal q_sync  : std_logic_vector(0 downto 0);
  signal done    : boolean                      := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.input_sync
    generic map (
      W => 1
    )
    port map (
      clk     => clk,
      d_async => d_async,
      q_sync  => q_sync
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
    -- T01: Initial output '0'
    wait for 1 ns;
    check(q_sync = "0", "T01 initial q_sync /= 0");

    -- T02: Rising transition appears after exactly 2 rising edges (not 1)
    wait until falling_edge(clk);
    d_async <= "1";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_sync = "0", "T02 q_sync rose after 1 edge (expected 2)");

    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_sync = "1", "T02 q_sync did not rise after 2 edges");

    -- T03: Falling transition appears after exactly 2 rising edges
    wait until falling_edge(clk);
    d_async <= "0";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_sync = "1", "T03 q_sync fell after 1 edge (expected 2)");

    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_sync = "0", "T03 q_sync did not fall after 2 edges");

    -- T04: Single-cycle pulse propagates as a single-cycle pulse 2 cycles later
    wait until falling_edge(clk);
    d_async <= "1";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_sync = "0", "T04 pulse cycle 1 should still be 0");

    wait until falling_edge(clk);
    d_async <= "0";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_sync = "1", "T04 pulse should appear after 2 edges");

    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_sync = "0", "T04 pulse should return to 0 next cycle");

    if errors = 0 then
      report "TB_RESULT input_sync PASS" severity note;
    else
      report "TB_RESULT input_sync FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
