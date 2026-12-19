library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use std.textio.all;
  use work.proc_pkg.all;

entity tb_processor is
  generic (
    PROG_MEM          : string  := "asm/mem/P01_alu_basic.mem";
    PROG_EXP          : string  := "asm/exp/P01_alu_basic.exp";
    ENABLE_DYNAMIC_BP : boolean := false
  );
end entity;

architecture tb of tb_processor is
  constant CLK_PERIOD : time    := 10 ns;
  constant MAX_CYCLES : natural := 10000;
  constant MAX_OUTS   : natural := 256;
  constant MAX_INTRS  : natural := 16;
  constant MAX_IN_AT  : natural := 16;

  type slv32_arr_t is array (0 to MAX_OUTS - 1) of std_logic_vector(31 downto 0);
  type nat_arr_t is array (0 to MAX_INTRS - 1) of integer;

  signal clk        : std_logic                     := '0';
  signal rst        : std_logic                     := '1';
  signal intr       : std_logic                     := '0';
  signal in_port    : std_logic_vector(31 downto 0) := (others => '0');
  signal out_port   : std_logic_vector(31 downto 0);
  signal dbg_pc     : std_logic_vector(31 downto 0);
  signal dbg_sp     : std_logic_vector(31 downto 0);
  signal dbg_ccr    : std_logic_vector(3 downto 0);
  signal dbg_halted : std_logic;
  signal dbg_out_en : std_logic;
  signal done       : boolean                       := false;
