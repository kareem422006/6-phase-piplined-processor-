library ieee;
  use ieee.std_logic_1164.all;

package proc_pkg is
  constant DATA_W : natural := 32;
  constant ADDR_W : natural := 12;
  constant REG_AW : natural := 3;

  constant SP_INIT_VAL : std_logic_vector(31 downto 0) := x"00000FFF";
  constant SP_INIT_12  : std_logic_vector(11 downto 0) := x"FFF";

  subtype op_t is std_logic_vector(4 downto 0);
  constant OP_NOP  : op_t := "00000";
  constant OP_HLT  : op_t := "00001";
  constant OP_SETC : op_t := "00010";
  constant OP_NOT  : op_t := "00011";
  constant OP_INC  : op_t := "00100";
  constant OP_OUT  : op_t := "00101";
  constant OP_IN   : op_t := "00110";
  constant OP_ADD  : op_t := "01000";
  constant OP_SUB  : op_t := "01001";
  constant OP_AND  : op_t := "01010";
  constant OP_IADD : op_t := "01011";
  constant OP_CMP  : op_t := "01100";
  constant OP_SHR  : op_t := "01101";
  constant OP_SHL  : op_t := "01110";
  constant OP_MOV  : op_t := "10000";
  constant OP_SWAP : op_t := "10001";
  constant OP_LDM  : op_t := "10010";
  constant OP_LDD  : op_t := "10011";
  constant OP_STD  : op_t := "10100";
  constant OP_PUSH : op_t := "10101";
  constant OP_POP  : op_t := "10110";
  constant OP_JZ   : op_t := "11000";
  constant OP_JN   : op_t := "11001";
  constant OP_JC   : op_t := "11010";
  constant OP_JMP  : op_t := "11011";
  constant OP_CALL : op_t := "11100";
  constant OP_RET  : op_t := "11101";
  constant OP_INT  : op_t := "11110";
  constant OP_RTI  : op_t := "11111";

  subtype aluop_t is std_logic_vector(3 downto 0);
  constant ALU_ADD : aluop_t := "0000";
  constant ALU_SUB : aluop_t := "0001";
  constant ALU_AND : aluop_t := "0010";
  constant ALU_NOT : aluop_t := "0011";
  constant ALU_SHL : aluop_t := "0100";
  constant ALU_SHR : aluop_t := "0101";
  constant ALU_PSA : aluop_t := "0110";
  constant ALU_PSB : aluop_t := "0111";
  constant ALU_INC : aluop_t := "1000";

  -- ex1_ctrl(6:0)
  constant X1_ALUOP_H : natural := 6;
  constant X1_ALUOP_L : natural := 3;
  constant X1_SRCB    : natural := 2;
  constant X1_INSEL   : natural := 1;
  constant X1_NOFWD   : natural := 0;
  -- ex2_ctrl(15:0)
  constant X2_BREN   : natural := 15;
  constant X2_BRT_H  : natural := 14;
  constant X2_BRT_L  : natural := 13;
  constant X2_FWE_C  : natural := 12;
  constant X2_FWE_ZN : natural := 11;
  constant X2_SETC   : natural := 10;
  constant X2_CLRF   : natural := 9;
  constant X2_FSEL_H : natural := 8;
  constant X2_FSEL_L : natural := 7;
  constant X2_EASEL  : natural := 6;
  constant X2_ASRC_H : natural := 5;
  constant X2_ASRC_L : natural := 4;
  constant X2_SPWE   : natural := 3;
  constant X2_SPINC  : natural := 2;
  constant X2_WDSEL  : natural := 1;
  constant X2_SAVE   : natural := 0;

  -- Compact 4-bit pipeline EX1 operation encoding ex1_op(3:0)
  -- Bit 3 = SrcB (single wire); IN = "0101"; NoFwdEX1 is consumed in ID
  constant EX1_ADD  : std_logic_vector(3 downto 0) := "0000";
  constant EX1_SUB  : std_logic_vector(3 downto 0) := "0001";
  constant EX1_AND  : std_logic_vector(3 downto 0) := "0010";
  constant EX1_NOT  : std_logic_vector(3 downto 0) := "0011";
  constant EX1_INC  : std_logic_vector(3 downto 0) := "0100";
  constant EX1_IN   : std_logic_vector(3 downto 0) := "0101";
  constant EX1_PSA  : std_logic_vector(3 downto 0) := "0110";
  constant EX1_PSB  : std_logic_vector(3 downto 0) := "0111";
  constant EX1_IADD : std_logic_vector(3 downto 0) := "1000";
  constant EX1_SHL  : std_logic_vector(3 downto 0) := "1100";
  constant EX1_SHR  : std_logic_vector(3 downto 0) := "1101";
  constant EX1_LDM  : std_logic_vector(3 downto 0) := "1111";

  -- Compact 4-bit pipeline EX2 operation encoding ex2_op(3:0)
  -- Bit 3 = BrEn, Bit 2 = SP_We, Bits 1:0 = BrType / FlgSel,
  -- WDataSel = b2 and b0 (CALL="1111", SP_SAVE="0101")
  constant EX2_NONE    : std_logic_vector(3 downto 0) := "0000";
  constant EX2_SETC    : std_logic_vector(3 downto 0) := "0001";
  constant EX2_FWE_ZN  : std_logic_vector(3 downto 0) := "0010";
  constant EX2_FWE_ZNC : std_logic_vector(3 downto 0) := "0011";
  constant EX2_SP      : std_logic_vector(3 downto 0) := "0100";
  constant EX2_SP_SAVE : std_logic_vector(3 downto 0) := "0101";
  constant EX2_JZ      : std_logic_vector(3 downto 0) := "1000";
  constant EX2_JN      : std_logic_vector(3 downto 0) := "1001";
  constant EX2_JC      : std_logic_vector(3 downto 0) := "1010";
  constant EX2_JMP     : std_logic_vector(3 downto 0) := "1011";
  constant EX2_CALL    : std_logic_vector(3 downto 0) := "1111";

  -- m_ctrl(3:0)
  constant M_RD   : natural := 3;
  constant M_WR   : natural := 2;
  constant M_SINT : natural := 1;
  constant M_HINT : natural := 0;

  -- Compact 2-bit pipeline MEM operation encoding m_op(1:0)
  -- m_wr = b1, m_rd = (not b1) and b0, m_sint = b1 and b0, mem_op = b1 or b0
  constant MEM_NONE : std_logic_vector(1 downto 0) := "00";
  constant MEM_RD   : std_logic_vector(1 downto 0) := "01";
  constant MEM_WR   : std_logic_vector(1 downto 0) := "10";
  constant MEM_SINT : std_logic_vector(1 downto 0) := "11";

  -- wb_ctrl(4:0)
  constant W_REGW : natural := 4;
  constant W_M2R  : natural := 3;
  constant W_OUT  : natural := 2;
  constant W_RET  : natural := 1;
  constant W_RTI  : natural := 0;

  -- Compact 3-bit pipeline WB operation encoding wb_op(2:0)
  -- reg_w = b1, m2r = b1 and b0, wb_mux_sel = b0,
  -- out_en = b2 and (not b0), ret_wb_load = (not b1) and b0, rti_en = b2 and b0
  constant WB_NONE : std_logic_vector(2 downto 0) := "000";
  constant WB_RET  : std_logic_vector(2 downto 0) := "001";
  constant WB_REG  : std_logic_vector(2 downto 0) := "010";
  constant WB_LOAD : std_logic_vector(2 downto 0) := "011";
  constant WB_OUT  : std_logic_vector(2 downto 0) := "100";
  constant WB_RTI  : std_logic_vector(2 downto 0) := "101";

  -- Compact 3-bit merged MEM+WB encoding mw_op(2:0)
  -- "000".."101" match WB_NONE..WB_RTI verbatim;
  -- "110" = MEM_WR + WB_NONE, "111" = MEM_SINT + WB_NONE
  constant MW_NONE : std_logic_vector(2 downto 0) := "000";
  constant MW_RET  : std_logic_vector(2 downto 0) := "001";
  constant MW_REG  : std_logic_vector(2 downto 0) := "010";
  constant MW_LOAD : std_logic_vector(2 downto 0) := "011";
  constant MW_OUT  : std_logic_vector(2 downto 0) := "100";
  constant MW_RTI  : std_logic_vector(2 downto 0) := "101";
  constant MW_WR   : std_logic_vector(2 downto 0) := "110";
  constant MW_SINT : std_logic_vector(2 downto 0) := "111";

  -- Forwarding encodings
  constant FWD_IDEX : std_logic_vector(1 downto 0) := "00";
  constant FWD_E1E2 : std_logic_vector(1 downto 0) := "01";
  constant FWD_E2M  : std_logic_vector(1 downto 0) := "10";
  constant FWD_WB   : std_logic_vector(1 downto 0) := "11";

  -- AddrSrc encodings (Report §5.1 normative)
  constant ADDR_SP_OLD  : std_logic_vector(1 downto 0) := "00";
  constant ADDR_EA      : std_logic_vector(1 downto 0) := "01";
  constant ADDR_SP_NEXT : std_logic_vector(1 downto 0) := "10";
  constant ADDR_ZERO    : std_logic_vector(1 downto 0) := "11";

  -- Vector type encodings
  constant VEC_RST  : std_logic_vector(1 downto 0) := "00";
  constant VEC_INTR : std_logic_vector(1 downto 0) := "01";
  constant VEC_SOFT : std_logic_vector(1 downto 0) := "10";

  -- CCR bit indices
  constant CCR_Z : natural := 0;
  constant CCR_N : natural := 1;
  constant CCR_C : natural := 2;
end package;
