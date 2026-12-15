library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_ram_addr_mux is
end entity;

architecture tb of tb_ram_addr_mux is
  signal pc_addr  : std_logic_vector(11 downto 0) := x"111";
  signal vec_addr : std_logic_vector(11 downto 0) := x"222";
  signal mem_addr : std_logic_vector(11 downto 0) := x"333";
  signal vec_sel  : std_logic                     := '0';
  signal mem_op   : std_logic                     := '0';
  signal ram_addr : std_logic_vector(11 downto 0);
begin
  dut: entity work.ram_addr_mux
    port map (
      pc_addr  => pc_addr,
      vec_addr => vec_addr,
      mem_addr => mem_addr,
      vec_sel  => vec_sel,
      mem_op   => mem_op,
      ram_addr => ram_addr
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
    -- T01: 00 -> pc_addr
    vec_sel <= '0';
    mem_op <= '0';
    wait for 1 ns;
    check(ram_addr = x"111", "T01 00 did not select pc_addr");

    -- T02: vec_sel='1', mem_op='0' -> vec_addr
    vec_sel <= '1';
    mem_op <= '0';
    wait for 1 ns;
    check(ram_addr = x"222", "T02 vec_sel='1' did not select vec_addr");

    -- T03: vec_sel='0', mem_op='1' -> mem_addr
    vec_sel <= '0';
    mem_op <= '1';
    wait for 1 ns;
    check(ram_addr = x"333", "T03 mem_op='1' did not select mem_addr");

    -- T04: vec_sel='1', mem_op='1' -> mem_addr (mem_op wins)
    vec_sel <= '1';
    mem_op <= '1';
    wait for 1 ns;
    check(ram_addr = x"333", "T04 mem_op did not beat vec_sel");

    if errors = 0 then
      report "TB_RESULT ram_addr_mux PASS" severity note;
    else
      report "TB_RESULT ram_addr_mux FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
