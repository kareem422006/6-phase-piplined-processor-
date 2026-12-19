library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity dec_sel is
  generic (
    DATAPATH_RESET : boolean := true;
    KEEP_TWO_WORD  : boolean := true
  );
  port (
    clk        : in  std_logic;
    clr        : in  std_logic;
    ram_q      : in  std_logic_vector(31 downto 0);
    hold_latch : in  std_logic;
    use_hold   : in  std_logic;
    w1_en      : in  std_logic;
    wait_imm   : in  std_logic;
    swap_state : in  std_logic;
    opcode     : out std_logic_vector(4 downto 0);
    rdst       : out std_logic_vector(2 downto 0);
    rsrc1      : out std_logic_vector(2 downto 0);
    rsrc2      : out std_logic_vector(2 downto 0);
    two_word   : out std_logic;
    int_idx    : out std_logic;
    imm16      : out std_logic_vector(15 downto 0);
    rd_out     : out std_logic_vector(2 downto 0)
  );
end entity;

architecture rtl of dec_sel is
  signal hi_en      : std_logic;
  signal hi_reg_top : std_logic_vector(13 downto 0) := (others => '0');
  signal hi_reg_0   : std_logic                     := '0';
  signal lo_reg     : std_logic_vector(15 downto 0) := (others => '0');
  signal dec_hi     : std_logic_vector(15 downto 0);
  signal rdst_s     : std_logic_vector(2 downto 0);
  signal rsrc1_s    : std_logic_vector(2 downto 0);
begin
  hi_en <= (w1_en and (not use_hold)) or (hold_latch and (not wait_imm));

  g_rst: if DATAPATH_RESET generate
    p_regs: process (clk)
    begin
      if rising_edge(clk) then
        if clr = '1' then
          hi_reg_top <= (others => '0');
          hi_reg_0   <= '0';
          lo_reg     <= (others => '0');
        else
          if hi_en = '1' then
            hi_reg_top <= ram_q(31 downto 18);
            hi_reg_0   <= ram_q(16);
          end if;
          if hold_latch = '1' then
            lo_reg <= ram_q(15 downto 0);
          end if;
        end if;
      end if;
    end process;
  end generate;

  g_norst: if not DATAPATH_RESET generate
    p_regs: process (clk)
    begin
      if rising_edge(clk) then
        if hi_en = '1' then
          hi_reg_top <= ram_q(31 downto 18);
          hi_reg_0   <= ram_q(16);
        end if;
        if hold_latch = '1' then
          lo_reg <= ram_q(15 downto 0);
        end if;
      end if;
    end process;
  end generate;

  g_2w: if KEEP_TWO_WORD generate
    signal hi_reg_1 : std_logic := '0';
  begin
    p_2w: process (clk)
    begin
      if rising_edge(clk) then
        if DATAPATH_RESET and clr = '1' then
          hi_reg_1 <= '0';
        elsif hi_en = '1' then
          hi_reg_1 <= ram_q(17);
        end if;
      end if;
    end process;
    dec_hi(1) <= hi_reg_1 when (wait_imm = '1' or use_hold = '1') else ram_q(17);
  end generate;

  g_no2w: if not KEEP_TWO_WORD generate
    dec_hi(1) <= '0';
  end generate;

  dec_hi(15 downto 2) <= hi_reg_top when (wait_imm = '1' or use_hold = '1') else ram_q(31 downto 18);
  dec_hi(0)           <= hi_reg_0   when (wait_imm = '1' or use_hold = '1') else ram_q(16);

  opcode   <= dec_hi(15 downto 11);
  rdst_s   <= dec_hi(10 downto 8);
  rsrc1_s  <= dec_hi(7 downto 5);
  rdst     <= rdst_s;
  rsrc1    <= rsrc1_s;
  rsrc2    <= dec_hi(4 downto 2);
  two_word <= dec_hi(1);
  int_idx  <= dec_hi(0);
  imm16    <= lo_reg when use_hold = '1' else ram_q(15 downto 0);
  rd_out   <= rsrc1_s when swap_state = '1' else rdst_s;
end architecture;
