library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ram_addr_mux is
  port (
    pc_addr  : in  std_logic_vector(11 downto 0);
    vec_addr : in  std_logic_vector(11 downto 0);
    mem_addr : in  std_logic_vector(11 downto 0);
    vec_sel  : in  std_logic;
    mem_op   : in  std_logic;
    ram_addr : out std_logic_vector(11 downto 0)
  );
end entity;

architecture rtl of ram_addr_mux is
begin
  ram_addr <= mem_addr when mem_op = '1' else
              vec_addr when vec_sel = '1' else
              pc_addr;
end architecture;
