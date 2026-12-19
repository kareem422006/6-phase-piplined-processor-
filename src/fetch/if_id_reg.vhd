library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity if_id_reg is
  generic (
    KEEP_PRED_TARGET : boolean := true
  );
  port (
    clk              : in  std_logic;
    clr              : in  std_logic;
    flush            : in  std_logic;
    en               : in  std_logic;
    pc_save_en       : in  std_logic;
    pc_ret_in        : in  std_logic_vector(11 downto 0);
    valid_in         : in  std_logic;
    pred_taken_in    : in  std_logic := '0';
    pred_target_in   : in  std_logic_vector(11 downto 0) := (others => '0');
    ifid_pc_ret      : out std_logic_vector(11 downto 0);
    ifid_valid       : out std_logic;
    ifid_pred_taken  : out std_logic;
    ifid_pred_target : out std_logic_vector(11 downto 0)
  );
end entity;

architecture rtl of if_id_reg is
  signal pc_ret_reg     : std_logic_vector(11 downto 0) := (others => '0');
  signal valid_reg      : std_logic                     := '0';
  signal pred_taken_reg : std_logic                     := '0';
begin
  p_reg: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        valid_reg      <= '0';
        pred_taken_reg <= '0';
      elsif flush = '1' then
        valid_reg <= '0';
        if en = '1' then
          pred_taken_reg <= '0';
        end if;
      elsif en = '1' then
        valid_reg      <= valid_in;
        pred_taken_reg <= pred_taken_in;
      end if;

      if en = '1' or pc_save_en = '1' then
        pc_ret_reg <= pc_ret_in;
      end if;
    end if;
  end process;

  g_ptgt: if KEEP_PRED_TARGET generate
    signal pred_target_reg : std_logic_vector(11 downto 0) := (others => '0');
  begin
    p_ptgt: process (clk)
    begin
      if rising_edge(clk) then
        if en = '1' then
          pred_target_reg <= pred_target_in;
        end if;
      end if;
    end process;
    ifid_pred_target <= pred_target_reg;
  end generate;

  g_noptgt: if not KEEP_PRED_TARGET generate
    ifid_pred_target <= (others => '0');
  end generate;

  ifid_pc_ret     <= pc_ret_reg;
  ifid_valid      <= valid_reg;
  ifid_pred_taken <= pred_taken_reg;
end architecture;
