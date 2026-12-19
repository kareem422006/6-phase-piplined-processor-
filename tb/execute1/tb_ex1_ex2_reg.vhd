library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_ex1_ex2_reg is
end entity;

architecture tb of tb_ex1_ex2_reg is
  constant CLK_PERIOD : time := 10 ns;

  signal clk                 : std_logic                     := '0';
  signal clr                 : std_logic                     := '0';
  signal flush               : std_logic                     := '0';
  signal ex1_res_in          : std_logic_vector(31 downto 0) := (others => '0');
  signal addr_imm_in         : std_logic_vector(11 downto 0) := (others => '0');
  signal pc_ret_in           : std_logic_vector(11 downto 0) := (others => '0');
  signal z_in                : std_logic                     := '0';
  signal n_in                : std_logic                     := '0';
  signal c_in                : std_logic                     := '0';
  signal rd_in               : std_logic_vector(2 downto 0)  := (others => '0');
  signal valid_in            : std_logic                     := '0';
  signal ex2_op_in           : std_logic_vector(3 downto 0)  := (others => '0');
  signal m_op_in             : std_logic_vector(1 downto 0)  := (others => '0');
  signal wb_op_in            : std_logic_vector(2 downto 0)  := (others => '0');
  signal pred_taken_in       : std_logic                     := '0';
  signal pred_tgt_match_in   : std_logic                     := '1';

  signal e1e2_res            : std_logic_vector(31 downto 0);
  signal e1e2_addr_imm       : std_logic_vector(11 downto 0);
  signal e1e2_pc_ret         : std_logic_vector(11 downto 0);
  signal e1e2_z              : std_logic;
  signal e1e2_n              : std_logic;
  signal e1e2_c              : std_logic;
  signal e1e2_rd             : std_logic_vector(2 downto 0);
  signal e1e2_valid          : std_logic;
  signal e1e2_ex2_op         : std_logic_vector(3 downto 0);
  signal e1e2_m_op           : std_logic_vector(1 downto 0);
  signal e1e2_wb_op          : std_logic_vector(2 downto 0);
  signal e1e2_pred_taken     : std_logic;
  signal e1e2_pred_tgt_match : std_logic;
  signal done                : boolean := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.ex1_ex2_reg
    port map (
      clk                 => clk,
      clr                 => clr,
      flush               => flush,
      ex1_res_in          => ex1_res_in,
      addr_imm_in         => addr_imm_in,
      pc_ret_in           => pc_ret_in,
      z_in                => z_in,
      n_in                => n_in,
      c_in                => c_in,
      rd_in               => rd_in,
      valid_in            => valid_in,
      ex2_op_in           => ex2_op_in,
      m_op_in             => m_op_in,
      wb_op_in            => wb_op_in,
      pred_taken_in       => pred_taken_in,
      pred_tgt_match_in   => pred_tgt_match_in,
      e1e2_res            => e1e2_res,
      e1e2_addr_imm       => e1e2_addr_imm,
      e1e2_pc_ret         => e1e2_pc_ret,
      e1e2_z              => e1e2_z,
      e1e2_n              => e1e2_n,
      e1e2_c              => e1e2_c,
      e1e2_rd             => e1e2_rd,
      e1e2_valid          => e1e2_valid,
      e1e2_ex2_op         => e1e2_ex2_op,
      e1e2_m_op           => e1e2_m_op,
      e1e2_wb_op          => e1e2_wb_op,
      e1e2_pred_taken     => e1e2_pred_taken,
      e1e2_pred_tgt_match => e1e2_pred_tgt_match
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
    -- T01: Normal latch of all 13 fields (74 bits)
    wait until falling_edge(clk);
    clr <= '0';
    flush <= '0';
    ex1_res_in <= x"12345678";
    addr_imm_in <= x"234";
    pc_ret_in <= x"055";
    z_in <= '1';
    n_in <= '1';
    c_in <= '1';
    rd_in <= "101";
    valid_in <= '1';
    ex2_op_in <= "1101";
    m_op_in <= "10";
    wb_op_in <= "101";
    pred_taken_in <= '1';
    pred_tgt_match_in <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(e1e2_res = x"12345678" and e1e2_addr_imm = x"234" and e1e2_pc_ret = x"055" and
          e1e2_z = '1' and e1e2_n = '1' and e1e2_c = '1' and
          e1e2_rd = "101" and e1e2_valid = '1' and
          e1e2_ex2_op = "1101" and e1e2_m_op = "10" and e1e2_wb_op = "101" and
          e1e2_pred_taken = '1' and e1e2_pred_tgt_match = '1',
          "T01 normal latch failed");

    -- T02: flush='1' clears valid_r (valid-gated datapath payloads do not reset)
    wait until falling_edge(clk);
    flush <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(e1e2_valid = '0', "T02 flush='1' did not clear e1e2_valid");

    -- T03: Latch valid='1', then clr='1' clears valid_r
    wait until falling_edge(clk);
    flush <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(e1e2_valid = '1', "T03 setup latch failed");

    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(e1e2_valid = '0', "T03 clr='1' did not clear e1e2_valid");

    if errors = 0 then
      report "TB_RESULT ex1_ex2_reg PASS" severity note;
    else
      report "TB_RESULT ex1_ex2_reg FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
