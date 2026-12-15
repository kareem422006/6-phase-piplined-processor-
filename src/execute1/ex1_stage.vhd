library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ex1_stage is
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
    ex1_res       : out std_logic_vector(31 downto 0);
    b_fwd         : out std_logic_vector(31 downto 0);
    z             : out std_logic;
    n             : out std_logic;
    c             : out std_logic
  );
end entity;

architecture rtl of ex1_stage is
  signal a_fwd_s   : std_logic_vector(31 downto 0);
  signal b_fwd_s   : std_logic_vector(31 downto 0);
  signal alu_b_s   : std_logic_vector(31 downto 0);
  signal alu_func  : std_logic_vector(3 downto 0);
  signal alu_res_s : std_logic_vector(31 downto 0);
begin
  u_fwd_a: entity work.mux4
    generic map (W => 32)
    port map (
      d0  => idex_a,
      d1  => e1e2_res,
      d2  => e2m_res,
      d3  => wb_data,
      sel => fwd_a,
      y   => a_fwd_s
    );

  u_fwd_b: entity work.mux4
    generic map (W => 32)
    port map (
      d0  => idex_b,
      d1  => e1e2_res,
      d2  => e2m_res,
      d3  => wb_data,
      sel => fwd_b,
      y   => b_fwd_s
    );

  u_srcb: entity work.mux2
    generic map (W => 32)
    port map (
      d0  => b_fwd_s,
      d1  => idex_imm32,
      sel => idex_ex1_ctrl(X1_SRCB),
      y   => alu_b_s
    );

  u_alu_ctrl: entity work.alu_ctrl
    port map (
      alu_op   => idex_ex1_ctrl(X1_ALUOP_H downto X1_ALUOP_L),
      alu_func => alu_func
    );

  u_alu: entity work.alu
    port map (
      a        => a_fwd_s,
      b        => alu_b_s,
      alu_func => alu_func,
      res      => alu_res_s,
      z        => z,
      n        => n,
      c        => c
    );

  u_res_mux: entity work.mux2
    generic map (W => 32)
    port map (
      d0  => alu_res_s,
      d1  => in_port,
      sel => idex_ex1_ctrl(X1_INSEL),
      y   => ex1_res
    );

  b_fwd <= b_fwd_s;
end architecture;
