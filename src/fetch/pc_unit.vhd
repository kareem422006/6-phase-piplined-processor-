library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity pc_unit is
  port (
    clk          : in  std_logic;
    clr          : in  std_logic;
    pc_en        : in  std_logic;
    taken        : in  std_logic;
    br_target    : in  std_logic_vector(11 downto 0);
    load_q       : in  std_logic;
    q_addr       : in  std_logic_vector(11 downto 0);
    hwint_pcsave : in  std_logic;
    pred_taken   : in  std_logic := '0';
    pred_target  : in  std_logic_vector(11 downto 0) := (others => '0');
    pc           : out std_logic_vector(31 downto 0);
    pc_ret       : out std_logic_vector(31 downto 0)
  );
end entity;

architecture rtl of pc_unit is
  signal pc_reg    : std_logic_vector(11 downto 0) := (others => '0');
  signal pc_plus_1 : std_logic_vector(11 downto 0);
  signal pc_ret_12 : std_logic_vector(11 downto 0);
begin
  pc_plus_1 <= std_logic_vector(unsigned(pc_reg) + 1);
  pc_ret_12 <= pc_reg when hwint_pcsave = '1' else pc_plus_1;
  pc        <= x"00000" & pc_reg;
  pc_ret    <= x"00000" & pc_ret_12;

  p_pc: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        pc_reg <= (others => '0');
      elsif load_q = '1' then
        pc_reg <= q_addr;
      elsif taken = '1' then
        pc_reg <= br_target;
      elsif pc_en = '1' then
        if pred_taken = '1' then
          pc_reg <= pred_target;
        else
          pc_reg <= pc_plus_1;
        end if;
      end if;
    end if;
  end process;
end architecture;
