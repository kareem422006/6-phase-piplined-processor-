library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity mem_wb_reg is
  port (
    clk         : in  std_logic;
    clr         : in  std_logic;
    ex2_res_in  : in  std_logic_vector(31 downto 0);
    rd_in       : in  std_logic_vector(2 downto 0);
    valid_in    : in  std_logic;
    wb_ctrl_in  : in  std_logic_vector(4 downto 0);
    mwb_res     : out std_logic_vector(31 downto 0);
    mwb_rd      : out std_logic_vector(2 downto 0);
    mwb_valid   : out std_logic;
    mwb_wb_ctrl : out std_logic_vector(4 downto 0)
  );
end entity;

architecture rtl of mem_wb_reg is
begin
  p_reg: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        mwb_res <= (others => '0');
        mwb_rd <= (others => '0');
        mwb_valid <= '0';
        mwb_wb_ctrl <= (others => '0');
      else
        mwb_res <= ex2_res_in;
        mwb_rd <= rd_in;
        mwb_valid <= valid_in;
        mwb_wb_ctrl <= wb_ctrl_in;
      end if;
    end if;
  end process;
end architecture;
