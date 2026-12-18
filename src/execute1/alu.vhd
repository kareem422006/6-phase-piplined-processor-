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
    variable f0_sel    : std_logic_vector(1 downto 0);
    variable f1_en     : std_logic;
    variable is_sub    : std_logic;
    variable arith_cin : std_logic;
    variable is_arith  : std_logic;
    variable is_shift  : std_logic;
    variable is_shl    : std_logic;

    variable f0      : std_logic_vector(31 downto 0);
    variable f1      : std_logic_vector(31 downto 0);
    variable ext_a   : unsigned(33 downto 0);
    variable ext_b   : unsigned(33 downto 0);
    variable ext_sum : unsigned(33 downto 0);
    variable al_res  : std_logic_vector(31 downto 0);
    variable al_cout : std_logic;

    variable shamt : std_logic_vector(4 downto 0);
    variable sh0   : std_logic_vector(32 downto 0);
    variable sh1   : std_logic_vector(32 downto 0);
    variable sh2   : std_logic_vector(32 downto 0);
    variable sh3   : std_logic_vector(32 downto 0);

    variable res_v : std_logic_vector(31 downto 0);
    variable c_v   : std_logic;
  begin
    -- Safe defaults match ALU_PSA (used for ALU_PSA and unused opcodes)
    f0_sel    := "00";
    f1_en     := '0';
    is_sub    := '0';
    arith_cin := '0';
    is_arith  := '0';
    is_shift  := '0';
    is_shl    := '0';

    case alu_func is
      when ALU_ADD =>
        f1_en    := '1';
        is_arith := '1';
      when ALU_SUB =>
        f1_en     := '1';
        is_sub    := '1';
        arith_cin := '1';
        is_arith  := '1';
      when ALU_INC =>
        arith_cin := '1';
        is_arith  := '1';
      when ALU_AND =>
        f0_sel := "01";
      when ALU_NOT =>
        f0_sel := "10";
      when ALU_PSB =>
        f0_sel := "11";
      when ALU_SHL =>
        is_shift := '1';
        is_shl   := '1';
      when ALU_SHR =>
        is_shift := '1';
      when others =>
        null;
    end case;

    -- Shared arithmetic + bitwise logic unit (single 33-bit carry chain)
    case f0_sel is
      when "00" => f0 := a;
      when "01" => f0 := a and b;
      when "10" => f0 := not a;
      when others => f0 := b;
    end case;

    if f1_en = '0' then
      f1 := (others => '0');
    elsif is_sub = '1' then
      f1 := not b;
    else
      f1 := b;
    end if;

    ext_a   := '0' & unsigned(f0) & arith_cin;
    ext_b   := '0' & unsigned(f1) & arith_cin;
    ext_sum := ext_a + ext_b;
    al_res  := std_logic_vector(ext_sum(32 downto 1));
    al_cout := ext_sum(33);

    -- Unified 33-bit barrel shifter (bit-reversed right shift; sh3(0) = SHL carry)
    shamt  := b(4 downto 0);
    sh0(0) := '0';
    for i in 0 to 31 loop
      if is_shl = '1' then
        sh0(i + 1) := a(31 - i);
      else
        sh0(i + 1) := a(i);
      end if;
    end loop;

    if shamt(4) = '1' then
      sh1 := x"0000" & sh0(32 downto 16);
    else
      sh1 := sh0;
    end if;

    case shamt(3 downto 2) is
      when "01"   => sh2 := x"0" & sh1(32 downto 4);
      when "10"   => sh2 := x"00" & sh1(32 downto 8);
      when "11"   => sh2 := x"000" & sh1(32 downto 12);
      when others => sh2 := sh1;
    end case;

    case shamt(1 downto 0) is
      when "01"   => sh3 := '0' & sh2(32 downto 1);
      when "10"   => sh3 := "00" & sh2(32 downto 2);
      when "11"   => sh3 := "000" & sh2(32 downto 3);
      when others => sh3 := sh2;
    end case;

    -- Final 3:1 output mux with folded SHL post-reversal
    for i in 0 to 31 loop
      if is_shift = '0' then
        res_v(i) := al_res(i);
      elsif is_shl = '1' then
        res_v(i) := sh3(32 - i);
      else
        res_v(i) := sh3(i + 1);
      end if;
    end loop;

    if is_arith = '1' then
      c_v := al_cout xor is_sub;
    elsif is_shl = '1' then
      c_v := sh3(0);
    else
      c_v := '0';
    end if;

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
