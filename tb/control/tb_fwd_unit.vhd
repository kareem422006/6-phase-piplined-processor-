library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_fwd_unit is
end entity;

architecture tb of tb_fwd_unit is
  signal idex_rsrc1      : std_logic_vector(2 downto 0) := "000";
  signal idex_rsrc2      : std_logic_vector(2 downto 0) := "000";
  signal idex_uses_rs1   : std_logic                    := '0';
  signal idex_uses_rs2   : std_logic                    := '0';
  signal idex_no_fwd_ex1 : std_logic                    := '0';
  signal e1e2_valid      : std_logic                    := '0';
  signal e1e2_reg_w      : std_logic                    := '0';
  signal e1e2_m2r        : std_logic                    := '0';
  signal e1e2_rd         : std_logic_vector(2 downto 0) := "000";
  signal e2m_valid       : std_logic                    := '0';
  signal e2m_reg_w       : std_logic                    := '0';
  signal e2m_m2r         : std_logic                    := '0';
  signal e2m_rd          : std_logic_vector(2 downto 0) := "000";
  signal mwb_valid       : std_logic                    := '0';
  signal mwb_reg_w       : std_logic                    := '0';
  signal mwb_rd          : std_logic_vector(2 downto 0) := "000";
  signal fwd_a           : std_logic_vector(1 downto 0);
  signal fwd_b           : std_logic_vector(1 downto 0);
begin
  dut: entity work.fwd_unit
    port map (
      idex_rsrc1      => idex_rsrc1,
      idex_rsrc2      => idex_rsrc2,
      idex_uses_rs1   => idex_uses_rs1,
      idex_uses_rs2   => idex_uses_rs2,
      idex_no_fwd_ex1 => idex_no_fwd_ex1,
      e1e2_valid      => e1e2_valid,
      e1e2_reg_w      => e1e2_reg_w,
      e1e2_m2r        => e1e2_m2r,
      e1e2_rd         => e1e2_rd,
      e2m_valid       => e2m_valid,
      e2m_reg_w       => e2m_reg_w,
      e2m_m2r         => e2m_m2r,
      e2m_rd          => e2m_rd,
      mwb_valid       => mwb_valid,
      mwb_reg_w       => mwb_reg_w,
      mwb_rd          => mwb_rd,
      fwd_a           => fwd_a,
      fwd_b           => fwd_b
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

    procedure clear_inputs is
    begin
      idex_rsrc1 <= "000";
      idex_rsrc2 <= "000";
      idex_uses_rs1 <= '0';
      idex_uses_rs2 <= '0';
      idex_no_fwd_ex1 <= '0';
      e1e2_valid <= '0';
      e1e2_reg_w <= '0';
      e1e2_m2r <= '0';
      e1e2_rd <= "000";
      e2m_valid <= '0';
      e2m_reg_w <= '0';
      e2m_m2r <= '0';
      e2m_rd <= "000";
      mwb_valid <= '0';
      mwb_reg_w <= '0';
      mwb_rd <= "000";
    end procedure;
  begin
    -- T01: No match -> 00
    clear_inputs;
    idex_uses_rs1 <= '1';
    idex_uses_rs2 <= '1';
    idex_rsrc1 <= "001";
    idex_rsrc2 <= "010";
    wait for 1 ns;
    check(fwd_a = FWD_IDEX and fwd_b = FWD_IDEX, "T01 no match failed");

    -- T02: Individual hits from EX1/EX2 (01), EX2/MEM (10), WB (11), including R0
    clear_inputs;
    idex_uses_rs1 <= '1';
    idex_rsrc1 <= "000";
    e1e2_valid <= '1';
    e1e2_reg_w <= '1';
    e1e2_rd <= "000";
    wait for 1 ns;
    check(fwd_a = FWD_E1E2, "T02 E1E2 R0 failed");

    clear_inputs;
    idex_uses_rs2 <= '1';
    idex_rsrc2 <= "000";
    e2m_valid <= '1';
    e2m_reg_w <= '1';
    e2m_rd <= "000";
    wait for 1 ns;
    check(fwd_b = FWD_E2M, "T02 E2M R0 failed");

    clear_inputs;
    idex_uses_rs1 <= '1';
    idex_rsrc1 <= "000";
    mwb_valid <= '1';
    mwb_reg_w <= '1';
    mwb_rd <= "000";
    wait for 1 ns;
    check(fwd_a = FWD_WB, "T02 WB R0 failed");

    -- T03: Multi-stage match priority: 01 > 10 > 11
    clear_inputs;
    idex_uses_rs1 <= '1';
    idex_rsrc1 <= "011";
    e1e2_valid <= '1';
    e1e2_reg_w <= '1';
    e1e2_rd <= "011";
    e2m_valid <= '1';
    e2m_reg_w <= '1';
    e2m_rd <= "011";
    mwb_valid <= '1';
    mwb_reg_w <= '1';
    mwb_rd <= "011";
    wait for 1 ns;
    check(fwd_a = FWD_E1E2, "T03 priority 01 > 10 > 11 failed");

    e1e2_valid <= '0';
    wait for 1 ns;
    check(fwd_a = FWD_E2M, "T03 priority 10 > 11 failed");

    -- T04: e1e2_m2r=1 and e2m_m2r=1 suppress 01/10; WB still forwards loads (11)
    e1e2_valid <= '1';
    e1e2_m2r <= '1';
    e2m_m2r <= '1';
    wait for 1 ns;
    check(fwd_a = FWD_WB, "T04 m2r suppression / WB load fwd failed");

    mwb_valid <= '0';
    wait for 1 ns;
    check(fwd_a = FWD_IDEX, "T04 m2r suppression fallthrough to 00 failed");

    -- T05: idex_no_fwd_ex1=1 blocks 01 while still allowing 10 and 11 (D-11)
    clear_inputs;
    idex_uses_rs1 <= '1';
    idex_uses_rs2 <= '1';
    idex_rsrc1 <= "100";
    idex_rsrc2 <= "101";
    idex_no_fwd_ex1 <= '1';
    e1e2_valid <= '1';
    e1e2_reg_w <= '1';
    e1e2_rd <= "100";
    e2m_valid <= '1';
    e2m_reg_w <= '1';
    e2m_rd <= "100";
    mwb_valid <= '1';
    mwb_reg_w <= '1';
    mwb_rd <= "101";
    wait for 1 ns;
    check(fwd_a = FWD_E2M and fwd_b = FWD_WB, "T05 D-11 no_fwd_ex1 failed");

    -- T06: uses_rs=0 or valid=0 or reg_w=0 forces 00
    clear_inputs;
    idex_uses_rs1 <= '0';
    idex_rsrc1 <= "110";
    e1e2_valid <= '1';
    e1e2_reg_w <= '1';
    e1e2_rd <= "110";
    wait for 1 ns;
    check(fwd_a = FWD_IDEX, "T06 uses_rs=0 failed");

    idex_uses_rs1 <= '1';
    e1e2_valid <= '0';
    wait for 1 ns;
    check(fwd_a = FWD_IDEX, "T06 valid=0 failed");

    e1e2_valid <= '1';
    e1e2_reg_w <= '0';
    wait for 1 ns;
    check(fwd_a = FWD_IDEX, "T06 reg_w=0 failed");

    if errors = 0 then
      report "TB_RESULT fwd_unit PASS" severity note;
    else
      report "TB_RESULT fwd_unit FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
