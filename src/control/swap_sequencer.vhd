library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity swap_sequencer is
  port (
    clk        : in  std_logic;
    clr        : in  std_logic;
    taken      : in  std_logic;
    swap_in    : in  std_logic;
    swap_adv   : in  std_logic;
    swap_state : out std_logic
  );
end entity;

architecture rtl of swap_sequencer is
  constant S_UOP0 : std_logic := '0';
  constant S_UOP1 : std_logic := '1';

  signal state      : std_logic := S_UOP0;
  signal next_state : std_logic := S_UOP0;
begin
  p_state: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' or taken = '1' then
        state <= S_UOP0;
      else
        state <= next_state;
      end if;
    end if;
  end process;

  p_comb: process (state, swap_in, swap_adv, taken)
  begin
    next_state <= state;
    swap_state <= '0';

    case state is
      when S_UOP0 =>
        swap_state <= '0';
        if swap_in = '1' and swap_adv = '1' and taken = '0' then
          next_state <= S_UOP1;
        end if;

      when S_UOP1 =>
        swap_state <= '1';
        next_state <= S_UOP0;

      when others =>
        next_state <= S_UOP0;
    end case;
  end process;
end architecture;
