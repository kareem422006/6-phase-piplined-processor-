library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ex2_mem_reg is
  generic (
    DATAPATH_RESET : boolean := true
  );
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
  signal res_r      : std_logic_vector(31 downto 0) := (others => '0');
  signal mem_addr_r : std_logic_vector(11 downto 0) := (others => '0');
  signal wdata_r    : std_logic_vector(31 downto 0) := (others => '0');
  signal rd_r       : std_logic_vector(2 downto 0)  := (others => '0');
  signal int_idx_r  : std_logic                     := '0';
  signal valid_r    : std_logic                     := '0';
  signal m_ctrl_r   : std_logic_vector(3 downto 0)  := (others => '0');
  signal wb_ctrl_r  : std_logic_vector(4 downto 0)  := (others => '0');
begin
  p_reg: process (clk)
  begin
    if rising_edge(clk) then
      if DATAPATH_RESET then
        if clr = '1' then
          res_r      <= (others => '0');
          mem_addr_r <= (others => '0');
          wdata_r    <= (others => '0');
          rd_r       <= (others => '0');
          int_idx_r  <= '0';
          valid_r    <= '0';
          m_ctrl_r   <= (others => '0');
          wb_ctrl_r  <= (others => '0');
        else
          res_r      <= ex2_res_in;
          mem_addr_r <= mem_addr_in;
          wdata_r    <= wdata_in;
          rd_r       <= rd_in;
          int_idx_r  <= int_idx_in;
          valid_r    <= valid_in;
          m_ctrl_r   <= m_ctrl_in;
          wb_ctrl_r  <= wb_ctrl_in;
        end if;
      else
        if clr = '1' then
          valid_r <= '0';
        else
          valid_r <= valid_in;
        end if;
        res_r      <= ex2_res_in;
        mem_addr_r <= mem_addr_in;
        wdata_r    <= wdata_in;
        rd_r       <= rd_in;
        int_idx_r  <= int_idx_in;
        m_ctrl_r   <= m_ctrl_in;
        wb_ctrl_r  <= wb_ctrl_in;
      end if;
    end if;
  end process;

  e2m_res      <= res_r;
  e2m_mem_addr <= mem_addr_r;
  e2m_wdata    <= wdata_r;
  e2m_rd       <= rd_r;
  e2m_int_idx  <= int_idx_r;
  e2m_valid    <= valid_r;
  e2m_m_ctrl   <= m_ctrl_r;
  e2m_wb_ctrl  <= wb_ctrl_r;
end architecture;
