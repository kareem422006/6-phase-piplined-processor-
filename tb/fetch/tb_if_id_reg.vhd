library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_if_id_reg is
end entity;

architecture tb of tb_if_id_reg is
  constant CLK_PERIOD : time := 10 ns;

  signal clk         : std_logic                     := '0';
  signal clr         : std_logic                     := '0';
  signal flush       : std_logic                     := '0';
  signal en          : std_logic                     := '0';
  signal pc_save_en  : std_logic                     := '0';
  signal pc_ret_in        : std_logic_vector(31 downto 0) := (others => '0');
  signal valid_in         : std_logic                     := '0';
  signal pred_taken_in    : std_logic                     := '0';
  signal pred_target_in   : std_logic_vector(11 downto 0) := (others => '0');
  signal ifid_pc_ret      : std_logic_vector(31 downto 0);
  signal ifid_valid       : std_logic;
  signal ifid_pred_taken  : std_logic;
  signal ifid_pred_target : std_logic_vector(11 downto 0);
  signal done             : boolean                       := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.if_id_reg
    port map (
      clk         => clk,
      clr         => clr,
      flush       => flush,
      en          => en,
      pc_save_en  => pc_save_en,
      pc_ret_in        => pc_ret_in,
      valid_in         => valid_in,
      pred_taken_in    => pred_taken_in,
      pred_target_in   => pred_target_in,
      ifid_pc_ret      => ifid_pc_ret,
      ifid_valid       => ifid_valid,
      ifid_pred_taken  => ifid_pred_taken,
      ifid_pred_target => ifid_pred_target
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
    -- T01: en='1' loads both pc_ret and valid
    wait until falling_edge(clk);
    clr <= '0';
    flush <= '0';
    en <= '1';
    pc_save_en <= '0';
    pc_ret_in <= x"00000010";
    valid_in <= '1';
    pred_taken_in <= '1';
    pred_target_in <= x"123";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ifid_pc_ret = x"00000010" and ifid_valid = '1' and ifid_pred_taken = '1' and ifid_pred_target = x"123",
          "T01 en='1' load failed");

    -- T02: en='0', flush='0', pc_save_en='0' holds both
    wait until falling_edge(clk);
    en <= '0';
    pc_ret_in <= x"00000020";
    valid_in <= '0';
    pred_taken_in <= '0';
    pred_target_in <= x"456";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ifid_pc_ret = x"00000010" and ifid_valid = '1' and ifid_pred_taken = '1' and ifid_pred_target = x"123",
          "T02 hold failed");

    -- T03: flush='1', en='0', pc_save_en='0' zeroes valid and holds pc_ret/pred (D-06)
    wait until falling_edge(clk);
    flush <= '1';
    pc_ret_in <= x"00000030";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ifid_valid = '0' and ifid_pc_ret = x"00000010" and ifid_pred_taken = '1' and ifid_pred_target = x"123",
          "T03 flush+hold pc_ret/pred failed");

    -- T04: flush='1', pc_save_en='1' zeroes valid and loads pc_ret_in (HWINT S_T0)
    wait until falling_edge(clk);
    flush <= '1';
    en <= '0';
    pc_save_en <= '1';
    pc_ret_in <= x"00000040";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ifid_valid = '0' and ifid_pc_ret = x"00000040", "T04 flush+pc_save_en failed");

    -- T05: flush='1', en='1' zeroes valid and pred_taken (flush beats en)
    wait until falling_edge(clk);
    flush <= '1';
    en <= '1';
    pc_save_en <= '0';
    valid_in <= '1';
    pred_taken_in <= '1';
    pc_ret_in <= x"00000050";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ifid_valid = '0' and ifid_pred_taken = '0', "T05 flush='1' did not beat en='1'");

    -- T06: clr='1' beats all and zeroes all
    wait until falling_edge(clk);
    clr <= '1';
    flush <= '0';
    en <= '1';
    pc_save_en <= '1';
    valid_in <= '1';
    pred_taken_in <= '1';
    pred_target_in <= x"789";
    pc_ret_in <= x"00000060";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ifid_valid = '0' and ifid_pc_ret = x"00000000" and ifid_pred_taken = '0' and ifid_pred_target = x"000",
          "T06 clr='1' did not beat all");

    if errors = 0 then
      report "TB_RESULT if_id_reg PASS" severity note;
    else
      report "TB_RESULT if_id_reg FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
