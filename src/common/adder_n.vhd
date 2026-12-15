library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity adder_n is
  generic (
    W : natural := 32
  );
  port (
    a    : in  std_logic_vector(W - 1 downto 0);
    b    : in  std_logic_vector(W - 1 downto 0);
    cin  : in  std_logic;
    sum  : out std_logic_vector(W - 1 downto 0);
    cout : out std_logic
  );
end entity;

architecture rtl of adder_n is
  signal cin_u   : unsigned(0 downto 0);
  signal ext_sum : unsigned(W downto 0);
begin
  cin_u(0) <= cin;
  ext_sum  <= ('0' & unsigned(a)) + ('0' & unsigned(b)) + cin_u;
  sum      <= std_logic_vector(ext_sum(W - 1 downto 0));
  cout     <= ext_sum(W);
end architecture;
