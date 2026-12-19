library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_id_ex1_reg is
end entity;

architecture tb of tb_id_ex1_reg is
  constant CLK_PERIOD : time := 10 ns;

  signal clk                 : std_logic                     := '0';
  signal clr                 : std_logic                     := '0';
  signal flush               : std_logic                     := '0';
  signal imm16_in            : std_logic_vector(15 downto 0) := (others => '0');
  signal ext_op_in           : std_logic                     := '0';
  signal pc_ret_in           : std_logic_vector(11 downto 0) := (others => '0');
  signal fwd_a_in            : std_logic_vector(1 downto 0)  := (others => '0');
  signal fwd_b_in            : std_logic_vector(1 downto 0)  := (others => '0');
  signal rd_in               : std_logic_vector(2 downto 0)  := (others => '0');
  signal valid_in            : std_logic                     := '0';
  signal ex1_op_in           : std_logic_vector(3 downto 0)  := (others => '0');
  signal ex2_op_in           : std_logic_vector(3 downto 0)  := (others => '0');
  signal m_op_in             : std_logic_vector(1 downto 0)  := (others => '0');
  signal wb_op_in            : std_logic_vector(2 downto 0)  := (others => '0');
  signal pred_taken_in       : std_logic                     := '0';
  signal pred_tgt_match_in   : std_logic                     := '1';

  signal idex_imm16          : std_logic_vector(15 downto 0);
  signal idex_ext_op         : std_logic;
  signal idex_pc_ret         : std_logic_vector(11 downto 0);
  signal idex_fwd_a          : std_logic_vector(1 downto 0);
  signal idex_fwd_b          : std_logic_vector(1 downto 0);
  signal idex_rd             : std_logic_vector(2 downto 0);
  signal idex_valid          : std_logic;
  signal idex_ex1_op         : std_logic_vector(3 downto 0);
  signal idex_ex2_op         : std_logic_vector(3 downto 0);
  signal idex_m_op           : std_logic_vector(1 downto 0);
  signal idex_wb_op          : std_logic_vector(2 downto 0);
  signal idex_pred_taken     : std_logic;
  signal idex_pred_tgt_match : std_logic;
  signal done                : boolean := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.id_ex1_reg
    port map (
      clk                 => clk,
      clr                 => clr,
      flush               => flush,
      imm16_in            => imm16_in,
      ext_op_in           => ext_op_in,
      pc_ret_in           => pc_ret_in,
      fwd_a_in            => fwd_a_in,
      fwd_b_in            => fwd_b_in,
      rd_in               => rd_in,
      valid_in            => valid_in,
      ex1_op_in           => ex1_op_in,
      ex2_op_in           => ex2_op_in,
      m_op_in             => m_op_in,
      wb_op_in            => wb_op_in,
      pred_taken_in       => pred_taken_in,
      pred_tgt_match_in   => pred_tgt_match_in,
      idex_imm16          => idex_imm16,
      idex_ext_op         => idex_ext_op,
      idex_pc_ret         => idex_pc_ret,
      idex_fwd_a          => idex_fwd_a,
      idex_fwd_b          => idex_fwd_b,
      idex_rd             => idex_rd,
      idex_valid          => idex_valid,
      idex_ex1_op         => idex_ex1_op,
      idex_ex2_op         => idex_ex2_op,
      idex_m_op           => idex_m_op,
      idex_wb_op          => idex_wb_op,
      idex_pred_taken     => idex_pred_taken,
      idex_pred_tgt_match => idex_pred_tgt_match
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
    -- T01: Normal latch of all 13 distinct non-zero fields (52 bits total)
    wait until falling_edge(clk);
    clr <= '0';
    flush <= '0';
    imm16_in <= x"3A5F";
    ext_op_in <= '1';
    pc_ret_in <= x"4B2";
    fwd_a_in <= "01";
    fwd_b_in <= "10";
    rd_in <= "011";
    valid_in <= '1';
    ex1_op_in <= "1010";
    ex2_op_in <= "1101";
    m_op_in <= "10";
    wb_op_in <= "101";
    pred_taken_in <= '1';
    pred_tgt_match_in <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(idex_imm16 = x"3A5F" and idex_ext_op = '1' and idex_pc_ret = x"4B2" and
          idex_fwd_a = "01" and idex_fwd_b = "10" and idex_rd = "011" and
          idex_valid = '1' and idex_ex1_op = "1010" and idex_ex2_op = "1101" and
          idex_m_op = "10" and idex_wb_op = "101" and
          idex_pred_taken = '1' and idex_pred_tgt_match = '1',
          "T01 normal latch failed");

    -- T02: flush='1' clears valid_r (valid-gated datapath payloads hold/update without reset)
    wait until falling_edge(clk);
    flush <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(idex_valid = '0', "T02 flush='1' did not clear idex_valid");

    -- T03: Latch valid='1' again, then clr='1' clears valid_r
    wait until falling_edge(clk);
    flush <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(idex_valid = '1', "T03 setup latch failed");

    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(idex_valid = '0', "T03 clr='1' did not clear idex_valid");

    -- T04: Back-to-back updates after flush/clr
    wait until falling_edge(clk);
    clr <= '0';
    imm16_in <= x"AAAA";
    rd_in <= "111";
    valid_in <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(idex_imm16 = x"AAAA" and idex_rd = "111" and idex_valid = '1',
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
