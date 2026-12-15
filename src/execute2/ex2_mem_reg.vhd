library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ex2_mem_reg is
  port (
    clk          : in  std_logic;
    clr          : in  std_logic;
    ex2_res_in   : in  std_logic_vector(31 downto 0);
    mem_addr_in  : in  std_logic_vector(11 downto 0);
    wdata_in     : in  std_logic_vector(31 downto 0);
    rd_in        : in  std_logic_vector(2 downto 0);
    int_idx_in   : in  std_logic;
    valid_in     : in  std_logic;
    m_ctrl_in    : in  std_logic_vector(3 downto 0);
    wb_ctrl_in   : in  std_logic_vector(4 downto 0);
    e2m_res      : out std_logic_vector(31 downto 0);
    e2m_mem_addr : out std_logic_vector(11 downto 0);
    e2m_wdata    : out std_logic_vector(31 downto 0);
    e2m_rd       : out std_logic_vector(2 downto 0);
    e2m_int_idx  : out std_logic;
    e2m_valid    : out std_logic;
    e2m_m_ctrl   : out std_logic_vector(3 downto 0);
    e2m_wb_ctrl  : out std_logic_vector(4 downto 0)
  );
end entity;

architecture rtl of ex2_mem_reg is
begin
  p_reg: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        e2m_res <= (others => '0');
        e2m_mem_addr <= (others => '0');
        e2m_wdata <= (others => '0');
        e2m_rd <= (others => '0');
        e2m_int_idx <= '0';
        e2m_valid <= '0';
        e2m_m_ctrl <= (others => '0');
        e2m_wb_ctrl <= (others => '0');
      else
        e2m_res <= ex2_res_in;
        e2m_mem_addr <= mem_addr_in;
        e2m_wdata <= wdata_in;
        e2m_rd <= rd_in;
        e2m_int_idx <= int_idx_in;
        e2m_valid <= valid_in;
        e2m_m_ctrl <= m_ctrl_in;
        e2m_wb_ctrl <= wb_ctrl_in;
      end if;
    end if;
  end process;
end architecture;
