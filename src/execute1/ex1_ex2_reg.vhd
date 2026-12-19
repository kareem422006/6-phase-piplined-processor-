library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ex1_ex2_reg is
  generic (
    KEEP_M_OP : boolean := true
  );
  port (
    clk                 : in  std_logic;
    clr                 : in  std_logic;
    flush               : in  std_logic;
    ex1_res_in          : in  std_logic_vector(31 downto 0);
    addr_imm_in         : in  std_logic_vector(11 downto 0);
    pc_ret_in           : in  std_logic_vector(11 downto 0);
    z_in                : in  std_logic;
    n_in                : in  std_logic;
    c_in                : in  std_logic;
    rd_in               : in  std_logic_vector(2 downto 0);
    valid_in            : in  std_logic;
    ex2_op_in           : in  std_logic_vector(3 downto 0);
    m_op_in             : in  std_logic_vector(1 downto 0);
    wb_op_in            : in  std_logic_vector(2 downto 0);
    pred_taken_in       : in  std_logic := '0';
    pred_tgt_match_in   : in  std_logic := '1';
    e1e2_res            : out std_logic_vector(31 downto 0);
    e1e2_addr_imm       : out std_logic_vector(11 downto 0);
    e1e2_pc_ret         : out std_logic_vector(11 downto 0);
    e1e2_z              : out std_logic;
    e1e2_n              : out std_logic;
    e1e2_c              : out std_logic;
    e1e2_rd             : out std_logic_vector(2 downto 0);
    e1e2_valid          : out std_logic;
    e1e2_ex2_op         : out std_logic_vector(3 downto 0);
    e1e2_m_op           : out std_logic_vector(1 downto 0);
    e1e2_wb_op          : out std_logic_vector(2 downto 0);
    e1e2_pred_taken     : out std_logic;
    e1e2_pred_tgt_match : out std_logic
  );
end entity;

architecture rtl of ex1_ex2_reg is
  signal res_r            : std_logic_vector(31 downto 0) := (others => '0');
  signal addr_imm_r       : std_logic_vector(11 downto 0) := (others => '0');
  signal pc_ret_r         : std_logic_vector(11 downto 0) := (others => '0');
  signal z_r              : std_logic                     := '0';
  signal n_r              : std_logic                     := '0';
  signal c_r              : std_logic                     := '0';
  signal rd_r             : std_logic_vector(2 downto 0)  := (others => '0');
  signal valid_r          : std_logic                     := '0';
  signal ex2_op_r         : std_logic_vector(3 downto 0)  := (others => '0');
  signal wb_op_r          : std_logic_vector(2 downto 0)  := (others => '0');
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

      res_r            <= ex1_res_in;
      addr_imm_r       <= addr_imm_in;
      pc_ret_r         <= pc_ret_in;
      z_r              <= z_in;
      n_r              <= n_in;
      c_r              <= c_in;
      rd_r             <= rd_in;
      ex2_op_r         <= ex2_op_in;
      wb_op_r          <= wb_op_in;
      pred_taken_r     <= pred_taken_in;
      pred_tgt_match_r <= pred_tgt_match_in;
    end if;
  end process;

  g_mop: if KEEP_M_OP generate
    signal m_op_r : std_logic_vector(1 downto 0) := (others => '0');
  begin
    p_mop: process (clk)
    begin
      if rising_edge(clk) then
        m_op_r <= m_op_in;
      end if;
    end process;
    e1e2_m_op <= m_op_r;
  end generate;

  g_nomop: if not KEEP_M_OP generate
    e1e2_m_op <= (others => '0');
  end generate;

  e1e2_res            <= res_r;
  e1e2_addr_imm       <= addr_imm_r;
  e1e2_pc_ret         <= pc_ret_r;
  e1e2_z              <= z_r;
  e1e2_n              <= n_r;
  e1e2_c              <= c_r;
  e1e2_rd             <= rd_r;
  e1e2_valid          <= valid_r;
  e1e2_ex2_op         <= ex2_op_r;
  e1e2_wb_op          <= wb_op_r;
  e1e2_pred_taken     <= pred_taken_r;
  e1e2_pred_tgt_match <= pred_tgt_match_r;
end architecture;
