library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity processor is
  generic (
    INIT_FILE : string := "NONE"
  );
  port (
    clk        : in  std_logic;
    rst        : in  std_logic;
    intr       : in  std_logic;
    in_port    : in  std_logic_vector(31 downto 0);
    out_port   : out std_logic_vector(31 downto 0);
    dbg_pc     : out std_logic_vector(31 downto 0);
    dbg_sp     : out std_logic_vector(31 downto 0);
    dbg_ccr    : out std_logic_vector(3 downto 0);
    dbg_halted : out std_logic;
    dbg_out_en : out std_logic
  );
end entity;

architecture rtl of processor is
  -- Group A: pins, reset, interrupts
  signal rst_sync     : std_logic;
  signal intr_sync    : std_logic;
  signal intr_pulse   : std_logic;
  signal reset_clr    : std_logic;
  signal drain        : std_logic;
  signal freeze       : std_logic;
  signal vec_sel      : std_logic;
  signal vec_type     : std_logic_vector(1 downto 0);
  signal saved_idx    : std_logic;
  signal vec_pc_load  : std_logic;
  signal hwint_pcsave : std_logic;
  signal hwint_inject : std_logic;
  signal vec_addr     : std_logic_vector(11 downto 0);

  -- Group B: fetch
  signal ram_addr         : std_logic_vector(11 downto 0);
  signal ram_q            : std_logic_vector(31 downto 0);
  signal pc               : std_logic_vector(31 downto 0);
  signal pc_ret           : std_logic_vector(31 downto 0);
  signal ifid_pc_ret      : std_logic_vector(31 downto 0);
  signal ifid_valid       : std_logic;
  signal bp_pred_taken    : std_logic;
  signal bp_pred_target   : std_logic_vector(11 downto 0);
  signal if_pred_taken    : std_logic;
  signal ifid_pred_taken  : std_logic;
  signal ifid_pred_target : std_logic_vector(11 downto 0);
  signal bp_upd_en        : std_logic;
  signal bp_upd_false_hit : std_logic;
  signal bp_upd_pc        : std_logic_vector(11 downto 0);

  -- Group C: decode
  signal dec_opcode    : std_logic_vector(4 downto 0);
  signal dec_rsrc1     : std_logic_vector(2 downto 0);
  signal dec_rsrc2     : std_logic_vector(2 downto 0);
  signal dec_int_idx   : std_logic;
  signal dec_imm16     : std_logic_vector(15 downto 0);
  signal dec_rd        : std_logic_vector(2 downto 0);
  signal d_ex1_ctrl    : std_logic_vector(6 downto 0);
  signal d_ex2_ctrl    : std_logic_vector(15 downto 0);
  signal d_m_ctrl      : std_logic_vector(3 downto 0);
  signal d_wb_ctrl     : std_logic_vector(4 downto 0);
  signal d_ext_op      : std_logic;
  signal d_uses_rs1    : std_logic;
  signal d_uses_rs2    : std_logic;
  signal is_2w         : std_logic;
  signal is_swap       : std_logic;
  signal is_ret        : std_logic;
  signal is_int        : std_logic;
  signal is_hlt        : std_logic;
  signal rf_rd1        : std_logic_vector(31 downto 0);
  signal rf_rd2        : std_logic_vector(31 downto 0);
  signal id_imm32      : std_logic_vector(31 downto 0);
  signal cf_ex1_ctrl   : std_logic_vector(6 downto 0);
  signal cf_ex2_ctrl   : std_logic_vector(15 downto 0);
  signal cf_m_ctrl     : std_logic_vector(3 downto 0);
  signal cf_wb_ctrl    : std_logic_vector(4 downto 0);
  signal cf_uses_rs1   : std_logic;
  signal cf_uses_rs2   : std_logic;
  signal cf_valid      : std_logic;
  signal idex_imm32    : std_logic_vector(31 downto 0);
  signal idex_pc_ret   : std_logic_vector(31 downto 0);
  signal idex_rsrc1    : std_logic_vector(2 downto 0);
  signal idex_rsrc2    : std_logic_vector(2 downto 0);
  signal idex_rd       : std_logic_vector(2 downto 0);
  signal idex_uses_rs1 : std_logic;
  signal idex_uses_rs2 : std_logic;
  signal idex_int_idx  : std_logic;
  signal idex_valid    : std_logic;
  signal idex_ex1_ctrl : std_logic_vector(6 downto 0);
  signal idex_ex2_ctrl : std_logic_vector(15 downto 0);
  signal idex_m_ctrl      : std_logic_vector(3 downto 0);
  signal idex_wb_ctrl     : std_logic_vector(4 downto 0);
  signal idex_pred_taken  : std_logic;
  signal idex_pred_target : std_logic_vector(11 downto 0);

  -- Group D: hazard / issue / swap / forwarding
  signal id_stall       : std_logic;
  signal pc_en          : std_logic;
  signal if_id_en       : std_logic;
  signal if_id_flush    : std_logic;
  signal id_flush       : std_logic;
  signal hold_latch     : std_logic;
  signal w1_en          : std_logic;
  signal swap_adv       : std_logic;
  signal safe_for_hwint : std_logic;
  signal wait_imm       : std_logic;
  signal ret_hold       : std_logic;
  signal hlt_active     : std_logic;
  signal use_hold       : std_logic;
  signal swap_state     : std_logic;
  signal fwd_a          : std_logic_vector(1 downto 0);
  signal fwd_b          : std_logic_vector(1 downto 0);

  -- Group E: EX1
  signal ex1_res       : std_logic_vector(31 downto 0);
  signal b_fwd         : std_logic_vector(31 downto 0);
  signal alu_z         : std_logic;
  signal alu_n         : std_logic;
  signal alu_c         : std_logic;
  signal e1e2_res      : std_logic_vector(31 downto 0);
  signal e1e2_b_fwd    : std_logic_vector(31 downto 0);
  signal e1e2_imm32    : std_logic_vector(31 downto 0);
  signal e1e2_pc_ret   : std_logic_vector(31 downto 0);
  signal e1e2_z        : std_logic;
  signal e1e2_n        : std_logic;
  signal e1e2_c        : std_logic;
  signal e1e2_rd       : std_logic_vector(2 downto 0);
  signal e1e2_int_idx  : std_logic;
  signal e1e2_valid    : std_logic;
  signal e1e2_ex2_ctrl : std_logic_vector(15 downto 0);
  signal e1e2_m_ctrl      : std_logic_vector(3 downto 0);
  signal e1e2_wb_ctrl     : std_logic_vector(4 downto 0);
  signal e1e2_pred_taken  : std_logic;
  signal e1e2_pred_target : std_logic_vector(11 downto 0);

  -- Group F: EX2
  signal taken        : std_logic;
  signal br_target    : std_logic_vector(11 downto 0);
  signal mispredict   : std_logic;
  signal redirect_pc  : std_logic_vector(11 downto 0);
  signal mem_addr     : std_logic_vector(11 downto 0);
  signal wdata        : std_logic_vector(31 downto 0);
  signal ccr          : std_logic_vector(3 downto 0);
  signal sp           : std_logic_vector(31 downto 0);
  signal e2m_res      : std_logic_vector(31 downto 0);
  signal e2m_mem_addr : std_logic_vector(11 downto 0);
  signal e2m_rd       : std_logic_vector(2 downto 0);
  signal e2m_int_idx  : std_logic;
  signal e2m_valid    : std_logic;
  signal e2m_m_ctrl   : std_logic_vector(3 downto 0);
  signal e2m_wb_ctrl  : std_logic_vector(4 downto 0);

  -- Group G: MEM / WB
  signal mwb_res     : std_logic_vector(31 downto 0);
  signal mwb_rd      : std_logic_vector(2 downto 0);
  signal mwb_valid   : std_logic;
  signal mwb_wb_ctrl : std_logic_vector(4 downto 0);
  signal wb_data     : std_logic_vector(31 downto 0);
  signal rf_we       : std_logic;
  signal ret_wb_load : std_logic;
  signal rti_en_eff  : std_logic;

  -- Group H: glue
  constant ZERO32         : std_logic_vector(31 downto 0) := (others => '0');
  signal id_valid_post     : std_logic;
  signal id_pred_taken_eff : std_logic;
  signal is_ldd_id         : std_logic;
  signal idex_imm32_in    : std_logic_vector(31 downto 0);
  signal idex_imm32_eff   : std_logic_vector(31 downto 0);
  signal idex_ex1_ctrl_in : std_logic_vector(6 downto 0);
  signal idex_ex2_ctrl_in : std_logic_vector(15 downto 0);
  signal idex_m_ctrl_in   : std_logic_vector(3 downto 0);
  signal idex_wb_ctrl_in  : std_logic_vector(4 downto 0);
  signal idex_m2r_eff     : std_logic;
  signal e1e2_m2r_eff     : std_logic;
  signal e2m_m2r_eff      : std_logic;
  signal idex_b_or_imm    : std_logic_vector(31 downto 0);
  signal ex1_alt_in       : std_logic_vector(31 downto 0);
  signal ex1_insel_eff    : std_logic;
  signal ex1_ctrl_to_ex1  : std_logic_vector(6 downto 0);
  signal idex_wdsel       : std_logic;
  signal is_ldd_ex1       : std_logic;
  signal is_std_ex1       : std_logic;
  signal std_ea           : std_logic_vector(11 downto 0);
  signal ex1_addr_or_imm  : std_logic_vector(11 downto 0);
  signal e1e2_imm32_in    : std_logic_vector(31 downto 0);
  signal e1e2_clrf_eff    : std_logic;
  signal e1e2_asrc_eff    : std_logic_vector(1 downto 0);
  signal ex2_ctrl_to_ex2  : std_logic_vector(15 downto 0);
  signal mwb_wb_ctrl_in   : std_logic_vector(4 downto 0);
  signal mem_rd_eff       : std_logic;
  signal mem_wr_eff       : std_logic;
  signal mem_op           : std_logic;
  signal soft_int_eff     : std_logic;
  signal load_q           : std_logic;
  signal id_valid_eff     : std_logic;
  signal pipe_empty       : std_logic;
