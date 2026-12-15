library ieee;
use ieee.std_logic_1164.all;
use work.proc_pkg.all;

entity reg_en is
  generic (
    W       : natural := 32;
    -- VHDL-1993: a generic cannot depend on an earlier generic of the same
    -- clause, so RST_VAL is a fixed 32-bit vector; only RST_VAL(W-1 downto 0)
    -- is used (W <= 32).
    RST_VAL : std_logic_vector(31 downto 0) := (others => '0')
  );
  port (
    clk : in  std_logic;
    clr : in  std_logic;
    en  : in  std_logic;
    d   : in  std_logic_vector(W - 1 downto 0);
    q   : out std_logic_vector(W - 1 downto 0)
  );
end entity reg_en;

architecture rtl of reg_en is
  signal q_reg : std_logic_vector(W - 1 downto 0) := RST_VAL(W - 1 downto 0);
begin
  -- synthesis translate_off
  assert (W >= 1) and (W <= 32)
    report "reg_en: generic W must be in 1..32 to match 32-bit RST_VAL"
    severity failure;
  -- synthesis translate_on

  p_reg : process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        q_reg <= RST_VAL(W - 1 downto 0);
      elsif en = '1' then
        q_reg <= d;
      end if;
    end if;
  end process p_reg;

  q <= q_reg;
end architecture rtl;
