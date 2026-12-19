library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_id_ex1_reg is
end entity;

architecture tb of tb_id_ex1_reg is
  constant CLK_PERIOD : time := 10 ns;

  signal clk         : std_logic                     := '0';
  signal clr         : std_logic                     := '0';
  signal flush       : std_logic                     := '0';
  signal a_in        : std_logic_vector(31 downto 0) := (others => '0');
  signal b_in        : std_logic_vector(31 downto 0) := (others => '0');
  signal imm32_in    : std_logic_vector(31 downto 0) := (others => '0');
  signal pc_ret_in   : std_logic_vector(31 downto 0) := (others => '0');
  signal rsrc1_in    : std_logic_vector(2 downto 0)  := (others => '0');
  signal rsrc2_in    : std_logic_vector(2 downto 0)  := (others => '0');
  signal rd_in       : std_logic_vector(2 downto 0)  := (others => '0');
  signal uses_rs1_in : std_logic                     := '0';
  signal uses_rs2_in : std_logic                     := '0';
  signal int_idx_in  : std_logic                     := '0';
  signal valid_in    : std_logic                     := '0';
  signal ex1_ctrl_in : std_logic_vector(6 downto 0)  := (others => '0');
  signal ex2_ctrl_in : std_logic_vector(15 downto 0) := (others => '0');
  signal m_ctrl_in      : std_logic_vector(3 downto 0)  := (others => '0');
  signal wb_ctrl_in     : std_logic_vector(4 downto 0)  := (others => '0');
  signal pred_taken_in  : std_logic                     := '0';
  signal pred_target_in : std_logic_vector(11 downto 0) := (others => '0');

  signal idex_a           : std_logic_vector(31 downto 0);
  signal idex_b        : std_logic_vector(31 downto 0);
  signal idex_imm32    : std_logic_vector(31 downto 0);
  signal idex_pc_ret   : std_logic_vector(31 downto 0);
  signal idex_rsrc1    : std_logic_vector(2 downto 0);
  signal idex_rsrc2    : std_logic_vector(2 downto 0);
  signal idex_rd       : std_logic_vector(2 downto 0);
  signal idex_uses_rs1 : std_logic;
  signal idex_uses_rs2 : std_logic;
  signal idex_int_idx  : std_logic;
  signal idex_valid    : std_logic;
  signal idex_ex1_ctrl : std_logic_vector(6 downto 0);
  signal idex_ex2_ctrl : std_logic_vector(15 downto 0);
  signal idex_m_ctrl      : std_logic_vector(3 downto 0);
  signal idex_wb_ctrl     : std_logic_vector(4 downto 0);
  signal idex_pred_taken  : std_logic;
  signal idex_pred_target : std_logic_vector(11 downto 0);
  signal done             : boolean := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.id_ex1_reg
    port map (
      clk           => clk,
      clr           => clr,
      flush         => flush,
      a_in          => a_in,
      b_in          => b_in,
      imm32_in      => imm32_in,
      pc_ret_in     => pc_ret_in,
      rsrc1_in      => rsrc1_in,
      rsrc2_in      => rsrc2_in,
      rd_in         => rd_in,
      uses_rs1_in   => uses_rs1_in,
      uses_rs2_in   => uses_rs2_in,
      int_idx_in    => int_idx_in,
      valid_in      => valid_in,
      ex1_ctrl_in   => ex1_ctrl_in,
      ex2_ctrl_in   => ex2_ctrl_in,
      m_ctrl_in        => m_ctrl_in,
      wb_ctrl_in       => wb_ctrl_in,
      pred_taken_in    => pred_taken_in,
      pred_target_in   => pred_target_in,
      idex_a           => idex_a,
      idex_b        => idex_b,
      idex_imm32    => idex_imm32,
      idex_pc_ret   => idex_pc_ret,
      idex_rsrc1    => idex_rsrc1,
      idex_rsrc2    => idex_rsrc2,
      idex_rd       => idex_rd,
      idex_uses_rs1 => idex_uses_rs1,
      idex_uses_rs2 => idex_uses_rs2,
      idex_int_idx  => idex_int_idx,
      idex_valid    => idex_valid,
      idex_ex1_ctrl => idex_ex1_ctrl,
      idex_ex2_ctrl => idex_ex2_ctrl,
      idex_m_ctrl      => idex_m_ctrl,
      idex_wb_ctrl     => idex_wb_ctrl,
      idex_pred_taken  => idex_pred_taken,
      idex_pred_target => idex_pred_target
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
    -- T01: Normal latch of all 15 distinct non-zero fields (173 bits total)
    wait until falling_edge(clk);
    clr <= '0';
    flush <= '0';
    a_in <= x"11111111";
    b_in <= x"22222222";
    imm32_in <= x"33333333";
    pc_ret_in <= x"44444444";
    rsrc1_in <= "001";
    rsrc2_in <= "010";
    rd_in <= "011";
    uses_rs1_in <= '1';
    uses_rs2_in <= '1';
    int_idx_in <= '1';
    valid_in <= '1';
    ex1_ctrl_in <= "1010101";
    ex2_ctrl_in <= x"A55A";
    m_ctrl_in <= "1001";
    wb_ctrl_in <= "10110";
    pred_taken_in <= '1';
    pred_target_in <= x"2B4";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(idex_a = x"11111111" and idex_b = x"22222222" and idex_imm32 = x"33333333" and idex_pc_ret = x"44444444" and idex_rsrc1 = "001" and idex_rsrc2 = "010" and idex_rd = "011" and idex_uses_rs1 = '1' and idex_uses_rs2 = '1' and idex_int_idx = '1' and idex_valid = '1' and idex_ex1_ctrl = "1010101" and idex_ex2_ctrl = x"A55A" and idex_m_ctrl = "1001" and idex_wb_ctrl = "10110" and idex_pred_taken = '1' and idex_pred_target = x"2B4",
          "T01 normal latch failed");

    -- T02: flush='1' zeroes all outputs next edge
    wait until falling_edge(clk);
    flush <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(idex_a = x"00000000" and idex_b = x"00000000" and idex_imm32 = x"00000000" and idex_pc_ret = x"00000000" and idex_rsrc1 = "000" and idex_rsrc2 = "000" and idex_rd = "000" and idex_uses_rs1 = '0' and idex_uses_rs2 = '0' and idex_int_idx = '0' and idex_valid = '0' and idex_ex1_ctrl = "0000000" and idex_ex2_ctrl = x"0000" and idex_m_ctrl = "0000" and idex_wb_ctrl = "00000" and idex_pred_taken = '0' and idex_pred_target = x"000",
          "T02 flush='1' did not zero all outputs");

    -- T03: Latch non-zero again, then clr='1' zeroes all outputs next edge
    wait until falling_edge(clk);
    flush <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(idex_valid = '1', "T03 setup latch failed");

    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(idex_a = x"00000000" and idex_valid = '0' and idex_ex2_ctrl = x"0000",
          "T03 clr='1' did not zero all outputs");

    -- T04: Back-to-back updates after flush/clr
    wait until falling_edge(clk);
    clr <= '0';
    a_in <= x"AAAAAAAA";
    rd_in <= "111";
    valid_in <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(idex_a = x"AAAAAAAA" and idex_rd = "111" and idex_valid = '1',
          "T04 back-to-back update failed");

    if errors = 0 then
      report "TB_RESULT id_ex1_reg PASS" severity note;
    else
      report "TB_RESULT id_ex1_reg FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
