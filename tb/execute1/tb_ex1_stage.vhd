library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_ex1_stage is
end entity;

architecture tb of tb_ex1_stage is
  signal idex_a        : std_logic_vector(31 downto 0) := (others => '0');
  signal idex_b        : std_logic_vector(31 downto 0) := (others => '0');
  signal idex_imm32    : std_logic_vector(31 downto 0) := (others => '0');
  signal idex_ex1_ctrl : std_logic_vector(6 downto 0)  := (others => '0');
  signal e1e2_res      : std_logic_vector(31 downto 0) := (others => '0');
  signal e2m_res       : std_logic_vector(31 downto 0) := (others => '0');
  signal wb_data       : std_logic_vector(31 downto 0) := (others => '0');
  signal fwd_a         : std_logic_vector(1 downto 0)  := FWD_IDEX;
  signal fwd_b         : std_logic_vector(1 downto 0)  := FWD_IDEX;
  signal in_port       : std_logic_vector(31 downto 0) := (others => '0');
  signal ex1_res       : std_logic_vector(31 downto 0);
  signal b_fwd         : std_logic_vector(31 downto 0);
  signal z             : std_logic;
  signal n             : std_logic;
  signal c             : std_logic;
begin
  dut: entity work.ex1_stage
    port map (
      idex_a        => idex_a,
      idex_b        => idex_b,
      idex_imm32    => idex_imm32,
      idex_ex1_ctrl => idex_ex1_ctrl,
      e1e2_res      => e1e2_res,
      e2m_res       => e2m_res,
      wb_data       => wb_data,
      fwd_a         => fwd_a,
      fwd_b         => fwd_b,
      in_port       => in_port,
      ex1_res       => ex1_res,
      b_fwd         => b_fwd,
      z             => z,
      n             => n,
      c             => c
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
    -- T01: Normal ADD (fwd=00)
    idex_a <= x"00000010";
    idex_b <= x"00000020";
    idex_imm32 <= x"00000100";
    idex_ex1_ctrl <= ALU_ADD & "000";
    fwd_a <= FWD_IDEX;
    fwd_b <= FWD_IDEX;
    wait for 1 ns;
    check(ex1_res = x"00000030" and b_fwd = x"00000020" and z = '0' and n = '0' and c = '0',
          "T01 normal ADD failed");

    -- T02: FWD A and FWD B from all 3 forward buses (01, 10, 11)
    e1e2_res <= x"00000001";
    e2m_res <= x"00000002";
    wb_data <= x"00000004";
    fwd_a <= FWD_E1E2;
    fwd_b <= FWD_E2M;
    wait for 1 ns;
    check(ex1_res = x"00000003" and b_fwd = x"00000002", "T02 fwd 01/10 failed");

    fwd_a <= FWD_WB;
    fwd_b <= FWD_E1E2;
    wait for 1 ns;
    check(ex1_res = x"00000005" and b_fwd = x"00000001", "T02 fwd 11/01 failed");

    -- T03: SrcB='1' (IADD uses imm32 while b_fwd still reflects forwarded B)
    idex_ex1_ctrl <= ALU_ADD & "100";
    fwd_a <= FWD_IDEX;
    fwd_b <= FWD_E2M;
    wait for 1 ns;
    check(ex1_res = x"00000110" and b_fwd = x"00000002", "T03 SrcB=1 failed");

    -- T04: InSel='1' routes in_port onto ex1_res
    in_port <= x"CAFEBABE";
    idex_ex1_ctrl <= "0000010";
    wait for 1 ns;
    check(ex1_res = x"CAFEBABE", "T04 InSel=1 failed");

    -- T05: STD forwarding test: b_fwd forwards base, ex1_res (PSA) forwards store data
    idex_ex1_ctrl <= ALU_PSA & "000";
    fwd_a <= FWD_E1E2;
    fwd_b <= FWD_WB;
    wait for 1 ns;
    check(ex1_res = x"00000001" and b_fwd = x"00000004", "T05 STD forwarding failed");

    -- T06: Flags pass through from ALU
    idex_ex1_ctrl <= ALU_SUB & "000";
    fwd_a <= FWD_IDEX;
    fwd_b <= FWD_IDEX;
    idex_a <= x"00000055";
    idex_b <= x"00000055";
    wait for 1 ns;
    check(z = '1' and n = '0' and c = '0', "T06 SUB equal failed");

    idex_a <= x"00000001";
    idex_b <= x"00000002";
    wait for 1 ns;
    check(n = '1' and c = '1', "T06 SUB a<b failed");

    idex_ex1_ctrl <= ALU_ADD & "000";
    idex_a <= x"FFFFFFFF";
    idex_b <= x"00000001";
    wait for 1 ns;
    check(z = '1' and c = '1', "T06 ADD overflow failed");

    if errors = 0 then
      report "TB_RESULT ex1_stage PASS" severity note;
    else
      report "TB_RESULT ex1_stage FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
