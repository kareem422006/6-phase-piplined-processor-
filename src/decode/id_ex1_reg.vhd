library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity id_ex1_reg is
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
    m_ctrl_in     : in  std_logic_vector(3 downto 0);
    wb_ctrl_in    : in  std_logic_vector(4 downto 0);
    idex_a        : out std_logic_vector(31 downto 0);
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
    idex_m_ctrl   : out std_logic_vector(3 downto 0);
    idex_wb_ctrl  : out std_logic_vector(4 downto 0)
  );
end entity;

architecture rtl of id_ex1_reg is
begin
  p_reg: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' or flush = '1' then
        idex_a <= (others => '0');
        idex_b <= (others => '0');
        idex_imm32 <= (others => '0');
        idex_pc_ret <= (others => '0');
        idex_rsrc1 <= (others => '0');
        idex_rsrc2 <= (others => '0');
        idex_rd <= (others => '0');
        idex_uses_rs1 <= '0';
        idex_uses_rs2 <= '0';
        idex_int_idx <= '0';
        idex_valid <= '0';
        idex_ex1_ctrl <= (others => '0');
        idex_ex2_ctrl <= (others => '0');
        idex_m_ctrl <= (others => '0');
        idex_wb_ctrl <= (others => '0');
      else
        idex_a <= a_in;
        idex_b <= b_in;
        idex_imm32 <= imm32_in;
        idex_pc_ret <= pc_ret_in;
        idex_rsrc1 <= rsrc1_in;
        idex_rsrc2 <= rsrc2_in;
        idex_rd <= rd_in;
        idex_uses_rs1 <= uses_rs1_in;
        idex_uses_rs2 <= uses_rs2_in;
        idex_int_idx <= int_idx_in;
        idex_valid <= valid_in;
        idex_ex1_ctrl <= ex1_ctrl_in;
        idex_ex2_ctrl <= ex2_ctrl_in;
        idex_m_ctrl <= m_ctrl_in;
        idex_wb_ctrl <= wb_ctrl_in;
      end if;
    end if;
  end process;
end architecture;
