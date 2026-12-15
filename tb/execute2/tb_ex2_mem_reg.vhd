library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_ex2_mem_reg is
end entity;

architecture tb of tb_ex2_mem_reg is
  constant CLK_PERIOD : time := 10 ns;

  signal clk         : std_logic                     := '0';
  signal clr         : std_logic                     := '0';
  signal ex2_res_in  : std_logic_vector(31 downto 0) := (others => '0');
  signal mem_addr_in : std_logic_vector(11 downto 0) := (others => '0');
  signal wdata_in    : std_logic_vector(31 downto 0) := (others => '0');
  signal rd_in       : std_logic_vector(2 downto 0)  := (others => '0');
  signal int_idx_in  : std_logic                     := '0';
  signal valid_in    : std_logic                     := '0';
  signal m_ctrl_in   : std_logic_vector(3 downto 0)  := (others => '0');
  signal wb_ctrl_in  : std_logic_vector(4 downto 0)  := (others => '0');

  signal e2m_res      : std_logic_vector(31 downto 0);
  signal e2m_mem_addr : std_logic_vector(11 downto 0);
  signal e2m_wdata    : std_logic_vector(31 downto 0);
  signal e2m_rd       : std_logic_vector(2 downto 0);
  signal e2m_int_idx  : std_logic;
  signal e2m_valid    : std_logic;
  signal e2m_m_ctrl   : std_logic_vector(3 downto 0);
  signal e2m_wb_ctrl  : std_logic_vector(4 downto 0);
  signal done         : boolean := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.ex2_mem_reg
    port map (
      clk          => clk,
      clr          => clr,
      ex2_res_in   => ex2_res_in,
      mem_addr_in  => mem_addr_in,
      wdata_in     => wdata_in,
      rd_in        => rd_in,
      int_idx_in   => int_idx_in,
      valid_in     => valid_in,
      m_ctrl_in    => m_ctrl_in,
      wb_ctrl_in   => wb_ctrl_in,
      e2m_res      => e2m_res,
      e2m_mem_addr => e2m_mem_addr,
      e2m_wdata    => e2m_wdata,
      e2m_rd       => e2m_rd,
      e2m_int_idx  => e2m_int_idx,
      e2m_valid    => e2m_valid,
      e2m_m_ctrl   => e2m_m_ctrl,
      e2m_wb_ctrl  => e2m_wb_ctrl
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
    -- T01: Normal latch of all 8 fields (90 bits)
    wait until falling_edge(clk);
    clr <= '0';
    ex2_res_in <= x"AABBCCDD";
    mem_addr_in <= x"456";
    wdata_in <= x"11223344";
    rd_in <= "110";
    int_idx_in <= '1';
    valid_in <= '1';
    m_ctrl_in <= "1100";
    wb_ctrl_in <= "10101";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(e2m_res = x"AABBCCDD" and e2m_mem_addr = x"456" and e2m_wdata = x"11223344" and e2m_rd = "110" and e2m_int_idx = '1' and e2m_valid = '1' and e2m_m_ctrl = "1100" and e2m_wb_ctrl = "10101",
          "T01 normal latch failed");

    -- T02: clr='1' zeroes all outputs
    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(e2m_res = x"00000000" and e2m_mem_addr = x"000" and e2m_wdata = x"00000000" and e2m_rd = "000" and e2m_int_idx = '0' and e2m_valid = '0' and e2m_m_ctrl = "0000" and e2m_wb_ctrl = "00000",
          "T02 clr='1' did not zero all outputs");

    -- T03: Back-to-back updates
    wait until falling_edge(clk);
    clr <= '0';
    ex2_res_in <= x"00000001";
    mem_addr_in <= x"FFF";
    valid_in <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(e2m_res = x"00000001" and e2m_mem_addr = x"FFF" and e2m_valid = '1',
          "T03 update 1 failed");

    wait until falling_edge(clk);
    ex2_res_in <= x"00000002";
    mem_addr_in <= x"001";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(e2m_res = x"00000002" and e2m_mem_addr = x"001",
          "T03 update 2 failed");

    if errors = 0 then
      report "TB_RESULT ex2_mem_reg PASS" severity note;
    else
      report "TB_RESULT ex2_mem_reg FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
