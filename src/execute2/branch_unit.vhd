library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity branch_unit is
  port (
    valid       : in  std_logic;
    br_en       : in  std_logic;
    br_type     : in  std_logic_vector(1 downto 0);
    clr_flg     : in  std_logic;
    ccr         : in  std_logic_vector(3 downto 0);
    taken       : out std_logic;
    clr_flg_eff : out std_logic
  );
end entity;

architecture rtl of branch_unit is
  signal cond_met : std_logic;
  signal taken_s  : std_logic;
begin
  with br_type select
    cond_met <= ccr(CCR_Z) when "00",
                ccr(CCR_N) when "01",
                ccr(CCR_C) when "10",
                '1'        when others;

  taken_s     <= valid and br_en and cond_met;
  taken       <= taken_s;
  clr_flg_eff <= taken_s and clr_flg;
end architecture;
