library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity tb_alu_ctrl is
end entity;

architecture tb of tb_alu_ctrl is
  signal alu_op   : std_logic_vector(3 downto 0) := (others => '0');
  signal alu_func : std_logic_vector(3 downto 0);
begin
  dut: entity work.alu_ctrl
    port map (
      alu_op   => alu_op,
      alu_func => alu_func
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
    -- T01: All 9 valid ALU_* codes map cleanly
    for i in 0 to 8 loop
      alu_op <= std_logic_vector(to_unsigned(i, 4));
      wait for 1 ns;
      check(alu_func = std_logic_vector(to_unsigned(i, 4)), "T01 valid code mismatch");
    end loop;

    -- T02: All 7 unused codes (1001..1111) map to ALU_PSA
    for i in 9 to 15 loop
      alu_op <= std_logic_vector(to_unsigned(i, 4));
      wait for 1 ns;
      check(alu_func = ALU_PSA, "T02 unused code did not map to ALU_PSA");
    end loop;

    if errors = 0 then
      report "TB_RESULT alu_ctrl PASS" severity note;
    else
      report "TB_RESULT alu_ctrl FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
