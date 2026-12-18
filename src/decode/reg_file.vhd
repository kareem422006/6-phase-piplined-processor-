library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.proc_pkg.all;

entity reg_file is
  generic (
    SYNC_READ : boolean := false
  );
  port (
    clk     : in  std_logic;
    clr     : in  std_logic;
    rsrc1   : in  std_logic_vector(2 downto 0);
    rsrc2   : in  std_logic_vector(2 downto 0);
    we      : in  std_logic;
    wr_addr : in  std_logic_vector(2 downto 0);
    wr_data : in  std_logic_vector(31 downto 0);
    rd1     : out std_logic_vector(31 downto 0);
    rd2     : out std_logic_vector(31 downto 0)
  );
end entity;

architecture rtl of reg_file is
  type rf_t is array (0 to 7) of std_logic_vector(31 downto 0);
begin
  g_comb: if not SYNC_READ generate
    signal regs : rf_t := (others => (others => '0'));
    signal byp1 : std_logic;
    signal byp2 : std_logic;
  begin
    p_write: process (clk)
    begin
      if rising_edge(clk) then
        if clr = '1' then
          regs <= (others => (others => '0'));
        elsif we = '1' then
          regs(to_integer(unsigned(wr_addr))) <= wr_data;
        end if;
      end if;
    end process;

    byp1 <= '1' when (we = '1' and wr_addr = rsrc1) else '0';
    byp2 <= '1' when (we = '1' and wr_addr = rsrc2) else '0';

    rd1 <= wr_data when byp1 = '1' else regs(to_integer(unsigned(rsrc1)));
    rd2 <= wr_data when byp2 = '1' else regs(to_integer(unsigned(rsrc2)));
  end generate;

  g_sync: if SYNC_READ generate
    signal regs_a      : rf_t
    -- synthesis translate_off
      := (others => (others => '0'))
    -- synthesis translate_on
      ;
    signal regs_b      : rf_t
    -- synthesis translate_off
      := (others => (others => '0'))
    -- synthesis translate_on
      ;
    attribute ramstyle : string;
    attribute ramstyle of regs_a : signal is "MLAB, no_rw_check";
    attribute ramstyle of regs_b : signal is "MLAB, no_rw_check";

    signal raddr1_reg  : std_logic_vector(2 downto 0)  := (others => '0');
    signal raddr2_reg  : std_logic_vector(2 downto 0)  := (others => '0');
    signal qa_raw      : std_logic_vector(31 downto 0);
    signal qb_raw      : std_logic_vector(31 downto 0);
    signal wb_byp_data : std_logic_vector(31 downto 0) := (others => '0');
    signal valid_mask  : std_logic_vector(7 downto 0)  := (others => '0');
    signal byp1_q      : std_logic                     := '0';
    signal byp2_q      : std_logic                     := '0';
    signal vld1_q      : std_logic                     := '0';
    signal vld2_q      : std_logic                     := '0';
  begin
    p_ram_a: process (clk)
    begin
      if rising_edge(clk) then
        if we = '1' then
          regs_a(to_integer(unsigned(wr_addr))) <= wr_data;
        end if;
        raddr1_reg <= rsrc1;
      end if;
    end process;

    p_ram_b: process (clk)
    begin
      if rising_edge(clk) then
        if we = '1' then
          regs_b(to_integer(unsigned(wr_addr))) <= wr_data;
        end if;
        raddr2_reg <= rsrc2;
      end if;
    end process;

    qa_raw <= regs_a(to_integer(unsigned(raddr1_reg)));
    qb_raw <= regs_b(to_integer(unsigned(raddr2_reg)));

    p_ctrl: process (clk)
    begin
      if rising_edge(clk) then
        wb_byp_data <= wr_data;
        if clr = '1' then
          valid_mask <= (others => '0');
          byp1_q     <= '0';
          byp2_q     <= '0';
          vld1_q     <= '0';
          vld2_q     <= '0';
        else
          if we = '1' then
            valid_mask(to_integer(unsigned(wr_addr))) <= '1';
          end if;
          if we = '1' and wr_addr = rsrc1 then
            byp1_q <= '1';
          else
            byp1_q <= '0';
          end if;
          if we = '1' and wr_addr = rsrc2 then
            byp2_q <= '1';
          else
            byp2_q <= '0';
          end if;
          vld1_q <= valid_mask(to_integer(unsigned(rsrc1)));
          vld2_q <= valid_mask(to_integer(unsigned(rsrc2)));
        end if;
      end if;
    end process;

    rd1 <= wb_byp_data when byp1_q = '1' else
           qa_raw      when vld1_q = '1' else
           (others => '0');
    rd2 <= wb_byp_data when byp2_q = '1' else
           qb_raw      when vld2_q = '1' else
           (others => '0');
  end generate;
end architecture;
