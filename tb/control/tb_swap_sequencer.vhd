library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_swap_sequencer is
end entity;

architecture tb of tb_swap_sequencer is
  constant CLK_PERIOD : time := 10 ns;

  signal clk        : std_logic := '0';
  signal clr        : std_logic := '0';
  signal taken      : std_logic := '0';
  signal swap_in    : std_logic := '0';
  signal swap_adv   : std_logic := '0';
  signal swap_state : std_logic;
  signal done       : boolean   := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.swap_sequencer
    port map (
      clk        => clk,
      clr        => clr,
      taken      => taken,
      swap_in    => swap_in,
      swap_adv   => swap_adv,
      swap_state => swap_state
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
    -- T01: Reset -> S_UOP0 (0)
    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(swap_state = '0', "T01 reset failed");

    -- T02: swap_in=1, swap_adv=0 stays 0
    wait until falling_edge(clk);
    clr <= '0';
    swap_in <= '1';
    swap_adv <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(swap_state = '0', "T02 swap_adv=0 advanced");

    -- T03: swap_in=1, swap_adv=1 transitions to 1 for exactly 1 cycle then returns to 0
    wait until falling_edge(clk);
    swap_in <= '1';
    swap_adv <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(swap_state = '1', "T03 did not enter S_UOP1");

    wait until falling_edge(clk);
    swap_in <= '1';
    swap_adv <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(swap_state = '0', "T03 did not return to S_UOP0 after 1 cycle");

    -- T04: taken=1 during S_UOP0 blocks transition; taken=1 during S_UOP1 returns to 0
    wait until falling_edge(clk);
    taken <= '1';
    swap_in <= '1';
    swap_adv <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(swap_state = '0', "T04 taken=1 did not block S_UOP0->S_UOP1");

    wait until falling_edge(clk);
    taken <= '0';
    swap_in <= '1';
    swap_adv <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(swap_state = '1', "T04 setup S_UOP1 failed");

    wait until falling_edge(clk);
    taken <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(swap_state = '0', "T04 taken=1 during S_UOP1 failed");

    -- T05: clr=1 returns to 0
    wait until falling_edge(clk);
    taken <= '0';
    swap_in <= '1';
    swap_adv <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(swap_state = '1', "T05 setup S_UOP1 failed");
    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(swap_state = '0', "T05 clr=1 failed");

    -- T06: swap_in='0' with swap_adv='1' stays in S_UOP0
    wait until falling_edge(clk);
    clr <= '0';
    swap_in <= '0';
    swap_adv <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(swap_state = '0', "T06 swap_in=0 with swap_adv=1 advanced");

    if errors = 0 then
      report "TB_RESULT swap_sequencer PASS" severity note;
    else
      report "TB_RESULT swap_sequencer FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
