library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity ex2_stage is
  port (
    clk                 : in  std_logic;
    clr                 : in  std_logic;
    e1e2_res            : in  std_logic_vector(31 downto 0);
    e1e2_addr_imm       : in  std_logic_vector(11 downto 0);
    e1e2_pc_ret         : in  std_logic_vector(11 downto 0);
    e1e2_z              : in  std_logic;
    e1e2_n              : in  std_logic;
    e1e2_c              : in  std_logic;
    e1e2_valid          : in  std_logic;
    e1e2_ex2_op         : in  std_logic_vector(3 downto 0);
    e1e2_m_rd           : in  std_logic;
    rti_en              : in  std_logic;
    e1e2_pred_taken     : in  std_logic := '0';
    e1e2_pred_tgt_match : in  std_logic := '1';
    taken               : out std_logic;
    br_target           : out std_logic_vector(11 downto 0);
    mispredict          : out std_logic;
    redirect_pc         : out std_logic_vector(11 downto 0);
    mem_addr            : out std_logic_vector(11 downto 0);
    ex2_data            : out std_logic_vector(31 downto 0);
    ccr                 : out std_logic_vector(3 downto 0);
    sp                  : out std_logic_vector(11 downto 0)
  );
end entity;

architecture rtl of ex2_stage is
  signal br_en       : std_logic;
  signal sp_we       : std_logic;
  signal br_type     : std_logic_vector(1 downto 0);
  signal wdsel       : std_logic;
  signal flag_we_g   : std_logic_vector(1 downto 0);
  signal set_c_g     : std_logic;
  signal save_ccr_g  : std_logic;
  signal sp_we_g     : std_logic;
  signal is_cond_br  : std_logic;
  signal clr_flg_eff : std_logic;
  signal ccr_s       : std_logic_vector(3 downto 0);
  signal sp_old_s    : std_logic_vector(11 downto 0);
  signal sp_next_s   : std_logic_vector(11 downto 0);
begin
  br_en        <= e1e2_ex2_op(3);
  sp_we        <= e1e2_ex2_op(2);
  br_type      <= e1e2_ex2_op(1 downto 0);
  is_cond_br   <= e1e2_ex2_op(3) and (not (e1e2_ex2_op(1) and e1e2_ex2_op(0)));
  flag_we_g(0) <= e1e2_valid and (not e1e2_ex2_op(3)) and e1e2_ex2_op(1);
  flag_we_g(1) <= e1e2_valid and (not e1e2_ex2_op(3)) and e1e2_ex2_op(1) and e1e2_ex2_op(0);
  set_c_g      <= e1e2_valid and (not e1e2_ex2_op(3)) and (not e1e2_ex2_op(2)) and
                  (not e1e2_ex2_op(1)) and e1e2_ex2_op(0);
  save_ccr_g   <= e1e2_valid and (not e1e2_ex2_op(3)) and e1e2_ex2_op(2) and e1e2_ex2_op(0);
  sp_we_g      <= e1e2_valid and sp_we;
  wdsel        <= sp_we and e1e2_ex2_op(0);

  u_br: entity work.branch_unit
    port map (
      valid          => e1e2_valid,
      br_en          => br_en,
      br_type        => br_type,
      clr_flg        => is_cond_br,
      ccr            => ccr_s,
      pred_taken     => e1e2_pred_taken,
      pred_tgt_match => e1e2_pred_tgt_match,
      br_target      => e1e2_addr_imm,
      pc_fallthru    => e1e2_pc_ret,
      taken          => taken,
      clr_flg_eff    => clr_flg_eff,
      mispredict     => mispredict,
      redirect_pc    => redirect_pc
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
      flg_sel     => br_type,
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
      sp_inc  => e1e2_m_rd,
      sp_old  => sp_old_s,
      sp_next => sp_next_s
    );

  mem_addr <= sp_next_s when (sp_we = '1' and e1e2_m_rd = '1') else
              sp_old_s  when sp_we = '1' else
              e1e2_addr_imm;

  ex2_data  <= (x"00000" & e1e2_pc_ret) when wdsel = '1' else e1e2_res;
  br_target <= e1e2_addr_imm;
  ccr       <= ccr_s;
  sp        <= sp_old_s;
end architecture;
