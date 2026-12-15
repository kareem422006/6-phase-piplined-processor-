library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_wb_stage is
end entity;

architecture tb of tb_wb_stage is
  constant CLK_PERIOD : time := 10 ns;

  signal clk         : std_logic                     := '0';
  signal clr         : std_logic                     := '0';
  signal mwb_res     : std_logic_vector(31 downto 0) := (others => '0');
  signal ram_q       : std_logic_vector(31 downto 0) := (others => '0');
  signal mwb_valid   : std_logic                     := '0';
  signal mwb_wb_ctrl : std_logic_vector(4 downto 0)  := (others => '0');
  signal wb_data     : std_logic_vector(31 downto 0);
  signal rf_we       : std_logic;
  signal ret_wb_load : std_logic;
  signal rti_en_eff  : std_logic;
  signal out_port    : std_logic_vector(31 downto 0);
  signal done        : boolean                       := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.wb_stage
    port map (
      clk         => clk,
      clr         => clr,
      mwb_res     => mwb_res,
      ram_q       => ram_q,
      mwb_valid   => mwb_valid,
      mwb_wb_ctrl => mwb_wb_ctrl,
      wb_data     => wb_data,
      rf_we       => rf_we,
      ret_wb_load => ret_wb_load,
      rti_en_eff  => rti_en_eff,
      out_port    => out_port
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
    -- T01: clr zeroes out_port
    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(out_port = x"00000000", "T01 clr failed");

    -- T02: mem2reg='0' selects mwb_res; '1' selects ram_q
    wait until falling_edge(clk);
    clr <= '0';
    mwb_res <= x"11112222";
    ram_q <= x"33334444";
    mwb_wb_ctrl <= "00000";
    wait for 1 ns;
    check(wb_data = x"11112222", "T02 mem2reg=0 failed");

    mwb_wb_ctrl <= "01000"; -- W_M2R=1
    wait for 1 ns;
    check(wb_data = x"33334444", "T02 mem2reg=1 failed");

    -- T03: mwb_valid='0' forces rf_we=0, ret_wb_load=0, rti_en_eff=0, holds out_port
    mwb_valid <= '0';
    mwb_wb_ctrl <= "11111";
    wait for 1 ns;
    check(rf_we = '0' and ret_wb_load = '0' and rti_en_eff = '0', "T03 valid=0 enables not 0");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(out_port = x"00000000", "T03 valid=0 modified out_port");

    -- T04: out_en='1', valid='1' latches wb_data into out_port on rising edge
    wait until falling_edge(clk);
    mwb_valid <= '1';
    mwb_wb_ctrl <= "00100"; -- W_OUT=1
    wait until rising_edge(clk);
    wait for 1 ns;
    check(out_port = x"11112222", "T04 out_port latch failed");

    -- T05: RET asserts ret_wb_load=1, rti_en_eff=0; RTI asserts both 1
    wait until falling_edge(clk);
    mwb_wb_ctrl <= "00010"; -- W_RET=1
    wait for 1 ns;
    check(ret_wb_load = '1' and rti_en_eff = '0', "T05 RET failed");

    mwb_wb_ctrl <= "00001"; -- W_RTI=1
    wait for 1 ns;
    check(ret_wb_load = '1' and rti_en_eff = '1', "T05 RTI failed");

    if errors = 0 then
      report "TB_RESULT wb_stage PASS" severity note;
    else
      report "TB_RESULT wb_stage FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
