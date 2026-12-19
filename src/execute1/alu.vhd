library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity alu is
  generic (
    EXT_MASK : boolean := false
  );
  port (
    a           : in  std_logic_vector(31 downto 0);
    b           : in  std_logic_vector(31 downto 0);
    alu_func    : in  std_logic_vector(3 downto 0);
    in_port     : in  std_logic_vector(31 downto 0) := (others => '0');
    in_sel      : in  std_logic                     := '0';
    sh_mask_in  : in  std_logic_vector(31 downto 0) := (others => '0');
    shr_zero_in : in  std_logic                     := '0';
    res         : out std_logic_vector(31 downto 0);
    z           : out std_logic;
    n           : out std_logic;
    c           : out std_logic
  );
end entity;

architecture rtl of alu is
  signal sh_mask_s  : std_logic_vector(31 downto 0);
  signal shr_zero_s : std_logic;
  signal sh_prod    : unsigned(63 downto 0);
  attribute multstyle : string;
  attribute multstyle of sh_prod : signal is "dsp";
begin
  g_int_mask: if not EXT_MASK generate
    p_mask: process (b, alu_func)
      variable shamt_i : natural range 0 to 31;
      variable mask_v  : std_logic_vector(31 downto 0);
    begin
      shamt_i := to_integer(unsigned(b(4 downto 0)));
      mask_v  := (others => '0');
      if alu_func = ALU_SHR then
        if shamt_i = 0 then
          shr_zero_s <= '1';
        else
          shr_zero_s <= '0';
          mask_v(32 - shamt_i) := '1';
        end if;
      else
        shr_zero_s <= '0';
        mask_v(shamt_i) := '1';
      end if;
      sh_mask_s <= mask_v;
    end process;
  end generate;

  g_ext_mask: if EXT_MASK generate
    sh_mask_s  <= sh_mask_in;
    shr_zero_s <= shr_zero_in;
  end generate;

  sh_prod <= unsigned(a) * unsigned(sh_mask_s);

  p_alu: process (a, b, alu_func, in_port, in_sel, sh_prod, shr_zero_s)
    variable f0_sel    : std_logic_vector(1 downto 0);
    variable f1_en     : std_logic;
    variable is_sub    : std_logic;
    variable arith_cin : std_logic;
    variable is_arith  : std_logic;
    variable is_shift  : std_logic;
    variable is_shl    : std_logic;
    variable out_sel   : std_logic_vector(1 downto 0);

    variable f0      : std_logic_vector(31 downto 0);
    variable f1      : std_logic_vector(31 downto 0);
    variable ext_a   : unsigned(33 downto 0);
    variable ext_b   : unsigned(33 downto 0);
    variable ext_sum : unsigned(33 downto 0);
    variable al_res  : std_logic_vector(31 downto 0);
    variable al_cout : std_logic;

    variable res_v : std_logic_vector(31 downto 0);
    variable c_v   : std_logic;
  begin
    -- Safe defaults match ALU_PSA (used for ALU_PSA, SHR-by-0, and unused opcodes)
    f0_sel    := "00";
    f1_en     := '0';
    is_sub    := '-';
    arith_cin := '0';
    is_arith  := '0';
    is_shift  := '0';
    is_shl    := '-';

    case alu_func is
      when ALU_ADD =>
        f1_en    := '1';
        is_sub   := '0';
        is_arith := '1';
      when ALU_SUB =>
        f1_en     := '1';
        is_sub    := '1';
        arith_cin := '1';
        is_arith  := '1';
      when ALU_INC =>
        is_sub    := '0';
        arith_cin := '1';
        is_arith  := '1';
      when ALU_AND =>
        f0_sel := "01";
      when ALU_NOT =>
        f0_sel := "10";
      when ALU_PSB =>
        f0_sel := "11";
      when ALU_SHL =>
        f0_sel    := "--";
        arith_cin := '-';
        is_shift  := '1';
        is_shl    := '1';
      when ALU_SHR =>
        if shr_zero_s = '0' then
          f0_sel    := "--";
          arith_cin := '-';
          is_shift  := '1';
          is_shl    := '0';
        end if;
      when others =>
        null;
    end case;

    -- Shared arithmetic + bitwise logic unit (single 33-bit carry chain)
    case f0_sel is
      when "00"   => f0 := a;
      when "01"   => f0 := a and b;
      when "10"   => f0 := not a;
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

    -- Final 4:1 output mux with DSP-computed SHL/SHR and IN_PORT
    if in_sel = '1' then
      out_sel := "11";
    elsif is_shift = '0' then
      out_sel := "00";
    elsif is_shl = '1' then
      out_sel := "01";
    else
      out_sel := "10";
    end if;

    case out_sel is
      when "00"   => res_v := al_res;
      when "01"   => res_v := std_logic_vector(sh_prod(31 downto 0));
      when "10"   => res_v := std_logic_vector(sh_prod(63 downto 32));
      when others => res_v := in_port;
    end case;

    if is_arith = '1' then
      c_v := al_cout xor is_sub;
    elsif is_shift = '1' and is_shl = '1' then
      c_v := sh_prod(32);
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
