library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_sp_unit is
end entity;

architecture tb of tb_sp_unit is
  constant CLK_PERIOD : time := 10 ns;

  signal clk     : std_logic := '0';
  signal clr     : std_logic := '0';
  signal sp_we   : std_logic := '0';
  signal sp_inc  : std_logic := '0';
  signal sp_old  : std_logic_vector(31 downto 0);
  signal sp_next : std_logic_vector(31 downto 0);
  signal done    : boolean   := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.sp_unit
    port map (
      clk     => clk,
      clr     => clr,
      sp_we   => sp_we,
      sp_inc  => sp_inc,
      sp_old  => sp_old,
      sp_next => sp_next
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
    -- T01: clr loads 0x00000FFF
    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(sp_old = x"00000FFF", "T01 clr did not load 0x00000FFF");

    -- T02: sp_inc='0', sp_we='1' pushes: sp_old=0xFFF, sp_next=0xFFE, next cycle sp_old=0xFFE
    wait until falling_edge(clk);
    clr <= '0';
    sp_inc <= '0';
    sp_we <= '1';
    wait for 1 ns;
    check(sp_old = x"00000FFF" and sp_next = x"00000FFE", "T02 push comb mismatch");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(sp_old = x"00000FFE", "T02 push seq mismatch");

    -- T03: sp_inc='1', sp_we='1' pops: sp_old=0xFFE, sp_next=0xFFF, next cycle sp_old=0xFFF
    wait until falling_edge(clk);
    sp_inc <= '1';
    sp_we <= '1';
    wait for 1 ns;
    check(sp_old = x"00000FFE" and sp_next = x"00000FFF", "T03 pop comb mismatch");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(sp_old = x"00000FFF", "T03 pop seq mismatch");

    -- T04: sp_we='0' holds SP while sp_next still reflects sp_inc
    wait until falling_edge(clk);
    sp_we <= '0';
    sp_inc <= '0';
    wait for 1 ns;
    check(sp_next = x"00000FFE", "T04 sp_next did not reflect sp_inc=0");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(sp_old = x"00000FFF", "T04 sp_we='0' did not hold SP");

    -- T05: clr beats sp_we
    wait until falling_edge(clk);
    sp_we <= '1';
    sp_inc <= '0';
    wait until rising_edge(clk); -- SP = 0xFFE
    wait until falling_edge(clk);
    clr <= '1';
    sp_we <= '1';
    sp_inc <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(sp_old = x"00000FFF", "T05 clr did not beat sp_we");

    if errors = 0 then
      report "TB_RESULT sp_unit PASS" severity note;
    else
      report "TB_RESULT sp_unit FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
