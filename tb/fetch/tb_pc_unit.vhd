library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_pc_unit is
end entity;

architecture tb of tb_pc_unit is
  constant CLK_PERIOD : time := 10 ns;

  signal clk          : std_logic                     := '0';
  signal clr          : std_logic                     := '0';
  signal pc_en        : std_logic                     := '0';
  signal taken        : std_logic                     := '0';
  signal br_target    : std_logic_vector(11 downto 0) := (others => '0');
  signal load_q       : std_logic                     := '0';
  signal q_addr       : std_logic_vector(11 downto 0) := (others => '0');
  signal hwint_pcsave : std_logic                     := '0';
  signal pred_taken   : std_logic                     := '0';
  signal pred_target  : std_logic_vector(11 downto 0) := (others => '0');
  signal pc           : std_logic_vector(31 downto 0);
  signal pc_ret       : std_logic_vector(31 downto 0);
  signal done         : boolean                       := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.pc_unit
    port map (
      clk          => clk,
      clr          => clr,
      pc_en        => pc_en,
      taken        => taken,
      br_target    => br_target,
      load_q       => load_q,
      q_addr       => q_addr,
      hwint_pcsave => hwint_pcsave,
      pred_taken   => pred_taken,
      pred_target  => pred_target,
      pc           => pc,
      pc_ret       => pc_ret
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
    -- T01: clr zeroes pc
    wait until falling_edge(clk);
    clr <= '1';
    pc_en <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(pc = x"00000000", "T01 clr did not zero pc");

    -- T02: pc_en='1' increments 0->1->2; pc_ret = pc+1
    wait until falling_edge(clk);
    clr <= '0';
    pc_en <= '1';
    wait for 1 ns;
    check(pc_ret = x"00000001", "T02 pc_ret should be 1 when pc=0");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(pc = x"00000001", "T02 pc did not increment to 1");
    check(pc_ret = x"00000002", "T02 pc_ret should be 2 when pc=1");

    wait until rising_edge(clk);
    wait for 1 ns;
    check(pc = x"00000002", "T02 pc did not increment to 2");

    -- T03: pc_en='0' holds pc
    wait until falling_edge(clk);
    pc_en <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(pc = x"00000002", "T03 pc_en='0' did not hold pc");

    -- T04: taken='1' loads zext(br_target) even if pc_en='0'
    wait until falling_edge(clk);
    pc_en <= '0';
    taken <= '1';
    br_target <= x"234";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(pc = x"00000234", "T04 taken='1' did not load br_target");

    -- T05: load_q='1' beats taken='1' and loads zext(q_addr)
    wait until falling_edge(clk);
    taken <= '1';
    br_target <= x"111";
    load_q <= '1';
    q_addr <= x"ABC";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(pc = x"00000ABC", "T05 load_q='1' did not beat taken='1'");

    -- T06: clr='1' beats load_q and taken
    wait until falling_edge(clk);
    clr <= '1';
    load_q <= '1';
    taken <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(pc = x"00000000", "T06 clr='1' did not beat load_q and taken");

    -- T07: hwint_pcsave='1' switches pc_ret combinationally from PC+1 to PC
    wait until falling_edge(clk);
    clr <= '0';
    load_q <= '0';
    taken <= '0';
    pc_en <= '1';
    wait until rising_edge(clk); -- pc = 1
    wait until falling_edge(clk);
    pc_en <= '0';
    hwint_pcsave <= '0';
    wait for 1 ns;
    check(pc = x"00000001" and pc_ret = x"00000002", "T07 hwint_pcsave=0 should output PC+1");

    hwint_pcsave <= '1';
    wait for 1 ns;
    check(pc_ret = x"00000001", "T07 hwint_pcsave=1 should output PC");

    -- T08: pred_taken='1' redirects PC when pc_en='1', keeps pc_ret = PC+1
    wait until falling_edge(clk);
    hwint_pcsave <= '0';
    pc_en <= '1';
    pred_taken <= '1';
    pred_target <= x"055";
    wait for 1 ns;
    check(pc_ret = x"00000002", "T08 pc_ret must stay PC+1 when pred_taken='1'");
    wait until rising_edge(clk);
    wait for 1 ns;
    check(pc = x"00000055", "T08 pred_taken='1' with pc_en='1' did not redirect PC");

    -- T09: pred_taken='1' blocked when pc_en='0'
    wait until falling_edge(clk);
    pc_en <= '0';
    pred_target <= x"077";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(pc = x"00000055", "T09 pred_taken='1' must be blocked when pc_en='0'");

    -- T10: EX2 recovery (taken='1') beats pred_taken='1'
    wait until falling_edge(clk);
    pc_en <= '1';
    pred_taken <= '1';
    pred_target <= x"088";
    taken <= '1';
    br_target <= x"099";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(pc = x"00000099", "T10 taken='1' did not override pred_taken='1'");

    if errors = 0 then
      report "TB_RESULT pc_unit PASS" severity note;
    else
      report "TB_RESULT pc_unit FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
