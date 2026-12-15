library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity decoder is
  port (
    opcode       : in  std_logic_vector(4 downto 0);
    swap_state   : in  std_logic;
    hwint_inject : in  std_logic;
    ex1_ctrl     : out std_logic_vector(6 downto 0);
    ex2_ctrl     : out std_logic_vector(15 downto 0);
    m_ctrl       : out std_logic_vector(3 downto 0);
    wb_ctrl      : out std_logic_vector(4 downto 0);
    ext_op       : out std_logic;
    uses_rs1     : out std_logic;
    uses_rs2     : out std_logic;
    is_2w        : out std_logic;
    is_swap      : out std_logic;
    is_ret       : out std_logic;
    is_int       : out std_logic;
    is_hlt       : out std_logic
  );
end entity;

architecture rtl of decoder is
begin
  p_dec: process (opcode, swap_state, hwint_inject)
    variable x1  : std_logic_vector(6 downto 0);
    variable x2  : std_logic_vector(15 downto 0);
    variable mc  : std_logic_vector(3 downto 0);
    variable wc  : std_logic_vector(4 downto 0);
    variable ext : std_logic;
    variable rs1 : std_logic;
    variable rs2 : std_logic;
    variable w2  : std_logic;
    variable swp : std_logic;
    variable ret : std_logic;
    variable snt : std_logic;
    variable hlt : std_logic;
  begin
    x1 := (others => '0');
    x2 := (others => '0');
    mc := (others => '0');
    wc := (others => '0');
    ext := '0';
    rs1 := '0';
    rs2 := '0';
    w2 := '0';
    swp := '0';
    ret := '0';
    snt := '0';
    hlt := '0';

    if hwint_inject = '1' then
      x2(X2_ASRC_H downto X2_ASRC_L) := ADDR_SP_OLD;
      x2(X2_SPWE) := '1';
      x2(X2_SPINC) := '0';
      x2(X2_WDSEL) := '1';
      x2(X2_SAVE) := '1';
      mc(M_WR) := '1';
      mc(M_HINT) := '1';
    else
      case opcode is
        when OP_NOP =>
          null;

        when OP_HLT =>
          hlt := '1';

        when OP_SETC =>
          x2(X2_SETC) := '1';

        when OP_NOT =>
          rs1 := '1';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_NOT;
          x2(X2_FWE_ZN) := '1';
          wc(W_REGW) := '1';

        when OP_INC =>
          rs1 := '1';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_INC;
          x2(X2_FWE_ZN) := '1';
          x2(X2_FWE_C) := '1';
          wc(W_REGW) := '1';

        when OP_OUT =>
          rs1 := '1';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_PSA;
          wc(W_OUT) := '1';

        when OP_IN =>
          x1(X1_INSEL) := '1';
          wc(W_REGW) := '1';

        when OP_ADD =>
          rs1 := '1';
          rs2 := '1';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_ADD;
          x2(X2_FWE_ZN) := '1';
          x2(X2_FWE_C) := '1';
          wc(W_REGW) := '1';

        when OP_SUB =>
          rs1 := '1';
          rs2 := '1';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_SUB;
          x2(X2_FWE_ZN) := '1';
          x2(X2_FWE_C) := '1';
          wc(W_REGW) := '1';

        when OP_AND =>
          rs1 := '1';
          rs2 := '1';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_AND;
          x2(X2_FWE_ZN) := '1';
          wc(W_REGW) := '1';

        when OP_IADD =>
          rs1 := '1';
          w2 := '1';
          ext := '0';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_ADD;
          x1(X1_SRCB) := '1';
          x2(X2_FWE_ZN) := '1';
          x2(X2_FWE_C) := '1';
          wc(W_REGW) := '1';

        when OP_CMP =>
          rs1 := '1';
          rs2 := '1';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_SUB;
          x2(X2_FWE_ZN) := '1';
          x2(X2_FWE_C) := '1';

        when OP_SHR =>
          rs1 := '1';
          w2 := '1';
          ext := '1';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_SHR;
          x1(X1_SRCB) := '1';
          x2(X2_FWE_ZN) := '1';
          wc(W_REGW) := '1';

        when OP_SHL =>
          rs1 := '1';
          w2 := '1';
          ext := '1';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_SHL;
          x1(X1_SRCB) := '1';
          x2(X2_FWE_ZN) := '1';
          x2(X2_FWE_C) := '1';
          wc(W_REGW) := '1';

        when OP_MOV =>
          rs1 := '1';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_PSA;
          wc(W_REGW) := '1';

        when OP_SWAP =>
          rs1 := '1';
          rs2 := '1';
          swp := '1';
          wc(W_REGW) := '1';
          if swap_state = '0' then
            x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_PSA;
          else
            x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_PSB;
            x1(X1_NOFWD) := '1';
          end if;

        when OP_LDM =>
          w2 := '1';
          ext := '1';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_PSB;
          x1(X1_SRCB) := '1';
          wc(W_REGW) := '1';

        when OP_LDD =>
          rs1 := '1';
          w2 := '1';
          ext := '0';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_PSA;
          x2(X2_EASEL) := '0';
          x2(X2_ASRC_H downto X2_ASRC_L) := ADDR_EA;
          mc(M_RD) := '1';
          wc(W_REGW) := '1';
          wc(W_M2R) := '1';

        when OP_STD =>
          rs1 := '1';
          rs2 := '1';
          w2 := '1';
          ext := '0';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_PSA;
          x2(X2_EASEL) := '1';
          x2(X2_ASRC_H downto X2_ASRC_L) := ADDR_EA;
          x2(X2_WDSEL) := '0';
          mc(M_WR) := '1';

        when OP_PUSH =>
          rs1 := '1';
          x1(X1_ALUOP_H downto X1_ALUOP_L) := ALU_PSA;
          x2(X2_ASRC_H downto X2_ASRC_L) := ADDR_SP_OLD;
          x2(X2_SPWE) := '1';
          x2(X2_SPINC) := '0';
          x2(X2_WDSEL) := '0';
          mc(M_WR) := '1';

        when OP_POP =>
          x2(X2_ASRC_H downto X2_ASRC_L) := ADDR_SP_NEXT;
          x2(X2_SPWE) := '1';
          x2(X2_SPINC) := '1';
          mc(M_RD) := '1';
          wc(W_REGW) := '1';
          wc(W_M2R) := '1';

        when OP_JZ | OP_JN | OP_JC =>
          w2 := '1';
          ext := '1';
          x2(X2_BREN) := '1';
          x2(X2_BRT_H downto X2_BRT_L) := opcode(1 downto 0);
          x2(X2_CLRF) := '1';
          x2(X2_FSEL_H downto X2_FSEL_L) := opcode(1 downto 0);

        when OP_JMP =>
          w2 := '1';
          ext := '1';
          x2(X2_BREN) := '1';
          x2(X2_BRT_H downto X2_BRT_L) := "11";

        when OP_CALL =>
          w2 := '1';
          ext := '1';
          x2(X2_BREN) := '1';
          x2(X2_BRT_H downto X2_BRT_L) := "11";
          x2(X2_ASRC_H downto X2_ASRC_L) := ADDR_SP_OLD;
          x2(X2_SPWE) := '1';
          x2(X2_SPINC) := '0';
          x2(X2_WDSEL) := '1';
          mc(M_WR) := '1';

        when OP_RET =>
          ret := '1';
          x2(X2_ASRC_H downto X2_ASRC_L) := ADDR_SP_NEXT;
          x2(X2_SPWE) := '1';
          x2(X2_SPINC) := '1';
          mc(M_RD) := '1';
          wc(W_RET) := '1';

        when OP_INT =>
          snt := '1';
          x2(X2_ASRC_H downto X2_ASRC_L) := ADDR_SP_OLD;
          x2(X2_SPWE) := '1';
          x2(X2_SPINC) := '0';
          x2(X2_WDSEL) := '1';
          x2(X2_SAVE) := '1';
          mc(M_WR) := '1';
          mc(M_SINT) := '1';

        when OP_RTI =>
          ret := '1';
          x2(X2_ASRC_H downto X2_ASRC_L) := ADDR_SP_NEXT;
          x2(X2_SPWE) := '1';
          x2(X2_SPINC) := '1';
          mc(M_RD) := '1';
          wc(W_RTI) := '1';

        when others =>
          -- Reserved opcodes (00111, 01111, 10111) decode to NOP
          null;
      end case;
    end if;

    ex1_ctrl <= x1;
    ex2_ctrl <= x2;
    m_ctrl <= mc;
    wb_ctrl <= wc;
    ext_op <= ext;
    uses_rs1 <= rs1;
    uses_rs2 <= rs2;
    is_2w <= w2;
    is_swap <= swp;
    is_ret <= ret;
    is_int <= snt;
    is_hlt <= hlt;
  end process;
end architecture;
