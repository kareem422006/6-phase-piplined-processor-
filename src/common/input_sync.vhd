library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity input_sync is
  generic (
    W : natural := 1
  );
  port (
    clk     : in  std_logic;
    d_async : in  std_logic_vector(W - 1 downto 0);
    q_sync  : out std_logic_vector(W - 1 downto 0)
  );
end entity;

architecture rtl of input_sync is
  signal ff1 : std_logic_vector(W - 1 downto 0) := (others => '0');
  signal ff2 : std_logic_vector(W - 1 downto 0) := (others => '0');
begin
  p_sync: process (clk)
  begin
    if rising_edge(clk) then
      ff1 <= d_async;
      ff2 <= ff1;
    end if;
  end process;

  q_sync <= ff2;
end architecture;
