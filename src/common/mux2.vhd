library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity mux2 is
  generic (
    W : natural := 32
  );
  port (
    d0  : in  std_logic_vector(W - 1 downto 0);
    d1  : in  std_logic_vector(W - 1 downto 0);
    sel : in  std_logic;
    y   : out std_logic_vector(W - 1 downto 0)
  );
end entity;

architecture rtl of mux2 is
begin
  y <= d1 when sel = '1' else d0;
end architecture;
