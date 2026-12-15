library ieee;
use ieee.std_logic_1164.all;
use work.proc_pkg.all;

entity reg_en is
  generic (
    W       : natural := 32;
    RST_VAL : std_logic_vector(W - 1 downto 0) := (others => '0')
  );
  port (
    clk : in  std_logic;
    clr : in  std_logic;
    en  : in  std_logic;
    d   : in  std_logic_vector(W - 1 downto 0);
    q   : out std_logic_vector(W - 1 downto 0)
  );
end entity reg_en;

architecture rtl of reg_en is
  signal q_reg : std_logic_vector(W - 1 downto 0) := RST_VAL;
begin
  p_reg : process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        q_reg <= RST_VAL;
      elsif en = '1' then
        q_reg <= d;
      end if;
    end if;
  end process p_reg;

  q <= q_reg;
end architecture rtl;
