library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_edge_detect is
end entity;

architecture tb of tb_edge_detect is
  constant CLK_PERIOD : time := 10 ns;

  signal clk    : std_logic := '0';
  signal clr    : std_logic := '0';
  signal sig_in : std_logic := '0';
  signal pulse  : std_logic;
  signal done   : boolean   := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.edge_detect
    port map (
      clk    => clk,
      clr    => clr,
      sig_in => sig_in,
      pulse  => pulse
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
    -- T01: Steady 0 -> pulse='0'
    wait for 1 ns;
    check(pulse = '0', "T01 initial pulse /= 0");

    wait until falling_edge(clk);
    sig_in <= '0';
    wait for 1 ns;
    check(pulse = '0', "T01 steady 0 produced pulse='1'");
    wait until rising_edge(clk);

    -- T02: 0->1 produces pulse='1' for exactly 1 cycle while sig_in stays 1
    wait until falling_edge(clk);
    sig_in <= '1';
    wait for 1 ns;
    check(pulse = '1', "T02 0->1 did not produce pulse='1'");

    wait until rising_edge(clk);
    wait for 1 ns;
    check(pulse = '0', "T02 pulse did not return to 0 after rising edge");

    wait until rising_edge(clk);
    wait for 1 ns;
    check(pulse = '0', "T02 pulse should stay 0 while sig_in stays 1");

    -- T03: 1->0 produces pulse='0'
    wait until falling_edge(clk);
    sig_in <= '0';
    wait for 1 ns;
    check(pulse = '0', "T03 1->0 produced pulse='1'");
    wait until rising_edge(clk);

    -- T04: Second 0->1 produces a new 1-cycle pulse
    wait until falling_edge(clk);
    sig_in <= '1';
    wait for 1 ns;
    check(pulse = '1', "T04 second 0->1 did not produce pulse='1'");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(pulse = '0', "T04 second pulse did not return to 0");

    -- T05: clr='1' resets prev so high sig_in after clr re-triggers cleanly
    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    -- prev is now '0', sig_in is still '1' -> pulse should be '1'
    check(pulse = '1', "T05 clr='1' did not reset prev so high sig_in re-triggers");

    wait until falling_edge(clk);
    clr <= '0';
    sig_in <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(pulse = '0', "T05 sig_in='0' after clr should be 0");

    if errors = 0 then
      report "TB_RESULT edge_detect PASS" severity note;
    else
      report "TB_RESULT edge_detect FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
