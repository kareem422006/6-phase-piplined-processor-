library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ccr_unit is
  port (
    clk         : in  std_logic;
    clr         : in  std_logic;
    z_in        : in  std_logic;
    n_in        : in  std_logic;
    c_in        : in  std_logic;
    flag_we     : in  std_logic_vector(1 downto 0);
    set_c       : in  std_logic;
    clr_flg_eff : in  std_logic;
    flg_sel     : in  std_logic_vector(1 downto 0);
    save_ccr    : in  std_logic;
    rti_en      : in  std_logic;
    ccr         : out std_logic_vector(3 downto 0);
    saved_ccr   : out std_logic_vector(3 downto 0)
  );
end entity;

architecture rtl of ccr_unit is
  signal ccr_reg       : std_logic_vector(3 downto 0) := "0000";
  signal saved_ccr_reg : std_logic_vector(3 downto 0) := "0000";
begin
  p_ccr: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        ccr_reg <= "0000";
        saved_ccr_reg <= "0000";
      else
        if save_ccr = '1' then
          saved_ccr_reg <= ccr_reg;
        end if;

        if rti_en = '1' then
          ccr_reg <= '0' & saved_ccr_reg(2 downto 0);
        else
          if flag_we(0) = '1' then
            ccr_reg(CCR_Z) <= z_in;
            ccr_reg(CCR_N) <= n_in;
          end if;
          if flag_we(1) = '1' then
            ccr_reg(CCR_C) <= c_in;
          end if;
          if set_c = '1' then
            ccr_reg(CCR_C) <= '1';
          end if;
          if clr_flg_eff = '1' then
            case flg_sel is
              when "00" => ccr_reg(CCR_Z) <= '0';
              when "01" => ccr_reg(CCR_N) <= '0';
              when "10" => ccr_reg(CCR_C) <= '0';
              when others => null;
            end case;
          end if;
          ccr_reg(3) <= '0';
        end if;
      end if;
    end if;
  end process;

  ccr       <= ccr_reg;
  saved_ccr <= saved_ccr_reg;
end architecture;
