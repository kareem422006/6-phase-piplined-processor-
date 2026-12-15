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
    mwb_wb_ctrl : in  std_logic_vector(4 downto 0);
    wb_data     : out std_logic_vector(31 downto 0);
    rf_we       : out std_logic;
    ret_wb_load : out std_logic;
    rti_en_eff  : out std_logic;
    out_port    : out std_logic_vector(31 downto 0)
  );
end entity;

architecture rtl of wb_stage is
  signal wb_data_s    : std_logic_vector(31 downto 0);
  signal out_port_reg : std_logic_vector(31 downto 0) := (others => '0');
begin
  wb_data_s <= ram_q when mwb_wb_ctrl(W_M2R) = '1' else mwb_res;

  p_out: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        out_port_reg <= (others => '0');
      elsif mwb_valid = '1' and mwb_wb_ctrl(W_OUT) = '1' then
        out_port_reg <= wb_data_s;
      end if;
    end if;
  end process;

  wb_data     <= wb_data_s;
  rf_we       <= mwb_valid and mwb_wb_ctrl(W_REGW);
  ret_wb_load <= mwb_valid and (mwb_wb_ctrl(W_RET) or mwb_wb_ctrl(W_RTI));
  rti_en_eff  <= mwb_valid and mwb_wb_ctrl(W_RTI);
  out_port    <= out_port_reg;
end architecture;
