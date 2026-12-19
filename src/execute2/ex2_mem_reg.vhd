library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ex2_mem_reg is
  generic (
    KEEP_M_OP : boolean := true
  );
  port (
    clk          : in  std_logic;
    clr          : in  std_logic;
    ex2_data_in  : in  std_logic_vector(31 downto 0);
    mem_addr_in  : in  std_logic_vector(11 downto 0);
    rd_in        : in  std_logic_vector(2 downto 0);
    valid_in     : in  std_logic;
    m_op_in      : in  std_logic_vector(1 downto 0);
    wb_op_in     : in  std_logic_vector(2 downto 0);
    e2m_data     : out std_logic_vector(31 downto 0);
    e2m_mem_addr : out std_logic_vector(11 downto 0);
    e2m_rd       : out std_logic_vector(2 downto 0);
    e2m_valid    : out std_logic;
    e2m_m_op     : out std_logic_vector(1 downto 0);
    e2m_wb_op    : out std_logic_vector(2 downto 0)
  );
end entity;

architecture rtl of ex2_mem_reg is
  signal data_r     : std_logic_vector(31 downto 0) := (others => '0');
  signal mem_addr_r : std_logic_vector(11 downto 0) := (others => '0');
  signal rd_r       : std_logic_vector(2 downto 0)  := (others => '0');
  signal valid_r    : std_logic                     := '0';
  signal wb_op_r    : std_logic_vector(2 downto 0)  := (others => '0');
begin
  p_reg: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        valid_r <= '0';
      else
        valid_r <= valid_in;
      end if;

      data_r     <= ex2_data_in;
      mem_addr_r <= mem_addr_in;
      rd_r       <= rd_in;
      wb_op_r    <= wb_op_in;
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
    e2m_m_op <= m_op_r;
  end generate;

  g_nomop: if not KEEP_M_OP generate
    e2m_m_op <= (others => '0');
  end generate;

  e2m_data     <= data_r;
  e2m_mem_addr <= mem_addr_r;
  e2m_rd       <= rd_r;
  e2m_valid    <= valid_r;
  e2m_wb_op    <= wb_op_r;
end architecture;
