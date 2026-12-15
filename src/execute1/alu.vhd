library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity alu is
  port (
    a        : in  std_logic_vector(31 downto 0);
    b        : in  std_logic_vector(31 downto 0);
    alu_func : in  std_logic_vector(3 downto 0);
    res      : out std_logic_vector(31 downto 0);
    z        : out std_logic;
    n        : out std_logic;
    c        : out std_logic
  );
end entity;

architecture rtl of alu is
begin
  p_alu: process (a, b, alu_func)
    variable tmp33 : unsigned(32 downto 0);
    variable shamt : natural range 0 to 31;
    variable res_v : std_logic_vector(31 downto 0);
    variable c_v   : std_logic;
  begin
    res_v := a;
    c_v := '0';
    shamt := to_integer(unsigned(b(4 downto 0)));

    case alu_func is
      when ALU_ADD =>
        tmp33 := ('0' & unsigned(a)) + ('0' & unsigned(b));
        res_v := std_logic_vector(tmp33(31 downto 0));
        c_v := tmp33(32);

      when ALU_SUB =>
        tmp33 := ('0' & unsigned(a)) - ('0' & unsigned(b));
        res_v := std_logic_vector(tmp33(31 downto 0));
        c_v := tmp33(32);

      when ALU_AND =>
        res_v := a and b;
        c_v := '0';

      when ALU_NOT =>
        res_v := not a;
        c_v := '0';

      when ALU_SHL =>
        res_v := std_logic_vector(shift_left(unsigned(a), shamt));
        if shamt = 0 then
          c_v := '0';
        else
          c_v := a(32 - shamt);
        end if;

      when ALU_SHR =>
        res_v := std_logic_vector(shift_right(unsigned(a), shamt));
        c_v := '0';

      when ALU_PSA =>
        res_v := a;
        c_v := '0';

      when ALU_PSB =>
        res_v := b;
        c_v := '0';

      when ALU_INC =>
        tmp33 := ('0' & unsigned(a)) + 1;
        res_v := std_logic_vector(tmp33(31 downto 0));
        c_v := tmp33(32);

      when others =>
        res_v := a;
        c_v := '0';
    end case;

    res <= res_v;
    if res_v = x"00000000" then
      z <= '1';
    else
      z <= '0';
    end if;
    n <= res_v(31);
    c <= c_v;
  end process;
end architecture;
