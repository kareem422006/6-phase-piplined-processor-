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
  signal wb_op_in   : std_logic_vector(2 downto 0)  := (others => '0');

  signal mwb_res    : std_logic_vector(31 downto 0);
  signal mwb_rd     : std_logic_vector(2 downto 0);
  signal mwb_valid  : std_logic;
  signal mwb_wb_op  : std_logic_vector(2 downto 0);
  signal done       : boolean := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.mem_wb_reg
    port map (
      clk        => clk,
      clr        => clr,
      ex2_res_in => ex2_res_in,
      rd_in      => rd_in,
      valid_in   => valid_in,
      wb_op_in   => wb_op_in,
      mwb_res    => mwb_res,
      mwb_rd     => mwb_rd,
      mwb_valid  => mwb_valid,
      mwb_wb_op  => mwb_wb_op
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
    -- T01: Normal latch of all 4 fields (39 bits)
    wait until falling_edge(clk);
    clr <= '0';
    ex2_res_in <= x"DEADBEEF";
    rd_in <= "100";
    valid_in <= '1';
    wb_op_in <= "101";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(mwb_res = x"DEADBEEF" and mwb_rd = "100" and mwb_valid = '1' and mwb_wb_op = "101",
          "T01 normal latch failed");

    -- T02: clr='1' clears valid_r (valid-gated datapath payloads do not reset)
    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(mwb_valid = '0', "T02 clr='1' did not clear mwb_valid");

    if errors = 0 then
      report "TB_RESULT mem_wb_reg PASS" severity note;
    else
      report "TB_RESULT mem_wb_reg FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
