library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_mem_wb_reg is
end entity;

architecture tb of tb_mem_wb_reg is
  constant CLK_PERIOD : time := 10 ns;

  signal clk        : std_logic                     := '0';
  signal clr        : std_logic                     := '0';
  signal ex2_res_in : std_logic_vector(31 downto 0) := (others => '0');
  signal rd_in      : std_logic_vector(2 downto 0)  := (others => '0');
  signal valid_in   : std_logic                     := '0';
  signal wb_ctrl_in : std_logic_vector(4 downto 0)  := (others => '0');

  signal mwb_res     : std_logic_vector(31 downto 0);
  signal mwb_rd      : std_logic_vector(2 downto 0);
  signal mwb_valid   : std_logic;
  signal mwb_wb_ctrl : std_logic_vector(4 downto 0);
  signal done        : boolean := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.mem_wb_reg
    port map (
      clk         => clk,
      clr         => clr,
      ex2_res_in  => ex2_res_in,
      rd_in       => rd_in,
      valid_in    => valid_in,
      wb_ctrl_in  => wb_ctrl_in,
      mwb_res     => mwb_res,
      mwb_rd      => mwb_rd,
      mwb_valid   => mwb_valid,
      mwb_wb_ctrl => mwb_wb_ctrl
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
    -- T01: Normal latch of all 4 fields (41 bits)
    wait until falling_edge(clk);
    clr <= '0';
    ex2_res_in <= x"DEADBEEF";
    rd_in <= "100";
    valid_in <= '1';
    wb_ctrl_in <= "10110";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(mwb_res = x"DEADBEEF" and mwb_rd = "100" and mwb_valid = '1' and mwb_wb_ctrl = "10110",
          "T01 normal latch failed");

    -- T02: clr='1' zeroes all outputs
    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(mwb_res = x"00000000" and mwb_rd = "000" and mwb_valid = '0' and mwb_wb_ctrl = "00000",
          "T02 clr='1' did not zero all outputs");

    if errors = 0 then
      report "TB_RESULT mem_wb_reg PASS" severity note;
    else
      report "TB_RESULT mem_wb_reg FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
