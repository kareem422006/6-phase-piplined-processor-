library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_alu is
end entity;

architecture tb of tb_alu is
  signal a        : std_logic_vector(31 downto 0) := (others => '0');
  signal b        : std_logic_vector(31 downto 0) := (others => '0');
  signal alu_func : std_logic_vector(3 downto 0)  := ALU_ADD;
  signal res      : std_logic_vector(31 downto 0);
  signal z        : std_logic;
  signal n        : std_logic;
  signal c        : std_logic;
begin
  dut: entity work.alu
    port map (
      a        => a,
      b        => b,
      alu_func => alu_func,
      res      => res,
      z        => z,
      n        => n,
      c        => c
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
    -- T01: ADD normal, zero, negative, overflow carry
    alu_func <= ALU_ADD;
    a <= x"00000005";
    b <= x"00000007";
    wait for 1 ns;
    check(res = x"0000000C" and z = '0' and n = '0' and c = '0', "T01 ADD normal failed");

    a <= x"00000000";
    b <= x"00000000";
    wait for 1 ns;
    check(res = x"00000000" and z = '1' and n = '0' and c = '0', "T01 ADD zero failed");

    a <= x"80000000";
    b <= x"00000001";
    wait for 1 ns;
    check(res = x"80000001" and z = '0' and n = '1' and c = '0', "T01 ADD negative failed");

    a <= x"FFFFFFFF";
    b <= x"00000001";
    wait for 1 ns;
    check(res = x"00000000" and z = '1' and n = '0' and c = '1', "T01 ADD overflow failed");

    -- T02: SUB equal (Z=1, C=0), a>b (C=0), a<b (C=1, N=1)
    alu_func <= ALU_SUB;
    a <= x"12345678";
    b <= x"12345678";
    wait for 1 ns;
    check(res = x"00000000" and z = '1' and n = '0' and c = '0', "T02 SUB equal failed");

    a <= x"00000010";
    b <= x"00000003";
    wait for 1 ns;
    check(res = x"0000000D" and z = '0' and n = '0' and c = '0', "T02 SUB a>b failed");

    a <= x"00000003";
    b <= x"00000005";
    wait for 1 ns;
    check(res = x"FFFFFFFE" and z = '0' and n = '1' and c = '1', "T02 SUB a<b failed");

    -- T03: AND non-zero & zero
    alu_func <= ALU_AND;
    a <= x"F0F0F0F0";
    b <= x"0FF00FF0";
    wait for 1 ns;
    check(res = x"00F000F0" and z = '0' and n = '0' and c = '0', "T03 AND non-zero failed");

    a <= x"AAAAAAAA";
    b <= x"55555555";
    wait for 1 ns;
    check(res = x"00000000" and z = '1' and n = '0' and c = '0', "T03 AND zero failed");

    -- T04: NOT 0x00000000, 0xFFFFFFFF, 0xA5A55A5A
    alu_func <= ALU_NOT;
    a <= x"00000000";
    wait for 1 ns;
    check(res = x"FFFFFFFF" and z = '0' and n = '1' and c = '0', "T04 NOT 0 failed");

    a <= x"FFFFFFFF";
    wait for 1 ns;
    check(res = x"00000000" and z = '1' and n = '0' and c = '0', "T04 NOT F failed");

    a <= x"A5A55A5A";
    wait for 1 ns;
    check(res = x"5A5AA5A5" and z = '0' and n = '0' and c = '0', "T04 NOT A5 failed");

    -- T05: INC normal, 0x7FFFFFFF -> 0x80000000 (N=1, C=0), 0xFFFFFFFF -> 0 (Z=1, C=1)
    alu_func <= ALU_INC;
    a <= x"00000009";
    wait for 1 ns;
    check(res = x"0000000A" and z = '0' and n = '0' and c = '0', "T05 INC normal failed");

    a <= x"7FFFFFFF";
    wait for 1 ns;
    check(res = x"80000000" and z = '0' and n = '1' and c = '0', "T05 INC 7FFFFFFF failed");

    a <= x"FFFFFFFF";
    wait for 1 ns;
    check(res = x"00000000" and z = '1' and n = '0' and c = '1', "T05 INC FFFFFFFF failed");

    -- T06: SHL shamt=0 (C=0), shamt=1 (C=a(31)), shamt=4 (C=a(28)), shamt=31 (C=a(1)), ignores b(31:5)
    alu_func <= ALU_SHL;
    a <= x"80000002";
    b <= x"FFFFFFE0";
    wait for 1 ns; -- b(4:0)=0
    check(res = x"80000002" and z = '0' and n = '1' and c = '0', "T06 SHL shamt=0 failed");

    a <= x"80000001";
    b <= x"00000001";
    wait for 1 ns;
    check(res = x"00000002" and z = '0' and n = '0' and c = '1', "T06 SHL shamt=1 failed");

    a <= x"10000001";
    b <= x"00000004";
    wait for 1 ns; -- a(28)=1
    check(res = x"00000010" and z = '0' and n = '0' and c = '1', "T06 SHL shamt=4 failed");

    a <= x"00000002";
    b <= x"0000001F";
    wait for 1 ns; -- a(1)=1
    check(res = x"00000000" and z = '1' and n = '0' and c = '1', "T06 SHL shamt=31 failed");

    -- T07: SHR shamt=0, 1, 4, 31 (logical zero-fill, C=0)
    alu_func <= ALU_SHR;
    a <= x"80000000";
    b <= x"00000000";
    wait for 1 ns;
    check(res = x"80000000" and n = '1' and c = '0', "T07 SHR shamt=0 failed");

    b <= x"00000001";
    wait for 1 ns;
    check(res = x"40000000" and n = '0' and c = '0', "T07 SHR shamt=1 failed");

    b <= x"00000004";
    wait for 1 ns;
    check(res = x"08000000" and c = '0', "T07 SHR shamt=4 failed");

    b <= x"0000001F";
    wait for 1 ns;
    check(res = x"00000001" and z = '0' and c = '0', "T07 SHR shamt=31 failed");

    -- T08: PSA and PSB
    a <= x"11112222";
    b <= x"33334444";
    alu_func <= ALU_PSA;
    wait for 1 ns;
    check(res = x"11112222" and c = '0', "T08 PSA failed");

    alu_func <= ALU_PSB;
    wait for 1 ns;
    check(res = x"33334444" and c = '0', "T08 PSB failed");

    if errors = 0 then
      report "TB_RESULT alu PASS" severity note;
    else
      report "TB_RESULT alu FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
