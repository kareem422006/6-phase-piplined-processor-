library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity id_ex1_reg is
  generic (
    KEEP_CTRL : boolean := true
  );
  port (
    clk                 : in  std_logic;
    clr                 : in  std_logic;
    flush               : in  std_logic;
    imm16_in            : in  std_logic_vector(15 downto 0);
    ext_op_in           : in  std_logic;
    pc_ret_in           : in  std_logic_vector(11 downto 0);
    fwd_a_in            : in  std_logic_vector(1 downto 0);
    fwd_b_in            : in  std_logic_vector(1 downto 0);
    rd_in               : in  std_logic_vector(2 downto 0);
    valid_in            : in  std_logic;
    ex1_op_in           : in  std_logic_vector(3 downto 0);
    ex2_op_in           : in  std_logic_vector(3 downto 0);
    m_op_in             : in  std_logic_vector(1 downto 0);
    wb_op_in            : in  std_logic_vector(2 downto 0);
    pred_taken_in       : in  std_logic := '0';
    pred_tgt_match_in   : in  std_logic := '1';
    idex_imm16          : out std_logic_vector(15 downto 0);
    idex_ext_op         : out std_logic;
    idex_pc_ret         : out std_logic_vector(11 downto 0);
    idex_fwd_a          : out std_logic_vector(1 downto 0);
    idex_fwd_b          : out std_logic_vector(1 downto 0);
    idex_rd             : out std_logic_vector(2 downto 0);
    idex_valid          : out std_logic;
    idex_ex1_op         : out std_logic_vector(3 downto 0);
    idex_ex2_op         : out std_logic_vector(3 downto 0);
    idex_m_op           : out std_logic_vector(1 downto 0);
    idex_wb_op          : out std_logic_vector(2 downto 0);
    idex_pred_taken     : out std_logic;
    idex_pred_tgt_match : out std_logic
  );
end entity;

architecture rtl of id_ex1_reg is
  signal imm16_r          : std_logic_vector(15 downto 0) := (others => '0');
  signal pc_ret_r         : std_logic_vector(11 downto 0) := (others => '0');
  signal fwd_a_r          : std_logic_vector(1 downto 0)  := (others => '0');
  signal fwd_b_r          : std_logic_vector(1 downto 0)  := (others => '0');
  signal rd_r             : std_logic_vector(2 downto 0)  := (others => '0');
  signal valid_r          : std_logic                     := '0';
  signal pred_taken_r     : std_logic                     := '0';
  signal pred_tgt_match_r : std_logic                     := '0';
begin
  p_reg: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' or flush = '1' then
        valid_r <= '0';
      else
        valid_r <= valid_in;
      end if;

      imm16_r          <= imm16_in;
      pc_ret_r         <= pc_ret_in;
      fwd_a_r          <= fwd_a_in;
      fwd_b_r          <= fwd_b_in;
      rd_r             <= rd_in;
      pred_taken_r     <= pred_taken_in;
      pred_tgt_match_r <= pred_tgt_match_in;
    end if;
  end process;

  g_ctrl: if KEEP_CTRL generate
    signal ext_op_r : std_logic                    := '0';
    signal ex1_op_r : std_logic_vector(3 downto 0) := (others => '0');
    signal ex2_op_r : std_logic_vector(3 downto 0) := (others => '0');
    signal m_op_r   : std_logic_vector(1 downto 0) := (others => '0');
    signal wb_op_r  : std_logic_vector(2 downto 0) := (others => '0');
  begin
    p_ctrl: process (clk)
    begin
      if rising_edge(clk) then
        ext_op_r <= ext_op_in;
        ex1_op_r <= ex1_op_in;
        ex2_op_r <= ex2_op_in;
        m_op_r   <= m_op_in;
        wb_op_r  <= wb_op_in;
      end if;
    end process;
    idex_ext_op <= ext_op_r;
    idex_ex1_op <= ex1_op_r;
    idex_ex2_op <= ex2_op_r;
    idex_m_op   <= m_op_r;
    idex_wb_op  <= wb_op_r;
  end generate;

  g_noctrl: if not KEEP_CTRL generate
    idex_ext_op <= '0';
    idex_ex1_op <= (others => '0');
    idex_ex2_op <= (others => '0');
    idex_m_op   <= (others => '0');
    idex_wb_op  <= (others => '0');
  end generate;

  idex_imm16          <= imm16_r;
  idex_pc_ret         <= pc_ret_r;
  idex_fwd_a          <= fwd_a_r;
  idex_fwd_b          <= fwd_b_r;
  idex_rd             <= rd_r;
  idex_valid          <= valid_r;
  idex_pred_taken     <= pred_taken_r;
  idex_pred_tgt_match <= pred_tgt_match_r;
end architecture;
