library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity id_ex1_reg is
  generic (
    DATAPATH_RESET : boolean := true
  );
  port (
    clk           : in  std_logic;
    clr           : in  std_logic;
    flush         : in  std_logic;
    a_in          : in  std_logic_vector(31 downto 0);
    b_in          : in  std_logic_vector(31 downto 0);
    imm32_in      : in  std_logic_vector(31 downto 0);
    pc_ret_in     : in  std_logic_vector(31 downto 0);
    rsrc1_in      : in  std_logic_vector(2 downto 0);
    rsrc2_in      : in  std_logic_vector(2 downto 0);
    rd_in         : in  std_logic_vector(2 downto 0);
    uses_rs1_in   : in  std_logic;
    uses_rs2_in   : in  std_logic;
    int_idx_in    : in  std_logic;
    valid_in      : in  std_logic;
    ex1_ctrl_in   : in  std_logic_vector(6 downto 0);
    ex2_ctrl_in   : in  std_logic_vector(15 downto 0);
    m_ctrl_in        : in  std_logic_vector(3 downto 0);
    wb_ctrl_in       : in  std_logic_vector(4 downto 0);
    pred_taken_in    : in  std_logic := '0';
    pred_target_in   : in  std_logic_vector(11 downto 0) := (others => '0');
    idex_a           : out std_logic_vector(31 downto 0);
    idex_b        : out std_logic_vector(31 downto 0);
    idex_imm32    : out std_logic_vector(31 downto 0);
    idex_pc_ret   : out std_logic_vector(31 downto 0);
    idex_rsrc1    : out std_logic_vector(2 downto 0);
    idex_rsrc2    : out std_logic_vector(2 downto 0);
    idex_rd       : out std_logic_vector(2 downto 0);
    idex_uses_rs1 : out std_logic;
    idex_uses_rs2 : out std_logic;
    idex_int_idx  : out std_logic;
    idex_valid    : out std_logic;
    idex_ex1_ctrl : out std_logic_vector(6 downto 0);
    idex_ex2_ctrl : out std_logic_vector(15 downto 0);
    idex_m_ctrl      : out std_logic_vector(3 downto 0);
    idex_wb_ctrl     : out std_logic_vector(4 downto 0);
    idex_pred_taken  : out std_logic;
    idex_pred_target : out std_logic_vector(11 downto 0)
  );
end entity;

architecture rtl of id_ex1_reg is
  signal a_r        : std_logic_vector(31 downto 0) := (others => '0');
  signal b_r        : std_logic_vector(31 downto 0) := (others => '0');
  signal imm32_r    : std_logic_vector(31 downto 0) := (others => '0');
  signal pc_ret_r   : std_logic_vector(31 downto 0) := (others => '0');
  signal rsrc1_r    : std_logic_vector(2 downto 0)  := (others => '0');
  signal rsrc2_r    : std_logic_vector(2 downto 0)  := (others => '0');
  signal rd_r       : std_logic_vector(2 downto 0)  := (others => '0');
  signal uses_rs1_r : std_logic                     := '0';
  signal uses_rs2_r : std_logic                     := '0';
  signal int_idx_r  : std_logic                     := '0';
  signal valid_r    : std_logic                     := '0';
  signal ex1_ctrl_r : std_logic_vector(6 downto 0)  := (others => '0');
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
          a_r        <= (others => '0');
          b_r        <= (others => '0');
          imm32_r    <= (others => '0');
          pc_ret_r   <= (others => '0');
          rsrc1_r    <= (others => '0');
          rsrc2_r    <= (others => '0');
          rd_r       <= (others => '0');
          uses_rs1_r <= '0';
          uses_rs2_r <= '0';
          int_idx_r  <= '0';
          valid_r    <= '0';
          ex1_ctrl_r <= (others => '0');
          ex2_ctrl_r <= (others => '0');
          m_ctrl_r      <= (others => '0');
          wb_ctrl_r     <= (others => '0');
          pred_taken_r  <= '0';
          pred_target_r <= (others => '0');
        else
          a_r           <= a_in;
          b_r           <= b_in;
          imm32_r       <= imm32_in;
          pc_ret_r      <= pc_ret_in;
          rsrc1_r       <= rsrc1_in;
          rsrc2_r       <= rsrc2_in;
          rd_r          <= rd_in;
          uses_rs1_r    <= uses_rs1_in;
          uses_rs2_r    <= uses_rs2_in;
          int_idx_r     <= int_idx_in;
          valid_r       <= valid_in;
          ex1_ctrl_r    <= ex1_ctrl_in;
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
        a_r           <= a_in;
        b_r           <= b_in;
        imm32_r       <= imm32_in;
        pc_ret_r      <= pc_ret_in;
        rsrc1_r       <= rsrc1_in;
        rsrc2_r       <= rsrc2_in;
        rd_r          <= rd_in;
        uses_rs1_r    <= uses_rs1_in;
        uses_rs2_r    <= uses_rs2_in;
        int_idx_r     <= int_idx_in;
        ex1_ctrl_r    <= ex1_ctrl_in;
        ex2_ctrl_r    <= ex2_ctrl_in;
        m_ctrl_r      <= m_ctrl_in;
        wb_ctrl_r     <= wb_ctrl_in;
        pred_taken_r  <= pred_taken_in;
        pred_target_r <= pred_target_in;
      end if;
    end if;
  end process;

  idex_a        <= a_r;
  idex_b        <= b_r;
  idex_imm32    <= imm32_r;
  idex_pc_ret   <= pc_ret_r;
  idex_rsrc1    <= rsrc1_r;
  idex_rsrc2    <= rsrc2_r;
  idex_rd       <= rd_r;
  idex_uses_rs1 <= uses_rs1_r;
  idex_uses_rs2 <= uses_rs2_r;
  idex_int_idx  <= int_idx_r;
  idex_valid    <= valid_r;
  idex_ex1_ctrl <= ex1_ctrl_r;
  idex_ex2_ctrl <= ex2_ctrl_r;
  idex_m_ctrl      <= m_ctrl_r;
  idex_wb_ctrl     <= wb_ctrl_r;
  idex_pred_taken  <= pred_taken_r;
  idex_pred_target <= pred_target_r;
end architecture;
