library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity issue_fsm is
  port (
    clk         : in  std_logic;
    clr         : in  std_logic;
    taken       : in  std_logic;
    ifid_valid  : in  std_logic;
    id_stall    : in  std_logic;
    hold_latch  : in  std_logic;
    swap_adv    : in  std_logic;
    swap_state  : in  std_logic;
    is_2w       : in  std_logic;
    is_ret      : in  std_logic;
    is_int      : in  std_logic;
    is_hlt      : in  std_logic;
    freeze      : in  std_logic;
    ret_wb_load : in  std_logic;
    vec_pc_load : in  std_logic;
    wait_imm    : out std_logic;
    ret_hold    : out std_logic;
    hlt_active  : out std_logic;
    use_hold    : out std_logic
  );
end entity;

architecture rtl of issue_fsm is
  constant S_NORMAL       : std_logic_vector(1 downto 0) := "00";
  constant S_WAIT_IMM     : std_logic_vector(1 downto 0) := "01";
  constant S_RET_INT_HOLD : std_logic_vector(1 downto 0) := "10";
  constant S_HALT         : std_logic_vector(1 downto 0) := "11";

  signal state        : std_logic_vector(1 downto 0) := S_NORMAL;
  signal next_state   : std_logic_vector(1 downto 0) := S_NORMAL;
  signal use_hold_reg : std_logic := '0';
  signal eff_valid    : std_logic;
begin
  eff_valid <= ifid_valid or use_hold_reg;

  p_state: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        state <= S_NORMAL;
        use_hold_reg <= '0';
      elsif taken = '1' then
        state <= S_NORMAL;
        use_hold_reg <= '0';
      else
        state <= next_state;
        if hold_latch = '1' then
          use_hold_reg <= '1';
        elsif use_hold_reg = '1' and id_stall = '0' and swap_adv = '0' then
          use_hold_reg <= '0';
        end if;
      end if;
    end if;
  end process;

  p_comb: process (state, eff_valid, id_stall, freeze, is_hlt, is_ret, is_int, is_2w, swap_state, ret_wb_load, vec_pc_load)
  begin
    next_state <= state;
    wait_imm <= '0';
    ret_hold <= '0';
    hlt_active <= '0';

    case state is
      when S_NORMAL =>
        if eff_valid = '1' and id_stall = '0' and freeze = '0' then
          if is_hlt = '1' then
            next_state <= S_HALT;
          elsif is_ret = '1' or is_int = '1' then
            next_state <= S_RET_INT_HOLD;
          elsif is_2w = '1' and swap_state = '0' then
            next_state <= S_WAIT_IMM;
          end if;
        end if;

      when S_WAIT_IMM =>
        wait_imm <= '1';
        if eff_valid = '1' and id_stall = '0' and freeze = '0' then
          next_state <= S_NORMAL;
        end if;

      when S_RET_INT_HOLD =>
        ret_hold <= '1';
        if ret_wb_load = '1' or vec_pc_load = '1' then
          next_state <= S_NORMAL;
        end if;

      when S_HALT =>
        hlt_active <= '1';

      when others =>
        next_state <= S_NORMAL;
    end case;
  end process;

  use_hold <= use_hold_reg;
end architecture;
