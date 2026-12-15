library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity edge_detect is
  port (
    clk    : in  std_logic;
    clr    : in  std_logic;
    sig_in : in  std_logic;
    pulse  : out std_logic
  );
end entity;

architecture rtl of edge_detect is
  signal prev : std_logic := '0';
begin
  p_prev: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        prev <= '0';
      else
        prev <= sig_in;
      end if;
    end if;
  end process;

  pulse <= sig_in and (not prev);
end architecture;
