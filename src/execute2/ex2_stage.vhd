library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ex2_stage is
  port (
    clk           : in  std_logic;
    clr           : in  std_logic;
    e1e2_res      : in  std_logic_vector(31 downto 0);
    e1e2_b_fwd    : in  std_logic_vector(31 downto 0);
    e1e2_imm32    : in  std_logic_vector(31 downto 0);
    e1e2_pc_ret   : in  std_logic_vector(31 downto 0);
    e1e2_z        : in  std_logic;
    e1e2_n        : in  std_logic;
    e1e2_c        : in  std_logic;
    e1e2_valid    : in  std_logic;
    e1e2_ex2_ctrl    : in  std_logic_vector(15 downto 0);
    rti_en           : in  std_logic;
    e1e2_pred_taken  : in  std_logic := '0';
    e1e2_pred_target : in  std_logic_vector(11 downto 0) := (others => '0');
    taken            : out std_logic;
    br_target        : out std_logic_vector(11 downto 0);
    mispredict       : out std_logic;
    redirect_pc      : out std_logic_vector(11 downto 0);
    mem_addr         : out std_logic_vector(11 downto 0);
    wdata         : out std_logic_vector(31 downto 0);
    ccr           : out std_logic_vector(3 downto 0);
    sp            : out std_logic_vector(31 downto 0)
  );
end entity;

architecture rtl of ex2_stage is
  signal flag_we_g   : std_logic_vector(1 downto 0);
  signal set_c_g     : std_logic;
  signal save_ccr_g  : std_logic;
  signal sp_we_g     : std_logic;
  signal clr_flg_eff : std_logic;
  signal ccr_s       : std_logic_vector(3 downto 0);
  signal sp_old_s    : std_logic_vector(31 downto 0);
  signal sp_next_s   : std_logic_vector(31 downto 0);
begin
  flag_we_g(0) <= e1e2_valid and e1e2_ex2_ctrl(X2_FWE_ZN);
  flag_we_g(1) <= e1e2_valid and e1e2_ex2_ctrl(X2_FWE_C);
  set_c_g      <= e1e2_valid and e1e2_ex2_ctrl(X2_SETC);
  save_ccr_g   <= e1e2_valid and e1e2_ex2_ctrl(X2_SAVE);
  sp_we_g      <= e1e2_valid and e1e2_ex2_ctrl(X2_SPWE);

  u_br: entity work.branch_unit
    port map (
      valid       => e1e2_valid,
      br_en       => e1e2_ex2_ctrl(X2_BREN),
      br_type     => e1e2_ex2_ctrl(X2_BRT_H downto X2_BRT_L),
      clr_flg     => e1e2_ex2_ctrl(X2_CLRF),
      ccr         => ccr_s,
      pred_taken  => e1e2_pred_taken,
      pred_target => e1e2_pred_target,
      br_target   => e1e2_imm32(11 downto 0),
      pc_fallthru => e1e2_pc_ret(11 downto 0),
      taken       => taken,
      clr_flg_eff => clr_flg_eff,
      mispredict  => mispredict,
      redirect_pc => redirect_pc
    );

  u_ccr: entity work.ccr_unit
    port map (
      clk         => clk,
      clr         => clr,
      z_in        => e1e2_z,
      n_in        => e1e2_n,
      c_in        => e1e2_c,
      flag_we     => flag_we_g,
      set_c       => set_c_g,
      clr_flg_eff => clr_flg_eff,
      flg_sel     => e1e2_ex2_ctrl(X2_FSEL_H downto X2_FSEL_L),
      save_ccr    => save_ccr_g,
      rti_en      => rti_en,
      ccr         => ccr_s,
      saved_ccr   => open
    );

  u_sp: entity work.sp_unit
    port map (
      clk     => clk,
      clr     => clr,
      sp_we   => sp_we_g,
      sp_inc  => e1e2_ex2_ctrl(X2_SPINC),
      sp_old  => sp_old_s,
      sp_next => sp_next_s
    );

  u_ea: entity work.ea_adder
    port map (
      ex1_res  => e1e2_res,
      b_fwd    => e1e2_b_fwd,
      imm32    => e1e2_imm32,
      sp_old   => sp_old_s(11 downto 0),
      sp_next  => sp_next_s(11 downto 0),
      ea_sel   => e1e2_ex2_ctrl(X2_EASEL),
      addr_src => e1e2_ex2_ctrl(X2_ASRC_H downto X2_ASRC_L),
      mem_addr => mem_addr
    );

  u_wdata: entity work.mux2
    generic map (W => 32)
    port map (
      d0  => e1e2_res,
      d1  => e1e2_pc_ret,
      sel => e1e2_ex2_ctrl(X2_WDSEL),
      y   => wdata
    );

  br_target <= e1e2_imm32(11 downto 0);
  ccr       <= ccr_s;
  sp        <= sp_old_s;
end architecture;
