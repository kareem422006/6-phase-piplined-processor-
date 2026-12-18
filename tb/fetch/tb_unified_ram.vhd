library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_unified_ram is
end entity;

architecture tb of tb_unified_ram is
  constant CLK_PERIOD : time := 10 ns;

  signal clk     : std_logic                     := '0';
  signal addr    : std_logic_vector(11 downto 0) := (others => '0');
  signal wdata   : std_logic_vector(31 downto 0) := (others => '0');
  signal we      : std_logic                     := '0';
  signal q_init  : std_logic_vector(31 downto 0);
  signal q_empty : std_logic_vector(31 downto 0);
  signal done    : boolean                       := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut_init: entity work.unified_ram
    generic map (
      INIT_FILE => "tb/fetch/tb_unified_ram_init.mem"
    )
    port map (
      clk   => clk,
      addr  => addr,
      wdata => wdata,
      we    => we,
      q     => q_init
    );

  dut_empty: entity work.unified_ram
    generic map (
      INIT_FILE => "NONE"
    )
    port map (
      clk   => clk,
      addr  => addr,
      wdata => wdata,
      we    => '0',
      q     => q_empty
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
    -- T01 & T06: Initialization from .mem file and "NONE" INIT_FILE
    wait until falling_edge(clk);
    addr <= x"000";
    we <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_init = x"11223344", "T01 addr 0x000 mismatch");
    check(q_empty = x"00000000", "T06 empty addr 0x000 /= 0");

    wait until falling_edge(clk);
    addr <= x"001";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_init = x"55667788", "T01 addr 0x001 mismatch");
    check(q_empty = x"00000000", "T06 empty addr 0x001 /= 0");

    wait until falling_edge(clk);
    addr <= x"002";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_init = x"99AABBCC", "T01 addr 0x002 mismatch");

    wait until falling_edge(clk);
    addr <= x"FFF";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_init = x"00000000", "T01 addr 0xFFF mismatch");
    check(q_empty = x"00000000", "T06 empty addr 0xFFF /= 0");

    -- T02: Synchronous read latency is strictly 1 rising edge
    wait until falling_edge(clk);
    addr <= x"000";
    wait for 1 ns;
    check(q_init = x"00000000", "T02 q_init changed asynchronously before clock edge");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_init = x"11223344", "T02 q_init did not update after 1 rising edge");

    -- T03: Write at 0x123, read back next cycle
    wait until falling_edge(clk);
    addr <= x"123";
    wdata <= x"CAFEBABE";
    we <= '1';
    wait until rising_edge(clk);

    wait until falling_edge(clk);
    we <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_init = x"CAFEBABE", "T03 write/readback at 0x123 failed");
    check(q_empty = x"00000000", "T06 empty addr 0x123 /= 0");

    -- T04: we='0' never modifies memory
    wait until falling_edge(clk);
    addr <= x"123";
    wdata <= x"00000000";
    we <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_init = x"CAFEBABE", "T04 we='0' modified memory");

    -- T05: Boundary addresses 0x000 and 0xFFF do not alias
    wait until falling_edge(clk);
    addr <= x"FFF";
    wdata <= x"F00DF00D";
    we <= '1';
    wait until rising_edge(clk);

    wait until falling_edge(clk);
    addr <= x"000";
    we <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_init = x"11223344", "T05 write to 0xFFF aliased 0x000");

    wait until falling_edge(clk);
    addr <= x"FFF";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(q_init = x"F00DF00D", "T05 read back 0xFFF failed");

    if errors = 0 then
      report "TB_RESULT unified_ram PASS" severity note;
    else
      report "TB_RESULT unified_ram FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
