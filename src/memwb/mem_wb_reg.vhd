library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity mem_wb_reg is
  port (
    clk        : in  std_logic;
    clr        : in  std_logic;
    ex2_res_in : in  std_logic_vector(31 downto 0);
    rd_in      : in  std_logic_vector(2 downto 0);
    valid_in   : in  std_logic;
    wb_op_in   : in  std_logic_vector(2 downto 0);
    mwb_res    : out std_logic_vector(31 downto 0);
    mwb_rd     : out std_logic_vector(2 downto 0);
    mwb_valid  : out std_logic;
    mwb_wb_op  : out std_logic_vector(2 downto 0)
  );
end entity;

architecture rtl of mem_wb_reg is
  signal res_r   : std_logic_vector(31 downto 0) := (others => '0');
  signal rd_r    : std_logic_vector(2 downto 0)  := (others => '0');
  signal valid_r : std_logic                     := '0';
  signal wb_op_r : std_logic_vector(2 downto 0)  := (others => '0');
begin
  p_reg: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        valid_r <= '0';
      else
        valid_r <= valid_in;
      end if;

      res_r   <= ex2_res_in;
      rd_r    <= rd_in;
      wb_op_r <= wb_op_in;
    end if;
  end process;

  mwb_res   <= res_r;
  mwb_rd    <= rd_r;
  mwb_valid <= valid_r;
  mwb_wb_op <= wb_op_r;
end architecture;
