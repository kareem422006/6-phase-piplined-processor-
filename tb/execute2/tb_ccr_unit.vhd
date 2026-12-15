library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_ccr_unit is
end entity;

architecture tb of tb_ccr_unit is
  constant CLK_PERIOD : time := 10 ns;

  signal clk         : std_logic                    := '0';
  signal clr         : std_logic                    := '0';
  signal z_in        : std_logic                    := '0';
  signal n_in        : std_logic                    := '0';
  signal c_in        : std_logic                    := '0';
  signal flag_we     : std_logic_vector(1 downto 0) := "00";
  signal set_c       : std_logic                    := '0';
  signal clr_flg_eff : std_logic                    := '0';
  signal flg_sel     : std_logic_vector(1 downto 0) := "00";
  signal save_ccr    : std_logic                    := '0';
  signal rti_en      : std_logic                    := '0';
  signal ccr         : std_logic_vector(3 downto 0);
  signal saved_ccr   : std_logic_vector(3 downto 0);
  signal done        : boolean                      := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.ccr_unit
    port map (
      clk         => clk,
      clr         => clr,
      z_in        => z_in,
      n_in        => n_in,
      c_in        => c_in,
      flag_we     => flag_we,
      set_c       => set_c,
      clr_flg_eff => clr_flg_eff,
      flg_sel     => flg_sel,
      save_ccr    => save_ccr,
      rti_en      => rti_en,
      ccr         => ccr,
      saved_ccr   => saved_ccr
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
    -- T01: clr zeroes both
    wait until falling_edge(clk);
    clr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0000" and saved_ccr = "0000", "T01 clr failed");

    -- T02: flag_we="01" updates Z,N only (preserves C); flag_we="11" updates Z,N,C
    wait until falling_edge(clk);
    clr <= '0';
    z_in <= '1';
    n_in <= '0';
    c_in <= '1';
    flag_we <= "11";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0101", "T02 flag_we=11 failed");

    wait until falling_edge(clk);
    z_in <= '0';
    n_in <= '1';
    c_in <= '0';
    flag_we <= "01";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0110", "T02 flag_we=01 did not preserve C");

    -- T03: set_c='1' sets C without disturbing Z,N
    wait until falling_edge(clk);
    flag_we <= "00";
    set_c <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0110", "T03 set_c failed");

    wait until falling_edge(clk);
    set_c <= '0';
    z_in <= '1';
    n_in <= '0';
    c_in <= '0';
    flag_we <= "11";
    wait until rising_edge(clk); -- ccr = "0001"
    wait until falling_edge(clk);
    flag_we <= "00";
    set_c <= '1';
    wait until rising_edge(clk); -- ccr = "0101"
    wait for 1 ns;
    check(ccr = "0101", "T03 set_c from 0->1 disturbed Z/N");

    -- T04: clr_flg_eff='1' clears only selected flag (00, 01, 10)
    wait until falling_edge(clk);
    set_c <= '0';
    z_in <= '1';
    n_in <= '1';
    c_in <= '1';
    flag_we <= "11";
    wait until rising_edge(clk); -- ccr = "0111"

    wait until falling_edge(clk);
    flag_we <= "00";
    clr_flg_eff <= '1';
    flg_sel <= "00";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0110", "T04 clr Z failed");

    wait until falling_edge(clk);
    flg_sel <= "01";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0100", "T04 clr N failed");

    wait until falling_edge(clk);
    flg_sel <= "10";
    wait until rising_edge(clk);
    wait for 1 ns;
    check(ccr = "0000", "T04 clr C failed");

    -- T05: save_ccr='1' copies CCR to saved_ccr; later CCR changes do not alter saved_ccr;
    -- rti_en='1' restores CCR (beating EX2 flags)
    wait until falling_edge(clk);
    clr_flg_eff <= '0';
    z_in <= '1';
    n_in <= '0';
    c_in <= '1';
    flag_we <= "11";
    wait until rising_edge(clk); -- ccr = "0101"

    wait until falling_edge(clk);
    flag_we <= "00";
    save_ccr <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    check(saved_ccr = "0101", "T05 save_ccr failed");

    wait until falling_edge(clk);
    save_ccr <= '0';
    z_in <= '0';
    n_in <= '1';
    c_in <= '0';
    flag_we <= "11";
    wait until rising_edge(clk); -- ccr = "0010", saved_ccr still "0101"
    wait for 1 ns;
    check(ccr = "0010" and saved_ccr = "0101", "T05 saved_ccr altered by later CCR update");

    wait until falling_edge(clk);
    rti_en <= '1';
    z_in <= '0';
    n_in <= '0';
    c_in <= '0';
    flag_we <= "11";
    wait until rising_edge(clk);
    wait for 1 ns;
    -- T06: ccr(3) is always '0'
    check(ccr = "0101" and ccr(3) = '0', "T05/T06 rti_en restore or ccr(3)='0' failed");

    if errors = 0 then
      report "TB_RESULT ccr_unit PASS" severity note;
    else
      report "TB_RESULT ccr_unit FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
