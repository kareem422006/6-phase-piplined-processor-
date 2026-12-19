library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_ea_adder is
end entity;

architecture tb of tb_ea_adder is
  signal ex1_res  : std_logic_vector(11 downto 0) := (others => '0');
  signal b_fwd    : std_logic_vector(11 downto 0) := (others => '0');
  signal imm12    : std_logic_vector(11 downto 0) := (others => '0');
  signal sp_old   : std_logic_vector(11 downto 0) := x"FFF";
  signal sp_next  : std_logic_vector(11 downto 0) := x"FFE";
  signal ea_sel   : std_logic                     := '0';
  signal addr_src : std_logic_vector(1 downto 0)  := ADDR_SP_OLD;
  signal mem_addr : std_logic_vector(11 downto 0);
begin
  dut: entity work.ea_adder
    port map (
      ex1_res  => ex1_res,
      b_fwd    => b_fwd,
      imm12    => imm12,
      sp_old   => sp_old,
      sp_next  => sp_next,
      ea_sel   => ea_sel,
      addr_src => addr_src,
      mem_addr => mem_addr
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
    -- T01: addr_src="00" -> sp_old
    addr_src <= ADDR_SP_OLD;
    wait for 1 ns;
    check(mem_addr = x"FFF", "T01 addr_src=00 failed");

    -- T02: addr_src="10" -> sp_next
    addr_src <= ADDR_SP_NEXT;
    wait for 1 ns;
    check(mem_addr = x"FFE", "T02 addr_src=10 failed");

    -- T03: addr_src="01", ea_sel='0' (LDD) positive and negative (-4 = 0xFFC) offsets
    addr_src <= ADDR_EA;
    ea_sel <= '0';
    ex1_res <= x"100";
    b_fwd <= x"200";
    imm12 <= x"010";
    wait for 1 ns;
    check(mem_addr = x"110", "T03 LDD positive offset failed");

    imm12 <= x"FFC"; -- -4
    wait for 1 ns;
    check(mem_addr = x"0FC", "T03 LDD negative offset failed");

    -- T04: addr_src="01", ea_sel='1' (STD) positive and wrap-around 12-bit offsets
    ea_sel <= '1';
    imm12 <= x"020";
    wait for 1 ns;
    check(mem_addr = x"220", "T04 STD positive offset failed");

    b_fwd <= x"FF0";
    imm12 <= x"020";
    wait for 1 ns;
    check(mem_addr = x"010", "T04 STD 12-bit wrap-around failed");

    -- T05: addr_src="11" -> 0x000
    addr_src <= ADDR_ZERO;
    wait for 1 ns;
    check(mem_addr = x"000", "T05 addr_src=11 failed");

    if errors = 0 then
      report "TB_RESULT ea_adder PASS" severity note;
    else
      report "TB_RESULT ea_adder FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
