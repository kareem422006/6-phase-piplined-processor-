library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity processor is
  generic (
    INIT_FILE         : string  := "NONE";
    ENABLE_DYNAMIC_BP : boolean := false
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
  -- Synchronous M10K shift-mask ROM (64 x 33)
  -- Addr = is_shr_id & shamt(4:0); bit 32 = shr_zero, bits 31:0 = one-hot multiplier mask
  type sh_rom_t is array (0 to 63) of std_logic_vector(32 downto 0);

  function init_sh_rom return sh_rom_t is
    variable r : sh_rom_t := (others => (others => '0'));
  begin
    for k in 0 to 31 loop
      r(k)(k) := '1';
    end loop;
    r(32)(32) := '1';
    for k in 1 to 31 loop
      r(32 + k)(32 - k) := '1';
    end loop;
    return r;
  end function;

  -- Synchronous M10K decode ROM (128 x 19)
  -- Addr = hwint_inject & swap_state & opcode(4:0)
  -- Bits: 18:15 alu_op, 14 srcb, 13 insel, 12 wdsel, 11 sign_en,
  --       10 is_ldd, 9 is_std, 8:5 ex2_op, 4:2 mw_op, 1 reg_w, 0 m2r
  type dec_rom_t is array (0 to 127) of std_logic_vector(18 downto 0);

  function pack_dec(
    alu_op  : std_logic_vector(3 downto 0);
    srcb    : std_logic;
    insel   : std_logic;
    wdsel   : std_logic;
    sign_en : std_logic;
    is_ldd  : std_logic;
    is_std  : std_logic;
    ex2_op  : std_logic_vector(3 downto 0);
    mw_op   : std_logic_vector(2 downto 0)
  ) return std_logic_vector is
    variable v     : std_logic_vector(18 downto 0) := (others => '0');
    variable reg_w : std_logic;
    variable m2r   : std_logic;
  begin
    reg_w := (not mw_op(2)) and mw_op(1);
    m2r   := reg_w and mw_op(0);
    v(18 downto 15) := alu_op;
    v(14)           := srcb;
    v(13)           := insel;
    v(12)           := wdsel;
    v(11)           := sign_en;
    v(10)           := is_ldd;
    v(9)            := is_std;
    v(8 downto 5)   := ex2_op;
    v(4 downto 2)   := mw_op;
    v(1)            := reg_w;
    v(0)            := m2r;
    return v;
  end function;

  function init_dec_rom return dec_rom_t is
    variable r  : dec_rom_t := (others => pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_NONE, MW_NONE));
    variable op : std_logic_vector(4 downto 0);
    variable e  : std_logic_vector(18 downto 0);
  begin
    for swp in 0 to 1 loop
      for i in 0 to 31 loop
        op := std_logic_vector(to_unsigned(i, 5));
        e  := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_NONE, MW_NONE);
        case op is
          when OP_SETC =>
            e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_SETC, MW_NONE);
          when OP_NOT =>
            e := pack_dec(ALU_NOT, '0', '0', '0', '0', '0', '0', EX2_FWE_ZN, MW_REG);
          when OP_INC =>
            e := pack_dec(ALU_INC, '0', '0', '0', '0', '0', '0', EX2_FWE_ZNC, MW_REG);
          when OP_OUT =>
            e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_NONE, MW_OUT);
          when OP_IN =>
            e := pack_dec(ALU_PSA, '0', '1', '0', '0', '0', '0', EX2_NONE, MW_REG);
          when OP_ADD =>
            e := pack_dec(ALU_ADD, '0', '0', '0', '0', '0', '0', EX2_FWE_ZNC, MW_REG);
          when OP_SUB =>
            e := pack_dec(ALU_SUB, '0', '0', '0', '0', '0', '0', EX2_FWE_ZNC, MW_REG);
          when OP_AND =>
            e := pack_dec(ALU_AND, '0', '0', '0', '0', '0', '0', EX2_FWE_ZN, MW_REG);
          when OP_IADD =>
            e := pack_dec(ALU_ADD, '1', '0', '0', '1', '0', '0', EX2_FWE_ZNC, MW_REG);
          when OP_CMP =>
            e := pack_dec(ALU_SUB, '0', '0', '0', '0', '0', '0', EX2_FWE_ZNC, MW_NONE);
          when OP_SHR =>
            e := pack_dec(ALU_SHR, '1', '0', '0', '0', '0', '0', EX2_FWE_ZN, MW_REG);
          when OP_SHL =>
            e := pack_dec(ALU_SHL, '1', '0', '0', '0', '0', '0', EX2_FWE_ZNC, MW_REG);
          when OP_MOV =>
            e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_NONE, MW_REG);
          when OP_SWAP =>
            if swp = 0 then
              e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_NONE, MW_REG);
            else
              e := pack_dec(ALU_PSB, '0', '0', '0', '0', '0', '0', EX2_NONE, MW_REG);
            end if;
          when OP_LDM =>
            e := pack_dec(ALU_PSB, '1', '0', '0', '0', '0', '0', EX2_NONE, MW_REG);
          when OP_LDD =>
            e := pack_dec(ALU_ADD, '1', '0', '0', '0', '1', '0', EX2_NONE, MW_LOAD);
          when OP_STD =>
            e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '1', EX2_NONE, MW_WR);
          when OP_PUSH =>
            e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_SP, MW_WR);
          when OP_POP =>
            e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_SP, MW_LOAD);
          when OP_JZ =>
            e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_JZ, MW_NONE);
          when OP_JN =>
            e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_JN, MW_NONE);
          when OP_JC =>
            e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_JC, MW_NONE);
          when OP_JMP =>
            e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_JMP, MW_NONE);
          when OP_CALL =>
            e := pack_dec(ALU_PSB, '0', '0', '1', '0', '0', '0', EX2_CALL, MW_WR);
          when OP_RET =>
            e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_SP, MW_RET);
          when OP_INT =>
            e := pack_dec(ALU_PSB, '0', '0', '1', '0', '0', '0', EX2_SP_SAVE, MW_SINT);
          when OP_RTI =>
            e := pack_dec(ALU_PSA, '0', '0', '0', '0', '0', '0', EX2_SP, MW_RTI);
          when others =>
            null;
        end case;
        r(swp * 32 + i) := e;
      end loop;
    end loop;

    for i in 64 to 127 loop
      r(i) := pack_dec(ALU_PSB, '0', '0', '1', '0', '0', '0', EX2_SP_SAVE, MW_WR);
    end loop;
    return r;
  end function;

  signal sh_rom : sh_rom_t := init_sh_rom;
  attribute romstyle : string;
  attribute romstyle of sh_rom : signal is "M10K";
  signal sh_rom_q : std_logic_vector(32 downto 0) := (others => '0');

  signal dec_rom : dec_rom_t := init_dec_rom;
  attribute romstyle of dec_rom : signal is "M10K";
  signal dec_rom_q : std_logic_vector(18 downto 0) := (others => '0');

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
  signal ram_addr        : std_logic_vector(11 downto 0);
  signal ram_q           : std_logic_vector(31 downto 0);
  signal pc              : std_logic_vector(11 downto 0);
  signal pc_ret          : std_logic_vector(11 downto 0);
  signal pc_next         : std_logic_vector(11 downto 0);
  signal ifid_pc_ret     : std_logic_vector(11 downto 0);
  signal ifid_valid      : std_logic;
  signal bp_pred_taken   : std_logic;
  signal bp_pred_target  : std_logic_vector(11 downto 0);
  signal if_pred_taken   : std_logic;
  signal ifid_pred_taken : std_logic;
  signal e1e2_pc_ret_in  : std_logic_vector(11 downto 0);

  -- Group C: decode
  signal dec_opcode          : std_logic_vector(4 downto 0);
  signal dec_rsrc1           : std_logic_vector(2 downto 0);
  signal dec_rsrc2           : std_logic_vector(2 downto 0);
  signal dec_int_idx         : std_logic;
  signal dec_imm16           : std_logic_vector(15 downto 0);
  signal dec_rd              : std_logic_vector(2 downto 0);
  signal d_uses_rs1          : std_logic;
  signal d_uses_rs2          : std_logic;
  signal is_2w               : std_logic;
  signal is_swap             : std_logic;
  signal is_ret              : std_logic;
  signal is_int              : std_logic;
  signal is_hlt              : std_logic;
  signal id_nofwd            : std_logic;
  signal is_shr_id           : std_logic;
  signal sh_rom_addr         : std_logic_vector(5 downto 0);
  signal dec_rom_addr        : std_logic_vector(6 downto 0);
  signal rf_rd1              : std_logic_vector(31 downto 0);
  signal rf_rd2              : std_logic_vector(31 downto 0);
  signal idex_imm16          : std_logic_vector(15 downto 0);
  signal idex_pc_ret         : std_logic_vector(11 downto 0);
  signal idex_fwd_a          : std_logic_vector(1 downto 0);
  signal idex_fwd_b          : std_logic_vector(1 downto 0);
  signal idex_rd             : std_logic_vector(2 downto 0);
  signal idex_valid          : std_logic;
  signal idex_pred_taken     : std_logic;
  signal idex_pred_tgt_match : std_logic;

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
  signal id_fwd_a       : std_logic_vector(1 downto 0);
  signal id_fwd_b       : std_logic_vector(1 downto 0);

  -- Group E: EX1 (control comes straight from dec_rom M10K)
  signal idex_alu_op         : std_logic_vector(3 downto 0);
  signal idex_srcb           : std_logic;
  signal idex_insel          : std_logic;
  signal idex_wdsel          : std_logic;
  signal idex_sign_en        : std_logic;
  signal is_ldd_ex1          : std_logic;
  signal is_std_ex1          : std_logic;
  signal idex_ex2_op         : std_logic_vector(3 downto 0);
  signal idex_mw_op          : std_logic_vector(2 downto 0);
  signal idex_reg_w          : std_logic;
  signal idex_m2r            : std_logic;
  signal idex_sign_bit       : std_logic;
  signal idex_b_or_imm       : std_logic_vector(31 downto 0);
  signal idex_ex1_ctrl_s     : std_logic_vector(6 downto 0);
  signal ex1_res             : std_logic_vector(31 downto 0);
  signal b_fwd               : std_logic_vector(31 downto 0);
  signal alu_z               : std_logic;
  signal alu_n               : std_logic;
  signal alu_c               : std_logic;
  signal std_b_masked        : std_logic_vector(11 downto 0);
  signal std_or_imm          : std_logic_vector(11 downto 0);
  signal ex1_addr_imm        : std_logic_vector(11 downto 0);
  signal e1e2_res            : std_logic_vector(31 downto 0);
  signal e1e2_addr_imm       : std_logic_vector(11 downto 0);
  signal e1e2_pc_ret         : std_logic_vector(11 downto 0);
  signal e1e2_z              : std_logic;
  signal e1e2_n              : std_logic;
  signal e1e2_c              : std_logic;
  signal e1e2_rd             : std_logic_vector(2 downto 0);
  signal e1e2_valid          : std_logic;
  signal e1e2_ex2_op         : std_logic_vector(3 downto 0);
  signal e1e2_mw_op          : std_logic_vector(2 downto 0);
  signal e1e2_pred_taken     : std_logic;
  signal e1e2_pred_tgt_match : std_logic;

  -- Group F: EX2
  signal e1e2_m_rd    : std_logic;
  signal e1e2_reg_w   : std_logic;
  signal e1e2_m2r     : std_logic;
  signal taken        : std_logic;
  signal br_target    : std_logic_vector(11 downto 0);
  signal mispredict   : std_logic;
  signal redirect_pc  : std_logic_vector(11 downto 0);
  signal mem_addr     : std_logic_vector(11 downto 0);
  signal ccr          : std_logic_vector(3 downto 0);
  signal sp           : std_logic_vector(11 downto 0);
  signal e2m_data     : std_logic_vector(31 downto 0);
  signal e2m_mem_addr : std_logic_vector(11 downto 0);
  signal e2m_rd       : std_logic_vector(2 downto 0);
  signal e2m_valid    : std_logic;
  signal e2m_mw_op    : std_logic_vector(2 downto 0);

  -- Group G: MEM / WB
  signal e2m_reg_w    : std_logic;
  signal e2m_wb_op_in : std_logic_vector(2 downto 0);
  signal mwb_res      : std_logic_vector(31 downto 0);
  signal mwb_rd       : std_logic_vector(2 downto 0);
  signal mwb_valid    : std_logic;
  signal mwb_wb_op    : std_logic_vector(2 downto 0);
  signal wb_data      : std_logic_vector(31 downto 0);
  signal rf_we        : std_logic;
  signal ret_wb_load  : std_logic;
  signal rti_en_eff   : std_logic;

  -- Group H: glue
  signal id_valid_post     : std_logic;
  signal id_pred_taken_eff : std_logic;
  signal id_pred_tgt_match : std_logic;
  signal id_rd             : std_logic_vector(2 downto 0);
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

  g_bp_on: if ENABLE_DYNAMIC_BP generate
    signal bp_upd_en        : std_logic;
    signal bp_upd_false_hit : std_logic;
    signal bp_upd_pc        : std_logic_vector(11 downto 0);
    signal ex1_upd_idx      : std_logic_vector(1 downto 0);
    signal ex1_upd_pc       : std_logic_vector(11 downto 0);
    signal e1e2_pred_hit    : std_logic;
  begin
    ex1_upd_idx       <= std_logic_vector(unsigned(idex_pc_ret(1 downto 0)) - 1);
    ex1_upd_pc        <= "0000000000" & ex1_upd_idx;
    e1e2_pred_hit     <= e1e2_pred_taken and e1e2_pred_tgt_match;
    bp_upd_en         <= e1e2_valid and e1e2_ex2_op(3);
    bp_upd_false_hit  <= e1e2_valid and (not e1e2_ex2_op(3)) and e1e2_pred_taken;
    bp_upd_pc         <= std_logic_vector(unsigned(e1e2_pc_ret) - 1);
    id_pred_tgt_match <= '1' when (pc = dec_imm16(11 downto 0)) else '0';
    e1e2_pc_ret_in    <= idex_pc_ret;

    u_bp: entity work.branch_predictor
      generic map (
        IDX_W       => 2,
        SYNC_LOOKUP => true
      )
      port map (
        clk           => clk,
        clr           => reset_clr,
        fetch_pc      => pc,
        fetch_next_pc => pc_next,
        ex1_upd_pc    => ex1_upd_pc,
        pred_taken    => bp_pred_taken,
        pred_target   => bp_pred_target,
        upd_en        => bp_upd_en,
        upd_false_hit => bp_upd_false_hit,
        upd_pc        => bp_upd_pc,
        upd_taken     => taken,
        upd_target    => br_target,
        upd_pred_hit  => e1e2_pred_hit
      );
  end generate;

  g_bp_off: if not ENABLE_DYNAMIC_BP generate
    bp_pred_taken     <= '0';
    bp_pred_target    <= (others => '0');
    id_pred_tgt_match <= '0';
    e1e2_pc_ret_in    <= (others => '0');
  end generate;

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
      pc_ret       => pc_ret,
      pc_next      => pc_next
    );

  u_ifid: entity work.if_id_reg
    generic map (
      KEEP_PRED_TARGET => false
    )
    port map (
      clk              => clk,
      clr              => reset_clr,
      flush            => if_id_flush,
      en               => if_id_en,
      pc_save_en       => hwint_pcsave,
      pc_ret_in        => pc_ret,
      valid_in         => '1',
      pred_taken_in    => if_pred_taken,
      pred_target_in   => (others => '0'),
      ifid_pc_ret      => ifid_pc_ret,
      ifid_valid       => ifid_valid,
      ifid_pred_taken  => ifid_pred_taken,
      ifid_pred_target => open
    );

  -- Group C: decode
  u_decsel: entity work.dec_sel
    generic map (
      DATAPATH_RESET => false,
      KEEP_TWO_WORD  => false
    )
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
      ex1_ctrl     => open,
      ex2_ctrl     => open,
      m_ctrl       => open,
      wb_ctrl      => open,
      ext_op       => open,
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

  -- Synchronous M10K shift-mask and decode ROMs (register on ID->EX1 edge)
  is_shr_id    <= '1' when (hwint_inject = '0' and dec_opcode = OP_SHR) else '0';
  sh_rom_addr  <= is_shr_id & dec_imm16(4 downto 0);
  dec_rom_addr <= hwint_inject & swap_state & dec_opcode;

  p_roms: process (clk)
  begin
    if rising_edge(clk) then
      sh_rom_q  <= sh_rom(to_integer(unsigned(sh_rom_addr)));
      dec_rom_q <= dec_rom(to_integer(unsigned(dec_rom_addr)));
    end if;
  end process;

  -- Share rd(0) with int_idx on INT (INT has WB_NONE so rd is never matched by fwd/hazard)
  id_rd             <= dec_rd(2 downto 1) & dec_int_idx when is_int = '1' else dec_rd;
  id_valid_post     <= id_valid_eff and (not id_flush);
  id_nofwd          <= (not hwint_inject) and is_swap and swap_state;
  id_pred_taken_eff <= ifid_pred_taken and (not hwint_inject);

  u_idex: entity work.id_ex1_reg
    generic map (
      KEEP_CTRL => false
    )
    port map (
      clk                 => clk,
      clr                 => reset_clr,
      flush               => mispredict,
      imm16_in            => dec_imm16,
      ext_op_in           => '0',
      pc_ret_in           => ifid_pc_ret,
      fwd_a_in            => id_fwd_a,
      fwd_b_in            => id_fwd_b,
      rd_in               => id_rd,
      valid_in            => id_valid_post,
      ex1_op_in           => (others => '0'),
      ex2_op_in           => (others => '0'),
      m_op_in             => (others => '0'),
      wb_op_in            => (others => '0'),
      pred_taken_in       => id_pred_taken_eff,
      pred_tgt_match_in   => id_pred_tgt_match,
      idex_imm16          => idex_imm16,
      idex_ext_op         => open,
      idex_pc_ret         => idex_pc_ret,
      idex_fwd_a          => idex_fwd_a,
      idex_fwd_b          => idex_fwd_b,
      idex_rd             => idex_rd,
      idex_valid          => idex_valid,
      idex_ex1_op         => open,
      idex_ex2_op         => open,
      idex_m_op           => open,
      idex_wb_op          => open,
      idex_pred_taken     => idex_pred_taken,
      idex_pred_tgt_match => idex_pred_tgt_match
    );

  -- Unpack EX1 control directly from dec_rom_q
  idex_alu_op  <= dec_rom_q(18 downto 15);
  idex_srcb    <= dec_rom_q(14);
  idex_insel   <= dec_rom_q(13);
  idex_wdsel   <= dec_rom_q(12);
  idex_sign_en <= dec_rom_q(11);
  is_ldd_ex1   <= dec_rom_q(10);
  is_std_ex1   <= dec_rom_q(9);
  idex_ex2_op  <= dec_rom_q(8 downto 5);
  idex_mw_op   <= dec_rom_q(4 downto 2);
  idex_reg_w   <= dec_rom_q(1);
  idex_m2r     <= dec_rom_q(0);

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
      idex_no_fwd_ex1 => id_nofwd,
      e1e2_valid      => idex_valid,
      e1e2_reg_w      => idex_reg_w,
      e1e2_m2r        => idex_m2r,
      e1e2_rd         => idex_rd,
      e2m_valid       => e1e2_valid,
      e2m_reg_w       => e1e2_reg_w,
      e2m_m2r         => e1e2_m2r,
      e2m_rd          => e1e2_rd,
      mwb_valid       => e2m_valid,
      mwb_reg_w       => e2m_reg_w,
      mwb_rd          => e2m_rd,
      fwd_a           => id_fwd_a,
      fwd_b           => id_fwd_b
    );

  -- Group E: EX1
  -- Fold CALL/INT/HWINT pc_ret, SrcB imm32, and rf_rd2 ahead of EX1 forwarding
  -- (all SrcB='1' and WDataSel='1' ops have uses_rs2='0' -> fwd_b="00")
  idex_sign_bit <= idex_imm16(15) and idex_sign_en;

  idex_b_or_imm(31 downto 16) <= (others => '0')           when idex_wdsel = '1' else
                                 (others => idex_sign_bit) when idex_srcb = '1'  else
                                 rf_rd2(31 downto 16);
  idex_b_or_imm(15 downto 12) <= (others => '0')           when idex_wdsel = '1' else
                                 idex_imm16(15 downto 12)  when idex_srcb = '1'  else
                                 rf_rd2(15 downto 12);
  idex_b_or_imm(11 downto 0)  <= idex_pc_ret               when idex_wdsel = '1' else
                                 idex_imm16(11 downto 0)   when idex_srcb = '1'  else
                                 rf_rd2(11 downto 0);

  idex_ex1_ctrl_s <= idex_alu_op & '0' & idex_insel & '0';

  u_ex1: entity work.ex1_stage
    generic map (
      EXT_MASK => true
    )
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
      sh_mask_in    => sh_rom_q(31 downto 0),
      shr_zero_in   => sh_rom_q(32),
      ex1_res       => ex1_res,
      b_fwd         => b_fwd,
      z             => alu_z,
      n             => alu_n,
      c             => alu_c
    );

  -- Fold STD effective-address adder and branch target mux into 12 ALMs
  std_b_masked <= b_fwd(11 downto 0) when is_std_ex1 = '1' else (others => '0');
  std_or_imm   <= std_logic_vector(unsigned(std_b_masked) + unsigned(idex_imm16(11 downto 0)));
  ex1_addr_imm <= ex1_res(11 downto 0) when is_ldd_ex1 = '1' else std_or_imm;

  u_e1e2: entity work.ex1_ex2_reg
    generic map (
      KEEP_M_OP => false
    )
    port map (
      clk                 => clk,
      clr                 => reset_clr,
      flush               => mispredict,
      ex1_res_in          => ex1_res,
      addr_imm_in         => ex1_addr_imm,
      pc_ret_in           => e1e2_pc_ret_in,
      z_in                => alu_z,
      n_in                => alu_n,
      c_in                => alu_c,
      rd_in               => idex_rd,
      valid_in            => idex_valid,
      ex2_op_in           => idex_ex2_op,
      m_op_in             => (others => '0'),
      wb_op_in            => idex_mw_op,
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
      e1e2_m_op           => open,
      e1e2_wb_op          => e1e2_mw_op,
      e1e2_pred_taken     => e1e2_pred_taken,
      e1e2_pred_tgt_match => e1e2_pred_tgt_match
    );

  -- Group F: EX2
  e1e2_m_rd        <= (not (e1e2_mw_op(2) and e1e2_mw_op(1))) and e1e2_mw_op(0);
  e1e2_reg_w       <= (not e1e2_mw_op(2)) and e1e2_mw_op(1);
  e1e2_m2r         <= e1e2_reg_w and e1e2_mw_op(0);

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
      ex2_data            => open,
      ccr                 => ccr,
      sp                  => sp
    );

  u_e2m: entity work.ex2_mem_reg
    generic map (
      KEEP_M_OP => false
    )
    port map (
      clk          => clk,
      clr          => reset_clr,
      ex2_data_in  => e1e2_res,
      mem_addr_in  => mem_addr,
      rd_in        => e1e2_rd,
      valid_in     => e1e2_valid,
      m_op_in      => (others => '0'),
      wb_op_in     => e1e2_mw_op,
      e2m_data     => e2m_data,
      e2m_mem_addr => e2m_mem_addr,
      e2m_rd       => e2m_rd,
      e2m_valid    => e2m_valid,
      e2m_m_op     => open,
      e2m_wb_op    => e2m_mw_op
    );

  -- Group G: MEM / WB
  e2m_reg_w    <= (not e2m_mw_op(2)) and e2m_mw_op(1);
  e2m_wb_op_in <= WB_NONE when (e2m_mw_op(2) = '1' and e2m_mw_op(1) = '1') else e2m_mw_op;

  u_mwb: entity work.mem_wb_reg
    port map (
      clk        => clk,
      clr        => reset_clr,
      ex2_res_in => e2m_data,
      rd_in      => e2m_rd,
      valid_in   => e2m_valid,
      wb_op_in   => e2m_wb_op_in,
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
  mem_wr_eff   <= e2m_valid and e2m_mw_op(2) and e2m_mw_op(1);
  mem_op       <= e2m_valid and (e2m_mw_op(0) or (e2m_mw_op(2) and e2m_mw_op(1)));
  soft_int_eff <= e2m_valid and e2m_mw_op(2) and e2m_mw_op(1) and e2m_mw_op(0);
  load_q       <= vec_pc_load or ret_wb_load;
  id_valid_eff <= ifid_valid or use_hold or hwint_inject;
  pipe_empty   <= not(ifid_valid or use_hold or idex_valid or e1e2_valid or e2m_valid or mwb_valid);

  dbg_pc     <= x"00000" & pc;
  dbg_sp     <= x"00000" & sp;
  dbg_ccr    <= ccr;
  dbg_halted <= hlt_active;
  dbg_out_en <= mwb_valid and mwb_wb_op(2) and (not mwb_wb_op(0));
end architecture;
