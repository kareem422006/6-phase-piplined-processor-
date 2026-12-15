library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_dec_sel is
end entity;

architecture tb of tb_dec_sel is
  constant CLK_PERIOD : time := 10 ns;

  signal clk        : std_logic                     := '0';
  signal clr        : std_logic                     := '0';
  signal ram_q      : std_logic_vector(31 downto 0) := (others => '0');
  signal hold_latch : std_logic                     := '0';
  signal use_hold   : std_logic                     := '0';
  signal w1_en      : std_logic                     := '0';
  signal wait_imm   : std_logic                     := '0';
  signal swap_state : std_logic                     := '0';
  signal opcode     : std_logic_vector(4 downto 0);
  signal rdst       : std_logic_vector(2 downto 0);
  signal rsrc1      : std_logic_vector(2 downto 0);
  signal rsrc2      : std_logic_vector(2 downto 0);
  signal two_word   : std_logic;
  signal int_idx    : std_logic;
  signal imm16      : std_logic_vector(15 downto 0);
  signal rd_out     : std_logic_vector(2 downto 0);
  signal done       : boolean                       := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.dec_sel
    port map (
      clk        => clk,
      clr        => clr,
      ram_q      => ram_q,
      hold_latch => hold_latch,
      use_hold   => use_hold,
      w1_en      => w1_en,
      wait_imm   => wait_imm,
      swap_state => swap_state,
      opcode     => opcode,
      rdst       => rdst,
      rsrc1      => rsrc1,
      rsrc2      => rsrc2,
      two_word   => two_word,
      int_idx    => int_idx,
      imm16      => imm16,
      rd_out     => rd_out
    );

  p_stim: process
    variable errors : natural := 0;

    procedure check(cond : boolean; msg : string) is
    begin
      if not cond then
        report "FAIL: " & msg severity error;
        errors := errors + 1;
      end if;
    end procedure;
  begin
    -- T01: Normal 1-word pass-through
    -- opcode="01000" (ADD), rdst="001", rsrc1="010", rsrc2="011", 2w='0', idx='1'
    -- dec_hi = "01000_001_010_011_0_1" = x"414D"
    ram_q <= x"414D" & x"BEEF";
    use_hold <= '0';
    wait_imm <= '0';
    swap_state <= '0';
    wait for 1 ns;
    check(opcode = "01000" and rdst = "001" and rsrc1 = "010" and rsrc2 = "011" and two_word = '0' and int_idx = '1' and imm16 = x"BEEF" and rd_out = "001",
          "T01 pass-through failed");

    -- T02: hold_latch captures ram_q, then use_hold=1 outputs held word even as ram_q changes
    wait until falling_edge(clk);
    hold_latch <= '1';
    wait until rising_edge(clk);
    wait until falling_edge(clk);
    hold_latch <= '0';
    use_hold <= '1';
    ram_q <= x"0000" & x"0000";
    wait for 1 ns;
    check(opcode = "01000" and rdst = "001" and imm16 = x"BEEF",
          "T02 hold_latch/use_hold failed");

    -- T03: w1_en captures Word 1 header, then wait_imm=1 combines Word 1 header with Word 2 imm16 from ram_q
    -- Word 1: opcode="10010" (LDM), rdst="100", rsrc1="101", rsrc2="110", 2w='1', idx='0'
    -- dec_hi = "10010_100_101_110_1_0" = x"94BA"
    wait until falling_edge(clk);
    use_hold <= '0';
    ram_q <= x"94BA" & x"0000";
    w1_en <= '1';
    wait until rising_edge(clk);
    wait until falling_edge(clk);
    w1_en <= '0';
    wait_imm <= '1';
    ram_q <= x"0000" & x"1234";
    wait for 1 ns;
    check(opcode = "10010" and rdst = "100" and rsrc1 = "101" and rsrc2 = "110" and two_word = '1' and int_idx = '0' and imm16 = x"1234",
          "T03 w1_en/wait_imm failed");

    -- T04: Simultaneous use_hold=1 + wait_imm=1
    wait until falling_edge(clk);
    ram_q <= x"0000" & x"ABCD";
    hold_latch <= '1';
    wait until rising_edge(clk);
    wait until falling_edge(clk);
    hold_latch <= '0';
    use_hold <= '1';
    ram_q <= x"FFFF" & x"9999";
    wait for 1 ns;
    check(opcode = "10010" and rdst = "100" and imm16 = x"ABCD",
          "T04 simultaneous use_hold + wait_imm failed");

    -- T05: swap_state=1 switches rd_out from rdst to rsrc1
    swap_state <= '1';
    wait for 1 ns;
    check(rd_out = "101", "T05 swap_state=1 did not select rsrc1");

    -- T06: clr zeroes both internal registers
    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(opcode = "00000" and rdst = "000" and imm16 = x"0000",
          "T06 clr did not zero internal registers");

    if errors = 0 then
      report "TB_RESULT dec_sel PASS" severity note;
    else
      report "TB_RESULT dec_sel FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
