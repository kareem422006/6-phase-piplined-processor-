library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity tb_reg_file is
end entity;

architecture tb of tb_reg_file is
  constant CLK_PERIOD : time := 10 ns;

  signal clk     : std_logic                     := '0';
  signal clr     : std_logic                     := '0';
  signal rsrc1   : std_logic_vector(2 downto 0)  := "000";
  signal rsrc2   : std_logic_vector(2 downto 0)  := "000";
  signal we      : std_logic                     := '0';
  signal wr_addr : std_logic_vector(2 downto 0)  := "000";
  signal wr_data : std_logic_vector(31 downto 0) := (others => '0');
  signal rd1     : std_logic_vector(31 downto 0);
  signal rd2     : std_logic_vector(31 downto 0);
  signal done    : boolean                       := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.reg_file
    port map (
      clk     => clk,
      clr     => clr,
      rsrc1   => rsrc1,
      rsrc2   => rsrc2,
      we      => we,
      wr_addr => wr_addr,
      wr_data => wr_data,
      rd1     => rd1,
      rd2     => rd2
    );

  p_stim: process
    variable errors : natural := 0;
    variable v_val  : std_logic_vector(31 downto 0);

    procedure check(cond : boolean; msg : string) is
    begin
      if not cond then
        report "FAIL: " & msg severity error;
        errors := errors + 1;
      end if;
    end procedure;
  begin
    -- T01: clr zeroes all 8 registers
    wait until falling_edge(clk);
    clr <= '1';
    we <= '0';
    wait until rising_edge(clk);
    wait until falling_edge(clk);
    clr <= '0';
    for i in 0 to 7 loop
      rsrc1 <= std_logic_vector(to_unsigned(i, 3));
      rsrc2 <= std_logic_vector(to_unsigned(i, 3));
      wait for 1 ns;
      check(rd1 = x"00000000" and rd2 = x"00000000", "T01 reg not zero after clr");
    end loop;

    -- T02: Write & read back all 8 registers including R0
    for i in 0 to 7 loop
      wait until falling_edge(clk);
      we <= '1';
      wr_addr <= std_logic_vector(to_unsigned(i, 3));
      wr_data <= std_logic_vector(to_unsigned(16#1000# + i * 16#111#, 32));
      wait until rising_edge(clk);
    end loop;

    wait until falling_edge(clk);
    we <= '0';
    for i in 0 to 7 loop
      rsrc1 <= std_logic_vector(to_unsigned(i, 3));
      rsrc2 <= std_logic_vector(to_unsigned(7 - i, 3));
      wait for 1 ns;
      v_val := std_logic_vector(to_unsigned(16#1000# + i * 16#111#, 32));
      check(rd1 = v_val, "T02 readback rd1 failed");
      v_val := std_logic_vector(to_unsigned(16#1000# + (7 - i) * 16#111#, 32));
      check(rd2 = v_val, "T02 readback rd2 failed");
    end loop;

    -- T03: we='0' leaves all registers intact
    wait until falling_edge(clk);
    we <= '0';
    wr_addr <= "000";
    wr_data <= x"FFFFFFFF";
    wait until rising_edge(clk);
    wait for 1 ns;
    rsrc1 <= "000";
    wait for 1 ns;
    check(rd1 = x"00001000", "T03 we='0' modified R0");

    -- T04: Same-cycle WB bypass on rd1, rd2, and both simultaneously (including R0)
    wait until falling_edge(clk);
    we <= '1';
    wr_addr <= "000";
    wr_data <= x"CAFEBABE";
    rsrc1 <= "000";
    rsrc2 <= "001";
    wait for 1 ns;
    check(rd1 = x"CAFEBABE" and rd2 = x"00001111", "T04 bypass on rd1 failed");

    rsrc1 <= "010";
    rsrc2 <= "000";
    wait for 1 ns;
    check(rd1 = x"00001222" and rd2 = x"CAFEBABE", "T04 bypass on rd2 failed");

    rsrc1 <= "000";
    rsrc2 <= "000";
    wait for 1 ns;
    check(rd1 = x"CAFEBABE" and rd2 = x"CAFEBABE", "T04 bypass on both failed");
    wait until rising_edge(clk);

    -- T05: clr='1' beats we='1'
    wait until falling_edge(clk);
    clr <= '1';
    we <= '1';
    wr_addr <= "000";
    wr_data <= x"DEADBEEF";
    wait until rising_edge(clk);
    wait until falling_edge(clk);
    clr <= '0';
    we <= '0';
    rsrc1 <= "000";
    wait for 1 ns;
    check(rd1 = x"00000000", "T05 clr='1' did not beat we='1'");

    if errors = 0 then
      report "TB_RESULT reg_file PASS" severity note;
    else
      report "TB_RESULT reg_file FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
