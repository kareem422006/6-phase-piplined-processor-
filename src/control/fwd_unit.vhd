library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity fwd_unit is
  port (
    idex_rsrc1      : in  std_logic_vector(2 downto 0);
    idex_rsrc2      : in  std_logic_vector(2 downto 0);
    idex_uses_rs1   : in  std_logic;
    idex_uses_rs2   : in  std_logic;
    idex_no_fwd_ex1 : in  std_logic;
    e1e2_valid      : in  std_logic;
    e1e2_reg_w      : in  std_logic;
    e1e2_m2r        : in  std_logic;
    e1e2_rd         : in  std_logic_vector(2 downto 0);
    e2m_valid       : in  std_logic;
    e2m_reg_w       : in  std_logic;
    e2m_m2r         : in  std_logic;
    e2m_rd          : in  std_logic_vector(2 downto 0);
    mwb_valid       : in  std_logic;
    mwb_reg_w       : in  std_logic;
    mwb_rd          : in  std_logic_vector(2 downto 0);
    fwd_a           : out std_logic_vector(1 downto 0);
    fwd_b           : out std_logic_vector(1 downto 0)
  );
end entity;

architecture rtl of fwd_unit is
begin
  fwd_a <= FWD_E1E2 when (idex_uses_rs1 = '1' and idex_no_fwd_ex1 = '0' and
    e1e2_valid = '1' and e1e2_reg_w = '1' and e1e2_m2r = '0' and
    e1e2_rd = idex_rsrc1) else
           FWD_E2M  when (idex_uses_rs1 = '1' and
    e2m_valid = '1' and e2m_reg_w = '1' and e2m_m2r = '0' and
    e2m_rd = idex_rsrc1) else
           FWD_WB   when (idex_uses_rs1 = '1' and
    mwb_valid = '1' and mwb_reg_w = '1' and
    mwb_rd = idex_rsrc1) else
           FWD_IDEX;

  fwd_b <= FWD_E1E2 when (idex_uses_rs2 = '1' and idex_no_fwd_ex1 = '0' and
    e1e2_valid = '1' and e1e2_reg_w = '1' and e1e2_m2r = '0' and
    e1e2_rd = idex_rsrc2) else
           FWD_E2M  when (idex_uses_rs2 = '1' and
    e2m_valid = '1' and e2m_reg_w = '1' and e2m_m2r = '0' and
    e2m_rd = idex_rsrc2) else
           FWD_WB   when (idex_uses_rs2 = '1' and
    mwb_valid = '1' and mwb_reg_w = '1' and
    mwb_rd = idex_rsrc2) else
           FWD_IDEX;
end architecture;
