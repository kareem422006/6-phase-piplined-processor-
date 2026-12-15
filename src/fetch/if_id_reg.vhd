library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity if_id_reg is
  port (
    clk         : in  std_logic;
    clr         : in  std_logic;
    flush       : in  std_logic;
    en          : in  std_logic;
    pc_save_en  : in  std_logic;
    pc_ret_in   : in  std_logic_vector(31 downto 0);
    valid_in    : in  std_logic;
    ifid_pc_ret : out std_logic_vector(31 downto 0);
    ifid_valid  : out std_logic
  );
end entity;

architecture rtl of if_id_reg is
  signal pc_ret_reg : std_logic_vector(31 downto 0) := (others => '0');
  signal valid_reg  : std_logic                     := '0';
begin
  p_reg: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        pc_ret_reg <= (others => '0');
        valid_reg <= '0';
      else
        if flush = '1' then
          valid_reg <= '0';
        elsif en = '1' then
          valid_reg <= valid_in;
        end if;

        if en = '1' or pc_save_en = '1' then
          pc_ret_reg <= pc_ret_in;
        end if;
      end if;
    end if;
  end process;

  ifid_pc_ret <= pc_ret_reg;
  ifid_valid  <= valid_reg;
end architecture;
