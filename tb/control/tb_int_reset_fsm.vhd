library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_int_reset_fsm is
end entity;

architecture tb of tb_int_reset_fsm is
  constant CLK_PERIOD : time := 10 ns;

  signal clk            : std_logic := '0';
  signal rst_sync       : std_logic := '1';
  signal intr_pulse     : std_logic := '0';
  signal soft_int_en    : std_logic := '0';
  signal hw_int_en      : std_logic := '0';
  signal int_idx        : std_logic := '0';
  signal safe_for_hwint : std_logic := '0';
  signal pipe_empty     : std_logic := '0';
  signal reset_clr      : std_logic;
  signal drain          : std_logic;
  signal freeze         : std_logic;
  signal vec_sel        : std_logic;
  signal vec_type       : std_logic_vector(1 downto 0);
  signal saved_idx      : std_logic;
  signal vec_pc_load    : std_logic;
  signal hwint_pcsave   : std_logic;
  signal hwint_inject   : std_logic;
  signal done           : boolean   := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.int_reset_fsm
    port map (
      clk            => clk,
      rst_sync       => rst_sync,
      intr_pulse     => intr_pulse,
      soft_int_en    => soft_int_en,
      hw_int_en      => hw_int_en,
      int_idx        => int_idx,
      safe_for_hwint => safe_for_hwint,
      pipe_empty     => pipe_empty,
      reset_clr      => reset_clr,
      drain          => drain,
      freeze         => freeze,
      vec_sel        => vec_sel,
      vec_type       => vec_type,
      saved_idx      => saved_idx,
      vec_pc_load    => vec_pc_load,
      hwint_pcsave   => hwint_pcsave,
      hwint_inject   => hwint_inject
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

    procedure check_outs(
        constant rclr, drn, frz, vsel : std_logic;
        constant vtyp                 : std_logic_vector(1 downto 0);
        constant vpcl, pcs, inj       : std_logic;
        constant lbl                  : string
      ) is
    begin
      check(reset_clr = rclr and drain = drn and freeze = frz and vec_sel = vsel and vec_type = vtyp and vec_pc_load = vpcl and hwint_pcsave = pcs and hwint_inject = inj,
            lbl);
    end procedure;
  begin
    -- T01 & T06: Reset sequence S_RST0 (held while rst_sync=1, intr_pulse ignored) -> S_RST1 -> S_RUN
    wait until falling_edge(clk);
    rst_sync <= '1';
    intr_pulse <= '1';
    wait for 1 ns;
    check_outs('1', '0', '1', '1', VEC_RST, '0', '0', '0', "T01 S_RST0 outputs");
    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('1', '0', '1', '1', VEC_RST, '0', '0', '0', "T01 S_RST0 held");

    wait until falling_edge(clk);
    rst_sync <= '0';
    intr_pulse <= '0';
    safe_for_hwint <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '1', '0', VEC_RST, '1', '0', '0', "T01 S_RST1 outputs");

    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '0', '0', VEC_RST, '0', '0', '0', "T01/T06 S_RUN outputs");

    -- T02: Soft INT 0 and INT 1
    wait until falling_edge(clk);
    soft_int_en <= '1';
    int_idx <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '1', '1', VEC_SOFT, '0', '0', '0', "T02 INT0 S_INT_VEC");
    check(saved_idx = '0', "T02 saved_idx=0");

    wait until falling_edge(clk);
    soft_int_en <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '1', '0', VEC_RST, '1', '0', '0', "T02 INT0 S_VEC_LOAD");

    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '0', '0', VEC_RST, '0', '0', '0', "T02 INT0 back to S_RUN");

    wait until falling_edge(clk);
    soft_int_en <= '1';
    int_idx <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '1', '1', VEC_SOFT, '0', '0', '0', "T02 INT1 S_INT_VEC");
    check(saved_idx = '1', "T02 saved_idx=1");
    wait until falling_edge(clk);
    soft_int_en <= '0';
    wait until rising_edge(clk); -- S_VEC_LOAD
    wait until rising_edge(clk); -- S_RUN

    -- T03: HWINT while safe=0 -> latches intr_pending, waits until safe=1 -> S_DRAIN -> S_T0..S_T5 -> S_VEC_LOAD -> S_RUN
    wait until falling_edge(clk);
    safe_for_hwint <= '0';
    intr_pulse <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '0', '0', VEC_RST, '0', '0', '0', "T03 stays S_RUN when safe=0");

    wait until falling_edge(clk);
    intr_pulse <= '0';
    safe_for_hwint <= '1';
    pipe_empty <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '1', '1', '0', VEC_RST, '0', '0', '0', "T03 enters S_DRAIN");

    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '1', '1', '0', VEC_RST, '0', '0', '0', "T03 stays S_DRAIN while pipe_empty=0");

    wait until falling_edge(clk);
    pipe_empty <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '1', '0', VEC_RST, '0', '1', '0', "T03 S_T0");

    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '1', '0', VEC_RST, '0', '0', '1', "T03 S_T1");

    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '1', '0', VEC_RST, '0', '0', '0', "T03 S_T2");

    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '1', '0', VEC_RST, '0', '0', '0', "T03 S_T3");

    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '1', '0', VEC_RST, '0', '0', '0', "T03 S_T4");

    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '1', '1', VEC_INTR, '0', '0', '0', "T03 S_T5");

    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '1', '0', VEC_RST, '1', '0', '0', "T03 S_VEC_LOAD");

    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '0', '0', VEC_RST, '0', '0', '0', "T03 back to S_RUN");

    -- T04: rst_sync=1 mid-S_T3 immediately returns to S_RST0 and clears intr_pending
    wait until falling_edge(clk);
    intr_pulse <= '1';
    safe_for_hwint <= '1';
    pipe_empty <= '1';
    wait until rising_edge(clk); -- S_RUN (intr_pending set)
    wait until falling_edge(clk);
    intr_pulse <= '0';
    wait until rising_edge(clk); -- S_DRAIN
    wait until rising_edge(clk); -- S_T0
    wait until rising_edge(clk); -- S_T1
    wait until rising_edge(clk); -- S_T2
    wait until rising_edge(clk); -- S_T3
    wait until falling_edge(clk);
    rst_sync <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('1', '0', '1', '1', VEC_RST, '0', '0', '0', "T04 rst_sync mid-S_T3 -> S_RST0");

    wait until falling_edge(clk);
    rst_sync <= '0';
    wait until rising_edge(clk); -- S_RST1
    wait until rising_edge(clk); -- S_RUN

    -- T05: Simultaneous soft_int_en=1 and intr_pending=1, safe=1 -> soft_int_en wins
    wait until falling_edge(clk);
    intr_pulse <= '1';
    safe_for_hwint <= '0';
    wait until rising_edge(clk); -- intr_pending=1
    wait until falling_edge(clk);
    intr_pulse <= '0';
    safe_for_hwint <= '1';
    soft_int_en <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '0', '1', '1', VEC_SOFT, '0', '0', '0', "T05 soft_int_en wins");
    wait until falling_edge(clk);
    soft_int_en <= '0';
    wait until rising_edge(clk); -- S_VEC_LOAD
    wait until rising_edge(clk); -- S_RUN
    wait until rising_edge(clk);
    wait for 1 ns;
    check_outs('0', '1', '1', '0', VEC_RST, '0', '0', '0', "T05 intr_pending remained latched -> S_DRAIN");

    -- T07: hw_int_en is monitor-only
    wait until falling_edge(clk);
    hw_int_en <= '1';
    wait for 1 ns;
    check_outs('0', '1', '1', '0', VEC_RST, '0', '0', '0', "T07 hw_int_en toggle changed output");

    if errors = 0 then
      report "TB_RESULT int_reset_fsm PASS" severity note;
    else
      report "TB_RESULT int_reset_fsm FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
