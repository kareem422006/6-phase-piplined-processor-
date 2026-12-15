library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity tb_decoder is
end entity;

architecture tb of tb_decoder is
  signal opcode       : std_logic_vector(4 downto 0) := (others => '0');
  signal swap_state   : std_logic                    := '0';
  signal hwint_inject : std_logic                    := '0';
  signal ex1_ctrl     : std_logic_vector(6 downto 0);
  signal ex2_ctrl     : std_logic_vector(15 downto 0);
  signal m_ctrl       : std_logic_vector(3 downto 0);
  signal wb_ctrl      : std_logic_vector(4 downto 0);
  signal ext_op       : std_logic;
  signal uses_rs1     : std_logic;
  signal uses_rs2     : std_logic;
  signal is_2w        : std_logic;
  signal is_swap      : std_logic;
  signal is_ret       : std_logic;
  signal is_int       : std_logic;
  signal is_hlt       : std_logic;
begin
  dut: entity work.decoder
    port map (
      opcode       => opcode,
      swap_state   => swap_state,
      hwint_inject => hwint_inject,
      ex1_ctrl     => ex1_ctrl,
      ex2_ctrl     => ex2_ctrl,
      m_ctrl       => m_ctrl,
      wb_ctrl      => wb_ctrl,
      ext_op       => ext_op,
      uses_rs1     => uses_rs1,
      uses_rs2     => uses_rs2,
      is_2w        => is_2w,
      is_swap      => is_swap,
      is_ret       => is_ret,
      is_int       => is_int,
      is_hlt       => is_hlt
    );

  p_stim: process
    variable errors : natural := 0;

    procedure check_op(
        constant op_in     : std_logic_vector(4 downto 0);
        constant swp_st    : std_logic;
        constant hw_inj    : std_logic;
        constant exp_x1    : std_logic_vector(6 downto 0);
        constant exp_x2    : std_logic_vector(15 downto 0);
        constant exp_m     : std_logic_vector(3 downto 0);
        constant exp_wb    : std_logic_vector(4 downto 0);
        constant exp_flags : std_logic_vector(7 downto 0); -- ext,rs1,rs2,2w,swp,ret,int,hlt
        constant label_str : string
      ) is
      variable got_flags : std_logic_vector(7 downto 0);
    begin
      opcode <= op_in;
      swap_state <= swp_st;
      hwint_inject <= hw_inj;
      wait for 1 ns;
      got_flags := ext_op & uses_rs1 & uses_rs2 & is_2w & is_swap & is_ret & is_int & is_hlt;
      if ex1_ctrl /= exp_x1 or ex2_ctrl /= exp_x2 or m_ctrl /= exp_m or
         wb_ctrl /= exp_wb or got_flags /= exp_flags then
        report "FAIL: " & label_str severity error;
        errors := errors + 1;
      end if;
    end procedure;
  begin
    -- T01..T29: all 29 opcodes
    -- flags order: ext & rs1 & rs2 & 2w & swp & ret & int & hlt
    check_op(OP_NOP, '0', '0', "0000000", x"0000", "0000", "00000", "00000000", "T01 NOP");
    check_op(OP_HLT, '0', '0', "0000000", x"0000", "0000", "00000", "00000001", "T02 HLT");
    check_op(OP_SETC, '0', '0', "0000000", x"0400", "0000", "00000", "00000000", "T03 SETC");
    check_op(OP_NOT, '0', '0', ALU_NOT & "000", x"0800", "0000", "10000", "01000000", "T04 NOT");
    check_op(OP_INC, '0', '0', ALU_INC & "000", x"1800", "0000", "10000", "01000000", "T05 INC");
    check_op(OP_OUT, '0', '0', ALU_PSA & "000", x"0000", "0000", "00100", "01000000", "T06 OUT");
    check_op(OP_IN, '0', '0', "0000010", x"0000", "0000", "10000", "00000000", "T07 IN");
    check_op(OP_ADD, '0', '0', ALU_ADD & "000", x"1800", "0000", "10000", "01100000", "T08 ADD");
    check_op(OP_SUB, '0', '0', ALU_SUB & "000", x"1800", "0000", "10000", "01100000", "T09 SUB");
    check_op(OP_AND, '0', '0', ALU_AND & "000", x"0800", "0000", "10000", "01100000", "T10 AND");
    check_op(OP_IADD, '0', '0', ALU_ADD & "100", x"1800", "0000", "10000", "01010000", "T11 IADD");
    check_op(OP_CMP, '0', '0', ALU_SUB & "000", x"1800", "0000", "00000", "01100000", "T12 CMP");
    check_op(OP_SHR, '0', '0', ALU_SHR & "100", x"0800", "0000", "10000", "11010000", "T13 SHR");
    check_op(OP_SHL, '0', '0', ALU_SHL & "100", x"1800", "0000", "10000", "11010000", "T14 SHL");
    check_op(OP_MOV, '0', '0', ALU_PSA & "000", x"0000", "0000", "10000", "01000000", "T15 MOV");
    check_op(OP_SWAP, '0', '0', ALU_PSA & "000", x"0000", "0000", "10000", "01101000", "T16 SWAP uOp1");
    check_op(OP_LDM, '0', '0', ALU_PSB & "100", x"0000", "0000", "10000", "10010000", "T17 LDM");
    check_op(OP_LDD, '0', '0', ALU_PSA & "000", x"0010", "1000", "11000", "01010000", "T18 LDD");
    check_op(OP_STD, '0', '0', ALU_PSA & "000", x"0050", "0100", "00000", "01110000", "T19 STD");
    check_op(OP_PUSH, '0', '0', ALU_PSA & "000", x"0008", "0100", "00000", "01000000", "T20 PUSH");
    check_op(OP_POP, '0', '0', "0000000", x"002C", "1000", "11000", "00000000", "T21 POP");
    check_op(OP_JZ, '0', '0', "0000000", x"8200", "0000", "00000", "10010000", "T22 JZ");
    check_op(OP_JN, '0', '0', "0000000", x"A280", "0000", "00000", "10010000", "T23 JN");
    check_op(OP_JC, '0', '0', "0000000", x"C300", "0000", "00000", "10010000", "T24 JC");
    check_op(OP_JMP, '0', '0', "0000000", x"E000", "0000", "00000", "10010000", "T25 JMP");
    check_op(OP_CALL, '0', '0', "0000000", x"E00A", "0100", "00000", "10010000", "T26 CALL");
    check_op(OP_RET, '0', '0', "0000000", x"002C", "1000", "00010", "00000100", "T27 RET");
    check_op(OP_INT, '0', '0', "0000000", x"000B", "0110", "00000", "00000010", "T28 INT");
    check_op(OP_RTI, '0', '0', "0000000", x"002C", "1000", "00001", "00000100", "T29 RTI");

    -- T30: SWAP with swap_state='1' (ALU_PSB, no_fwd_ex1='1')
    check_op(OP_SWAP, '1', '0', ALU_PSB & "001", x"0000", "0000", "10000", "01101000", "T30 SWAP uOp2");

    -- T31: Reserved opcodes (00111, 01111, 10111) decode to NOP
    check_op("00111", '0', '0', "0000000", x"0000", "0000", "00000", "00000000", "T31 reserved 00111");
    check_op("01111", '0', '0', "0000000", x"0000", "0000", "00000", "00000000", "T31 reserved 01111");
    check_op("10111", '0', '0', "0000000", x"0000", "0000", "00000", "00000000", "T31 reserved 10111");

    -- T32: hwint_inject='1' overrides any opcode (e.g., ADD)
    check_op(OP_ADD, '0', '1', "0000000", x"000B", "0101", "00000", "00000000", "T32 hwint_inject");

    if errors = 0 then
      report "TB_RESULT decoder PASS" severity note;
    else
      report "TB_RESULT decoder FAIL " & integer'image(errors) severity note;
    end if;
    wait;
  end process;
end architecture;
