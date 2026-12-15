library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity ea_adder is
  port (
    ex1_res  : in  std_logic_vector(31 downto 0);
    b_fwd    : in  std_logic_vector(31 downto 0);
    imm32    : in  std_logic_vector(31 downto 0);
    sp_old   : in  std_logic_vector(11 downto 0);
    sp_next  : in  std_logic_vector(11 downto 0);
    ea_sel   : in  std_logic;
    addr_src : in  std_logic_vector(1 downto 0);
    mem_addr : out std_logic_vector(11 downto 0)
  );
end entity;

architecture rtl of ea_adder is
  signal ea_base : std_logic_vector(11 downto 0);
  signal ea      : std_logic_vector(11 downto 0);
begin
  ea_base <= b_fwd(11 downto 0) when ea_sel = '1' else ex1_res(11 downto 0);
  ea      <= std_logic_vector(unsigned(ea_base) + unsigned(imm32(11 downto 0)));

  with addr_src select
    mem_addr <= sp_old  when ADDR_SP_OLD,
                ea      when ADDR_EA,
                sp_next when ADDR_SP_NEXT,
                x"000"  when others;
end architecture;
