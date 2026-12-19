library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ex1_ex2_reg is
  generic (
    DATAPATH_RESET : boolean := true
  );
  port (
    clk           : in  std_logic;
    clr           : in  std_logic;
    flush         : in  std_logic;
    ex1_res_in    : in  std_logic_vector(31 downto 0);
    b_fwd_in      : in  std_logic_vector(31 downto 0);
    imm32_in      : in  std_logic_vector(31 downto 0);
    pc_ret_in     : in  std_logic_vector(31 downto 0);
    z_in          : in  std_logic;
    n_in          : in  std_logic;
    c_in          : in  std_logic;
    rd_in         : in  std_logic_vector(2 downto 0);
    int_idx_in    : in  std_logic;
    valid_in      : in  std_logic;
    ex2_ctrl_in   : in  std_logic_vector(15 downto 0);
    m_ctrl_in        : in  std_logic_vector(3 downto 0);
    wb_ctrl_in       : in  std_logic_vector(4 downto 0);
    pred_taken_in    : in  std_logic := '0';
    pred_target_in   : in  std_logic_vector(11 downto 0) := (others => '0');
    e1e2_res         : out std_logic_vector(31 downto 0);
    e1e2_b_fwd    : out std_logic_vector(31 downto 0);
    e1e2_imm32    : out std_logic_vector(31 downto 0);
    e1e2_pc_ret   : out std_logic_vector(31 downto 0);
    e1e2_z        : out std_logic;
    e1e2_n        : out std_logic;
    e1e2_c        : out std_logic;
    e1e2_rd       : out std_logic_vector(2 downto 0);
    e1e2_int_idx  : out std_logic;
    e1e2_valid    : out std_logic;
    e1e2_ex2_ctrl : out std_logic_vector(15 downto 0);
    e1e2_m_ctrl      : out std_logic_vector(3 downto 0);
    e1e2_wb_ctrl     : out std_logic_vector(4 downto 0);
    e1e2_pred_taken  : out std_logic;
    e1e2_pred_target : out std_logic_vector(11 downto 0)
  );
end entity;

architecture rtl of ex1_ex2_reg is
  signal res_r      : std_logic_vector(31 downto 0) := (others => '0');
  signal b_fwd_r    : std_logic_vector(31 downto 0) := (others => '0');
  signal imm32_r    : std_logic_vector(31 downto 0) := (others => '0');
  signal pc_ret_r   : std_logic_vector(31 downto 0) := (others => '0');
  signal z_r        : std_logic                     := '0';
  signal n_r        : std_logic                     := '0';
  signal c_r        : std_logic                     := '0';
  signal rd_r       : std_logic_vector(2 downto 0)  := (others => '0');
  signal int_idx_r  : std_logic                     := '0';
  signal valid_r    : std_logic                     := '0';
  signal ex2_ctrl_r : std_logic_vector(15 downto 0) := (others => '0');
  signal m_ctrl_r      : std_logic_vector(3 downto 0)  := (others => '0');
  signal wb_ctrl_r     : std_logic_vector(4 downto 0)  := (others => '0');
  signal pred_taken_r  : std_logic                     := '0';
  signal pred_target_r : std_logic_vector(11 downto 0) := (others => '0');
begin
  p_reg: process (clk)
  begin
    if rising_edge(clk) then
      if DATAPATH_RESET then
        if clr = '1' or flush = '1' then
          res_r      <= (others => '0');
          b_fwd_r    <= (others => '0');
          imm32_r    <= (others => '0');
          pc_ret_r   <= (others => '0');
          z_r        <= '0';
          n_r        <= '0';
          c_r        <= '0';
          rd_r       <= (others => '0');
          int_idx_r  <= '0';
          valid_r    <= '0';
          ex2_ctrl_r <= (others => '0');
          m_ctrl_r      <= (others => '0');
          wb_ctrl_r     <= (others => '0');
          pred_taken_r  <= '0';
          pred_target_r <= (others => '0');
        else
          res_r         <= ex1_res_in;
          b_fwd_r       <= b_fwd_in;
          imm32_r       <= imm32_in;
          pc_ret_r      <= pc_ret_in;
          z_r           <= z_in;
          n_r           <= n_in;
          c_r           <= c_in;
          rd_r          <= rd_in;
          int_idx_r     <= int_idx_in;
          valid_r       <= valid_in;
          ex2_ctrl_r    <= ex2_ctrl_in;
          m_ctrl_r      <= m_ctrl_in;
          wb_ctrl_r     <= wb_ctrl_in;
          pred_taken_r  <= pred_taken_in;
          pred_target_r <= pred_target_in;
        end if;
      else
        if clr = '1' or flush = '1' then
          valid_r <= '0';
        else
          valid_r <= valid_in;
        end if;
        res_r         <= ex1_res_in;
        b_fwd_r       <= b_fwd_in;
        imm32_r       <= imm32_in;
        pc_ret_r      <= pc_ret_in;
        z_r           <= z_in;
        n_r           <= n_in;
        c_r           <= c_in;
        rd_r          <= rd_in;
        int_idx_r     <= int_idx_in;
        ex2_ctrl_r    <= ex2_ctrl_in;
        m_ctrl_r      <= m_ctrl_in;
        wb_ctrl_r     <= wb_ctrl_in;
        pred_taken_r  <= pred_taken_in;
        pred_target_r <= pred_target_in;
      end if;
    end if;
  end process;

  e1e2_res      <= res_r;
  e1e2_b_fwd    <= b_fwd_r;
  e1e2_imm32    <= imm32_r;
  e1e2_pc_ret   <= pc_ret_r;
  e1e2_z        <= z_r;
  e1e2_n        <= n_r;
  e1e2_c        <= c_r;
  e1e2_rd       <= rd_r;
  e1e2_int_idx  <= int_idx_r;
  e1e2_valid    <= valid_r;
  e1e2_ex2_ctrl <= ex2_ctrl_r;
  e1e2_m_ctrl      <= m_ctrl_r;
  e1e2_wb_ctrl     <= wb_ctrl_r;
  e1e2_pred_taken  <= pred_taken_r;
  e1e2_pred_target <= pred_target_r;
end architecture;
