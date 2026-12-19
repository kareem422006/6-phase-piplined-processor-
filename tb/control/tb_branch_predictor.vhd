library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_branch_predictor is
end entity;

architecture tb of tb_branch_predictor is
  constant CLK_PERIOD : time := 10 ns;

  signal clk           : std_logic                     := '0';
  signal clr           : std_logic                     := '0';
  signal fetch_pc      : std_logic_vector(11 downto 0) := (others => '0');
  signal pred_taken    : std_logic;
  signal pred_target   : std_logic_vector(11 downto 0);
  signal upd_en        : std_logic                     := '0';
  signal upd_false_hit : std_logic                     := '0';
  signal upd_pc        : std_logic_vector(11 downto 0) := (others => '0');
  signal upd_taken     : std_logic                     := '0';
  signal upd_target    : std_logic_vector(11 downto 0) := (others => '0');
  signal done          : boolean                       := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.branch_predictor
    generic map (IDX_W => 2)
    port map (
      clk           => clk,
      clr           => clr,
      fetch_pc      => fetch_pc,
      pred_taken    => pred_taken,
      pred_target   => pred_target,
      upd_en        => upd_en,
      upd_false_hit => upd_false_hit,
      upd_pc        => upd_pc,
      upd_taken     => upd_taken,
      upd_target    => upd_target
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

    procedure do_update(
        constant en    : std_logic;
        constant fhit  : std_logic;
        constant pc_v  : std_logic_vector(11 downto 0);
        constant tkn   : std_logic;
        constant tgt   : std_logic_vector(11 downto 0)
      ) is
    begin
      wait until falling_edge(clk);
      upd_en        <= en;
      upd_false_hit <= fhit;
      upd_pc        <= pc_v;
      upd_taken     <= tkn;
      upd_target    <= tgt;
      wait until rising_edge(clk);
      wait until falling_edge(clk);
      upd_en        <= '0';
      upd_false_hit <= '0';
    end procedure;
  begin
    -- T01: Reset clears valid_arr, miss outputs pred_taken='0'
    wait until falling_edge(clk);
    clr <= '1';
    fetch_pc <= x"021";
    wait until rising_edge(clk);
    wait until falling_edge(clk);
    clr <= '0';
    wait for 1 ns;
    check(pred_taken = '0', "T01 after reset pred_taken should be 0");

    -- T02: Not-taken miss does NOT allocate BTB slot
    do_update('1', '0', x"021", '0', x"050");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '0', "T02 not-taken miss must not allocate");

    -- T03: Taken miss allocates slot at state 10 (WT) and predicts taken with target
    do_update('1', '0', x"021", '1', x"050");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '1' and pred_target = x"050", "T03 taken miss should allocate WT=10 with target 0x050");

    -- T04: Full 2-bit saturation:
    -- Currently 10 (WT). Taken -> 11 (ST) -> 11 (ST)
    do_update('1', '0', x"021", '1', x"050");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '1', "T04 WT->ST should predict taken");

    do_update('1', '0', x"021", '1', x"050");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '1', "T04 ST->ST should predict taken");

    -- Not-taken from ST: ST(11)->WT(10) still T
    do_update('1', '0', x"021", '0', x"050");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '1', "T04 ST->WT must still predict taken");

    -- Not-taken from WT: WT(10)->WNT(01) now NT
    do_update('1', '0', x"021", '0', x"050");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '0', "T04 WT->WNT must predict not taken");

    -- Not-taken from WNT: WNT(01)->SNT(00)->SNT(00)
    do_update('1', '0', x"021", '0', x"050");
    do_update('1', '0', x"021", '0', x"050");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '0', "T04 SNT must predict not taken");

    -- Taken from SNT: SNT(00)->WNT(01) still NT -> WT(10) now T
    do_update('1', '0', x"021", '1', x"060");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '0', "T04 SNT->WNT must still predict not taken");

    do_update('1', '0', x"021", '1', x"060");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '1' and pred_target = x"060", "T04 WNT->WT must predict taken with target 0x060");

    -- T05: Full 10-bit tag check (same 2-bit index 01, different upper tag)
    fetch_pc <= x"121";
    wait for 1 ns;
    check(pred_taken = '0', "T05 different tag at same index must miss");

    -- Not-taken miss at aliased PC 0x121 must NOT evict existing 0x021 entry
    do_update('1', '0', x"121", '0', x"100");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '1' and pred_target = x"060", "T05 not-taken miss on aliased tag evicted 0x021");

    -- T06: Target update on taken hit changes pred_target cleanly
    do_update('1', '0', x"021", '1', x"2AA");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '1' and pred_target = x"2AA", "T06 target update on taken hit failed");

    -- T07: upd_false_hit='1' invalidates matching BTB entry (does not touch non-matching tag)
    do_update('0', '1', x"121", '0', x"000");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '1', "T07 false_hit on non-matching tag must not invalidate 0x021");

    do_update('0', '1', x"021", '0', x"000");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '0', "T07 false_hit on matching tag must invalidate 0x021");

    -- T08: clr='1' invalidates all entries
    do_update('1', '0', x"020", '1', x"111");
    do_update('1', '0', x"021", '1', x"222");
    do_update('1', '0', x"022", '1', x"333");
    do_update('1', '0', x"023", '1', x"444");
    fetch_pc <= x"023";
    wait for 1 ns;
    check(pred_taken = '1' and pred_target = x"444", "T08 setup 0x023 failed");

    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait until falling_edge(clk);
    clr <= '0';
    fetch_pc <= x"020";
    wait for 1 ns;
    check(pred_taken = '0', "T08 clr did not invalidate 0x020");
    fetch_pc <= x"021";
    wait for 1 ns;
    check(pred_taken = '0', "T08 clr did not invalidate 0x021");
    fetch_pc <= x"022";
    wait for 1 ns;
    check(pred_taken = '0', "T08 clr did not invalidate 0x022");
    fetch_pc <= x"023";
    wait for 1 ns;
    check(pred_taken = '0', "T08 clr did not invalidate 0x023");

    if errors = 0 then
      report "TB_RESULT branch_predictor PASS" severity note;
    else
      report "TB_RESULT branch_predictor FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
