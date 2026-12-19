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
  signal pc               : std_logic_vector(11 downto 0);
  signal pc_ret           : std_logic_vector(11 downto 0);
  signal ifid_pc_ret      : std_logic_vector(11 downto 0);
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
  signal dec_opcode          : std_logic_vector(4 downto 0);
  signal dec_rsrc1           : std_logic_vector(2 downto 0);
  signal dec_rsrc2           : std_logic_vector(2 downto 0);
  signal dec_int_idx         : std_logic;
  signal dec_imm16           : std_logic_vector(15 downto 0);
  signal dec_rd              : std_logic_vector(2 downto 0);
  signal d_ex1_ctrl          : std_logic_vector(6 downto 0);
  signal d_ex2_ctrl          : std_logic_vector(15 downto 0);
  signal d_m_ctrl            : std_logic_vector(3 downto 0);
  signal d_wb_ctrl           : std_logic_vector(4 downto 0);
  signal d_ext_op            : std_logic;
  signal d_uses_rs1          : std_logic;
  signal d_uses_rs2          : std_logic;
  signal is_2w               : std_logic;
  signal is_swap             : std_logic;
  signal is_ret              : std_logic;
  signal is_int              : std_logic;
  signal is_hlt              : std_logic;
  signal rf_rd1              : std_logic_vector(31 downto 0);
  signal rf_rd2              : std_logic_vector(31 downto 0);
  signal idex_imm16          : std_logic_vector(15 downto 0);
  signal idex_ext_op         : std_logic;
  signal idex_pc_ret         : std_logic_vector(11 downto 0);
  signal idex_fwd_a          : std_logic_vector(1 downto 0);
  signal idex_fwd_b          : std_logic_vector(1 downto 0);
  signal idex_rd             : std_logic_vector(2 downto 0);
  signal idex_valid          : std_logic;
  signal idex_ex1_op         : std_logic_vector(3 downto 0);
  signal idex_ex2_op         : std_logic_vector(3 downto 0);
  signal idex_m_op           : std_logic_vector(1 downto 0);
  signal idex_wb_op          : std_logic_vector(2 downto 0);
  signal idex_pred_taken     : std_logic;
  signal idex_pred_tgt_match : std_logic;

  -- Group D: hazard / issue / swap / forwarding (forwarding runs in ID, shares comparators with hazard)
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
  signal id_fwd_a       : std_logic_vector(1 downto 0);
  signal id_fwd_b       : std_logic_vector(1 downto 0);

  -- Group E: EX1
  signal idex_imm32          : std_logic_vector(31 downto 0);
  signal idex_srcb           : std_logic;
  signal idex_insel          : std_logic;
  signal idex_alu_op         : std_logic_vector(3 downto 0);
  signal idex_b_or_imm       : std_logic_vector(31 downto 0);
  signal idex_ex1_ctrl_s     : std_logic_vector(6 downto 0);
  signal ex1_res             : std_logic_vector(31 downto 0);
  signal b_fwd               : std_logic_vector(31 downto 0);
  signal alu_z               : std_logic;
  signal alu_n               : std_logic;
  signal alu_c               : std_logic;
  signal e1e2_res            : std_logic_vector(31 downto 0);
  signal e1e2_addr_imm       : std_logic_vector(11 downto 0);
  signal e1e2_pc_ret         : std_logic_vector(11 downto 0);
  signal e1e2_z              : std_logic;
  signal e1e2_n              : std_logic;
  signal e1e2_c              : std_logic;
  signal e1e2_rd             : std_logic_vector(2 downto 0);
  signal e1e2_valid          : std_logic;
  signal e1e2_ex2_op         : std_logic_vector(3 downto 0);
  signal e1e2_m_op           : std_logic_vector(1 downto 0);
  signal e1e2_wb_op          : std_logic_vector(2 downto 0);
  signal e1e2_pred_taken     : std_logic;
  signal e1e2_pred_tgt_match : std_logic;

  -- Group F: EX2
  signal e1e2_m_rd    : std_logic;
  signal taken        : std_logic;
  signal br_target    : std_logic_vector(11 downto 0);
  signal mispredict   : std_logic;
  signal redirect_pc  : std_logic_vector(11 downto 0);
  signal mem_addr     : std_logic_vector(11 downto 0);
  signal ex2_data     : std_logic_vector(31 downto 0);
  signal ccr          : std_logic_vector(3 downto 0);
  signal sp           : std_logic_vector(11 downto 0);
  signal e2m_data     : std_logic_vector(31 downto 0);
  signal e2m_mem_addr : std_logic_vector(11 downto 0);
  signal e2m_rd       : std_logic_vector(2 downto 0);
  signal e2m_valid    : std_logic;
  signal e2m_m_op     : std_logic_vector(1 downto 0);
  signal e2m_wb_op    : std_logic_vector(2 downto 0);

  -- Group G: MEM / WB
  signal mwb_res     : std_logic_vector(31 downto 0);
  signal mwb_rd      : std_logic_vector(2 downto 0);
  signal mwb_valid   : std_logic;
  signal mwb_wb_op   : std_logic_vector(2 downto 0);
  signal wb_data     : std_logic_vector(31 downto 0);
  signal rf_we       : std_logic;
  signal ret_wb_load : std_logic;
  signal rti_en_eff  : std_logic;

  -- Group H: glue
  signal id_valid_post     : std_logic;
  signal id_pred_taken_eff : std_logic;
  signal id_pred_tgt_match : std_logic;
  signal id_rd             : std_logic_vector(2 downto 0);
  signal is_ldd_id         : std_logic;
  signal id_ex1_op         : std_logic_vector(3 downto 0);
  signal id_ex2_op         : std_logic_vector(3 downto 0);
  signal id_m_op           : std_logic_vector(1 downto 0);
  signal id_wb_op          : std_logic_vector(2 downto 0);
  signal idex_m2r          : std_logic;
  signal e1e2_m2r          : std_logic;
  signal idex_m_rd         : std_logic;
  signal is_ldd_ex1        : std_logic;
  signal is_std_ex1        : std_logic;
  signal std_ea            : std_logic_vector(11 downto 0);
  signal ex1_addr_imm      : std_logic_vector(11 downto 0);
  signal mem_wr_eff        : std_logic;
  signal mem_op            : std_logic;
  signal soft_int_eff      : std_logic;
  signal load_q            : std_logic;
  signal id_valid_eff      : std_logic;
  signal pipe_empty        : std_logic;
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
      int_idx        => e2m_rd(0),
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
      wdata => e2m_data,
      we    => mem_wr_eff,
      q     => ram_q
    );

  u_amux: entity work.ram_addr_mux
    port map (
      pc_addr  => pc,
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
      fetch_pc      => pc,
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

  -- Share rd(0) with int_idx on INT (INT has WB_NONE so rd is never matched by fwd/hazard)
  id_rd         <= dec_rd(2 downto 1) & dec_int_idx when is_int = '1' else dec_rd;
  id_valid_post <= id_valid_eff and (not id_flush);
  is_ldd_id     <= d_m_ctrl(M_RD) and (not d_ex2_ctrl(X2_SPWE));

  -- Compact 4-bit EX1 op encoding (routes LDD through ALU_ADD + SrcB for EA calculation)
  p_enc_ex1: process (is_ldd_id, d_ex1_ctrl)
    variable alu_op_v : std_logic_vector(3 downto 0);
  begin
    alu_op_v := d_ex1_ctrl(X1_ALUOP_H downto X1_ALUOP_L);
    if is_ldd_id = '1' then
      id_ex1_op <= EX1_IADD;
    elsif d_ex1_ctrl(X1_INSEL) = '1' then
      id_ex1_op <= EX1_IN;
    elsif d_ex1_ctrl(X1_SRCB) = '1' then
      case alu_op_v is
        when ALU_ADD => id_ex1_op <= EX1_IADD;
        when ALU_SHL => id_ex1_op <= EX1_SHL;
        when ALU_SHR => id_ex1_op <= EX1_SHR;
        when others  => id_ex1_op <= EX1_LDM;
      end case;
    else
      case alu_op_v is
        when ALU_ADD => id_ex1_op <= EX1_ADD;
        when ALU_SUB => id_ex1_op <= EX1_SUB;
        when ALU_AND => id_ex1_op <= EX1_AND;
        when ALU_NOT => id_ex1_op <= EX1_NOT;
        when ALU_INC => id_ex1_op <= EX1_INC;
        when ALU_PSB => id_ex1_op <= EX1_PSB;
        when others  => id_ex1_op <= EX1_PSA;
      end case;
    end if;
  end process;

  id_ex2_op <= (d_ex2_ctrl(X2_BREN) & d_ex2_ctrl(X2_SPWE) & d_ex2_ctrl(X2_BRT_H downto X2_BRT_L))
                 when d_ex2_ctrl(X2_BREN) = '1' else
               ("010" & d_ex2_ctrl(X2_SAVE))
                 when d_ex2_ctrl(X2_SPWE) = '1' else
               ("001" & d_ex2_ctrl(X2_FWE_C))
                 when d_ex2_ctrl(X2_FWE_ZN) = '1' else
               ("000" & d_ex2_ctrl(X2_SETC));

  id_m_op  <= d_m_ctrl(M_WR) & (d_m_ctrl(M_RD) or d_m_ctrl(M_SINT));
  id_wb_op <= (d_wb_ctrl(W_OUT) or d_wb_ctrl(W_RTI)) &
              d_wb_ctrl(W_REGW) &
              (d_wb_ctrl(W_M2R) or d_wb_ctrl(W_RET) or d_wb_ctrl(W_RTI));

  id_pred_taken_eff <= ifid_pred_taken and (not hwint_inject);
  id_pred_tgt_match <= '1' when (ifid_pred_target = dec_imm16(11 downto 0)) else '0';

  u_idex: entity work.id_ex1_reg
    port map (
      clk                 => clk,
      clr                 => reset_clr,
      flush               => mispredict,
      imm16_in            => dec_imm16,
      ext_op_in           => d_ext_op,
      pc_ret_in           => ifid_pc_ret,
      fwd_a_in            => id_fwd_a,
      fwd_b_in            => id_fwd_b,
      rd_in               => id_rd,
      valid_in            => id_valid_post,
      ex1_op_in           => id_ex1_op,
      ex2_op_in           => id_ex2_op,
      m_op_in             => id_m_op,
      wb_op_in            => id_wb_op,
      pred_taken_in       => id_pred_taken_eff,
      pred_tgt_match_in   => id_pred_tgt_match,
      idex_imm16          => idex_imm16,
      idex_ext_op         => idex_ext_op,
      idex_pc_ret         => idex_pc_ret,
      idex_fwd_a          => idex_fwd_a,
      idex_fwd_b          => idex_fwd_b,
      idex_rd             => idex_rd,
      idex_valid          => idex_valid,
      idex_ex1_op         => idex_ex1_op,
      idex_ex2_op         => idex_ex2_op,
      idex_m_op           => idex_m_op,
      idex_wb_op          => idex_wb_op,
      idex_pred_taken     => idex_pred_taken,
      idex_pred_tgt_match => idex_pred_tgt_match
    );

  idex_m2r <= idex_wb_op(1) and idex_wb_op(0);
  e1e2_m2r <= e1e2_wb_op(1) and e1e2_wb_op(0);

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
      idex_m2r       => idex_m2r,
      idex_rd        => idex_rd,
      e1e2_valid     => e1e2_valid,
      e1e2_m2r       => e1e2_m2r,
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

  -- Forwarding computed in ID (shares 3-bit comparators with hazard_unit and cuts EX1 path)
  u_fwd: entity work.fwd_unit
    port map (
      idex_rsrc1      => dec_rsrc1,
      idex_rsrc2      => dec_rsrc2,
      idex_uses_rs1   => d_uses_rs1,
      idex_uses_rs2   => d_uses_rs2,
      idex_no_fwd_ex1 => d_ex1_ctrl(X1_NOFWD),
      e1e2_valid      => idex_valid,
      e1e2_reg_w      => idex_wb_op(1),
      e1e2_m2r        => idex_m2r,
      e1e2_rd         => idex_rd,
      e2m_valid       => e1e2_valid,
      e2m_reg_w       => e1e2_wb_op(1),
      e2m_m2r         => e1e2_m2r,
      e2m_rd          => e1e2_rd,
      mwb_valid       => e2m_valid,
      mwb_reg_w       => e2m_wb_op(1),
      mwb_rd          => e2m_rd,
      fwd_a           => id_fwd_a,
      fwd_b           => id_fwd_b
    );

  -- Group E: EX1
  u_ext: entity work.sign_zero_ext
    port map (
      imm16  => idex_imm16,
      ext_op => idex_ext_op,
      imm32  => idex_imm32
    );

  idex_srcb  <= idex_ex1_op(3);
  idex_insel <= '1' when idex_ex1_op = EX1_IN else '0';

  with idex_ex1_op select
    idex_alu_op <= ALU_ADD when EX1_ADD | EX1_IADD,
                   ALU_SUB when EX1_SUB,
                   ALU_AND when EX1_AND,
                   ALU_NOT when EX1_NOT,
                   ALU_INC when EX1_INC,
                   ALU_SHL when EX1_SHL,
                   ALU_SHR when EX1_SHR,
                   ALU_PSB when EX1_PSB | EX1_LDM,
                   ALU_PSA when others;

  -- Fold SrcB mux ahead of EX1 forwarding (all SrcB='1' ops have uses_rs2='0' -> fwd_b="00")
  idex_b_or_imm   <= idex_imm32 when idex_srcb = '1' else rf_rd2;
  idex_ex1_ctrl_s <= idex_alu_op & '0' & idex_insel & '0';

  u_ex1: entity work.ex1_stage
    port map (
      idex_a        => rf_rd1,
      idex_b        => idex_b_or_imm,
      idex_imm32    => x"00000000",
      idex_ex1_ctrl => idex_ex1_ctrl_s,
      e1e2_res      => e1e2_res,
      e2m_res       => e2m_data,
      wb_data       => wb_data,
      fwd_a         => idex_fwd_a,
      fwd_b         => idex_fwd_b,
      in_port       => in_port,
      ex1_res       => ex1_res,
      b_fwd         => b_fwd,
      z             => alu_z,
      n             => alu_n,
      c             => alu_c
    );

  idex_m_rd    <= (not idex_m_op(1)) and idex_m_op(0);
  is_ldd_ex1   <= idex_m_rd and (not idex_ex2_op(2));
  is_std_ex1   <= idex_m_op(1) and (not idex_ex2_op(2));
  std_ea       <= std_logic_vector(unsigned(b_fwd(11 downto 0)) + unsigned(idex_imm16(11 downto 0)));
  ex1_addr_imm <= ex1_res(11 downto 0)    when is_ldd_ex1 = '1' else
                  std_ea                  when is_std_ex1 = '1' else
                  idex_imm16(11 downto 0);

  u_e1e2: entity work.ex1_ex2_reg
    port map (
      clk                 => clk,
      clr                 => reset_clr,
      flush               => mispredict,
      ex1_res_in          => ex1_res,
      addr_imm_in         => ex1_addr_imm,
      pc_ret_in           => idex_pc_ret,
      z_in                => alu_z,
      n_in                => alu_n,
      c_in                => alu_c,
      rd_in               => idex_rd,
      valid_in            => idex_valid,
      ex2_op_in           => idex_ex2_op,
      m_op_in             => idex_m_op,
      wb_op_in            => idex_wb_op,
      pred_taken_in       => idex_pred_taken,
      pred_tgt_match_in   => idex_pred_tgt_match,
      e1e2_res            => e1e2_res,
      e1e2_addr_imm       => e1e2_addr_imm,
      e1e2_pc_ret         => e1e2_pc_ret,
      e1e2_z              => e1e2_z,
      e1e2_n              => e1e2_n,
      e1e2_c              => e1e2_c,
      e1e2_rd             => e1e2_rd,
      e1e2_valid          => e1e2_valid,
      e1e2_ex2_op         => e1e2_ex2_op,
      e1e2_m_op           => e1e2_m_op,
      e1e2_wb_op          => e1e2_wb_op,
      e1e2_pred_taken     => e1e2_pred_taken,
      e1e2_pred_tgt_match => e1e2_pred_tgt_match
    );

  -- Group F: EX2
  e1e2_m_rd        <= (not e1e2_m_op(1)) and e1e2_m_op(0);
  bp_upd_en        <= e1e2_valid and e1e2_ex2_op(3);
  bp_upd_false_hit <= e1e2_valid and (not e1e2_ex2_op(3)) and e1e2_pred_taken;
  bp_upd_pc        <= std_logic_vector(unsigned(e1e2_pc_ret) - 1);

  u_ex2: entity work.ex2_stage
    port map (
      clk                 => clk,
      clr                 => reset_clr,
      e1e2_res            => e1e2_res,
      e1e2_addr_imm       => e1e2_addr_imm,
      e1e2_pc_ret         => e1e2_pc_ret,
      e1e2_z              => e1e2_z,
      e1e2_n              => e1e2_n,
      e1e2_c              => e1e2_c,
      e1e2_valid          => e1e2_valid,
      e1e2_ex2_op         => e1e2_ex2_op,
      e1e2_m_rd           => e1e2_m_rd,
      rti_en              => rti_en_eff,
      e1e2_pred_taken     => e1e2_pred_taken,
      e1e2_pred_tgt_match => e1e2_pred_tgt_match,
      taken               => taken,
      br_target           => br_target,
      mispredict          => mispredict,
      redirect_pc         => redirect_pc,
      mem_addr            => mem_addr,
      ex2_data            => ex2_data,
      ccr                 => ccr,
      sp                  => sp
    );

  u_e2m: entity work.ex2_mem_reg
    port map (
      clk          => clk,
      clr          => reset_clr,
      ex2_data_in  => ex2_data,
      mem_addr_in  => mem_addr,
      rd_in        => e1e2_rd,
      valid_in     => e1e2_valid,
      m_op_in      => e1e2_m_op,
      wb_op_in     => e1e2_wb_op,
      e2m_data     => e2m_data,
      e2m_mem_addr => e2m_mem_addr,
      e2m_rd       => e2m_rd,
      e2m_valid    => e2m_valid,
      e2m_m_op     => e2m_m_op,
      e2m_wb_op    => e2m_wb_op
    );

  -- Group G: MEM / WB
  u_mwb: entity work.mem_wb_reg
    port map (
      clk        => clk,
      clr        => reset_clr,
      ex2_res_in => e2m_data,
      rd_in      => e2m_rd,
      valid_in   => e2m_valid,
      wb_op_in   => e2m_wb_op,
      mwb_res    => mwb_res,
      mwb_rd     => mwb_rd,
      mwb_valid  => mwb_valid,
      mwb_wb_op  => mwb_wb_op
    );

  u_wb: entity work.wb_stage
    port map (
      clk         => clk,
      clr         => reset_clr,
      mwb_res     => mwb_res,
      ram_q       => ram_q,
      mwb_valid   => mwb_valid,
      mwb_wb_op   => mwb_wb_op,
      wb_data     => wb_data,
      rf_we       => rf_we,
      ret_wb_load => ret_wb_load,
      rti_en_eff  => rti_en_eff,
      out_port    => out_port
    );

  -- Group H: glue & debug outputs
  mem_wr_eff   <= e2m_valid and e2m_m_op(1);
  mem_op       <= e2m_valid and (e2m_m_op(1) or e2m_m_op(0));
  soft_int_eff <= e2m_valid and e2m_m_op(1) and e2m_m_op(0);
  load_q       <= vec_pc_load or ret_wb_load;
  id_valid_eff <= ifid_valid or use_hold or hwint_inject;
  pipe_empty   <= not(ifid_valid or use_hold or idex_valid or e1e2_valid or e2m_valid or mwb_valid);

  dbg_pc     <= x"00000" & pc;
  dbg_sp     <= x"00000" & sp;
  dbg_ccr    <= ccr;
  dbg_halted <= hlt_active;
  dbg_out_en <= mwb_valid and mwb_wb_op(2) and (not mwb_wb_op(0));
end architecture;
