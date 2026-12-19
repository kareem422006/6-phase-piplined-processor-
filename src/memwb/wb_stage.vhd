library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity wb_stage is
  port (
    clk         : in  std_logic;
    clr         : in  std_logic;
    mwb_res     : in  std_logic_vector(31 downto 0);
    ram_q       : in  std_logic_vector(31 downto 0);
    mwb_valid   : in  std_logic;
    mwb_wb_op   : in  std_logic_vector(2 downto 0);
    wb_data     : out std_logic_vector(31 downto 0);
    rf_we       : out std_logic;
    ret_wb_load : out std_logic;
    rti_en_eff  : out std_logic;
    out_port    : out std_logic_vector(31 downto 0)
  );
end entity;

architecture rtl of wb_stage is
  signal out_en_eff   : std_logic;
  signal out_port_reg : std_logic_vector(31 downto 0) := (others => '0');
begin
  wb_data    <= ram_q when mwb_wb_op(0) = '1' else mwb_res;
  out_en_eff <= mwb_valid and mwb_wb_op(2) and (not mwb_wb_op(0));

  p_out: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        out_port_reg <= (others => '0');
      elsif out_en_eff = '1' then
        out_port_reg <= mwb_res;
      end if;
    end if;
  end process;

  rf_we       <= mwb_valid and mwb_wb_op(1);
  ret_wb_load <= mwb_valid and (not mwb_wb_op(1)) and mwb_wb_op(0);
  rti_en_eff  <= mwb_valid and mwb_wb_op(2) and mwb_wb_op(0);
  out_port    <= out_port_reg;
end architecture;
