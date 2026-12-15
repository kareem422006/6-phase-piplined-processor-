library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity dec_sel is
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
  signal inst_hold_reg : std_logic_vector(31 downto 0) := (others => '0');
  signal word1_reg     : std_logic_vector(15 downto 0) := (others => '0');
  signal eff_inst      : std_logic_vector(31 downto 0);
  signal dec_hi        : std_logic_vector(15 downto 0);
  signal rdst_s        : std_logic_vector(2 downto 0);
  signal rsrc1_s       : std_logic_vector(2 downto 0);
begin
  eff_inst <= inst_hold_reg when use_hold = '1' else ram_q;

  p_regs: process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        inst_hold_reg <= (others => '0');
        word1_reg <= (others => '0');
      else
        if hold_latch = '1' then
          inst_hold_reg <= ram_q;
        end if;
        if w1_en = '1' then
          word1_reg <= eff_inst(31 downto 16);
        end if;
      end if;
    end if;
  end process;

  dec_hi   <= word1_reg when wait_imm = '1' else eff_inst(31 downto 16);
  opcode   <= dec_hi(15 downto 11);
  rdst_s   <= dec_hi(10 downto 8);
  rsrc1_s  <= dec_hi(7 downto 5);
  rdst     <= rdst_s;
  rsrc1    <= rsrc1_s;
  rsrc2    <= dec_hi(4 downto 2);
  two_word <= dec_hi(1);
  int_idx  <= dec_hi(0);
  imm16    <= eff_inst(15 downto 0);
  rd_out   <= rsrc1_s when swap_state = '1' else rdst_s;
end architecture;
