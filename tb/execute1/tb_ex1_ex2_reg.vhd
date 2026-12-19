library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_ex1_ex2_reg is
end entity;

architecture tb of tb_ex1_ex2_reg is
  constant CLK_PERIOD : time := 10 ns;

  signal clk         : std_logic                     := '0';
  signal clr         : std_logic                     := '0';
  signal flush       : std_logic                     := '0';
  signal ex1_res_in  : std_logic_vector(31 downto 0) := (others => '0');
  signal b_fwd_in    : std_logic_vector(31 downto 0) := (others => '0');
  signal imm32_in    : std_logic_vector(31 downto 0) := (others => '0');
  signal pc_ret_in   : std_logic_vector(31 downto 0) := (others => '0');
  signal z_in        : std_logic                     := '0';
  signal n_in        : std_logic                     := '0';
  signal c_in        : std_logic                     := '0';
  signal rd_in       : std_logic_vector(2 downto 0)  := (others => '0');
  signal int_idx_in  : std_logic                     := '0';
  signal valid_in    : std_logic                     := '0';
  signal ex2_ctrl_in : std_logic_vector(15 downto 0) := (others => '0');
  signal m_ctrl_in      : std_logic_vector(3 downto 0)  := (others => '0');
  signal wb_ctrl_in     : std_logic_vector(4 downto 0)  := (others => '0');
  signal pred_taken_in  : std_logic                     := '0';
  signal pred_target_in : std_logic_vector(11 downto 0) := (others => '0');

  signal e1e2_res         : std_logic_vector(31 downto 0);
  signal e1e2_b_fwd    : std_logic_vector(31 downto 0);
  signal e1e2_imm32    : std_logic_vector(31 downto 0);
  signal e1e2_pc_ret   : std_logic_vector(31 downto 0);
  signal e1e2_z        : std_logic;
  signal e1e2_n        : std_logic;
  signal e1e2_c        : std_logic;
  signal e1e2_rd       : std_logic_vector(2 downto 0);
  signal e1e2_int_idx  : std_logic;
  signal e1e2_valid    : std_logic;
  signal e1e2_ex2_ctrl : std_logic_vector(15 downto 0);
  signal e1e2_m_ctrl      : std_logic_vector(3 downto 0);
  signal e1e2_wb_ctrl     : std_logic_vector(4 downto 0);
  signal e1e2_pred_taken  : std_logic;
  signal e1e2_pred_target : std_logic_vector(11 downto 0);
  signal done             : boolean := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.ex1_ex2_reg
    port map (
      clk           => clk,
      clr           => clr,
      flush         => flush,
      ex1_res_in    => ex1_res_in,
      b_fwd_in      => b_fwd_in,
      imm32_in      => imm32_in,
      pc_ret_in     => pc_ret_in,
      z_in          => z_in,
      n_in          => n_in,
      c_in          => c_in,
      rd_in         => rd_in,
      int_idx_in    => int_idx_in,
      valid_in      => valid_in,
      ex2_ctrl_in   => ex2_ctrl_in,
      m_ctrl_in        => m_ctrl_in,
      wb_ctrl_in       => wb_ctrl_in,
      pred_taken_in    => pred_taken_in,
      pred_target_in   => pred_target_in,
      e1e2_res         => e1e2_res,
      e1e2_b_fwd    => e1e2_b_fwd,
      e1e2_imm32    => e1e2_imm32,
      e1e2_pc_ret   => e1e2_pc_ret,
      e1e2_z        => e1e2_z,
      e1e2_n        => e1e2_n,
      e1e2_c        => e1e2_c,
      e1e2_rd       => e1e2_rd,
      e1e2_int_idx  => e1e2_int_idx,
      e1e2_valid    => e1e2_valid,
      e1e2_ex2_ctrl => e1e2_ex2_ctrl,
      e1e2_m_ctrl      => e1e2_m_ctrl,
      e1e2_wb_ctrl     => e1e2_wb_ctrl,
      e1e2_pred_taken  => e1e2_pred_taken,
      e1e2_pred_target => e1e2_pred_target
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
    -- T01: Normal latch of all 13 fields (161 bits)
    wait until falling_edge(clk);
    clr <= '0';
    flush <= '0';
    ex1_res_in <= x"12345678";
    b_fwd_in <= x"9ABCDEF0";
    imm32_in <= x"00001234";
    pc_ret_in <= x"00000055";
    z_in <= '1';
    n_in <= '1';
    c_in <= '1';
    rd_in <= "101";
    int_idx_in <= '1';
    valid_in <= '1';
    ex2_ctrl_in <= x"F00F";
    m_ctrl_in <= "1010";
    wb_ctrl_in <= "11001";
    pred_taken_in <= '1';
    pred_target_in <= x"3C5";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(e1e2_res = x"12345678" and e1e2_b_fwd = x"9ABCDEF0" and e1e2_imm32 = x"00001234" and e1e2_pc_ret = x"00000055" and e1e2_z = '1' and e1e2_n = '1' and e1e2_c = '1' and e1e2_rd = "101" and e1e2_int_idx = '1' and e1e2_valid = '1' and e1e2_ex2_ctrl = x"F00F" and e1e2_m_ctrl = "1010" and e1e2_wb_ctrl = "11001" and e1e2_pred_taken = '1' and e1e2_pred_target = x"3C5",
          "T01 normal latch failed");

    -- T02: flush='1' zeroes all outputs
    wait until falling_edge(clk);
    flush <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(e1e2_res = x"00000000" and e1e2_b_fwd = x"00000000" and e1e2_imm32 = x"00000000" and e1e2_pc_ret = x"00000000" and e1e2_z = '0' and e1e2_n = '0' and e1e2_c = '0' and e1e2_rd = "000" and e1e2_int_idx = '0' and e1e2_valid = '0' and e1e2_ex2_ctrl = x"0000" and e1e2_m_ctrl = "0000" and e1e2_wb_ctrl = "00000" and e1e2_pred_taken = '0' and e1e2_pred_target = x"000",
          "T02 flush='1' did not zero all outputs");

    -- T03: Latch non-zero, then clr='1' zeroes all outputs
    wait until falling_edge(clk);
    flush <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(e1e2_valid = '1', "T03 setup latch failed");

    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(e1e2_res = x"00000000" and e1e2_valid = '0' and e1e2_ex2_ctrl = x"0000",
          "T03 clr='1' did not zero all outputs");

    if errors = 0 then
      report "TB_RESULT ex1_ex2_reg PASS" severity note;
    else
      report "TB_RESULT ex1_ex2_reg FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
