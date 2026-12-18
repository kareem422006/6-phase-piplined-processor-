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
  signal sign_bit : std_logic;
begin
  sign_bit <= '0' when ext_op = '1' else imm16(15);
  imm32    <= (15 downto 0 => sign_bit) & imm16;
end architecture;
