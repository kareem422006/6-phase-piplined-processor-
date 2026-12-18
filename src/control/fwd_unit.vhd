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
  signal e1e2_en : std_logic;
  signal e2m_en  : std_logic;
  signal mwb_en  : std_logic;
  signal a_h1    : std_logic;
  signal a_h2    : std_logic;
  signal a_h3    : std_logic;
  signal b_h1    : std_logic;
  signal b_h2    : std_logic;
  signal b_h3    : std_logic;
begin
  e1e2_en <= (not idex_no_fwd_ex1) and e1e2_valid and e1e2_reg_w and (not e1e2_m2r);
  e2m_en  <= e2m_valid and e2m_reg_w and (not e2m_m2r);
  mwb_en  <= mwb_valid and mwb_reg_w;

  a_h1 <= '1' when (e1e2_en = '1' and e1e2_rd = idex_rsrc1) else '0';
  a_h2 <= '1' when (e2m_en  = '1' and e2m_rd  = idex_rsrc1) else '0';
  a_h3 <= '1' when (mwb_en  = '1' and mwb_rd  = idex_rsrc1) else '0';

  b_h1 <= '1' when (e1e2_en = '1' and e1e2_rd = idex_rsrc2) else '0';
  b_h2 <= '1' when (e2m_en  = '1' and e2m_rd  = idex_rsrc2) else '0';
  b_h3 <= '1' when (mwb_en  = '1' and mwb_rd  = idex_rsrc2) else '0';

  fwd_a(1) <= idex_uses_rs1 and (not a_h1) and (a_h2 or a_h3);
  fwd_a(0) <= idex_uses_rs1 and (a_h1 or ((not a_h2) and a_h3));

  fwd_b(1) <= idex_uses_rs2 and (not b_h1) and (b_h2 or b_h3);
  fwd_b(0) <= idex_uses_rs2 and (b_h1 or ((not b_h2) and b_h3));
end architecture;
