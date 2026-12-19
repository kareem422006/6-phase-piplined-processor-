library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity branch_predictor is
  generic (
    IDX_W : natural := 2
  );
  port (
    clk           : in  std_logic;
    clr           : in  std_logic;
    fetch_pc      : in  std_logic_vector(11 downto 0);
    pred_taken    : out std_logic;
    pred_target   : out std_logic_vector(11 downto 0);
    upd_en        : in  std_logic;
    upd_false_hit : in  std_logic;
    upd_pc        : in  std_logic_vector(11 downto 0);
    upd_taken     : in  std_logic;
    upd_target    : in  std_logic_vector(11 downto 0)
  );
end entity;

architecture rtl of branch_predictor is
  constant NUM_ENTRIES : natural := 2 ** IDX_W;
  constant TAG_W       : natural := ADDR_W - IDX_W;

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
end architecture;
