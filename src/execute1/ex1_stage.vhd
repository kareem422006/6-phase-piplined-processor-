library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ex1_stage is
  generic (
    EXT_MASK : boolean := false
  );
  port (
    idex_a        : in  std_logic_vector(31 downto 0);
    idex_b        : in  std_logic_vector(31 downto 0);
    idex_imm32    : in  std_logic_vector(31 downto 0);
    idex_ex1_ctrl : in  std_logic_vector(6 downto 0);
    e1e2_res      : in  std_logic_vector(31 downto 0);
    e2m_res       : in  std_logic_vector(31 downto 0);
    wb_data       : in  std_logic_vector(31 downto 0);
    fwd_a         : in  std_logic_vector(1 downto 0);
    fwd_b         : in  std_logic_vector(1 downto 0);
    in_port       : in  std_logic_vector(31 downto 0);
    sh_mask_in    : in  std_logic_vector(31 downto 0) := (others => '0');
    shr_zero_in   : in  std_logic                     := '0';
    ex1_res       : out std_logic_vector(31 downto 0);
    b_fwd         : out std_logic_vector(31 downto 0);
    z             : out std_logic;
    n             : out std_logic;
    c             : out std_logic
  );
end entity;

architecture rtl of ex1_stage is
  signal a_fwd_s : std_logic_vector(31 downto 0);
  signal b_fwd_s : std_logic_vector(31 downto 0);
  signal alu_b_s : std_logic_vector(31 downto 0);
begin
  with fwd_a select
    a_fwd_s <= idex_a   when "00",
               e1e2_res when "01",
               e2m_res  when "10",
               wb_data  when others;

  with fwd_b select
    b_fwd_s <= idex_b   when "00",
               e1e2_res when "01",
               e2m_res  when "10",
               wb_data  when others;

  alu_b_s <= idex_imm32 when idex_ex1_ctrl(X1_SRCB) = '1' else b_fwd_s;

  u_alu: entity work.alu
    generic map (
      EXT_MASK => EXT_MASK
    )
    port map (
      a           => a_fwd_s,
      b           => alu_b_s,
      alu_func    => idex_ex1_ctrl(X1_ALUOP_H downto X1_ALUOP_L),
      in_port     => in_port,
      in_sel      => idex_ex1_ctrl(X1_INSEL),
      sh_mask_in  => sh_mask_in,
      shr_zero_in => shr_zero_in,
      res         => ex1_res,
      z           => z,
      n           => n,
      c           => c
    );

  b_fwd <= b_fwd_s;
end architecture;
