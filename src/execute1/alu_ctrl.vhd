library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity alu_ctrl is
  port (
    alu_op   : in  std_logic_vector(3 downto 0);
    alu_func : out std_logic_vector(3 downto 0)
  );
end entity;

architecture rtl of alu_ctrl is
begin
  with alu_op select
    alu_func <= ALU_ADD when ALU_ADD,
                ALU_SUB when ALU_SUB,
                ALU_AND when ALU_AND,
                ALU_NOT when ALU_NOT,
                ALU_SHL when ALU_SHL,
                ALU_SHR when ALU_SHR,
                ALU_PSA when ALU_PSA,
                ALU_PSB when ALU_PSB,
                ALU_INC when ALU_INC,
                ALU_PSA when others;
end architecture;
