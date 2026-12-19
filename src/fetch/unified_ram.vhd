library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  -- synthesis translate_off
  use std.textio.all;
  -- synthesis translate_on
  use work.proc_pkg.all;

entity unified_ram is
  generic (
    INIT_FILE : string := "NONE"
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

  -- synthesis translate_off
  -- VHDL-1993 replacement for hread() (std_logic_textio is not standard 1993)
  function hex_val(c : character) return integer is
  begin
    case c is
      when '0' to '9' => return character'pos(c) - character'pos('0');
      when 'a' to 'f' => return character'pos(c) - character'pos('a') + 10;
      when 'A' to 'F' => return character'pos(c) - character'pos('A') + 10;
      when others     => return - 1;
    end case;
  end function;

  impure function init_ram(filename : string) return ram_t is
    variable res : ram_t := (others => (others => '0'));
    file f : text;
    variable fstat : file_open_status;
    variable l     : line;
    variable word  : std_logic_vector(31 downto 0);
    variable idx   : natural := 0;
    variable c     : character;
    variable ok    : boolean;
    variable nib   : integer;
    variable ndig  : natural;
  begin
    if (filename'length > 0) and (filename /= "NONE") then
      file_open(fstat, f, filename, read_mode);
      if fstat = open_ok then
        while (not endfile(f)) and (idx < 4096) loop
          readline(f, l);
          if l'length > 0 then
            word := (others => '0');
            ndig := 0;
            loop
              exit when l'length = 0;
              read(l, c, ok);
              exit when not ok;
              nib := hex_val(c);
              if nib >= 0 then
                word := word(27 downto 0) & std_logic_vector(to_unsigned(nib, 4));
                ndig := ndig + 1;
              elsif ndig > 0 then
                exit;
              elsif c /= ' ' and c /= ht and c /= cr then
                exit;
              end if;
            end loop;
            if ndig > 0 then
              res(idx) := word;
              idx := idx + 1;
            end if;
          end if;
        end loop;
        file_close(f);
      end if;
    end if;
    return res;
  end function;
  -- synthesis translate_on

  signal ram   : ram_t
  -- synthesis translate_off
    := init_ram(INIT_FILE)
  -- synthesis translate_on
    ;
  attribute ramstyle : string;
  attribute ramstyle of ram : signal is "M10K";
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
