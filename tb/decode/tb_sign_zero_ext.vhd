library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_sign_zero_ext is
end entity;

architecture tb of tb_sign_zero_ext is
  signal imm16  : std_logic_vector(15 downto 0) := (others => '0');
  signal ext_op : std_logic                     := '0';
  signal imm32  : std_logic_vector(31 downto 0);
begin
  dut: entity work.sign_zero_ext
    port map (
      imm16  => imm16,
      ext_op => ext_op,
      imm32  => imm32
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
    -- T01: Positive 0x7FFF sign-ext -> 0x00007FFF
    imm16 <= x"7FFF";
    ext_op <= '0';
    wait for 1 ns;
    check(imm32 = x"00007FFF", "T01 0x7FFF sign-ext failed");

    -- T02: Negative 0x8000 sign-ext -> 0xFFFF8000
    imm16 <= x"8000";
    ext_op <= '0';
    wait for 1 ns;
    check(imm32 = x"FFFF8000", "T02 0x8000 sign-ext failed");

    -- T03: 0xFFFF sign-ext -> 0xFFFFFFFF
    imm16 <= x"FFFF";
    ext_op <= '0';
    wait for 1 ns;
    check(imm32 = x"FFFFFFFF", "T03 0xFFFF sign-ext failed");

    -- T04: 0x8000 zero-ext -> 0x00008000
    imm16 <= x"8000";
    ext_op <= '1';
    wait for 1 ns;
    check(imm32 = x"00008000", "T04 0x8000 zero-ext failed");

    -- T05: 0xFFFF zero-ext -> 0x0000FFFF
    imm16 <= x"FFFF";
    ext_op <= '1';
    wait for 1 ns;
    check(imm32 = x"0000FFFF", "T05 0xFFFF zero-ext failed");

    if errors = 0 then
      report "TB_RESULT sign_zero_ext PASS" severity note;
    else
      report "TB_RESULT sign_zero_ext FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
