library ieee;
  use ieee.std_logic_1164.all;
  use work.proc_pkg.all;

entity hazard_unit is
  port (
    ifid_valid     : in  std_logic;
    use_hold       : in  std_logic;
    wait_imm       : in  std_logic;
    ret_hold       : in  std_logic;
    hlt_active     : in  std_logic;
    swap_state     : in  std_logic;
    uses_rs1       : in  std_logic;
    uses_rs2       : in  std_logic;
    is_2w          : in  std_logic;
    is_swap        : in  std_logic;
    is_ret         : in  std_logic;
    is_int         : in  std_logic;
    is_hlt         : in  std_logic;
    id_rsrc1       : in  std_logic_vector(2 downto 0);
    id_rsrc2       : in  std_logic_vector(2 downto 0);
    idex_valid     : in  std_logic;
    idex_m2r       : in  std_logic;
    idex_rd        : in  std_logic_vector(2 downto 0);
    e1e2_valid     : in  std_logic;
    e1e2_m2r       : in  std_logic;
    e1e2_rd        : in  std_logic_vector(2 downto 0);
    mem_op         : in  std_logic;
    taken          : in  std_logic;
    drain          : in  std_logic;
    vec_sel        : in  std_logic;
    freeze         : in  std_logic;
    hwint_inject   : in  std_logic;
    id_stall       : out std_logic;
    pc_en          : out std_logic;
    if_id_en       : out std_logic;
    if_id_flush    : out std_logic;
    id_flush       : out std_logic;
    hold_latch     : out std_logic;
    w1_en          : out std_logic;
    swap_adv       : out std_logic;
    safe_for_hwint : out std_logic
  );
end entity;

architecture rtl of hazard_unit is
  signal eff_valid      : std_logic;
  signal word1_capture  : std_logic;
  signal lu_ex1         : std_logic;
  signal lu_ex2         : std_logic;
  signal id_stall_s     : std_logic;
  signal swap_uop1_fire : std_logic;
  signal id_ret_int_now : std_logic;
  signal id_hlt_now     : std_logic;
  signal fetch_block    : std_logic;
begin
  eff_valid <= ifid_valid or use_hold;

  word1_capture <= eff_valid and is_2w and (not wait_imm) and (not swap_state) and
    (not ret_hold) and (not hlt_active) and (not freeze) and (not taken);

  lu_ex1 <= '1' when (idex_valid = '1' and idex_m2r = '1' and
    ((uses_rs1 = '1' and idex_rd = id_rsrc1) or
    (uses_rs2 = '1' and idex_rd = id_rsrc2)))
  else
            '0';

  lu_ex2 <= '1' when (e1e2_valid = '1' and e1e2_m2r = '1' and
    ((uses_rs1 = '1' and e1e2_rd = id_rsrc1) or
    (uses_rs2 = '1' and e1e2_rd = id_rsrc2)))
  else
            '0';

  id_stall_s <= eff_valid and (not word1_capture) and (not swap_state) and
    (not hwint_inject) and (not taken) and (lu_ex1 or lu_ex2);

  swap_uop1_fire <= eff_valid and is_swap and (not swap_state) and (not wait_imm) and
    (not id_stall_s) and (not ret_hold) and (not hlt_active) and
    (not freeze) and (not taken);

  id_ret_int_now <= eff_valid and (is_ret or is_int) and (not wait_imm) and
    (not id_stall_s) and (not ret_hold) and (not hlt_active) and
    (not freeze) and (not taken);

  id_hlt_now <= eff_valid and is_hlt and (not wait_imm) and (not id_stall_s) and
    (not ret_hold) and (not hlt_active) and (not freeze) and (not taken);

  fetch_block <= id_stall_s or swap_uop1_fire or mem_op or ret_hold or
    id_ret_int_now or hlt_active or id_hlt_now or freeze or vec_sel;

  id_stall <= id_stall_s;
  pc_en <= not fetch_block;
  if_id_en <= not(id_stall_s or swap_uop1_fire);
  if_id_flush <= taken or mem_op or ret_hold or id_ret_int_now or hlt_active or
    id_hlt_now or freeze or vec_sel or drain;
  hold_latch <= (id_stall_s or swap_uop1_fire) and ifid_valid and (not use_hold) and (not taken);
  id_flush <= (taken or id_stall_s or word1_capture or (not eff_valid) or ret_hold or
    hlt_active or (wait_imm and (not eff_valid))) and (not hwint_inject);
  w1_en <= word1_capture;
  swap_adv <= swap_uop1_fire;

  safe_for_hwint <= (not wait_imm) and (not swap_state) and (not ret_hold) and (not hlt_active) and
    (not(eff_valid and (is_2w or is_swap or is_ret or is_int or is_hlt)));
end architecture;
