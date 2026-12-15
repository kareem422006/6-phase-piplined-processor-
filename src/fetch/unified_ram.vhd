library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use std.textio.all;
  use work.proc_pkg.all;

entity unified_ram is
  generic (
    INIT_FILE : string := ""
  );
  port (
    clk   : in  std_logic;
    addr  : in  std_logic_vector(11 downto 0);
    wdata : in  std_logic_vector(31 downto 0);
    we    : in  std_logic;
    q     : out std_logic_vector(31 downto 0)
  );
end entity;

architecture rtl of unified_ram is
  type ram_t is array (0 to 4095) of std_logic_vector(31 downto 0);

  impure function init_ram(filename : string) return ram_t is
    variable res : ram_t := (others => (others => '0'));
    file f : text;
    variable fstat : file_open_status;
    variable l     : line;
    variable word  : std_logic_vector(31 downto 0);
    variable idx   : natural := 0;
  begin
    if filename'length > 0 then
      file_open(fstat, f, filename, read_mode);
      if fstat = open_ok then
        while (not endfile(f)) and (idx < 4096) loop
          readline(f, l);
          if l'length > 0 then
            hread(l, word);
            res(idx) := word;
            idx := idx + 1;
          end if;
        end loop;
        file_close(f);
      end if;
    end if;
    return res;
  end function;

  signal ram   : ram_t                         := init_ram(INIT_FILE);
  signal q_reg : std_logic_vector(31 downto 0) := (others => '0');
begin
  p_ram: process (clk)
  begin
    if rising_edge(clk) then
      if we = '1' then
        ram(to_integer(unsigned(addr))) <= wdata;
      end if;
      q_reg <= ram(to_integer(unsigned(addr)));
    end if;
  end process;

  q <= q_reg;
end architecture;
