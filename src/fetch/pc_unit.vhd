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
    pc           : out std_logic_vector(11 downto 0);
    pc_ret       : out std_logic_vector(11 downto 0);
    pc_next      : out std_logic_vector(11 downto 0)
  );
end entity;

architecture rtl of pc_unit is
  signal pc_reg    : std_logic_vector(11 downto 0) := (others => '0');
  signal pc_plus_1 : std_logic_vector(11 downto 0);
  signal pc_ret_12 : std_logic_vector(11 downto 0);
  signal pc_next_s : std_logic_vector(11 downto 0);
begin
  pc_plus_1 <= std_logic_vector(unsigned(pc_reg) + 1);
  pc_ret_12 <= pc_reg when hwint_pcsave = '1' else pc_plus_1;
  pc        <= pc_reg;
  pc_ret    <= pc_ret_12;
  pc_next   <= pc_next_s;

  p_next: process (clr, load_q, q_addr, taken, br_target, pc_en, pred_taken, pred_target, pc_plus_1, pc_reg)
  begin
    if clr = '1' then
      pc_next_s <= (others => '0');
    elsif load_q = '1' then
      pc_next_s <= q_addr;
    elsif taken = '1' then
      pc_next_s <= br_target;
    elsif pc_en = '1' then
      if pred_taken = '1' then
        pc_next_s <= pred_target;
      else
        pc_next_s <= pc_plus_1;
      end if;
    else
      pc_next_s <= pc_reg;
    end if;
  end process;

  p_pc: process (clk)
  begin
    if rising_edge(clk) then
      pc_reg <= pc_next_s;
    end if;
  end process;
end architecture;