begin
  -- Group A: pins, reset, interrupts
  u_rst_sync: entity work.input_sync
    generic map (W => 1)
    port map (
      clk        => clk,
      d_async(0) => rst,
      q_sync(0)  => rst_sync
    );

  u_intr_sync: entity work.input_sync
    generic map (W => 1)
    port map (
      clk        => clk,
      d_async(0) => intr,
      q_sync(0)  => intr_sync
    );

  u_intr_edge: entity work.edge_detect
    port map (
      clk    => clk,
      clr    => reset_clr,
      sig_in => intr_sync,
      pulse  => intr_pulse
    );

  u_irfsm: entity work.int_reset_fsm
    port map (
      clk            => clk,
      rst_sync       => rst_sync,
      intr_pulse     => intr_pulse,
      soft_int_en    => soft_int_eff,
      hw_int_en      => '0',
      int_idx        => e2m_int_idx,
      safe_for_hwint => safe_for_hwint,
      pipe_empty     => pipe_empty,
      reset_clr      => reset_clr,
      drain          => drain,
      freeze         => freeze,
      vec_sel        => vec_sel,
      vec_type       => vec_type,
      saved_idx      => saved_idx,
      vec_pc_load    => vec_pc_load,
      hwint_pcsave   => hwint_pcsave,
      hwint_inject   => hwint_inject
    );

  u_vec: entity work.vector_gen
    port map (
      vec_type  => vec_type,
      saved_idx => saved_idx,
      vec_addr  => vec_addr
    );

  -- Group B: fetch
  u_ram: entity work.unified_ram
    generic map (INIT_FILE => INIT_FILE)
    port map (
      clk   => clk,
      addr  => ram_addr,
      wdata => e2m_res,
      we    => mem_wr_eff,
      q     => ram_q
    );

  u_amux: entity work.ram_addr_mux
    port map (
      pc_addr  => pc(11 downto 0),
      vec_addr => vec_addr,
      mem_addr => e2m_mem_addr,
      vec_sel  => vec_sel,
      mem_op   => mem_op,
      ram_addr => ram_addr
    );

  if_pred_taken <= bp_pred_taken and pc_en;

  u_bp: entity work.branch_predictor
    generic map (IDX_W => 2)
    port map (
      clk           => clk,
      clr           => reset_clr,
      fetch_pc      => pc(11 downto 0),
      pred_taken    => bp_pred_taken,
      pred_target   => bp_pred_target,
      upd_en        => bp_upd_en,
      upd_false_hit => bp_upd_false_hit,
      upd_pc        => bp_upd_pc,
      upd_taken     => taken,
      upd_target    => br_target
    );

  u_pc: entity work.pc_unit
    port map (
      clk          => clk,
      clr          => reset_clr,
      pc_en        => pc_en,
      taken        => mispredict,
      br_target    => redirect_pc,
      load_q       => load_q,
      q_addr       => ram_q(11 downto 0),
      hwint_pcsave => hwint_pcsave,
      pred_taken   => if_pred_taken,
      pred_target  => bp_pred_target,
      pc           => pc,
      pc_ret       => pc_ret
    );

  u_ifid: entity work.if_id_reg
    generic map (DATAPATH_RESET => false)
    port map (
      clk              => clk,
      clr              => reset_clr,
      flush            => if_id_flush,
      en               => if_id_en,
      pc_save_en       => hwint_pcsave,
      pc_ret_in        => pc_ret,
      valid_in         => '1',
      pred_taken_in    => if_pred_taken,
      pred_target_in   => bp_pred_target,
      ifid_pc_ret      => ifid_pc_ret,
      ifid_valid       => ifid_valid,
      ifid_pred_taken  => ifid_pred_taken,
      ifid_pred_target => ifid_pred_target
    );

  -- Group C: decode
  u_decsel: entity work.dec_sel
    port map (
      clk        => clk,
      clr        => reset_clr,
      ram_q      => ram_q,
      hold_latch => hold_latch,
      use_hold   => use_hold,
      w1_en      => w1_en,
      wait_imm   => wait_imm,
      swap_state => swap_state,
      opcode     => dec_opcode,
      rdst       => open,
      rsrc1      => dec_rsrc1,
      rsrc2      => dec_rsrc2,
      two_word   => open,
      int_idx    => dec_int_idx,
      imm16      => dec_imm16,
      rd_out     => dec_rd
    );

  u_dec: entity work.decoder
    port map (
      opcode       => dec_opcode,
      swap_state   => swap_state,
      hwint_inject => hwint_inject,
      ex1_ctrl     => d_ex1_ctrl,
      ex2_ctrl     => d_ex2_ctrl,
      m_ctrl       => d_m_ctrl,
      wb_ctrl      => d_wb_ctrl,
      ext_op       => d_ext_op,
      uses_rs1     => d_uses_rs1,
      uses_rs2     => d_uses_rs2,
      is_2w        => is_2w,
      is_swap      => is_swap,
      is_ret       => is_ret,
      is_int       => is_int,
      is_hlt       => is_hlt
    );

  u_rf: entity work.reg_file
    generic map (SYNC_READ => true)
    port map (
      clk     => clk,
      clr     => reset_clr,
      rsrc1   => dec_rsrc1,
      rsrc2   => dec_rsrc2,
      we      => rf_we,
      wr_addr => mwb_rd,
      wr_data => wb_data,
      rd1     => rf_rd1,
      rd2     => rf_rd2
    );

  u_ext: entity work.sign_zero_ext
    port map (
      imm16  => dec_imm16,
      ext_op => d_ext_op,
      imm32  => id_imm32
    );

  id_valid_post <= id_valid_eff and (not id_flush);

  u_cflush: entity work.ctrl_flush
    port map (
      flush        => '0',
      ex1_ctrl_in  => d_ex1_ctrl,
      ex2_ctrl_in  => d_ex2_ctrl,
      m_ctrl_in    => d_m_ctrl,
      wb_ctrl_in   => d_wb_ctrl,
      uses_rs1_in  => d_uses_rs1,
      uses_rs2_in  => d_uses_rs2,
      valid_in     => id_valid_post,
      ex1_ctrl_out => cf_ex1_ctrl,
      ex2_ctrl_out => cf_ex2_ctrl,
      m_ctrl_out   => cf_m_ctrl,
      wb_ctrl_out  => cf_wb_ctrl,
      uses_rs1_out => cf_uses_rs1,
      uses_rs2_out => cf_uses_rs2,
      valid_out    => cf_valid
    );

  is_ldd_id        <= cf_m_ctrl(M_RD) and (not cf_ex2_ctrl(X2_SPWE));
  idex_imm32_in    <= x"000" & "000" & id_imm32(16) & id_imm32(15 downto 0);
  idex_ex1_ctrl_in <= (ALU_ADD & "100") when is_ldd_id = '1' else cf_ex1_ctrl;
  idex_ex2_ctrl_in <= cf_ex2_ctrl(15 downto 10) & "000000" & cf_ex2_ctrl(X2_SPWE) & "00" & cf_ex2_ctrl(X2_SAVE);
  idex_m_ctrl_in   <= cf_m_ctrl(3 downto 1) & '0';
  idex_wb_ctrl_in  <= cf_wb_ctrl(W_REGW) & '0' & cf_wb_ctrl(W_OUT downto W_RTI);

  id_pred_taken_eff <= ifid_pred_taken and (not hwint_inject);

  u_idex: entity work.id_ex1_reg
    generic map (DATAPATH_RESET => false)
    port map (
      clk              => clk,
      clr              => reset_clr,
      flush            => mispredict,
      a_in             => ZERO32,
      b_in             => ZERO32,
      imm32_in         => idex_imm32_in,
      pc_ret_in        => ifid_pc_ret,
      rsrc1_in         => dec_rsrc1,
      rsrc2_in         => dec_rsrc2,
      rd_in            => dec_rd,
      uses_rs1_in      => cf_uses_rs1,
      uses_rs2_in      => cf_uses_rs2,
      int_idx_in       => dec_int_idx,
      valid_in         => cf_valid,
      ex1_ctrl_in      => idex_ex1_ctrl_in,
      ex2_ctrl_in      => idex_ex2_ctrl_in,
      m_ctrl_in        => idex_m_ctrl_in,
      wb_ctrl_in       => idex_wb_ctrl_in,
      pred_taken_in    => id_pred_taken_eff,
      pred_target_in   => ifid_pred_target,
      idex_a           => open,
      idex_b           => open,
      idex_imm32       => idex_imm32,
      idex_pc_ret      => idex_pc_ret,
      idex_rsrc1       => idex_rsrc1,
      idex_rsrc2       => idex_rsrc2,
      idex_rd          => idex_rd,
      idex_uses_rs1    => idex_uses_rs1,
      idex_uses_rs2    => idex_uses_rs2,
      idex_int_idx     => idex_int_idx,
      idex_valid       => idex_valid,
      idex_ex1_ctrl    => idex_ex1_ctrl,
      idex_ex2_ctrl    => idex_ex2_ctrl,
      idex_m_ctrl      => idex_m_ctrl,
      idex_wb_ctrl     => idex_wb_ctrl,
      idex_pred_taken  => idex_pred_taken,
      idex_pred_target => idex_pred_target
    );

  idex_imm32_eff <= (15 downto 0 => idex_imm32(16)) & idex_imm32(15 downto 0);
  idex_m2r_eff   <= idex_m_ctrl(M_RD) and idex_wb_ctrl(W_REGW);
  e1e2_m2r_eff   <= e1e2_m_ctrl(M_RD) and e1e2_wb_ctrl(W_REGW);
  e2m_m2r_eff    <= e2m_m_ctrl(M_RD) and e2m_wb_ctrl(W_REGW);

  -- Group D: hazard / issue / swap / forwarding
  u_haz: entity work.hazard_unit
    port map (
      ifid_valid     => ifid_valid,
      use_hold       => use_hold,
      wait_imm       => wait_imm,
      ret_hold       => ret_hold,
      hlt_active     => hlt_active,
      swap_state     => swap_state,
      uses_rs1       => d_uses_rs1,
      uses_rs2       => d_uses_rs2,
      is_2w          => is_2w,
      is_swap        => is_swap,
      is_ret         => is_ret,
      is_int         => is_int,
      is_hlt         => is_hlt,
      id_rsrc1       => dec_rsrc1,
      id_rsrc2       => dec_rsrc2,
      idex_valid     => idex_valid,
      idex_m2r       => idex_m2r_eff,
      idex_rd        => idex_rd,
      e1e2_valid     => e1e2_valid,
      e1e2_m2r       => e1e2_m2r_eff,
      e1e2_rd        => e1e2_rd,
      mem_op         => mem_op,
      taken          => mispredict,
      drain          => drain,
      vec_sel        => vec_sel,
      freeze         => freeze,
      hwint_inject   => hwint_inject,
      id_stall       => id_stall,
      pc_en          => pc_en,
      if_id_en       => if_id_en,
      if_id_flush    => if_id_flush,
      id_flush       => id_flush,
      hold_latch     => hold_latch,
      w1_en          => w1_en,
      swap_adv       => swap_adv,
      safe_for_hwint => safe_for_hwint
    );

  u_issue: entity work.issue_fsm
    port map (
      clk         => clk,
      clr         => reset_clr,
      taken       => mispredict,
      ifid_valid  => ifid_valid,
      id_stall    => id_stall,
      hold_latch  => hold_latch,
      swap_adv    => swap_adv,
      swap_state  => swap_state,
      is_2w       => is_2w,
      is_ret      => is_ret,
      is_int      => is_int,
      is_hlt      => is_hlt,
      freeze      => freeze,
      ret_wb_load => ret_wb_load,
      vec_pc_load => vec_pc_load,
      wait_imm    => wait_imm,
      ret_hold    => ret_hold,
      hlt_active  => hlt_active,
      use_hold    => use_hold
    );

  u_swap: entity work.swap_sequencer
    port map (
      clk        => clk,
      clr        => reset_clr,
      taken      => mispredict,
      swap_in    => is_swap,
      swap_adv   => swap_adv,
      swap_state => swap_state
    );

  u_fwd: entity work.fwd_unit
    port map (
      idex_rsrc1      => idex_rsrc1,
      idex_rsrc2      => idex_rsrc2,
      idex_uses_rs1   => idex_uses_rs1,
      idex_uses_rs2   => idex_uses_rs2,
      idex_no_fwd_ex1 => idex_ex1_ctrl(X1_NOFWD),
      e1e2_valid      => e1e2_valid,
      e1e2_reg_w      => e1e2_wb_ctrl(W_REGW),
      e1e2_m2r        => e1e2_m2r_eff,
      e1e2_rd         => e1e2_rd,
      e2m_valid       => e2m_valid,
      e2m_reg_w       => e2m_wb_ctrl(W_REGW),
      e2m_m2r         => e2m_m2r_eff,
      e2m_rd          => e2m_rd,
      mwb_valid       => mwb_valid,
      mwb_reg_w       => mwb_wb_ctrl(W_REGW),
      mwb_rd          => mwb_rd,
      fwd_a           => fwd_a,
      fwd_b           => fwd_b
    );

  -- Group E: EX1
  idex_b_or_imm   <= idex_imm32_eff when idex_ex1_ctrl(X1_SRCB) = '1' else rf_rd2;
  idex_wdsel      <= (idex_ex2_ctrl(X2_BREN) and idex_m_ctrl(M_WR)) or idex_ex2_ctrl(X2_SAVE);
  ex1_alt_in      <= (x"00000" & idex_pc_ret(11 downto 0)) when idex_wdsel = '1' else in_port;
  ex1_insel_eff   <= idex_ex1_ctrl(X1_INSEL) or idex_wdsel;
  ex1_ctrl_to_ex1 <= idex_ex1_ctrl(X1_ALUOP_H downto X1_ALUOP_L) & '0' & ex1_insel_eff & idex_ex1_ctrl(X1_NOFWD);

  u_ex1: entity work.ex1_stage
    port map (
      idex_a        => rf_rd1,
      idex_b        => idex_b_or_imm,
      idex_imm32    => ZERO32,
      idex_ex1_ctrl => ex1_ctrl_to_ex1,
      e1e2_res      => e1e2_res,
      e2m_res       => e2m_res,
      wb_data       => wb_data,
      fwd_a         => fwd_a,
      fwd_b         => fwd_b,
      in_port       => ex1_alt_in,
      ex1_res       => ex1_res,
      b_fwd         => b_fwd,
      z             => alu_z,
      n             => alu_n,
      c             => alu_c
    );

  is_ldd_ex1      <= idex_m_ctrl(M_RD) and (not idex_ex2_ctrl(X2_SPWE));
  is_std_ex1      <= idex_m_ctrl(M_WR) and (not idex_ex2_ctrl(X2_SPWE));
  std_ea          <= std_logic_vector(unsigned(b_fwd(11 downto 0)) + unsigned(idex_imm32(11 downto 0)));
  ex1_addr_or_imm <= ex1_res(11 downto 0) when is_ldd_ex1 = '1' else
                     std_ea               when is_std_ex1 = '1' else
                     idex_imm32(11 downto 0);
  e1e2_imm32_in   <= x"00000" & ex1_addr_or_imm;

  u_e1e2: entity work.ex1_ex2_reg
    generic map (DATAPATH_RESET => false)
    port map (
      clk              => clk,
      clr              => reset_clr,
      flush            => mispredict,
      ex1_res_in       => ex1_res,
      b_fwd_in         => ZERO32,
      imm32_in         => e1e2_imm32_in,
      pc_ret_in        => idex_pc_ret,
      z_in             => alu_z,
      n_in             => alu_n,
      c_in             => alu_c,
      rd_in            => idex_rd,
      int_idx_in       => idex_int_idx,
      valid_in         => idex_valid,
      ex2_ctrl_in      => idex_ex2_ctrl,
      m_ctrl_in        => idex_m_ctrl,
      wb_ctrl_in       => idex_wb_ctrl,
      pred_taken_in    => idex_pred_taken,
      pred_target_in   => idex_pred_target,
      e1e2_res         => e1e2_res,
      e1e2_b_fwd       => e1e2_b_fwd,
      e1e2_imm32       => e1e2_imm32,
      e1e2_pc_ret      => e1e2_pc_ret,
      e1e2_z           => e1e2_z,
      e1e2_n           => e1e2_n,
      e1e2_c           => e1e2_c,
      e1e2_rd          => e1e2_rd,
      e1e2_int_idx     => e1e2_int_idx,
      e1e2_valid       => e1e2_valid,
      e1e2_ex2_ctrl    => e1e2_ex2_ctrl,
      e1e2_m_ctrl      => e1e2_m_ctrl,
      e1e2_wb_ctrl     => e1e2_wb_ctrl,
      e1e2_pred_taken  => e1e2_pred_taken,
      e1e2_pred_target => e1e2_pred_target
    );

  -- Group F: EX2
  e1e2_clrf_eff   <= e1e2_ex2_ctrl(X2_BREN) and (not (e1e2_ex2_ctrl(X2_BRT_H) and e1e2_ex2_ctrl(X2_BRT_L)));
  e1e2_asrc_eff   <= (e1e2_ex2_ctrl(X2_SPWE) and e1e2_m_ctrl(M_RD)) & (not e1e2_ex2_ctrl(X2_SPWE));
  ex2_ctrl_to_ex2 <= e1e2_ex2_ctrl(X2_BREN) &
                     e1e2_ex2_ctrl(X2_BRT_H downto X2_BRT_L) &
                     e1e2_ex2_ctrl(X2_FWE_C) &
                     e1e2_ex2_ctrl(X2_FWE_ZN) &
                     e1e2_ex2_ctrl(X2_SETC) &
                     e1e2_clrf_eff &
                     e1e2_ex2_ctrl(X2_BRT_H downto X2_BRT_L) &
                     '1' &
                     e1e2_asrc_eff &
                     e1e2_ex2_ctrl(X2_SPWE) &
                     e1e2_m_ctrl(M_RD) &
                     '0' &
                     e1e2_ex2_ctrl(X2_SAVE);

  bp_upd_en        <= e1e2_valid and e1e2_ex2_ctrl(X2_BREN);
  bp_upd_false_hit <= e1e2_valid and (not e1e2_ex2_ctrl(X2_BREN)) and e1e2_pred_taken;
  bp_upd_pc        <= std_logic_vector(unsigned(e1e2_pc_ret(11 downto 0)) - 1);

  u_ex2: entity work.ex2_stage
    port map (
      clk              => clk,
      clr              => reset_clr,
      e1e2_res         => e1e2_res,
      e1e2_b_fwd       => e1e2_b_fwd,
      e1e2_imm32       => e1e2_imm32,
      e1e2_pc_ret      => e1e2_pc_ret,
      e1e2_z           => e1e2_z,
      e1e2_n           => e1e2_n,
      e1e2_c           => e1e2_c,
      e1e2_valid       => e1e2_valid,
      e1e2_ex2_ctrl    => ex2_ctrl_to_ex2,
      rti_en           => rti_en_eff,
      e1e2_pred_taken  => e1e2_pred_taken,
      e1e2_pred_target => e1e2_pred_target,
      taken            => taken,
      br_target        => br_target,
      mispredict       => mispredict,
      redirect_pc      => redirect_pc,
      mem_addr         => mem_addr,
      wdata            => wdata,
      ccr              => ccr,
      sp               => sp
    );

  u_e2m: entity work.ex2_mem_reg
    generic map (DATAPATH_RESET => false)
    port map (
      clk          => clk,
      clr          => reset_clr,
      ex2_res_in   => wdata,
      mem_addr_in  => mem_addr,
      wdata_in     => ZERO32,
      rd_in        => e1e2_rd,
      int_idx_in   => e1e2_int_idx,
      valid_in     => e1e2_valid,
      m_ctrl_in    => e1e2_m_ctrl,
      wb_ctrl_in   => e1e2_wb_ctrl,
      e2m_res      => e2m_res,
      e2m_mem_addr => e2m_mem_addr,
      e2m_wdata    => open,
      e2m_rd       => e2m_rd,
      e2m_int_idx  => e2m_int_idx,
      e2m_valid    => e2m_valid,
      e2m_m_ctrl   => e2m_m_ctrl,
      e2m_wb_ctrl  => e2m_wb_ctrl
    );

  -- Group G: MEM / WB
  mwb_wb_ctrl_in <= e2m_wb_ctrl(W_REGW) & e2m_m2r_eff & e2m_wb_ctrl(W_OUT downto W_RTI);

  u_mwb: entity work.mem_wb_reg
    generic map (DATAPATH_RESET => false)
    port map (
      clk         => clk,
      clr         => reset_clr,
      ex2_res_in  => e2m_res,
      rd_in       => e2m_rd,
      valid_in    => e2m_valid,
      wb_ctrl_in  => mwb_wb_ctrl_in,
      mwb_res     => mwb_res,
      mwb_rd      => mwb_rd,
      mwb_valid   => mwb_valid,
      mwb_wb_ctrl => mwb_wb_ctrl
    );

  u_wb: entity work.wb_stage
    port map (
      clk         => clk,
      clr         => reset_clr,
      mwb_res     => mwb_res,
      ram_q       => ram_q,
      mwb_valid   => mwb_valid,
      mwb_wb_ctrl => mwb_wb_ctrl,
      wb_data     => wb_data,
      rf_we       => rf_we,
      ret_wb_load => ret_wb_load,
      rti_en_eff  => rti_en_eff,
      out_port    => out_port
    );

  -- Group H: glue & debug outputs
  mem_rd_eff   <= e2m_valid and e2m_m_ctrl(M_RD);
  mem_wr_eff   <= e2m_valid and e2m_m_ctrl(M_WR);
  mem_op       <= mem_rd_eff or mem_wr_eff;
  soft_int_eff <= e2m_valid and e2m_m_ctrl(M_SINT);
  load_q       <= vec_pc_load or ret_wb_load;
  id_valid_eff <= ifid_valid or use_hold or hwint_inject;
  pipe_empty   <= not(ifid_valid or use_hold or idex_valid or e1e2_valid or e2m_valid or mwb_valid);

  dbg_pc     <= pc;
  dbg_sp     <= sp;
  dbg_ccr    <= ccr;
  dbg_halted <= hlt_active;
  dbg_out_en <= mwb_valid and mwb_wb_ctrl(W_OUT);
end architecture;
