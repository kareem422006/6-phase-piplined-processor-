library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_ctrl_flush is
end entity;

architecture tb of tb_ctrl_flush is
  signal flush        : std_logic                     := '0';
  signal ex1_ctrl_in  : std_logic_vector(6 downto 0)  := (others => '0');
  signal ex2_ctrl_in  : std_logic_vector(15 downto 0) := (others => '0');
  signal m_ctrl_in    : std_logic_vector(3 downto 0)  := (others => '0');
  signal wb_ctrl_in   : std_logic_vector(4 downto 0)  := (others => '0');
  signal uses_rs1_in  : std_logic                     := '0';
  signal uses_rs2_in  : std_logic                     := '0';
  signal valid_in     : std_logic                     := '0';
  signal ex1_ctrl_out : std_logic_vector(6 downto 0);
  signal ex2_ctrl_out : std_logic_vector(15 downto 0);
  signal m_ctrl_out   : std_logic_vector(3 downto 0);
  signal wb_ctrl_out  : std_logic_vector(4 downto 0);
  signal uses_rs1_out : std_logic;
  signal uses_rs2_out : std_logic;
  signal valid_out    : std_logic;
begin
  dut: entity work.ctrl_flush
    port map (
      flush        => flush,
      ex1_ctrl_in  => ex1_ctrl_in,
      ex2_ctrl_in  => ex2_ctrl_in,
      m_ctrl_in    => m_ctrl_in,
      wb_ctrl_in   => wb_ctrl_in,
      uses_rs1_in  => uses_rs1_in,
      uses_rs2_in  => uses_rs2_in,
      valid_in     => valid_in,
      ex1_ctrl_out => ex1_ctrl_out,
      ex2_ctrl_out => ex2_ctrl_out,
      m_ctrl_out   => m_ctrl_out,
      wb_ctrl_out  => wb_ctrl_out,
      uses_rs1_out => uses_rs1_out,
      uses_rs2_out => uses_rs2_out,
      valid_out    => valid_out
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
    -- T01: flush='0' passes every non-zero input verbatim
    flush <= '0';
    ex1_ctrl_in <= "1010101";
    ex2_ctrl_in <= x"A55A";
    m_ctrl_in <= "1101";
    wb_ctrl_in <= "10110";
    uses_rs1_in <= '1';
    uses_rs2_in <= '1';
    valid_in <= '1';
    wait for 1 ns;
    check(ex1_ctrl_out = "1010101" and ex2_ctrl_out = x"A55A" and m_ctrl_out = "1101" and wb_ctrl_out = "10110" and uses_rs1_out = '1' and uses_rs2_out = '1' and valid_out = '1',
          "T01 pass-through failed");

    -- T02: flush='1' zeroes all 7 outputs
    flush <= '1';
    wait for 1 ns;
    check(ex1_ctrl_out = "0000000" and ex2_ctrl_out = x"0000" and m_ctrl_out = "0000" and wb_ctrl_out = "00000" and uses_rs1_out = '0' and uses_rs2_out = '0' and valid_out = '0',
          "T02 flush='1' did not zero all outputs");

    -- T03: flush='0', valid_in='0' sets valid_out='0'
    flush <= '0';
    valid_in <= '0';
    wait for 1 ns;
    check(valid_out = '0' and ex1_ctrl_out = "1010101", "T03 valid_in='0' failed");

    if errors = 0 then
      report "TB_RESULT ctrl_flush PASS" severity note;
    else
      report "TB_RESULT ctrl_flush FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
