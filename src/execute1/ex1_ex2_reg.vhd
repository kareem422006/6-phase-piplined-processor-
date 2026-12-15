library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ex1_ex2_reg is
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
    m_ctrl_in     : in  std_logic_vector(3 downto 0);
    wb_ctrl_in    : in  std_logic_vector(4 downto 0);
    e1e2_res      : out std_logic_vector(31 downto 0);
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
    e1e2_m_ctrl   : out std_logic_vector(3 downto 0);
    e1e2_wb_ctrl  : out std_logic_vector(4 downto 0)
  );
end entity;

architecture rtl of ex1_ex2_reg is
begin
  p_reg: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' or flush = '1' then
        e1e2_res <= (others => '0');
        e1e2_b_fwd <= (others => '0');
        e1e2_imm32 <= (others => '0');
        e1e2_pc_ret <= (others => '0');
        e1e2_z <= '0';
        e1e2_n <= '0';
        e1e2_c <= '0';
        e1e2_rd <= (others => '0');
        e1e2_int_idx <= '0';
        e1e2_valid <= '0';
        e1e2_ex2_ctrl <= (others => '0');
        e1e2_m_ctrl <= (others => '0');
        e1e2_wb_ctrl <= (others => '0');
      else
        e1e2_res <= ex1_res_in;
        e1e2_b_fwd <= b_fwd_in;
        e1e2_imm32 <= imm32_in;
        e1e2_pc_ret <= pc_ret_in;
        e1e2_z <= z_in;
        e1e2_n <= n_in;
        e1e2_c <= c_in;
        e1e2_rd <= rd_in;
        e1e2_int_idx <= int_idx_in;
        e1e2_valid <= valid_in;
        e1e2_ex2_ctrl <= ex2_ctrl_in;
        e1e2_m_ctrl <= m_ctrl_in;
        e1e2_wb_ctrl <= wb_ctrl_in;
      end if;
    end if;
  end process;
end architecture;