begin
  clk <= not clk after CLK_PERIOD / 2 when not done else '0';

  dut: entity work.processor
    generic map (
      INIT_FILE         => PROG_MEM,
      ENABLE_DYNAMIC_BP => ENABLE_DYNAMIC_BP
    )
    port map (
      clk        => clk,
      rst        => rst,
      intr       => intr,
      in_port    => in_port,
      out_port   => out_port,
      dbg_pc     => dbg_pc,
      dbg_sp     => dbg_sp,
      dbg_ccr    => dbg_ccr,
      dbg_halted => dbg_halted,
      dbg_out_en => dbg_out_en
    );

  p_main: process
    file f_exp : text;
    variable fstat   : file_open_status;
    variable l       : line;
    variable kw      : string(1 to 16);
    variable kw_len  : natural;
    variable v_hex32 : std_logic_vector(31 downto 0);
    variable v_hex4  : std_logic_vector(3 downto 0);
    variable v_int1  : integer;
    variable v_int2  : integer;

    variable exp_in_port : std_logic_vector(31 downto 0) := (others => '0');
    variable in_at_cycles : nat_arr_t                    := (others => - 1);
    variable in_at_vals   : slv32_arr_t                  := (others => (others => '0'));
    variable n_in_at      : natural                      := 0;
    variable intr_cycles : nat_arr_t                     := (others => - 1);
    variable n_intrs     : natural                       := 0;
    variable has_rst     : boolean                       := false;
    variable rst_cycle   : integer                       := - 1;

    variable out_run1 : slv32_arr_t := (others => (others => '0'));
    variable n_out1   : natural     := 0;
    variable out_run2 : slv32_arr_t := (others => (others => '0'));
    variable n_out2   : natural     := 0;
    variable in_run2  : boolean     := false;

    variable final_sp  : std_logic_vector(31 downto 0) := SP_INIT_VAL;
    variable final_ccr : std_logic_vector(3 downto 0)  := "0000";

    variable errors      : natural := 0;
    variable cyc         : natural := 0;
    variable out_idx     : natural := 0;
    variable v_out_en    : std_logic;
    variable halted_seen : boolean;
    variable settle_cnt  : natural;
    variable rst_cnt     : natural;
    variable total_cyc   : natural := 0;

    -- VHDL-1993 replacement for hexread() (std_logic_textio is not standard 1993)
    function hex_val(c : character) return integer is
    begin
      case c is
        when '0' to '9' => return character'pos(c) - character'pos('0');
        when 'a' to 'f' => return character'pos(c) - character'pos('a') + 10;
        when 'A' to 'F' => return character'pos(c) - character'pos('A') + 10;
        when others     => return - 1;
      end case;
    end function;

    procedure hexread(variable ln : inout line; variable v : out std_logic_vector) is
      variable c   : character;
      variable ok  : boolean;
      variable nib : integer;
      variable n   : natural := 0;
      variable acc : std_logic_vector(v'length - 1 downto 0) := (others => '0');
    begin
      loop
        exit when ln'length = 0;
        read(ln, c, ok);
        exit when not ok;
        nib := hex_val(c);
        if nib >= 0 then
          if acc'length > 4 then
            acc := acc(acc'high - 4 downto 0) & std_logic_vector(to_unsigned(nib, 4));
          else
            acc := std_logic_vector(to_unsigned(nib, 4));
          end if;
          n := n + 1;
        elsif n > 0 then
          exit;
        elsif c /= ' ' and c /= ht and c /= cr then
          exit;
        end if;
      end loop;
      v := acc;
    end procedure;

    procedure read_token(variable ln : inout line; variable tok : out string; variable tlen : inout natural) is
      variable c  : character;
      variable ok : boolean;
    begin
      for i in tok'range loop
        tok(i) := ' ';
      end loop;
      tlen := 0;
      loop
        exit when ln'length = 0;
        read(ln, c, ok);
        exit when not ok;
        if c /= ' ' and c /= ht and c /= cr then
          tlen := tlen + 1;
          if tlen <= tok'length then
            tok(tlen) := c;
          end if;
          exit;
        end if;
      end loop;
      loop
        exit when ln'length = 0;
        read(ln, c, ok);
        exit when not ok or c = ' ' or c = ht or c = cr;
        tlen := tlen + 1;
        if tlen <= tok'length then
          tok(tlen) := c;
        end if;
      end loop;
    end procedure;

    -- VHDL-1993 replacement for the VHDL-2008 to_hstring()
    function hex_str(v : std_logic_vector) return string is
      constant NIB   : natural := (v'length + 3) / 4;
      variable padded : std_logic_vector(NIB * 4 - 1 downto 0) := (others => '0');
      variable res    : string(1 to NIB);
      variable nibble : std_logic_vector(3 downto 0);
    begin
      padded(v'length - 1 downto 0) := v;
      for i in 0 to NIB - 1 loop
        nibble := padded(NIB * 4 - 1 - i * 4 downto NIB * 4 - 4 - i * 4);
        case nibble is
          when "0000" => res(i + 1) := '0';
          when "0001" => res(i + 1) := '1';
          when "0010" => res(i + 1) := '2';
          when "0011" => res(i + 1) := '3';
          when "0100" => res(i + 1) := '4';
          when "0101" => res(i + 1) := '5';
          when "0110" => res(i + 1) := '6';
          when "0111" => res(i + 1) := '7';
          when "1000" => res(i + 1) := '8';
          when "1001" => res(i + 1) := '9';
          when "1010" => res(i + 1) := 'A';
          when "1011" => res(i + 1) := 'B';
          when "1100" => res(i + 1) := 'C';
          when "1101" => res(i + 1) := 'D';
          when "1110" => res(i + 1) := 'E';
          when "1111" => res(i + 1) := 'F';
          when others => res(i + 1) := 'X';
        end case;
      end loop;
      return res;
    end function;

    procedure check(cond : boolean; msg : string) is
    begin
      if not cond then
        report "FAIL [" & PROG_EXP & "]: " & msg severity error;
        errors := errors + 1;
      end if;
    end procedure;
  begin
    -- Parse .exp file
    file_open(fstat, f_exp, PROG_EXP, read_mode);
    if fstat /= open_ok then
      report "FAIL: cannot open " & PROG_EXP severity error;
      report "TB_RESULT processor FAIL 1" severity note;
      done <= true;
      wait;
    end if;

    while not endfile(f_exp) loop
      readline(f_exp, l);
      if l'length = 0 then
        next;
      end if;
      read_token(l, kw, kw_len);
      if kw_len = 0 or kw(1) = '#' then
        next;
      elsif kw(1 to kw_len) = "NAME" then
        null;
      elsif kw(1 to kw_len) = "IN_PORT" then
        hexread(l, v_hex32);
        exp_in_port := v_hex32;
      elsif kw(1 to kw_len) = "IN_AT" then
        read(l, v_int1);
        hexread(l, v_hex32);
        if n_in_at < MAX_IN_AT then
          in_at_cycles(n_in_at) := v_int1;
          in_at_vals(n_in_at)   := v_hex32;
          n_in_at := n_in_at + 1;
        end if;
      elsif kw(1 to kw_len) = "INTR" then
        read(l, v_int1);
        read(l, v_int2);
        if n_intrs < MAX_INTRS then
          intr_cycles(n_intrs) := v_int1;
          n_intrs := n_intrs + 1;
        end if;
      elsif kw(1 to kw_len) = "RST" then
        read(l, v_int1);
        has_rst := true;
        rst_cycle := v_int1;
      elsif kw(1 to kw_len) = "OUT" then
        read(l, v_int1);
        hexread(l, v_hex32);
        if not in_run2 then
          out_run1(n_out1) := v_hex32;
          n_out1 := n_out1 + 1;
        else
          out_run2(n_out2) := v_hex32;
          n_out2 := n_out2 + 1;
        end if;
      elsif kw(1 to kw_len) = "RESET" then
        in_run2 := true;
      elsif kw(1 to kw_len) = "FINAL_SP" then
        hexread(l, v_hex32);
        final_sp := v_hex32;
      elsif kw(1 to kw_len) = "FINAL_CCR" then
        hexread(l, v_hex4);
        final_ccr := v_hex4;
      elsif kw(1 to kw_len) = "END" then
        exit;
      end if;
    end loop;
    file_close(f_exp);

    -- Initial reset: 5 cycles
    in_port <= exp_in_port;
    rst <= '1';
    intr <= '0';
    for i in 1 to 5 loop
      wait until rising_edge(clk);
    end loop;
    wait until falling_edge(clk);
    rst <= '0';

    -- Run 1
    cyc := 0;
    out_idx := 0;
    halted_seen := false;
    settle_cnt := 0;
    rst_cnt := 0;

    while cyc < MAX_CYCLES loop
      -- Drive timed in_port events on falling edge
      for i in 0 to n_in_at - 1 loop
        if integer(cyc) = in_at_cycles(i) then
          in_port <= in_at_vals(i);
        end if;
      end loop;

      -- Drive intr / rst on falling edge
      intr <= '0';
      for i in 0 to n_intrs - 1 loop
        if integer(cyc) = intr_cycles(i) then
          intr <= '1';
        end if;
      end loop;

      if has_rst and integer(cyc) >= rst_cycle and rst_cnt < 5 then
        rst <= '1';
        rst_cnt := rst_cnt + 1;
      elsif has_rst and rst_cnt = 5 then
        rst <= '0';
        exit; -- transition to Run 2
      end if;

      v_out_en := dbg_out_en;
      wait until rising_edge(clk);
      wait for 1 ns;
      cyc := cyc + 1;

      if v_out_en = '1' then
        if out_idx < n_out1 then
          check(out_port = out_run1(out_idx),
                "Run1 OUT #" & integer'image(out_idx) & " mismatch: got " & hex_str(out_port) & " exp " & hex_str(out_run1(out_idx)));
        else
          check(false, "Run1 unexpected extra OUT #" & integer'image(out_idx));
        end if;
        out_idx := out_idx + 1;
      end if;

      if dbg_halted = '1' then
        settle_cnt := settle_cnt + 1;
        if not has_rst and settle_cnt >= 6 then
          halted_seen := true;
          exit;
        elsif has_rst and settle_cnt >= 6 then
          halted_seen := true;
        end if;
      else
        settle_cnt := 0;
      end if;

      wait until falling_edge(clk);
    end loop;

    total_cyc := cyc;
    check(halted_seen, "Run1 did not halt within watchdog");
    check(out_idx = n_out1, "Run1 OUT count mismatch");

    -- Run 2 (if RST directive present)
    if has_rst then
      out_idx := 0;
      halted_seen := false;
      settle_cnt := 0;
      cyc := 0;

      while cyc < MAX_CYCLES loop
        v_out_en := dbg_out_en;
        wait until rising_edge(clk);
        wait for 1 ns;
        cyc := cyc + 1;

        if v_out_en = '1' then
          if out_idx < n_out2 then
            check(out_port = out_run2(out_idx),
                  "Run2 OUT #" & integer'image(out_idx) & " mismatch: got " & hex_str(out_port) & " exp " & hex_str(out_run2(out_idx)));
          else
            check(false, "Run2 unexpected extra OUT #" & integer'image(out_idx));
          end if;
          out_idx := out_idx + 1;
        end if;

        if dbg_halted = '1' then
          settle_cnt := settle_cnt + 1;
          if settle_cnt >= 6 then
            halted_seen := true;
            exit;
          end if;
        else
          settle_cnt := 0;
        end if;

        wait until falling_edge(clk);
      end loop;

      total_cyc := total_cyc + cyc;
      check(halted_seen, "Run2 did not halt within watchdog");
      check(out_idx = n_out2, "Run2 OUT count mismatch");
    end if;

    check(dbg_sp = final_sp, "FINAL_SP mismatch: got " & hex_str(dbg_sp) & " exp " & hex_str(final_sp));
    check(dbg_ccr = final_ccr, "FINAL_CCR mismatch: got " & hex_str(dbg_ccr) & " exp " & hex_str(final_ccr));

    report "TB_CYCLES " & integer'image(total_cyc) severity note;
    if errors = 0 then
      report "TB_RESULT processor PASS" severity note;
    else
      report "TB_RESULT processor FAIL " & integer'image(errors) severity note;
    end if;

    done <= true;
    wait;
  end process;
end architecture;
