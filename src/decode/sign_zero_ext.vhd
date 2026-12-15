library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity sign_zero_ext is
  port (
    imm16  : in  std_logic_vector(15 downto 0);
    ext_op : in  std_logic;
    imm32  : out std_logic_vector(31 downto 0)
  );
end entity;

architecture rtl of sign_zero_ext is
begin
  imm32 <= (x"0000" & imm16) when ext_op = '1' else
           ((15 downto 0 => imm16(15)) & imm16);
end architecture;
