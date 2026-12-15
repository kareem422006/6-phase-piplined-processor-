library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ctrl_flush is
  port (
    flush        : in  std_logic;
    ex1_ctrl_in  : in  std_logic_vector(6 downto 0);
    ex2_ctrl_in  : in  std_logic_vector(15 downto 0);
    m_ctrl_in    : in  std_logic_vector(3 downto 0);
    wb_ctrl_in   : in  std_logic_vector(4 downto 0);
    uses_rs1_in  : in  std_logic;
    uses_rs2_in  : in  std_logic;
    valid_in     : in  std_logic;
    ex1_ctrl_out : out std_logic_vector(6 downto 0);
    ex2_ctrl_out : out std_logic_vector(15 downto 0);
    m_ctrl_out   : out std_logic_vector(3 downto 0);
    wb_ctrl_out  : out std_logic_vector(4 downto 0);
    uses_rs1_out : out std_logic;
    uses_rs2_out : out std_logic;
    valid_out    : out std_logic
  );
end entity;

architecture rtl of ctrl_flush is
begin
  ex1_ctrl_out <= (others => '0') when flush = '1' else ex1_ctrl_in;
  ex2_ctrl_out <= (others => '0') when flush = '1' else ex2_ctrl_in;
  m_ctrl_out   <= (others => '0') when flush = '1' else m_ctrl_in;
  wb_ctrl_out  <= (others => '0') when flush = '1' else wb_ctrl_in;
  uses_rs1_out <= '0' when flush = '1' else uses_rs1_in;
  uses_rs2_out <= '0' when flush = '1' else uses_rs2_in;
  valid_out    <= '0' when flush = '1' else valid_in;
end architecture;
