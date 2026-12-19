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
    signal regs_a : rf_t := (others => (others => '0'));
    signal regs_b : rf_t := (others => (others => '0'));
    attribute ramstyle : string;
    attribute ramstyle of regs_a : signal is "M10K, no_rw_check";
    attribute ramstyle of regs_b : signal is "M10K, no_rw_check";
    signal wr_clk : std_logic;
    signal qa_raw : std_logic_vector(31 downto 0) := (others => '0');
    signal qb_raw : std_logic_vector(31 downto 0) := (others => '0');
  begin
    -- Dual-clock SDP M10K: write on falling edge of clk, read on rising edge of clk.
    -- Eliminates read-during-write bypass registers and valid_mask zeroing muxes.
    wr_clk <= not clk;

    p_wr_a: process (wr_clk)
    begin
      if rising_edge(wr_clk) then
        if we = '1' and clr = '0' then
          regs_a(to_integer(unsigned(wr_addr))) <= wr_data;
        end if;
      end if;
    end process;

    p_rd_a: process (clk)
    begin
      if rising_edge(clk) then
        qa_raw <= regs_a(to_integer(unsigned(rsrc1)));
      end if;
    end process;

    p_wr_b: process (wr_clk)
    begin
      if rising_edge(wr_clk) then
        if we = '1' and clr = '0' then
          regs_b(to_integer(unsigned(wr_addr))) <= wr_data;
        end if;
      end if;
    end process;

    p_rd_b: process (clk)
    begin
      if rising_edge(clk) then
        qb_raw <= regs_b(to_integer(unsigned(rsrc2)));
      end if;
    end process;

    rd1 <= qa_raw;
    rd2 <= qb_raw;
  end generate;
end architecture;
