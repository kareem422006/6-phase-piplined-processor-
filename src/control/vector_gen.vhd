library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity vector_gen is
  port (
    vec_type  : in  std_logic_vector(1 downto 0);
    saved_idx : in  std_logic;
    vec_addr  : out std_logic_vector(11 downto 0)
  );
end entity;

architecture rtl of vector_gen is
begin
  p_vec: process (vec_type, saved_idx)
  begin
    case vec_type is
      when VEC_RST =>
        vec_addr <= x"000";
      when VEC_INTR =>
        vec_addr <= x"001";
      when VEC_SOFT =>
        if saved_idx = '0' then
          vec_addr <= x"002";
        else
          vec_addr <= x"003";
        end if;
      when others =>
        vec_addr <= x"000";
    end case;
  end process;
end architecture;
