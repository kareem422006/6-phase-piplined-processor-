library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity reg_file is
  port (
    clk     : in  std_logic;
    clr     : in  std_logic;
    rsrc1   : in  std_logic_vector(2 downto 0);
    rsrc2   : in  std_logic_vector(2 downto 0);
    we      : in  std_logic;
    wr_addr : in  std_logic_vector(2 downto 0);
    wr_data : in  std_logic_vector(31 downto 0);
    rd1     : out std_logic_vector(31 downto 0);
    rd2     : out std_logic_vector(31 downto 0)
  );
end entity;

architecture rtl of reg_file is
  type rf_t is array (0 to 7) of std_logic_vector(31 downto 0);
  signal regs : rf_t := (others => (others => '0'));
begin
  p_write: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        regs <= (others => (others => '0'));
      elsif we = '1' then
        regs(to_integer(unsigned(wr_addr))) <= wr_data;
      end if;
    end if;
  end process;

  rd1 <= wr_data when (we = '1' and wr_addr = rsrc1) else regs(to_integer(unsigned(rsrc1)));
  rd2 <= wr_data when (we = '1' and wr_addr = rsrc2) else regs(to_integer(unsigned(rsrc2)));
end architecture;
