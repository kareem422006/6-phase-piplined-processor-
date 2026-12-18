library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity int_reset_fsm is
  port (
    clk            : in  std_logic;
    rst_sync       : in  std_logic;
    intr_pulse     : in  std_logic;
    soft_int_en    : in  std_logic;
    hw_int_en      : in  std_logic;
    int_idx        : in  std_logic;
    safe_for_hwint : in  std_logic;
    pipe_empty     : in  std_logic;
    reset_clr      : out std_logic;
    drain          : out std_logic;
    freeze         : out std_logic;
    vec_sel        : out std_logic;
    vec_type       : out std_logic_vector(1 downto 0);
    saved_idx      : out std_logic;
    vec_pc_load    : out std_logic;
    hwint_pcsave   : out std_logic;
    hwint_inject   : out std_logic
  );
end entity;

architecture rtl of int_reset_fsm is
  constant S_RST0     : std_logic_vector(3 downto 0) := "0000";
  constant S_RST1     : std_logic_vector(3 downto 0) := "0001";
  constant S_RUN      : std_logic_vector(3 downto 0) := "0010";
  constant S_INT_VEC  : std_logic_vector(3 downto 0) := "0011";
  constant S_VEC_LOAD : std_logic_vector(3 downto 0) := "0100";
  constant S_DRAIN    : std_logic_vector(3 downto 0) := "0101";
  constant S_T0       : std_logic_vector(3 downto 0) := "0110";
  constant S_T1       : std_logic_vector(3 downto 0) := "0111";
  constant S_T2       : std_logic_vector(3 downto 0) := "1000";
  constant S_T3       : std_logic_vector(3 downto 0) := "1001";
  constant S_T4       : std_logic_vector(3 downto 0) := "1010";
  constant S_T5       : std_logic_vector(3 downto 0) := "1011";

  signal state         : std_logic_vector(3 downto 0) := S_RST0;
  signal next_state    : std_logic_vector(3 downto 0) := S_RST0;
  signal intr_pending  : std_logic := '0';
  signal saved_idx_reg : std_logic := '0';
begin
  p_state: process (clk)
  begin
    if rising_edge(clk) then
      if rst_sync = '1' then
        state <= S_RST0;
        intr_pending <= '0';
        saved_idx_reg <= '0';
      else
        state <= next_state;

        if state = S_RUN and soft_int_en = '1' then
          saved_idx_reg <= int_idx;
        end if;

        if intr_pulse = '1' then
          intr_pending <= '1';
        elsif state = S_RUN and soft_int_en = '0' and intr_pending = '1' and safe_for_hwint = '1' then
          intr_pending <= '0';
        end if;
      end if;
    end if;
  end process;

  p_comb: process (state, rst_sync, soft_int_en, intr_pending, safe_for_hwint, pipe_empty)
  begin
    next_state <= state;
    reset_clr <= '0';
    drain <= '0';
    freeze <= '0';
    vec_sel <= '0';
    vec_type <= VEC_RST;
    vec_pc_load <= '0';
    hwint_pcsave <= '0';
    hwint_inject <= '0';

    case state is
      when S_RST0 =>
        reset_clr <= '1';
        freeze <= '1';
        vec_sel <= '1';
        vec_type <= VEC_RST;
        if rst_sync = '1' then
          next_state <= S_RST0;
        else
          next_state <= S_RST1;
        end if;

      when S_RST1 =>
        vec_pc_load <= '1';
        freeze <= '1';
        next_state <= S_RUN;

      when S_RUN =>
        if soft_int_en = '1' then
          next_state <= S_INT_VEC;
        elsif intr_pending = '1' and safe_for_hwint = '1' then
          freeze <= '1';
          next_state <= S_DRAIN;
        else
          next_state <= S_RUN;
        end if;

      when S_INT_VEC =>
        vec_sel <= '1';
        vec_type <= VEC_SOFT;
        freeze <= '1';
        next_state <= S_VEC_LOAD;

      when S_VEC_LOAD =>
        vec_pc_load <= '1';
        freeze <= '1';
        next_state <= S_RUN;

      when S_DRAIN =>
        drain <= '1';
        freeze <= '1';
        if pipe_empty = '1' then
          next_state <= S_T0;
        else
          next_state <= S_DRAIN;
        end if;

      when S_T0 =>
        hwint_pcsave <= '1';
        freeze <= '1';
        next_state <= S_T1;

      when S_T1 =>
        hwint_inject <= '1';
        freeze <= '1';
        next_state <= S_T2;

      when S_T2 =>
        freeze <= '1';
        next_state <= S_T3;

      when S_T3 =>
        freeze <= '1';
        next_state <= S_T4;

      when S_T4 =>
        freeze <= '1';
        next_state <= S_T5;

      when S_T5 =>
        vec_sel <= '1';
        vec_type <= VEC_INTR;
        freeze <= '1';
        next_state <= S_VEC_LOAD;

      when others =>
        next_state <= S_RST0;
    end case;
  end process;

  saved_idx <= saved_idx_reg;
end architecture;
