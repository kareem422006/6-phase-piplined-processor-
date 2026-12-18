library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.proc_pkg.all;

entity sp_unit is
  port (
    clk     : in  std_logic;
    clr     : in  std_logic;
    sp_we   : in  std_logic;
    sp_inc  : in  std_logic;
    sp_old  : out std_logic_vector(31 downto 0);
    sp_next : out std_logic_vector(31 downto 0)
  );
end entity sp_unit;

architecture rtl of sp_unit is
  signal sp_reg   : std_logic_vector(11 downto 0) := SP_INIT_VAL(11 downto 0);
  signal sp_delta : std_logic_vector(11 downto 0);
  signal sp_calc  : std_logic_vector(11 downto 0);
begin
  sp_delta <= x"001" when sp_inc = '1' else x"FFF";
  sp_calc  <= std_logic_vector(unsigned(sp_reg) + unsigned(sp_delta));

  p_sp : process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        sp_reg <= SP_INIT_VAL(11 downto 0);
      elsif sp_we = '1' then
        sp_reg <= sp_calc;
      end if;
    end if;
  end process p_sp;

  sp_old  <= x"00000" & sp_reg;
  sp_next <= x"00000" & sp_calc;
end architecture rtl;
