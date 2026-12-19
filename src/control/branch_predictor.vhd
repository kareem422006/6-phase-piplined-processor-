library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity branch_predictor is
  generic (
    IDX_W       : natural := 2;
    SYNC_LOOKUP : boolean := false
  );
  port (
    clk           : in  std_logic;
    clr           : in  std_logic;
    fetch_pc      : in  std_logic_vector(11 downto 0);
    fetch_next_pc : in  std_logic_vector(11 downto 0) := (others => '0');
    ex1_upd_pc    : in  std_logic_vector(11 downto 0) := (others => '0');
    pred_taken    : out std_logic;
    pred_target   : out std_logic_vector(11 downto 0);
    upd_en        : in  std_logic;
    upd_false_hit : in  std_logic;
    upd_pc        : in  std_logic_vector(11 downto 0);
    upd_taken     : in  std_logic;
    upd_target    : in  std_logic_vector(11 downto 0);
    upd_pred_hit  : in  std_logic := '0'
  );
end entity;

architecture rtl of branch_predictor is
  constant NUM_ENTRIES : natural := 2 ** IDX_W;
  constant TAG_W       : natural := ADDR_W - IDX_W;
begin
  g_comb: if not SYNC_LOOKUP generate
    type tag_arr_t    is array (0 to NUM_ENTRIES - 1) of std_logic_vector(TAG_W - 1 downto 0);
    type target_arr_t is array (0 to NUM_ENTRIES - 1) of std_logic_vector(ADDR_W - 1 downto 0);
    type state_arr_t  is array (0 to NUM_ENTRIES - 1) of std_logic_vector(1 downto 0);

    signal valid_arr  : std_logic_vector(NUM_ENTRIES - 1 downto 0) := (others => '0');
    signal tag_arr    : tag_arr_t                                  := (others => (others => '0'));
    signal target_arr : target_arr_t                               := (others => (others => '0'));
    signal state_arr  : state_arr_t                                := (others => "01");
  begin
    p_lookup: process (fetch_pc, valid_arr, tag_arr, target_arr, state_arr)
      variable f_idx : natural range 0 to NUM_ENTRIES - 1;
      variable f_tag : std_logic_vector(TAG_W - 1 downto 0);
    begin
      f_idx := to_integer(unsigned(fetch_pc(IDX_W - 1 downto 0)));
      f_tag := fetch_pc(ADDR_W - 1 downto IDX_W);

      pred_target <= target_arr(f_idx);
      if valid_arr(f_idx) = '1' and tag_arr(f_idx) = f_tag and state_arr(f_idx)(1) = '1' then
        pred_taken <= '1';
      else
        pred_taken <= '0';
      end if;
    end process;

    p_update: process (clk)
      variable u_idx : natural range 0 to NUM_ENTRIES - 1;
      variable u_tag : std_logic_vector(TAG_W - 1 downto 0);
      variable u_hit : boolean;
      variable u_st  : std_logic_vector(1 downto 0);
    begin
      if rising_edge(clk) then
        if clr = '1' then
          valid_arr <= (others => '0');
        else
          u_idx := to_integer(unsigned(upd_pc(IDX_W - 1 downto 0)));
          u_tag := upd_pc(ADDR_W - 1 downto IDX_W);
          u_hit := (valid_arr(u_idx) = '1') and (tag_arr(u_idx) = u_tag);
          u_st  := state_arr(u_idx);

          if upd_en = '1' then
            if u_hit then
              if upd_taken = '1' then
                target_arr(u_idx) <= upd_target;
                case u_st is
                  when "00"   => state_arr(u_idx) <= "01";
                  when "01"   => state_arr(u_idx) <= "10";
                  when others => state_arr(u_idx) <= "11";
                end case;
              else
                case u_st is
                  when "11"   => state_arr(u_idx) <= "10";
                  when "10"   => state_arr(u_idx) <= "01";
                  when others => state_arr(u_idx) <= "00";
                end case;
              end if;
            elsif upd_taken = '1' then
              -- Allocate on taken only (virtual initial 01 WNT -> 10 WT)
              valid_arr(u_idx)  <= '1';
              tag_arr(u_idx)    <= u_tag;
              target_arr(u_idx) <= upd_target;
              state_arr(u_idx)  <= "10";
            end if;
          elsif upd_false_hit = '1' and u_hit then
            valid_arr(u_idx) <= '0';
          end if;
        end if;
      end if;
    end process;
  end generate;

  g_sync: if SYNC_LOOKUP generate
    constant BTB_F_W : natural := 2 + TAG_W + ADDR_W;
    constant BTB_U_W : natural := 2 + TAG_W;

    type btb_f_t is array (0 to NUM_ENTRIES - 1) of std_logic_vector(BTB_F_W - 1 downto 0);
    type btb_u_t is array (0 to NUM_ENTRIES - 1) of std_logic_vector(BTB_U_W - 1 downto 0);

    signal btb_f : btb_f_t := (others => (others => '0'));
    signal btb_u : btb_u_t := (others => (others => '0'));
    attribute ramstyle : string;
    attribute ramstyle of btb_f : signal is "M10K, no_rw_check";
    attribute ramstyle of btb_u : signal is "M10K, no_rw_check";

    signal btb_f_q : std_logic_vector(BTB_F_W - 1 downto 0) := (others => '0');
    signal btb_u_q : std_logic_vector(BTB_U_W - 1 downto 0) := (others => '0');

    signal valid_arr  : std_logic_vector(NUM_ENTRIES - 1 downto 0) := (others => '0');
    signal f_rw_haz_q : std_logic := '0';
    signal u_rw_haz_q : std_logic := '0';

    signal f_next_idx_s : natural range 0 to NUM_ENTRIES - 1;
    signal ex1_u_idx_s  : natural range 0 to NUM_ENTRIES - 1;
    signal u_idx_s      : natural range 0 to NUM_ENTRIES - 1;

    signal we_btb    : std_logic;
    signal set_valid : std_logic;
    signal clr_valid : std_logic;
    signal wdata_f   : std_logic_vector(BTB_F_W - 1 downto 0);
    signal wdata_u   : std_logic_vector(BTB_U_W - 1 downto 0);
  begin
    f_next_idx_s <= to_integer(unsigned(fetch_next_pc(IDX_W - 1 downto 0)));
    ex1_u_idx_s  <= to_integer(unsigned(ex1_upd_pc(IDX_W - 1 downto 0)));
    u_idx_s      <= to_integer(unsigned(upd_pc(IDX_W - 1 downto 0)));

    p_btb_f: process (clk)
    begin
      if rising_edge(clk) then
        if we_btb = '1' then
          btb_f(u_idx_s) <= wdata_f;
        end if;
        btb_f_q <= btb_f(f_next_idx_s);
      end if;
    end process;

    p_btb_u: process (clk)
    begin
      if rising_edge(clk) then
        if we_btb = '1' then
          btb_u(u_idx_s) <= wdata_u;
        end if;
        btb_u_q <= btb_u(ex1_u_idx_s);
      end if;
    end process;

    p_lookup: process (fetch_pc, valid_arr, f_rw_haz_q, btb_f_q)
      variable f_idx : natural range 0 to NUM_ENTRIES - 1;
      variable f_tag : std_logic_vector(TAG_W - 1 downto 0);
    begin
      f_idx := to_integer(unsigned(fetch_pc(IDX_W - 1 downto 0)));
      f_tag := fetch_pc(ADDR_W - 1 downto IDX_W);

      pred_target <= btb_f_q(ADDR_W - 1 downto 0);
      if valid_arr(f_idx) = '1' and f_rw_haz_q = '0' and
         btb_f_q(TAG_W + ADDR_W + 1) = '1' and
         btb_f_q(TAG_W + ADDR_W - 1 downto ADDR_W) = f_tag then
        pred_taken <= '1';
      else
        pred_taken <= '0';
      end if;
    end process;

    p_upd_comb: process (clr, upd_en, upd_false_hit, upd_pc, upd_taken, upd_target, upd_pred_hit,
                         valid_arr, u_rw_haz_q, btb_u_q)
      variable u_idx  : natural range 0 to NUM_ENTRIES - 1;
      variable u_tag  : std_logic_vector(TAG_W - 1 downto 0);
      variable u_hit  : boolean;
      variable u_st   : std_logic_vector(1 downto 0);
      variable new_st : std_logic_vector(1 downto 0);
    begin
      u_idx  := to_integer(unsigned(upd_pc(IDX_W - 1 downto 0)));
      u_tag  := upd_pc(ADDR_W - 1 downto IDX_W);
      u_hit  := (valid_arr(u_idx) = '1') and (u_rw_haz_q = '0') and (btb_u_q(TAG_W - 1 downto 0) = u_tag);
      u_st   := btb_u_q(TAG_W + 1 downto TAG_W);
      new_st := "10";

      we_btb    <= '0';
      set_valid <= '0';
      clr_valid <= '0';

      if clr = '0' then
        if upd_en = '1' then
          if u_hit then
            if upd_taken = '1' then
              case u_st is
                when "00"   => new_st := "01";
                when "01"   => new_st := "10";
                when others => new_st := "11";
              end case;
              if not (u_st = "11" and upd_pred_hit = '1') then
                we_btb <= '1';
              end if;
            else
              case u_st is
                when "11"   => new_st := "10";
                when "10"   => new_st := "01";
                when others => new_st := "00";
              end case;
              if u_st /= "00" then
                we_btb <= '1';
              end if;
            end if;
          elsif upd_taken = '1' then
            new_st    := "10";
            we_btb    <= '1';
            set_valid <= '1';
          end if;
        elsif upd_false_hit = '1' and u_hit then
          clr_valid <= '1';
        end if;
      end if;

      wdata_f <= new_st & u_tag & upd_target;
      wdata_u <= new_st & u_tag;
    end process;

    p_ctrl: process (clk)
    begin
      if rising_edge(clk) then
        if clr = '1' then
          valid_arr  <= (others => '0');
          f_rw_haz_q <= '0';
          u_rw_haz_q <= '0';
        else
          if set_valid = '1' then
            valid_arr(u_idx_s) <= '1';
          elsif clr_valid = '1' then
            valid_arr(u_idx_s) <= '0';
          end if;

          if we_btb = '1' and f_next_idx_s = u_idx_s then
            f_rw_haz_q <= '1';
          else
            f_rw_haz_q <= '0';
          end if;

          if we_btb = '1' and ex1_u_idx_s = u_idx_s then
            u_rw_haz_q <= '1';
          else
            u_rw_haz_q <= '0';
          end if;
        end if;
      end if;
    end process;
  end generate;
end architecture;
