library ieee;
use ieee.std_logic_1164.all;

package proc_pkg is
  constant DATA_W : natural := 32;
  constant ADDR_W : natural := 12;
  constant REG_AW : natural := 3;

  constant SP_INIT_VAL : std_logic_vector(31 downto 0) := x"00000FFF";

  subtype op_t is std_logic_vector(4 downto 0);
  constant OP_NOP  : op_t := "00000"; constant OP_HLT  : op_t := "00001";
  constant OP_SETC : op_t := "00010"; constant OP_NOT  : op_t := "00011";
  constant OP_INC  : op_t := "00100"; constant OP_OUT  : op_t := "00101";
  constant OP_IN   : op_t := "00110"; constant OP_ADD  : op_t := "01000";
  constant OP_SUB  : op_t := "01001"; constant OP_AND  : op_t := "01010";
  constant OP_IADD : op_t := "01011"; constant OP_CMP  : op_t := "01100";
  constant OP_SHR  : op_t := "01101"; constant OP_SHL  : op_t := "01110";
  constant OP_MOV  : op_t := "10000"; constant OP_SWAP : op_t := "10001";
  constant OP_LDM  : op_t := "10010"; constant OP_LDD  : op_t := "10011";
  constant OP_STD  : op_t := "10100"; constant OP_PUSH : op_t := "10101";
  constant OP_POP  : op_t := "10110"; constant OP_JZ   : op_t := "11000";
  constant OP_JN   : op_t := "11001"; constant OP_JC   : op_t := "11010";
  constant OP_JMP  : op_t := "11011"; constant OP_CALL : op_t := "11100";
  constant OP_RET  : op_t := "11101"; constant OP_INT  : op_t := "11110";
  constant OP_RTI  : op_t := "11111";

  subtype aluop_t is std_logic_vector(3 downto 0);
  constant ALU_ADD : aluop_t := "0000"; constant ALU_SUB : aluop_t := "0001";
  constant ALU_AND : aluop_t := "0010"; constant ALU_NOT : aluop_t := "0011";
  constant ALU_SHL : aluop_t := "0100"; constant ALU_SHR : aluop_t := "0101";
  constant ALU_PSA : aluop_t := "0110"; constant ALU_PSB : aluop_t := "0111";
  constant ALU_INC : aluop_t := "1000";

  -- ex1_ctrl(6:0)
  constant X1_ALUOP_H : natural := 6;      constant X1_ALUOP_L : natural := 3;
  constant X1_SRCB    : natural := 2;      constant X1_INSEL   : natural := 1;
  constant X1_NOFWD   : natural := 0;
  -- ex2_ctrl(15:0)
  constant X2_BREN    : natural := 15;     constant X2_BRT_H   : natural := 14;
  constant X2_BRT_L   : natural := 13;     constant X2_FWE_C   : natural := 12;
  constant X2_FWE_ZN  : natural := 11;     constant X2_SETC    : natural := 10;
  constant X2_CLRF    : natural := 9;      constant X2_FSEL_H  : natural := 8;
  constant X2_FSEL_L  : natural := 7;      constant X2_EASEL   : natural := 6;
  constant X2_ASRC_H  : natural := 5;      constant X2_ASRC_L  : natural := 4;
  constant X2_SPWE    : natural := 3;      constant X2_SPINC   : natural := 2;
  constant X2_WDSEL   : natural := 1;      constant X2_SAVE    : natural := 0;

  -- m_ctrl(3:0)
  constant M_RD   : natural := 3;      constant M_WR   : natural := 2;
  constant M_SINT : natural := 1;      constant M_HINT : natural := 0;

  -- wb_ctrl(4:0)
  constant W_REGW : natural := 4;      constant W_M2R : natural := 3;
  constant W_OUT  : natural := 2;      constant W_RET : natural := 1;
  constant W_RTI  : natural := 0;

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
