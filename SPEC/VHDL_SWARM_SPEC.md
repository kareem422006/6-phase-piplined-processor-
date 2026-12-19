# T18 VHDL SWARM SPECIFICATION & AGENT TASK CHECKLIST — 6-Stage Pipelined Von-Neumann Processor

**FINAL · NORMATIVE · COMPLETE** (all 36 VHDL files, toolchain, 20-program suite, sim scripts, 43-task weighted tracker)

**Revision note (final completion pass):** the task cards, tracker and delivery protocol were audited against the Phase 1 report (all 43 weights = 100.0 %, pipeline-register widths 173/161/90/41 re-summed from the port tables). Gaps found and closed: **§5.9** toolchain file formats & test-program rules, **§5.10** complete top-level wiring map, new debug pin `dbg_out_en`, and decisions **D-13 … D-15** (§10).

**Revision note (`src/` RTL sync):** synchronized this spec with the implemented VHDL in `src/`: VHDL-1993 compatibility (`--std=93`, explicit sensitivity lists, fixed 32-bit `reg_en.RST_VAL`, `INIT_FILE := "NONE"`, custom `hex_val` RAM init), explicit binary-encoded FSMs (`issue_fsm`, `swap_sequencer`, `int_reset_fsm`), `int_reset_fsm` Mealy `freeze` in `S_RUN` and `intr_pending` priority, `reg_file.SYNC_READ` and pipeline-register `DATAPATH_RESET` generics, leaf-unit area optimizations (`pc_unit`, `sp_unit`, `ccr_unit`, `dec_sel`, `alu`, `hazard_unit`), and top-level `processor.vhd` FF pruning / stage folding — logged as **D-18 … D-23** (§10).

**Sources of truth (strict priority):** 1) this file → 2) `T18_Phase1_Report.docx` → 3) `FinitoDataflow.drawio.xml` / `_Diagram.drawio`. Where the schematic omits implicit signals (pin synchronizers, pipeline `valid` bits, valid-gated write enables) or a draft disagrees, **this file is normative**. Never silently change a file path, entity name, port name, width, direction, generic, encoding or timing contract — log any approved change in §10 first.

**How to read the checkboxes:** `- [ ]` = not done, `- [x]` = done. Change a box with a **single-line edit** only (never rewrite the whole file).

**Document map**

| §   | Content                                                                                                                                                           |
| --- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 0   | START HERE — 60-second agent brief                                                                                                                                |
| 1   | **MASTER PROGRESS CHECKLIST** — 43 tasks in 8 waves, weights, running total                                                                                       |
| 2   | **DELIVERY, PERSISTENCE & QUOTA-GUARD PROTOCOL** (save → SEND → tick → report)                                                                                    |
| 3   | Cross-check audit findings (what was fixed vs. earlier drafts)                                                                                                    |
| 4   | VHDL coding standards, FSM template, testbench template                                                                                                           |
| 5   | Reference: repo layout, ISA, buses & encodings, timing, priorities, package, report excerpts, **toolchain file formats (§5.9)**, **top-level wiring map (§5.10)** |
| 6   | **ENTITY TASK CARDS** (each: files · in/out ports · behaviour · tests · step checklist)                                                                           |
| 7   | Top level, software toolchain, simulation, review task cards                                                                                                      |
| 8   | Copy-paste agent relay prompt                                                                                                                                     |
| 9   | Reviewer sign-off checklist                                                                                                                                       |
| 10  | Normative decisions & deviation log                                                                                                                               |

---

## 0. START HERE (read before anything else)

You are one agent in a swarm that builds a **6-stage pipelined Von-Neumann CPU in VHDL-1993 (compatible with VHDL-2008)**: 34 entities + 1 package + 1 top level (36 VHDL files), 35 self-checking testbenches, a Python assembler and golden ISA simulator, 20 assembly test programs and simulation scripts. **Everything you need is in this file.**

1. **Pick your task.** Use the task the user assigned you. If none: take the first unchecked `[ ]` in §1 whose _previous wave is 100 % checked_ (SW-01..SW-03 are always eligible — D-15).
2. **Open its card** (link in §1). A card contains: the files you must create, the interface at a glance (inputs → outputs), the exact port table, behaviour/equations, the test list, and a step-by-step checklist.
3. **Work on ONE task at a time.** Never start the next task until the current one is **saved to disk AND sent in chat** (§2).
4. **The loop (per task):** write RTL → write testbench → compile → run (`TB_RESULT <entity> PASS`) → synth check → **SAVE** → **SEND all files in chat** → **TICK** the box in §1 → print the **TASK COMPLETION REPORT**.
5. **Hard rules:** one entity per file · every port/generic/width/direction verbatim · self-checking TB prints exactly one `TB_RESULT` line · zero latches · never skip a test or an edge case to save tokens · "send" means _paste the full file contents in the chat_ (§2.2).
6. **Quota running low?** Stop starting new work. Flush and send what you have as `PARTIAL` (§2.4). Finished + sent files are never lost.
7. **Stuck or something is ambiguous?** Do not guess silently: output status `BLOCKED` with the exact question, and cite the section number.

---

## 1. MASTER PROGRESS CHECKLIST — 43 tasks = 100.0 %

Mark `[x]` **ONLY** after all files for that task are **saved on disk, SENT in chat (§2.2)** and passing `TB_RESULT <entity> PASS` (or the script/check gate). Click a task ID to jump to its card.

> **LIVE COUNTER (edit this one line after each tick):** `OVERALL: 100.0 % complete · 43 / 43 tasks · next: DONE`

| Wave | Name                                          | Tasks | Weight | Cumulative | Wave counter (edit)       |
| ---- | --------------------------------------------- | ----- | ------ | ---------- | ------------------------- |
| 0    | Foundation & Package                          | 1     | 4.0 %  | 4.0 %      | `1 / 1` · `4.0 / 4.0 %`   |
| 1    | Common Library                                | 6     | 12.0 % | 16.0 %     | `6 / 6` · `12.0 / 12.0 %` |
| 2    | Fetch Stage & Pipeline Registers              | 9     | 18.0 % | 34.0 %     | `9 / 9` · `18.0 / 18.0 %` |
| 3    | Datapath Leaf Units                           | 10    | 22.0 % | 56.0 %     | `10 / 10` · `22.0 / 22.0 %` |
| 4    | Control FSMs, Forwarding & Stage Wrappers     | 9     | 22.0 % | 78.0 %     | `9 / 9` · `22.0 / 22.0 %` |
| 5    | Software Toolchain & Golden Test Suite        | 3     | 9.0 %  | 87.0 %     | `3 / 3` · `9.0 / 9.0 %`   |
| 6    | Top-Level Integration & Simulation Automation | 3     | 9.0 %  | 96.0 %     | `3 / 3` · `9.0 / 9.0 %`   |
| 7    | Final Regression, Synthesis & Sign-Off        | 2     | 4.0 %  | 100.0 %    | `2 / 2` · `4.0 / 4.0 %`   |

**Wave Gate:** never start Wave N+1 until 100 % of the tasks in Wave N are `[x]` with PASS saved on disk and sent. Tasks inside one wave have no mutual dependencies and may run in parallel. **Only exception (D-15):** SW-01, SW-02, SW-03 need no VHDL, so an Assembler Agent may run them at any time (SW-02 after SW-01, SW-03 after SW-02).

### Wave 0 — Foundation & Package (4.0 % | Cumulative: 4.0 %)

- [x] **[PKG-01](#PKG-01)** · `proc_pkg` · **4.0 %** · gate: `ghdl -a --std=93` clean, matches §5.7 verbatim
  - files: `src/pkg/proc_pkg.vhd`, `reports/proc_pkg.md`

### Wave 1 — Common Library (12.0 % | Cumulative: 16.0 %)

- [x] **[COM-01](#COM-01)** · `reg_en` · **2.0 %** · gate: `TB_RESULT reg_en PASS` + synth clean
  - files: `src/common/reg_en.vhd`, `tb/common/tb_reg_en.vhd`, `reports/reg_en.md`
- [x] **[COM-02](#COM-02)** · `mux2` · **2.0 %** · gate: `TB_RESULT mux2 PASS` + synth clean
  - files: `src/common/mux2.vhd`, `tb/common/tb_mux2.vhd`, `reports/mux2.md`
- [x] **[COM-03](#COM-03)** · `mux4` · **2.0 %** · gate: `TB_RESULT mux4 PASS` + synth clean
  - files: `src/common/mux4.vhd`, `tb/common/tb_mux4.vhd`, `reports/mux4.md`
- [x] **[COM-04](#COM-04)** · `adder_n` · **2.0 %** · gate: `TB_RESULT adder_n PASS` + synth clean
  - files: `src/common/adder_n.vhd`, `tb/common/tb_adder_n.vhd`, `reports/adder_n.md`
- [x] **[COM-05](#COM-05)** · `input_sync` · **2.0 %** · gate: `TB_RESULT input_sync PASS` + synth clean
  - files: `src/common/input_sync.vhd`, `tb/common/tb_input_sync.vhd`, `reports/input_sync.md`
- [x] **[COM-06](#COM-06)** · `edge_detect` · **2.0 %** · gate: `TB_RESULT edge_detect PASS` + synth clean
  - files: `src/common/edge_detect.vhd`, `tb/common/tb_edge_detect.vhd`, `reports/edge_detect.md`

### Wave 2 — Fetch Stage & Pipeline Registers (18.0 % | Cumulative: 34.0 %)

- [x] **[IF-01](#IF-01)** · `unified_ram` · **3.0 %** · gate: `TB_RESULT unified_ram PASS` + M10K synth
  - files: `src/fetch/unified_ram.vhd`, `tb/fetch/tb_unified_ram.vhd`, `reports/unified_ram.md`
- [x] **[IF-02](#IF-02)** · `pc_unit` · **2.5 %** · gate: `TB_RESULT pc_unit PASS` + synth clean
  - files: `src/fetch/pc_unit.vhd`, `tb/fetch/tb_pc_unit.vhd`, `reports/pc_unit.md`
- [x] **[IF-03](#IF-03)** · `ram_addr_mux` · **1.5 %** · gate: `TB_RESULT ram_addr_mux PASS` + synth clean
  - files: `src/fetch/ram_addr_mux.vhd`, `tb/fetch/tb_ram_addr_mux.vhd`, `reports/ram_addr_mux.md`
- [x] **[IF-04](#IF-04)** · `if_id_reg` · **2.0 %** · gate: `TB_RESULT if_id_reg PASS` + D-06 verified
  - files: `src/fetch/if_id_reg.vhd`, `tb/fetch/tb_if_id_reg.vhd`, `reports/if_id_reg.md`
- [x] **[ID-05](#ID-05)** · `ctrl_flush` · **1.5 %** · gate: `TB_RESULT ctrl_flush PASS` + synth clean
  - files: `src/decode/ctrl_flush.vhd`, `tb/decode/tb_ctrl_flush.vhd`, `reports/ctrl_flush.md`
- [x] **[ID-06](#ID-06)** · `id_ex1_reg` · **2.0 %** · gate: `TB_RESULT id_ex1_reg PASS` + synth clean
  - files: `src/decode/id_ex1_reg.vhd`, `tb/decode/tb_id_ex1_reg.vhd`, `reports/id_ex1_reg.md`
- [x] **[EX1-03](#EX1-03)** · `ex1_ex2_reg` · **2.0 %** · gate: `TB_RESULT ex1_ex2_reg PASS` + synth clean
  - files: `src/execute1/ex1_ex2_reg.vhd`, `tb/execute1/tb_ex1_ex2_reg.vhd`, `reports/ex1_ex2_reg.md`
- [x] **[EX2-05](#EX2-05)** · `ex2_mem_reg` · **2.0 %** · gate: `TB_RESULT ex2_mem_reg PASS` + synth clean
  - files: `src/execute2/ex2_mem_reg.vhd`, `tb/execute2/tb_ex2_mem_reg.vhd`, `reports/ex2_mem_reg.md`
- [x] **[MW-01](#MW-01)** · `mem_wb_reg` · **1.5 %** · gate: `TB_RESULT mem_wb_reg PASS` + synth clean
  - files: `src/memwb/mem_wb_reg.vhd`, `tb/memwb/tb_mem_wb_reg.vhd`, `reports/mem_wb_reg.md`

### Wave 3 — Datapath Leaf Units (22.0 % | Cumulative: 56.0 %)

- [x] **[ID-01](#ID-01)** · `dec_sel` · **2.5 %** · gate: `TB_RESULT dec_sel PASS` + synth clean
  - files: `src/decode/dec_sel.vhd`, `tb/decode/tb_dec_sel.vhd`, `reports/dec_sel.md`
- [x] **[ID-02](#ID-02)** · `decoder` · **3.0 %** · gate: `TB_RESULT decoder PASS` (all 29 ops + SWAP + HWINT)
  - files: `src/decode/decoder.vhd`, `tb/decode/tb_decoder.vhd`, `reports/decoder.md`
- [x] **[ID-03](#ID-03)** · `reg_file` · **2.5 %** · gate: `TB_RESULT reg_file PASS` (R0 writable + WB bypass)
  - files: `src/decode/reg_file.vhd`, `tb/decode/tb_reg_file.vhd`, `reports/reg_file.md`
- [x] **[ID-04](#ID-04)** · `sign_zero_ext` · **1.5 %** · gate: `TB_RESULT sign_zero_ext PASS` + synth clean
  - files: `src/decode/sign_zero_ext.vhd`, `tb/decode/tb_sign_zero_ext.vhd`, `reports/sign_zero_ext.md`
- [x] **[EX1-01](#EX1-01)** · `alu_ctrl` · **1.5 %** · gate: `TB_RESULT alu_ctrl PASS` + synth clean
  - files: `src/execute1/alu_ctrl.vhd`, `tb/execute1/tb_alu_ctrl.vhd`, `reports/alu_ctrl.md`
- [x] **[EX1-02](#EX1-02)** · `alu` · **3.0 %** · gate: `TB_RESULT alu PASS` (all 9 ops + Z,N,C edge cases)
  - files: `src/execute1/alu.vhd`, `tb/execute1/tb_alu.vhd`, `reports/alu.md`
- [x] **[EX2-01](#EX2-01)** · `branch_unit` · **2.0 %** · gate: `TB_RESULT branch_unit PASS` + synth clean
  - files: `src/execute2/branch_unit.vhd`, `tb/execute2/tb_branch_unit.vhd`, `reports/branch_unit.md`
- [x] **[EX2-02](#EX2-02)** · `ccr_unit` · **2.0 %** · gate: `TB_RESULT ccr_unit PASS` (Saved_CCR verified)
  - files: `src/execute2/ccr_unit.vhd`, `tb/execute2/tb_ccr_unit.vhd`, `reports/ccr_unit.md`
- [x] **[EX2-03](#EX2-03)** · `sp_unit` · **2.0 %** · gate: `TB_RESULT sp_unit PASS` (reset 0x00000FFF)
  - files: `src/execute2/sp_unit.vhd`, `tb/execute2/tb_sp_unit.vhd`, `reports/sp_unit.md`
- [x] **[EX2-04](#EX2-04)** · `ea_adder` · **2.0 %** · gate: `TB_RESULT ea_adder PASS` (D-09 encoding verified)
  - files: `src/execute2/ea_adder.vhd`, `tb/execute2/tb_ea_adder.vhd`, `reports/ea_adder.md`

### Wave 4 — Control FSMs, Forwarding & Stage Wrappers (22.0 % | Cumulative: 78.0 %)

- [x] **[CTL-01](#CTL-01)** · `hazard_unit` · **2.5 %** · gate: `TB_RESULT hazard_unit PASS` + synth clean
  - files: `src/control/hazard_unit.vhd`, `tb/control/tb_hazard_unit.vhd`, `reports/hazard_unit.md`
- [x] **[CTL-02](#CTL-02)** · `issue_fsm` · **3.0 %** · gate: `TB_RESULT issue_fsm PASS` (2-bit binary FSM + D-10)
  - files: `src/control/issue_fsm.vhd`, `tb/control/tb_issue_fsm.vhd`, `reports/issue_fsm.md`
- [x] **[CTL-03](#CTL-03)** · `swap_sequencer` · **2.0 %** · gate: `TB_RESULT swap_sequencer PASS` (1-bit binary FSM)
  - files: `src/control/swap_sequencer.vhd`, `tb/control/tb_swap_sequencer.vhd`, `reports/swap_sequencer.md`
- [x] **[CTL-04](#CTL-04)** · `int_reset_fsm` · **3.5 %** · gate: `TB_RESULT int_reset_fsm PASS` (all 12 binary states + Mealy freeze)
  - files: `src/control/int_reset_fsm.vhd`, `tb/control/tb_int_reset_fsm.vhd`, `reports/int_reset_fsm.md`
- [x] **[CTL-05](#CTL-05)** · `vector_gen` · **1.5 %** · gate: `TB_RESULT vector_gen PASS` + synth clean
  - files: `src/control/vector_gen.vhd`, `tb/control/tb_vector_gen.vhd`, `reports/vector_gen.md`
- [x] **[CTL-06](#CTL-06)** · `fwd_unit` · **2.5 %** · gate: `TB_RESULT fwd_unit PASS` (R0 + D-11 verified)
  - files: `src/control/fwd_unit.vhd`, `tb/control/tb_fwd_unit.vhd`, `reports/fwd_unit.md`
- [x] **[EX1-04](#EX1-04)** · `ex1_stage` · **2.5 %** · gate: `TB_RESULT ex1_stage PASS` + synth clean
  - files: `src/execute1/ex1_stage.vhd`, `tb/execute1/tb_ex1_stage.vhd`, `reports/ex1_stage.md`
  - needs: COM-02, COM-03, EX1-01, EX1-02
- [x] **[EX2-06](#EX2-06)** · `ex2_stage` · **2.5 %** · gate: `TB_RESULT ex2_stage PASS` + valid gating verified
  - files: `src/execute2/ex2_stage.vhd`, `tb/execute2/tb_ex2_stage.vhd`, `reports/ex2_stage.md`
  - needs: COM-02, EX2-01, EX2-02, EX2-03, EX2-04
- [x] **[MW-02](#MW-02)** · `wb_stage` · **2.0 %** · gate: `TB_RESULT wb_stage PASS` + synth clean
  - files: `src/memwb/wb_stage.vhd`, `tb/memwb/tb_wb_stage.vhd`, `reports/wb_stage.md`

### Wave 5 — Software Toolchain & Golden Test Suite (9.0 % | Cumulative: 87.0 %)

> **Early start (D-15):** these three tasks may be done in parallel with Waves 0–4. Formats and authoring rules: §5.9.

- [x] **[SW-01](#SW-01)** · `assemble` · **3.0 %** · gate: assembles all 29 opcodes + labels + `.ORG` cleanly
  - files: `asm/assemble.py`, `reports/assemble.md`
- [x] **[SW-02](#SW-02)** · `iss` · **3.0 %** · gate: self-tests pass on ALU, stack, branches, INT/RTI/HWINT
  - files: `asm/iss.py`, `reports/iss.md`
  - needs: SW-01
- [x] **[SW-03](#SW-03)** · `P01..P20` · **3.0 %** · gate: all 20 programs assemble cleanly and generate golden `.exp`
  - files: `asm/programs/P01..P20.asm`, `asm/mem/P01..P20.mem`, `asm/exp/P01..P20.exp`
  - needs: SW-01, SW-02

### Wave 6 — Top-Level Integration & Simulation Automation (9.0 % | Cumulative: 96.0 %)

- [x] **[TOP-01](#TOP-01)** · `processor` · **4.0 %** · gate: compiles + `ghdl --synth --std=93 processor` clean
  - files: `src/top/processor.vhd`, `reports/processor.md`
  - needs: all VHDL tasks (PKG-01 … MW-02)
- [x] **[TOP-02](#TOP-02)** · `tb_processor` · **3.0 %** · gate: `TB_RESULT processor PASS` on ALL 20 programs P01..P20
  - files: `tb/top/tb_processor.vhd`, `reports/tb_processor.md`
  - needs: TOP-01, SW-03
- [x] **[SIM-01](#SIM-01)** · `sim scripts` · **2.0 %** · gate: one-command execution runs all testbenches + 20 programs
  - files: `sim/compile_order.txt`, `sim/run_all.sh`, `sim/run_all.do`
  - needs: all VHDL tasks, SW-01..SW-03

### Wave 7 — Final Regression, Synthesis & Sign-Off (4.0 % | Cumulative: 100.0 %)

- [x] **[REV-01](#REV-01)** · `regression` · **2.5 %** · gate: 100 % unit TBs PASS, 20/20 programs PASS, 0 latches/errors
  - files: `full regression log`, `synthesis report`
  - needs: every Wave 0–6 task
- [x] **[REV-02](#REV-02)** · `SUMMARY` · **1.5 %** · gate: complete audit & 100.0 % completion confirmed
  - files: `reports/SUMMARY.md`, `§9 sign-off`
  - needs: REV-01

**Weight integrity check:** 4.0 + 12.0 + 18.0 + 22.0 + 22.0 + 9.0 + 9.0 + 4.0 = **100.0 %** (43 / 43 tasks).

---

## 2. DELIVERY, PERSISTENCE & QUOTA-GUARD PROTOCOL (CRITICAL — applies to every agent, every task)

**Why this exists:** agent quota can end at any second and a chat session may lose its working files. Therefore every finished file must exist in **two** places before the next task starts: **(1) on disk** and **(2) pasted in full in the chat transcript** (the user can always copy it from there).

### 2.1 The completion loop — exact order, no batching

Implement, compile, simulate and verify **ONE task/entity at a time**. The _moment_ an entity compiles cleanly and its testbench prints `TB_RESULT <entity> PASS`:

1. **SAVE** `src/<stage>/<entity>.vhd` to disk (and commit/flush if in a repo).
2. **SAVE** `tb/<stage>/tb_<entity>.vhd` to disk.
3. **SAVE** `reports/<entity>.md` with `STATUS: DONE` (template in §4.6).
4. **SEND** all three files in the chat — **Delivery Block** (§2.2). _Files first, report last._
5. **TICK** the task's checkbox in §1 (`[ ]` → `[x]`) — single-line edit.
6. **PRINT** the **TASK COMPLETION REPORT** (§2.3).
7. Only now start the next task.

**NEVER batch** several entities in memory before saving/sending. If quota ends at any second, every previously finished and passing file must already be on disk _and_ visible in the transcript.

### 2.2 SEND rule — superseded by D-17

> **User override (D-17):** Do **not** paste file contents, Delivery Blocks, or verbose Task Completion Reports in chat. Save all files (`src/`, `tb/`, `reports/`) directly to disk, tick §1, and output **only** the command(s) for the user to run.

After saving, (if D-17 is waived) output this in the chat (one block per task; for software tasks one block per finished file group):

````text
==================== FILE DELIVERY — Task <ID> <entity> ====================
FILE: src/<stage>/<entity>.vhd          (<n> lines)
```vhdl
<COMPLETE file contents>
```
FILE: tb/<stage>/tb_<entity>.vhd        (<n> lines)
```vhdl
<COMPLETE file contents>
```
FILE: reports/<entity>.md               (<n> lines)
```markdown
<COMPLETE file contents>
```
==================== END FILE DELIVERY — Task <ID> ====================
````

Rules for the Delivery Block:

- **Complete means complete:** no `...`, no "unchanged", no "see above", no "rest is similar". Paste every line.
- **Every file of the task** is delivered, including the testbench and the report.
- If a message would be too long, split into `PART 1/2`, `PART 2/2`, each part made of whole lines and individually labelled with the file path. **Do not start another task until all parts are sent.**
- If the platform also supports attachments / downloads / artifacts, attach the files **in addition** — the chat copy stays mandatory.
- Generated artifacts (`asm/mem/P*.mem`, 4096 lines each) may be left out of the chat **only if** `asm/assemble.py` and the matching `.asm` were sent; state the exact regeneration command instead. `.exp` files must always be sent.
- A task is **not DONE** until its Delivery Block is in the chat.

### 2.3 Mandatory TASK COMPLETION REPORT (print right after the Delivery Block)

```text
====================================================================
TASK COMPLETION REPORT
Task ID          : <e.g., IF-02>
Entity / Module  : <e.g., pc_unit>
Status           : DONE (PASS) | PARTIAL | BLOCKED
Files Saved      : <exact paths written to disk and verified>
Files Sent       : <exact paths pasted in chat above>   (must equal Files Saved)
Testbench Result : TB_RESULT <entity> PASS (T01..Txx all PASS) | <details>
Synthesis Check  : ghdl --synth clean (0 latches, 0 warnings) | N/A
--------------------------------------------------------------------
PROGRESS PERCENTAGE
This Task Weight : +X.X% (earned) / X.X% (max)
Wave Progress    : Wave <N> — <done_wave_pct>% / <wave_total_pct>% (<k>/<m> tasks)
OVERALL PROJECT  : <cumulative_pct>% COMPLETE | <remaining_pct>% REMAINING
Completed Count  : <done_tasks> / 43 tasks
COMPLETED_SO_FAR : <comma-separated IDs of every task ticked [x], e.g. PKG-01, COM-01, COM-02>
Next Task(s)     : <next uncompleted Task ID(s) in current or next wave>
====================================================================
```

- A `PARTIAL` task earns **0.0 %** toward OVERALL until it passes all tests and reaches `DONE (PASS)` (record partial progress in the Status line so the overall percentage never over-reports verified work).
- `COMPLETED_SO_FAR` is the **recovery key**: the user can paste the last report into a new agent/session and progress is restored even if this file was not saved (§2.5).
- Percentages come from the weights in §1 (they sum to exactly 100.0 %).

### 2.4 Low-quota emergency flush

If your token/tool budget is running low **mid-task**:

1. **STOP starting new work immediately.**
2. Save every completed or partially written file (`src/…`, `tb/…`) to disk.
3. Write `reports/<entity>.md` with `STATUS: PARTIAL` and the **exact remaining** test IDs / lines / signals.
4. **SEND** every file that exists (Delivery Block), clearly labelled `PARTIAL`.
5. Print the TASK COMPLETION REPORT with `Status: PARTIAL`, the **unchanged** overall percentage and a precise "what remains" list for the next agent.
6. Do **not** tick the task's checkbox.

### 2.5 Resuming (new agent, new session, or stale checklist)

1. Take `COMPLETED_SO_FAR` from the latest TASK COMPLETION REPORT (the user supplies it) and tick those IDs in §1.
2. For every ticked ID verify its files exist (`src/…`, `tb/…`, `reports/…`). If a file is missing but its Delivery Block is in the chat history, re-create it from there — do **not** redo the work.
3. For a `PARTIAL` task read `reports/<entity>.md` → `REMAINING_IF_PARTIAL`, finish only that, then deliver as normal.
4. Continue at the report's `Next Task(s)`. Never redo ticked tasks.

### 2.6 Rules when several agents run in parallel

- **One task = one agent.** Only touch the files listed on your card.
- Tasks of the same wave can run in parallel; **Wave N+1 starts only when 100 % of Wave N is `[x]`** with PASS saved (**Wave Gate**; exception D-15 for SW-01..SW-03).
- Edit the master checklist with a **single-line replace** of your own box. Never rewrite or reformat the file; if two edits collide, re-read and re-apply yours.
- If a file you depend on is not on disk yet, do **not** stub or invent it: report `BLOCKED` naming the missing task ID.
- Never change another task's port list. If you believe a contract is wrong, report it — approved changes go to §10 first.

### 2.7 Agent roles

| Role                | Owned deliverables                                                                                                  |
| ------------------- | ------------------------------------------------------------------------------------------------------------------- |
| **Architect**       | `SPEC/VHDL_SWARM_SPEC.md`, `src/pkg/proc_pkg.vhd`                                                                   |
| **Entity Agent**    | `src/<stage>/<entity>.vhd`, `tb/<stage>/tb_<entity>.vhd`, `reports/<entity>.md`, ticks its box + percentages in §1  |
| **Assembler Agent** | `asm/assemble.py`, `asm/iss.py`, `asm/programs/P01..P20.asm`, `asm/mem/P01..P20.mem`, `asm/exp/P01..P20.exp`        |
| **Integrator**      | `src/top/processor.vhd`, `tb/top/tb_processor.vhd`, `sim/compile_order.txt`, `sim/run_all.sh`, `sim/run_all.do`     |
| **Reviewer**        | Full regression via `sim/run_all.sh`, synthesis check (`ghdl --synth` / Quartus), `reports/SUMMARY.md`, §9 sign-off |

### 2.8 Absolute rules (summary)

1. **Checkpoint-on-Green:** save + send every passing entity immediately (§2.1).
2. **Strict 1-entity-per-file:** `src/<stage>/<entity>.vhd` contains only `entity <entity>` + `architecture rtl of <entity>`; `tb/<stage>/tb_<entity>.vhd` contains only `entity tb_<entity>` + `architecture tb of tb_<entity>`.
3. **Self-checking testbenches only:** terminate with `done <= true; wait;` and print **exactly one** final line: `TB_RESULT <entity> PASS` or `TB_RESULT <entity> FAIL <n_errors>`.
4. **Wave Gate:** never start Wave N+1 before 100 % of Wave N is `[x]`.
5. **Correctness over brevity:** never omit signals, ports, edge-case tests or verification checks to save tokens. Verify every signal name, width, direction and priority against §4–§6.

---

## 3. CROSS-CHECK AUDIT FINDINGS (previous files vs. report & schematic)

Reviewing `T18_Phase1_Report.docx`, `FinitoDataflow.drawio.xml`, `_Diagram.drawio` and the two earlier Markdown specs revealed critical issues that are **corrected and locked** in this file:

- ✔ **Truncated specs:** `VHDL_SWARM_SPEC.md` stopped at IF-04 (§7.3–§14 missing) and `vhdl_swarm_specification (1).md` stopped mid-heading at ID-01. All 36 VHDL files, the assembler/ISS/test suite, simulation scripts, master checklist, percentage tracker and deviation log are now complete.
- ✔ **Saved CCR (D-01):** Figure 2 in the Phase 1 report still shows an older `q[31:28]` / WData-pack label on CCR; the normative report text (§1.2, §2.1, §3, §4, §5.1–§5.3) and the schematic specify a dedicated 4-bit `Saved_CCR[3:0]` loaded by `SaveCCR` in EX2 and restored by `RTIEn` in WB.
- ✔ **AddrSrc pin order (D-09):** the schematic visually places SP±1 near `00`, SP_old near `01`, EA near `10`; the report §5.1 defines **00 = SP_old, 01 = EA, 10 = SP±1, 11 = 0x000**. Locked across `decoder`, `ea_adder`, `tb_ea_adder`.
- ✔ **Silicon-level bug in `if_id_reg` (D-06):** earlier drafts overwrote `ifid_pc_ret <= pc_ret_in` whenever `flush='1'`. A load-use stall in ID coinciding with a MemOp in MEM would corrupt the stalled instruction's `ifid_pc_ret`. Fixed with a dedicated `pc_save_en` input (wired to `hwint_pcsave`); `flush` clears `ifid_valid` only.
- ✔ **Two-word instruction + MemOp bubble (D-10):** if a MemOp hits the cycle Word 2 is fetched, `ifid_valid='0'` next cycle. `issue_fsm` now stays in `S_WAIT_IMM` until `eff_valid='1'` (and `id_stall='0'`).
- ✔ **SWAP μOp2 forwarding scope (D-11):** `NoFwdEX1` blocks **only** EX1/EX2 forwarding so μOp2 reads `Rd_old`; EX2/MEM and WB forwarding stay enabled for instructions immediately preceding SWAP.
- ✔ **Missing quota-guard rule and progress tracker:** added Checkpoint-on-Green persistence, emergency flush, the exact 43-task 100.0 % weighted tracker and the mandatory completion-report block (§1, §2).
- ✔ **Editorial normalisations in this file:** testbench count is **34 unit testbenches + `tb_processor` = 35** (earlier drafts said 35/36 inconsistently); and the new **Send-on-Complete** delivery rule (§2.2) was added so no finished file is ever lost when quota ends.
- ✔ **Missing top-level wiring map:** TOP-01 only listed 5 wires although every leaf entity uses generic port names (`a_in`, `valid_in`, `flush`…). A full instance-by-instance port map is now normative in **§5.10**.
- ✔ **Undefined toolchain interface:** the `.exp` format, in_port/intr/rst scenario handling and the HWINT timing problem for golden traces were not specified. Defined in **§5.9** (D-14).
- ✔ **Unobservable repeated OUTs:** `tb_processor` could not tell two consecutive `OUT` of the same value apart through `out_port` alone. Added `dbg_out_en` (D-13).
- ✔ **Test-coverage audit vs. contracts (D-16):** `hazard_unit`, `issue_fsm`, `swap_sequencer`, `int_reset_fsm`, `unified_ram`, `ex1_stage`, `ex2_stage` had contract behaviours with no test; tests were added (7 cards, 12 tests), `issue_fsm` now defines `eff_valid`, and P17 also covers mid-INT/RTI. Report/schematic cross-check found no other md inconsistency; schematic gaps are listed in D-16.
- ✔ **`src/` RTL sync — VHDL-1993 & binary FSMs (D-18, D-19):** all 36 `src/` files target VHDL-1993 (`--std=93`, explicit sensitivity lists, fixed 32-bit `reg_en.RST_VAL`, `INIT_FILE := "NONE"`, custom `hex_val` RAM loader under `-- synthesis translate_off/on`); all three FSMs use explicit binary `std_logic_vector`/`std_logic` state constants with `when others` recovery.
- ✔ **`src/` RTL sync — `int_reset_fsm` timing (D-20):** `S_RUN` asserts Mealy `freeze='1'` immediately on `S_RUN -> S_DRAIN`, and `intr_pulse='1'` takes priority over acceptance clear for `intr_pending` so back-to-back interrupts are never lost.
- ✔ **`src/` RTL sync — FPGA synthesis & area optimizations (D-21 … D-23):** added `reg_file.SYNC_READ` (dual-copy synchronous-read RAM in `processor.vhd`) and pipeline-register `DATAPATH_RESET` (`false` in `processor.vhd`); narrowed internal `pc_unit`/`sp_unit` to 12 bits and `ccr_unit` to 3 bits; merged `dec_sel` hold/Word-1 regs to 32 FFs; folded `alu` into a shared 33-bit carry chain and unified 33-bit barrel shifter; simplified `hazard_unit.id_flush`; pruned/folded redundant registers, control bits, and muxes in `processor.vhd`.

---

## 4. VHDL CODING STANDARDS & TEMPLATES (apply to every entity)

### 4.1 Language, libraries & forbidden constructs

- **Standard:** VHDL-1993 (`ghdl --std=93`, compatible with VHDL-2008, ModelSim/Questa, Intel Quartus Prime M10K/MLAB inference).
- **Allowed libraries:** `ieee.std_logic_1164`, `ieee.numeric_std`, `work.proc_pkg` (plus `std.textio` wrapped in `-- synthesis translate_off/on`, without `std_logic_textio`, in `unified_ram.vhd`; `std.textio` and `ieee.std_logic_textio` allowed in `tb_*.vhd`).
- **VHDL-1993 constraints:** use explicit sensitivity lists on combinational processes (no VHDL-2008 `process (all)`); do not reference an earlier generic of the same `generic (...)` clause (e.g., `reg_en.RST_VAL` is fixed 32-bit, D-18); use `-- synthesis translate_off/on` around simulation-only assertions and RAM file initialization.
- **Forbidden:** `std_logic_arith`, `std_logic_unsigned`, `conv_integer`, `wait for` in synthesizable RTL, inferred latches, combinational feedback loops, asynchronous resets, unresolved X/U propagation in muxes.

### 4.2 Naming, types, clock & reset

- `lower_snake_case` for entities, architectures (`rtl`, `tb`), signals, ports, labels and filenames. `UPPER_SNAKE_CASE` for constants and generics. **No `_i` / `_o` suffixes** on ports.
- **Port types:** strictly `std_logic` (`sl`) or `std_logic_vector(N-1 downto 0)` (`slvN`). Never records, integers, `unsigned`/`signed` or booleans on entity ports.
- **Pipeline-register output prefixes:** `ifid_`, `idex_`, `e1e2_`, `e2m_`, `mwb_`.
- **Clock & clear:** single rising-edge `clk`; synchronous active-high `clr` only (`input_sync` has no `clr`). Purely combinational entities have no `clk`/`clr`.
- Notation in this file: `sl` = `std_logic`, `slvN` = `std_logic_vector(N-1 downto 0)`. **Port order in every card is the exact VHDL port order.**

### 4.3 Mandatory FSM style (`issue_fsm`, `swap_sequencer`, `int_reset_fsm`)

Two-process style with **explicit binary state constants** (`std_logic_vector` or `std_logic` for 2-state FSMs), explicit initial value, explicit sensitivity list on `p_comb`, and safe `when others` fallback (D-19):

```vhdl
architecture rtl of example_fsm is
  constant S_IDLE : std_logic_vector(1 downto 0) := "00";
  constant S_RUN  : std_logic_vector(1 downto 0) := "01";
  constant S_DONE : std_logic_vector(1 downto 0) := "10";

  signal state      : std_logic_vector(1 downto 0) := S_IDLE;
  signal next_state : std_logic_vector(1 downto 0) := S_IDLE;
begin
  p_state : process (clk)
  begin
    if rising_edge(clk) then
      if clr = '1' then
        state <= S_IDLE;
      else
        state <= next_state;
      end if;
    end if;
  end process;

  -- Explicit sensitivity list (VHDL-1993) + safe defaults at the top of p_comb!
  p_comb : process (state, start)
  begin
    next_state <= state;
    out_sig    <= '0';

    case state is
      when S_IDLE =>
        if start = '1' then
          next_state <= S_RUN;
        end if;
      when S_RUN =>
        out_sig    <= '1';
        next_state <= S_DONE;
      when S_DONE =>
        next_state <= S_IDLE;
      when others =>
        next_state <= S_IDLE;
    end case;
  end process;
end architecture;
```

- List every state constant explicitly in `case state is` and include `when others => next_state <= <reset_state>;` to recover cleanly from unused encodings.
- Defaults for `next_state` and all combinational outputs at the top of `p_comb` (zero inferred latches).

### 4.4 Synthesis hygiene (acceptance baseline for every entity)

- Zero inferred latches (`ghdl --synth --std=93` clean). Zero multi-driver signals. Zero combinational loops.
- `unified_ram` must infer **single-port synchronous read-before-write M10K block RAM**: one `rising_edge(clk)` process, `if we = '1' then ram(addr) <= wdata; end if; q_reg <= ram(addr);`, no reset on the RAM array, file initialization wrapped in `-- synthesis translate_off/on`.
- `reg_file` with `SYNC_READ => true` (used in `processor.vhd`) infers **dual-copy synchronous-read MLAB/BRAM** (`regs_a`, `regs_b`) with registered read addresses and a small 8-bit `valid_mask` cleared on `clr` (no reset on the RAM arrays).

### 4.5 Testbench architecture & timing rules (`tb_<entity>.vhd`)

- Entity `tb_<entity>` has **no ports**.
- Clock generator and termination flag:

```vhdl
constant CLK_PERIOD : time := 10 ns;
signal clk  : std_logic := '0';
signal done : boolean   := false;
-- ...
clk <= not clk after CLK_PERIOD / 2 when not done else '0';
```

- **Driving & sampling rule:** drive all stimulus on the **falling edge** (`wait until falling_edge(clk);`).
  - Combinational outputs: drive inputs, `wait for 1 ns;`, check outputs.
  - Sequential outputs: drive inputs on falling edge, `wait until rising_edge(clk); wait for 1 ns;`, check outputs.
- Error counter and clean termination (**never `severity failure`**):

```vhdl
variable errors : natural := 0;
procedure check(cond : boolean; msg : string) is
begin
  if not cond then
    report "FAIL: " & msg severity error;
    errors := errors + 1;
  end if;
end procedure;
-- At end of stimulus process:
if errors = 0 then
  report "TB_RESULT <entity> PASS" severity note;
else
  report "TB_RESULT <entity> FAIL " & integer'image(errors) severity note;
end if;
done <= true;
wait;
```

### 4.6 Per-entity report template (`reports/<entity>.md`)

```text
TASK_ID: <e.g., IF-02>
ENTITY: <entity>
STATUS: DONE | PARTIAL | NOT_STARTED
TASK_WEIGHT: <X.X>%
OVERALL_PCT_AFTER: <YY.Y>%
FILES_SAVED: src/<stage>/<entity>.vhd, tb/<stage>/tb_<entity>.vhd
FILES_SENT_IN_CHAT: yes | no
TESTS: T01 PASS, T02 PASS, ...
SYNTH: ghdl --synth --std=93 clean (0 latches, 0 warnings)
DEVIATIONS: none | <reference to §10>
REMAINING_IF_PARTIAL: none | <exact items remaining>
```

### 4.7 Local terminal & toolchain usage rules

Use the local Windows terminal for all VHDL development.

Available tools:

- GHDL
- ModelSim (vcom, vsim, vlib, vmap)

Do not use MCP for ordinary filesystem operations
or VHDL compilation.

Always:

1. Check the current working directory.
2. Verify source files exist.
3. Execute compilation commands.
4. Capture stdout and stderr.
5. Set a reasonable command timeout.
6. Never wait indefinitely for a process.
7. Report compilation errors with file names and line numbers.

---

## 5. REFERENCE (shared by all tasks)

### 5.1 Repository & file architecture

```text
6-phase-piplined-processor/
├── SPEC/
│   └── VHDL_SWARM_SPEC.md              # this normative specification
├── src/
│   ├── pkg/
│   │   └── proc_pkg.vhd                # [PKG-01] constants, opcodes, ALU codes, control-bit slices
│   ├── common/
│   │   ├── reg_en.vhd                  # [COM-01] generic W-bit enabled register, sync clr, fixed 32-bit RST_VAL
│   │   ├── mux2.vhd                    # [COM-02] generic W-bit 2:1 mux
│   │   ├── mux4.vhd                    # [COM-03] generic W-bit 4:1 mux
│   │   ├── adder_n.vhd                 # [COM-04] generic W-bit adder with cin/cout
│   │   ├── input_sync.vhd              # [COM-05] generic W-bit 2-FF synchronizer (no reset)
│   │   └── edge_detect.vhd             # [COM-06] 1-bit synchronous rising-edge pulse detector
│   ├── fetch/
│   │   ├── unified_ram.vhd             # [IF-01]  4096x32 single-port sync read-before-write M10K RAM + file init (INIT_FILE="NONE")
│   │   ├── pc_unit.vhd                 # [IF-02]  internal 12-bit PC (zext to 32-bit), +1 adder, Br/RetInt/PC_Sv muxes
│   │   ├── ram_addr_mux.vhd            # [IF-03]  12-bit RAM address arbiter (MemOp > VecSel > PC)
│   │   └── if_id_reg.vhd               # [IF-04]  IF/ID register (ifid_pc_ret[31:0], ifid_valid)
│   ├── decode/
│   │   ├── dec_sel.vhd                 # [ID-01]  merged 16-bit hi_reg + 16-bit lo_reg, DEC SEL, RD SEL
│   │   ├── decoder.vhd                 # [ID-02]  combinational 29-op + HWINT + SWAP decoder
│   │   ├── reg_file.vhd                # [ID-03]  8x32 register file (SYNC_READ generic: comb+bypass or dual-copy sync RAM)
│   │   ├── sign_zero_ext.vhd           # [ID-04]  16->32 bit sign/zero extender
│   │   ├── ctrl_flush.vhd              # [ID-05]  combinational ID/EX1 bubble-zeroing mux
│   │   └── id_ex1_reg.vhd              # [ID-06]  ID/EX1 173-bit pipeline register (DATAPATH_RESET generic)
│   ├── control/
│   │   ├── hazard_unit.vhd             # [CTL-01] load-use detector + stall/flush/enable logic
│   │   ├── issue_fsm.vhd               # [CTL-02] 2-bit binary issue FSM (S_NORMAL..S_HALT) + use_hold skid flag
│   │   ├── swap_sequencer.vhd          # [CTL-03] 1-bit binary SWAP micro-op FSM (S_UOP0, S_UOP1)
│   │   ├── int_reset_fsm.vhd           # [CTL-04] 4-bit binary reset, soft INT & safe-drain HWINT FSM (12 states, Mealy freeze)
│   │   ├── vector_gen.vhd              # [CTL-05] interrupt/reset vector address generator
│   │   └── fwd_unit.vhd                # [CTL-06] EX1 forwarding unit
│   ├── execute1/
│   │   ├── alu_ctrl.vhd                # [EX1-01] 4-bit ALU function decoder
│   │   ├── alu.vhd                     # [EX1-02] 32-bit ALU (shared 33-bit carry chain + unified 33-bit barrel shifter) + Z,N,C
│   │   ├── ex1_ex2_reg.vhd             # [EX1-03] EX1/EX2 161-bit pipeline register (DATAPATH_RESET generic)
│   │   └── ex1_stage.vhd               # [EX1-04] structural EX1 stage
│   ├── execute2/
│   │   ├── branch_unit.vhd             # [EX2-01] branch resolver + flag clear
│   │   ├── ccr_unit.vhd                # [EX2-02] internal 3-bit CCR + 3-bit Saved_CCR (zext to 4-bit)
│   │   ├── sp_unit.vhd                 # [EX2-03] internal 12-bit SP (reset 0xFFF, zext to 32-bit) + SP±1
│   │   ├── ea_adder.vhd                # [EX2-04] EA base mux, 12-bit EA adder, MemAddr 4:1 mux
│   │   ├── ex2_mem_reg.vhd             # [EX2-05] EX2/MEM 90-bit pipeline register (DATAPATH_RESET generic)
│   │   └── ex2_stage.vhd               # [EX2-06] structural EX2 stage + WData mux + valid gating
│   ├── memwb/
│   │   ├── mem_wb_reg.vhd              # [MW-01]  MEM/WB 41-bit pipeline register (DATAPATH_RESET generic)
│   │   └── wb_stage.vhd                # [MW-02]  WB mux, 32-bit OUT.PORT reg, valid-gated WB enables
│   └── top/
│       └── processor.vhd               # [TOP-01] top-level netlist with FPGA area/FF pruning & stage folding
├── tb/
│   ├── common/    tb_reg_en, tb_mux2, tb_mux4, tb_adder_n, tb_input_sync, tb_edge_detect
│   ├── fetch/     tb_unified_ram, tb_pc_unit, tb_ram_addr_mux, tb_if_id_reg
│   ├── decode/    tb_dec_sel, tb_decoder, tb_reg_file, tb_sign_zero_ext, tb_ctrl_flush, tb_id_ex1_reg
│   ├── control/   tb_hazard_unit, tb_issue_fsm, tb_swap_sequencer, tb_int_reset_fsm, tb_vector_gen, tb_fwd_unit
│   ├── execute1/  tb_alu_ctrl, tb_alu, tb_ex1_ex2_reg, tb_ex1_stage
│   ├── execute2/  tb_branch_unit, tb_ccr_unit, tb_sp_unit, tb_ea_adder, tb_ex2_mem_reg, tb_ex2_stage
│   ├── memwb/     tb_mem_wb_reg, tb_wb_stage
│   └── top/       tb_processor.vhd                         # [TOP-02] runs P01..P20 vs golden traces
├── asm/
│   ├── assemble.py                     # [SW-01] two-pass assembler (.asm -> 4096-line .mem)
│   ├── iss.py                          # [SW-02] golden ISA simulator (.mem -> .exp)
│   ├── programs/                       # [SW-03] P01_alu_basic.asm .. P20_full_stress.asm
│   ├── mem/                            # generated .mem images
│   └── exp/                            # generated golden OUT.PORT & memory expectations
├── sim/
│   ├── compile_order.txt               # [SIM-01] dependency-ordered list of all VHDL files
│   ├── run_all.sh                      # [SIM-01] GHDL compile + elaborate + run everything
│   └── run_all.do                      # [SIM-01] ModelSim/Questa batch script
└── reports/
    ├── <entity>.md                     # one completion report per task
    └── SUMMARY.md                      # [REV-02] final verification & synthesis summary
```

**Schematic-to-entity mapping**

| Schematic block (`FinitoDataflow.drawio.xml`)                  | VHDL entity                                                      | Stage dir |
| -------------------------------------------------------------- | ---------------------------------------------------------------- | --------- |
| Shared registers, muxes, adders, synchronizers                 | `reg_en`, `mux2`, `mux4`, `adder_n`, `input_sync`, `edge_detect` | common    |
| UNIFIED RAM 4096×32                                            | `unified_ram`                                                    | fetch     |
| PC[31:0], +1, Br mux, Ret/Int mux, PC Sv mux                   | `pc_unit`                                                        | fetch     |
| V mux + M mux (RAM address arbitration)                        | `ram_addr_mux`                                                   | fetch     |
| IF/ID (PC_ret + Valid)                                         | `if_id_reg`                                                      | fetch     |
| Inst Hold, Hold mux, Word-1 Reg, DEC SEL, RD SEL (merged 32 b) | `dec_sel`                                                        | decode    |
| Control Unit (29-op + SWAP + HWINT decoder)                    | `decoder`                                                        | decode    |
| Register File (8×32; comb+bypass or dual-copy sync RAM)        | `reg_file`                                                       | decode    |
| Sign / Zero Ext                                                | `sign_zero_ext`                                                  | decode    |
| Ctrl Flush mux                                                 | `ctrl_flush`                                                     | decode    |
| ID/EX1 (173 b nominal; pruned in `processor`)                  | `id_ex1_reg`                                                     | decode    |
| Hazard Unit (load-use + stall/flush/enable)                    | `hazard_unit`                                                    | control   |
| Hazard Unit internal state (Wait_Imm, Ret_Hold, HLT, Use_Hold) | `issue_fsm`                                                      | control   |
| SWAP Sequencer                                                 | `swap_sequencer`                                                 | control   |
| Int / Reset FSM (12 binary states + Mealy freeze)              | `int_reset_fsm`                                                  | control   |
| Vector Gen                                                     | `vector_gen`                                                     | control   |
| Forwarding Unit                                                | `fwd_unit`                                                       | control   |
| ALU Ctrl                                                       | `alu_ctrl`                                                       | execute1  |
| ALU (shared 33-bit carry chain + unified barrel shifter)       | `alu`                                                            | execute1  |
| EX1/EX2 (161 b nominal; pruned in `processor`)                 | `ex1_ex2_reg`                                                    | execute1  |
| FWD A/B, ALU SrcB, EX1 Res muxes + ALU/Ctrl                    | `ex1_stage`                                                      | execute1  |
| Branch Unit                                                    | `branch_unit`                                                    | execute2  |
| CCR[2:0] + Saved CCR[2:0] (zext to 4 b)                        | `ccr_unit`                                                       | execute2  |
| SP[11:0] + SP±1 (zext to 32 b)                                 | `sp_unit`                                                        | execute2  |
| EA Base mux + EA Adder + Mem Addr mux                          | `ea_adder`                                                       | execute2  |
| EX2/MEM (90 b nominal; pruned in `processor`)                  | `ex2_mem_reg`                                                    | execute2  |
| EX2 sub-blocks + WData MUX + valid gating                      | `ex2_stage`                                                      | execute2  |
| MEM/WB (41 b nominal; pruned in `processor`)                   | `mem_wb_reg`                                                     | memwb     |
| WB MUX + OUT.PORT[31:0] + valid gating                         | `wb_stage`                                                       | memwb     |
| Full processor netlist (area-pruned, stage-folded)             | `processor`                                                      | top       |

### 5.2 Instruction set architecture (Report §1 — normative support)

##### Report §1.1 — Instruction format

32-bit words. Every instruction has a Word 1; the 11 instructions that carry an immediate, offset or target (Two_Word = 1) are followed by Word 2.

| **Word 1 bits** | **[31:27]** | **[26:24]** | **[23:21]** | **[20:18]** | **[17]** | **[16]**  | **[15:0]**   |
| --------------- | ----------- | ----------- | ----------- | ----------- | -------- | --------- | ------------ |
| **Field**       | Opcode      | Rdst        | Rsrc1       | Rsrc2       | Two_Word | Int_Index | Reserved (0) |
| **Width**       | 5           | 3           | 3           | 3           | 1        | 1         | 16           |

| **Word 2 (if [17] = 1)** | **Bits** | **Use**                                                                                                                                                                                                                                  |
| ------------------------ | -------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [15:0]                   | 16       | Imm / Offset / Target ([31:16] reserved, 0). IADD: sign-extended. LDM: zero-extended. SHL/SHR: shift amount = bits [4:0]. LDD/STD: sign-extended offset, address = base + offset (low 12 bits). JZ/JN/JC/JMP/CALL: target = bits [11:0]. |

Two-word: IADD, SHL, SHR, LDM, LDD, STD, JZ, JN, JC, JMP, CALL; all others one word. \* = field copied from Rdst by the assembler (read-port operand); unused fields are 000. Reserved opcodes: 00111, 01111, 10111.

##### Report §1.2 — Opcodes and bit details

| **Opcode** | **Instruction**      | **Rdst** **[26:24]** | **Rsrc1** **[23:21]** | **Rsrc2** **[20:18]** | **2W** **[17]** | **Idx** **[16]** | **Word 2** | **Flags** | **Operation**                                      |
| ---------- | -------------------- | -------------------- | --------------------- | --------------------- | --------------- | ---------------- | ---------- | --------- | -------------------------------------------------- |
| 00000      | NOP                  | 000                  | 000                   | 000                   | 0               | 0                | -          | -         | PC ← PC+1; also the flush bubble                   |
| 00001      | HLT                  | 000                  | 000                   | 000                   | 0               | 0                | -          | -         | Stop fetching until RESET                          |
| 00010      | SETC                 | 000                  | 000                   | 000                   | 0               | 0                | -          | C         | C ← 1                                              |
| 00011      | NOT Rdst             | Rdst                 | Rdst\*                | 000                   | 0               | 0                | -          | Z N       | Rdst ← ~Rdst                                       |
| 00100      | INC Rdst             | Rdst                 | Rdst\*                | 000                   | 0               | 0                | -          | Z N C     | Rdst ← Rdst+1                                      |
| 00101      | OUT Rsrc             | 000                  | Rsrc                  | 000                   | 0               | 0                | -          | -         | OUT.PORT ← Rsrc                                    |
| 00110      | IN Rdst              | Rdst                 | 000                   | 000                   | 0               | 0                | -          | -         | Rdst ← IN.PORT                                     |
| 01000      | ADD Rdst,Rsrc1,Rsrc2 | Rdst                 | Rsrc1                 | Rsrc2                 | 0               | 0                | -          | Z N C     | Rdst ← Rsrc1+Rsrc2                                 |
| 01001      | SUB Rdst,Rsrc1,Rsrc2 | Rdst                 | Rsrc1                 | Rsrc2                 | 0               | 0                | -          | Z N C     | Rdst ← Rsrc1−Rsrc2                                 |
| 01010      | AND Rdst,Rsrc1,Rsrc2 | Rdst                 | Rsrc1                 | Rsrc2                 | 0               | 0                | -          | Z N       | Rdst ← Rsrc1 & Rsrc2                               |
| 01011      | IADD Rdst,Rsrc,Imm   | Rdst                 | Rsrc                  | 000                   | 1               | 0                | Imm        | Z N C     | Rdst ← Rsrc+SExt(Imm)                              |
| 01100      | CMP Rdst,Rsrc        | 000                  | Rdst\*                | Rsrc\*                | 0               | 0                | -          | Z N C     | Rdst−Rsrc, result dropped                          |
| 01101      | SHR Rdst,Imm         | Rdst                 | Rdst\*                | 000                   | 1               | 0                | Imm        | Z N       | Rdst ← Rdst >> Imm[4:0]                            |
| 01110      | SHL Rdst,Imm         | Rdst                 | Rdst\*                | 000                   | 1               | 0                | Imm        | Z N C     | Rdst ← Rdst << Imm[4:0]                            |
| 10000      | MOV Rdst,Rsrc        | Rdst                 | Rsrc                  | 000                   | 0               | 0                | -          | -         | Rdst ← Rsrc                                        |
| 10001      | SWAP Rdst,Rsrc       | Rdst                 | Rsrc                  | Rdst\*                | 0               | 0                | -          | -         | Exchange (2 micro-ops)                             |
| 10010      | LDM Rdst,Imm         | Rdst                 | 000                   | 000                   | 1               | 0                | Imm        | -         | Rdst ← ZExt(Imm)                                   |
| 10011      | LDD Rdst,off(Rsrc)   | Rdst                 | Rsrc                  | 000                   | 1               | 0                | Off        | -         | Rdst ← M[Rsrc+off]                                 |
| 10100      | STD Rsrc1,off(Rsrc2) | 000                  | Rsrc1                 | Rsrc2                 | 1               | 0                | Off        | -         | M[Rsrc2+off] ← Rsrc1                               |
| 10101      | PUSH Rsrc            | 000                  | Rsrc                  | 000                   | 0               | 0                | -          | -         | M[SP] ← Rsrc; SP−−                                 |
| 10110      | POP Rdst             | Rdst                 | 000                   | 000                   | 0               | 0                | -          | -         | SP++; Rdst ← M[SP]                                 |
| 11000      | JZ Imm               | 000                  | 000                   | 000                   | 1               | 0                | Target     | clr Z     | If Z: PC ← Imm                                     |
| 11001      | JN Imm               | 000                  | 000                   | 000                   | 1               | 0                | Target     | clr N     | If N: PC ← Imm                                     |
| 11010      | JC Imm               | 000                  | 000                   | 000                   | 1               | 0                | Target     | clr C     | If C: PC ← Imm                                     |
| 11011      | JMP Imm              | 000                  | 000                   | 000                   | 1               | 0                | Target     | -         | PC ← Imm                                           |
| 11100      | CALL Imm             | 000                  | 000                   | 000                   | 1               | 0                | Target     | -         | M[SP] ← PC+2; SP−−; PC ← Imm                       |
| 11101      | RET                  | 000                  | 000                   | 000                   | 0               | 0                | -          | -         | SP++; PC ← M[SP]                                   |
| 11110      | INT idx              | 000                  | 000                   | 000                   | 0               | idx              | -          | saved     | M[SP] ← PC+1; Saved CCR ← CCR; SP−−; PC ← M[idx+2] |
| 11111      | RTI                  | 000                  | 000                   | 000                   | 0               | 0                | -          | restored  | SP++; PC ← M[SP]; CCR ← Saved CCR                  |

**Jumps:** Opcode[1:0] selects the flag (00 Z, 01 N, 10 C, 11 always). **Registers:** R0–R7 (32 bit), PC (32), SP (32, reset 0x00000FFF), CCR[3:0] (Z = bit 0, N = bit 1, C = bit 2, bit 3 reserved). **Vectors:** RESET: PC ← M[0]; hardware interrupt: PC ← M[1]; INT 0 / INT 1: PC ← M[2] / M[3]. **Stack word** (CALL, INT, interrupt): PC_ret = next sequential instruction (PC+1, PC+2 for CALL), 32 bits; RET / RTI read [11:0]; PUSH/POP use the full 32 bits. Flags: INT and the hardware interrupt copy CCR into Saved CCR[3:0] (reset 0); RTI restores CCR from it. Taken JZ / JN / JC clear the tested flag.

### 5.3 Normative ISA notes (PDF §3)

- **Word 1 (32-bit):** `[31:27]` Opcode | `[26:24]` Rdst | `[23:21]` Rsrc1 | `[20:18]` Rsrc2 | `[17]` Two_Word | `[16]` Int_Index | `[15:0]` Reserved (0).
- **Word 2 (only when `[17]=1`):** `[15:0]` Imm16 / Offset16 / Target16; `[31:16]` reserved (0). IADD: sign-extended · LDM: zero-extended · SHL/SHR: shift amount = `Word2[4:0]` (zext) · LDD/STD: sign-extended offset, effective address = `(base + sext(off))[11:0]` · JZ/JN/JC/JMP/CALL: target = `Word2[11:0]`.
- **Registers:** R0–R7 (32-bit). **R0 is a general-purpose writable register (NEVER hardwired to zero).** PC (32-bit). SP (32-bit, resets to `0x00000FFF`). `CCR[3:0]` (Z = bit 0, N = bit 1, C = bit 2, bit 3 = `'0'`). `Saved_CCR[3:0]` (resets to `0000`).
- **Memory & vectors:** 4096 × 32-bit word-addressed unified RAM (`0x000–0xFFF`). Vector table: `M[0]` = Reset, `M[1]` = External HWINT, `M[2]` = INT 0, `M[3]` = INT 1.
- **Stack rules:** downward-growing, SP init `0x00000FFF`. PUSH/CALL/INT/HWINT write `M[SP[11:0]]`, then `SP <= SP - 1`. POP/RET/RTI do `SP <= SP + 1`, then read `M[(SP+1)[11:0]]`. RET/RTI load `PC <= zext(M[SP_next][11:0])`. PUSH/POP transfer the full 32 bits.
- Fields marked `*` are populated by the assembler (copy of Rdst). Conditional branches clear their tested flag **only when taken**. Reserved opcodes `00111`, `01111`, `10111` decode identically to NOP (D-12). SUB/CMP: `C='1'` on unsigned borrow (Ra < Rb). SHL with shamt = 0 sets `C='0'` (D-05).

### 5.4 Control buses & signal encodings

**Pipeline control buses (fixed bit positions)**

| Bus        | Width | Exact bit mapping                                                                                                                                                                                                                                                                              |
| ---------- | ----- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `ex1_ctrl` | 7     | `[6:3]` alu_op · `[2]` src_b_sel (0 = B_fwd, 1 = Imm32) · `[1]` in_sel (1 = IN.PORT) · `[0]` no_fwd_ex1 (1 = SWAP μOp2)                                                                                                                                                                        |
| `ex2_ctrl` | 16    | `[15]` br_en · `[14:13]` br_type · `[12]` flag_we_c · `[11]` flag_we_zn · `[10]` set_c · `[9]` clr_flg · `[8:7]` flg_sel · `[6]` ea_sel (0 = EX1_Res, 1 = B_fwd) · `[5:4]` addr_src · `[3]` sp_we · `[2]` sp_inc (1 = +1, 0 = −1) · `[1]` wdata_sel (0 = EX1_Res, 1 = PC_ret) · `[0]` save_ccr |
| `m_ctrl`   | 4     | `[3]` mem_read · `[2]` mem_write · `[1]` soft_int_en · `[0]` hw_int_en                                                                                                                                                                                                                         |
| `wb_ctrl`  | 5     | `[4]` reg_write · `[3]` mem2reg · `[2]` out_en · `[1]` ret_en · `[0]` rti_en                                                                                                                                                                                                                   |

**Field encodings**

- `alu_op[3:0]`: `0000` ADD · `0001` SUB · `0010` AND · `0011` NOT · `0100` SHL · `0101` SHR · `0110` PASS A (`ALU_PSA`) · `0111` PASS B (`ALU_PSB`) · `1000` INC (A+1).
- `fwd_a[1:0]` / `fwd_b[1:0]`: `00` ID/EX1 (`idex_a`/`idex_b`) · `01` EX1/EX2 (`e1e2_res`) · `10` EX2/MEM (`e2m_res`) · `11` WB (`wb_data`).
- `br_type[1:0]`: `00` JZ (`ccr(0)`) · `01` JN (`ccr(1)`) · `10` JC (`ccr(2)`) · `11` unconditional (JMP/CALL).
- `flg_sel[1:0]`: `00` Z (`ccr(0)`) · `01` N (`ccr(1)`) · `10` C (`ccr(2)`) · `11` none.
- `addr_src[1:0]`: `00` `sp_old[11:0]` · `01` `ea[11:0]` · `10` `sp_next[11:0]` · `11` `0x000` (normative per Report §5.1, **D-09**).
- `ccr[3:0]` / `saved_ccr[3:0]`: `[0]` Z · `[1]` N · `[2]` C · `[3]` `'0'`.
- `vec_type[1:0]`: `00` Reset (`0x000`) · `01` HWINT (`0x001`) · `10` Soft INT (`0x002 + saved_idx`) · `11` reserved (`0x000`).
- `ext_op`: `'0'` sign-extend (IADD, LDD, STD) · `'1'` zero-extend (LDM, SHL, SHR, JZ, JN, JC, JMP, CALL).

**Pipeline register widths (nominal entity ports):** IF/ID 65 (+ side regs) · ID/EX1 **173** · EX1/EX2 **161** · EX2/MEM **90** · MEM/WB **41**. In `src/top/processor.vhd` (D-23), redundant/reconstructible fields are tied constant so synthesis prunes them (`idex_a`/`idex_b` replaced by `reg_file` `SYNC_READ => true`, `idex_imm32` stored as 17 bits, `e1e2_b_fwd`/`e1e2_pc_ret`/`e2m_wdata` tied to 0, `pc_ret` pruned to 12 bits, `e1e2_imm32` pruned to 12 bits, `M_HINT` & `W_M2R` & 8 EX2 control bits pruned and reconstructed). Back-end stages (EX1, EX2, MEM, WB) never stall; hazards stall only IF and ID.

### 5.5 Clock, timing & priority contract

- Single rising-edge `clk` (10 ns simulation period; 20 ns / 50 MHz FPGA target).
- `unified_ram` is single-port synchronous **read-before-write** RAM: on rising `clk`, if `we = '1'` it writes `M[addr] <= wdata`, and always latches `q <= M[addr]` (the old word — RAM read data is never consumed on a write cycle because `MemOp` squashes IF). `q` feeds ID (instruction half of IF/ID) and WB (load data when `Mem2Reg='1'`).
- In `processor.vhd`, `reg_file` is instantiated with `SYNC_READ => true` (D-21): read addresses `dec_rsrc1`/`dec_rsrc2` register on the ID→EX1 clock edge inside `regs_a`/`regs_b`, feeding EX1 directly with no ID/EX1 `A`/`B` flip-flops.
- Back-end stages never stall; hazards stall only IF and ID.

**Global priority rules (highest → lowest)**

| Block            | Strict priority order                                                                                       |
| ---------------- | ----------------------------------------------------------------------------------------------------------- |
| `pc_unit`        | `clr` > `load_q` > `taken` > `pc_en` > hold                                                                 |
| `ram_addr_mux`   | `mem_op` > `vec_sel` > `pc_addr`                                                                            |
| `if_id_reg`      | `valid`: `clr` > `flush` > `en` > hold · `pc_ret`: `clr` > (`en` or `pc_save_en`) > hold                    |
| `ccr_unit`       | `clr` > `rti_en` > (`flag_we`, `set_c`, `clr_flg_eff`)                                                      |
| `issue_fsm`      | `clr` > `taken` > normal transitions (`ret_wb_load`/`vec_pc_load` > `is_hlt` > `is_ret`/`is_int` > `is_2w`) |
| `swap_sequencer` | `clr` > `taken` > `S_UOP1 -> S_UOP0` > (`swap_in` and `swap_adv`)                                           |
| `int_reset_fsm`  | `rst_sync` > `soft_int_en` > (`intr_pending` and `safe`)                                                    |
| `fwd_unit`       | EX1/EX2 (gated by not `no_fwd_ex1`) > EX2/MEM > WB > ID/EX1                                                 |

### 5.6 Exact multi-cycle event sequences (normative)

- 1. External Reset (rst = 1):
  - Synchronized via 2-FF input_sync -> rst_sync.
  - S_RST0: reset_clr = '1', freeze = '1', vec_sel = '1', vec_type = "00" (M[0]). Clears pipeline regs, FSMs, CCR = 0, Saved_CCR = 0, SP = 0x00000FFF, OUT.PORT = 0, intr_pending = 0. While rst_sync = '1', stays in S_RST0.
  - On first rising edge with rst_sync = '0': transitions S_RST0 -> S_RST1 and RAM latches q <= M[0].
  - S_RST1: vec_pc_load = '1', freeze = '1'. On rising edge: PC <= zext(q[11:0]) = M[0], transitions S_RST1 -> S_RUN, ifid_valid <= '0'.
  - First cycle of S_RUN: RAM addresses M[0], PC <= M[0]+1, ifid_valid <= '1'. Second cycle of S_RUN: first instruction decodes in ID.
- 2. Two-Word Instruction:
  - Word 1 in ID (eff_valid = '1', is_2w = '1', wait_imm = '0'): w1_en = '1' latches eff_inst[31:16] into Word-1 Reg, issue_fsm enters S_WAIT_IMM (wait_imm = '1'), id_flush = '1', PC_En = '1' (unless mem_op or freeze).
  - Word 2 in ID (wait_imm = '1'): If eff_valid = '0' (due to a MemOp bubble), stay in S_WAIT_IMM and keep id_flush = '1'. When eff_valid = '1' and id_stall = '0', dec_sel combines Word-1 Reg + Word2[15:0], instruction issues with ifid_pc_ret = PC_W1 + 2, and issue_fsm returns S_WAIT_IMM -> S_NORMAL. If id_stall = '1', Inst Hold captures Word 2 (use_hold <= '1') while S_WAIT_IMM holds until id_stall = '0'.
- 3. Load-Use Hazard (LDD / POP):
  - Checked against ID/EX1 (idex_valid and idex_m2r) and EX1/EX2 (e1e2_valid and e1e2_m2r) when eff_valid = '1' and not Word-1 capture cycle.
  - Producer distance 1 -> 2 stalls; distance 2 -> 1 stall; distance 3 -> 0 stalls (WB forwarding).
  - On id_stall = '1': pc_en = '0', if_id_en = '0', id_flush = '1'. If use_hold = '0' and ifid_valid = '1', hold_latch = '1' saves q in Inst Hold and sets use_hold <= '1'.
- 4. Structural RAM Hazard (MemOp in MEM):
  - mem_op = e2m_valid and (e2m_mem_read or e2m_mem_write).
  - ram_addr_mux selects e2m_mem_addr; pc_en = '0'; if_id_flush = '1' (squashes lost fetch). If id_stall = '1' simultaneously, ifid_pc_ret is preserved (since if_id_en = '0') and Inst Hold preserves the stalled ID instruction (D-06).
- 5. SWAP Rd, Rs:
  - Cycle t (S_UOP0, id_stall = '0'): μOp1 (Rd <= Rs, PASS A, rd_sel = '0') issues; swap_adv = '1' -> S_UOP1; pc_en = '0', if_id_en = '0', hold_latch = '1' (if use_hold = '0') captures SWAP word in Inst Hold, use_hold <= '1'.
  - Cycle t+1 (S_UOP1, swap_state = '1'): μOp2 (Rs <= Rd_old, PASS B, rd_sel = '1', no_fwd_ex1 = '1') issues from Inst Hold; S_UOP1 -> S_UOP0; use_hold <= '0'; fetch resumes (pc_en = '1' unless mem_op/freeze).
- 6. Branch Taken (EX2):
  - taken = e1e2_valid and e1e2_br_en and (br_type="11" or ccr(br_type)).
  - Loads PC <= zext(e1e2_imm32[11:0]); flushes IF/ID, ID/EX1, EX1/EX2; resets issue_fsm -> S_NORMAL (clearing wait_imm, ret_hold, hlt_active, use_hold) and swap_sequencer -> S_UOP0; clears tested CCR bit if clr_flg = '1'. Cost: 3 cycles.
- 7. RET / RTI:
  - ID at t: issue_fsm -> S_RET_INT_HOLD (ret_hold = '1', stops fetch, flushes IF/ID).
  - EX2 at t+2: SP <= SP + 1, MemAddr = (SP+1)[11:0].
  - MEM at t+3: MemRead = '1' reads M[SP+1].
  - WB at t+4: ret_wb_load = '1' loads PC <= q[11:0], clears S_RET_INT_HOLD -> S_NORMAL; if RTI, CCR <= Saved_CCR.
  - Return target fetched at t+5, enters ID at t+6.
- 8. INT idx (Software Interrupt):
  - ID at t: issue_fsm -> S_RET_INT_HOLD.
  - EX2 at t+2: Saved_CCR <= CCR, SP <= SP - 1, MemAddr = SP_old[11:0], WData = PC_INT + 1.
  - MEM at t+3: MemWrite = '1', SoftIntEn = '1' -> int_reset_fsm latches saved_idx <= e2m_int_idx and enters S_INT_VEC.
  - t+4 (S_INT_VEC): vec_sel = '1', vec_type = "10" (M[2+saved_idx]), freeze = '1'.
  - t+5 (S_VEC_LOAD): vec_pc_load = '1', freeze = '1' -> PC <= q[11:0], int_reset_fsm -> S_RUN, issue_fsm -> S_NORMAL.
  - Handler fetched at t+6, enters ID at t+7.
- 9. Hardware Interrupt (intr pin, Safe Drain):
  - Synchronized (input_sync) + rising-edge pulsed (edge_detect -> intr_pulse), latched in sticky intr_pending inside int_reset_fsm.
  - Accepted in S_RUN only when intr_pending = '1' and safe_for_hwint = '1' and soft_int_en = '0'. On that acceptance cycle, `int_reset_fsm` immediately asserts **Mealy `freeze = '1'`** (D-20) to halt fetch and flush IF/ID while the safe ID instruction still issues and PC remains at the exact resume address. (`intr_pulse = '1'` takes priority over the acceptance clear of `intr_pending`.)
  - S_DRAIN: drain = '1', freeze = '1'; waits until pipe_empty = '1'.
  - S_T0: hwint_pcsave = '1', freeze = '1' -> ifid_pc_ret <= PC (ifid_valid <= '0').
  - S_T1: hwint_inject = '1', freeze = '1' -> decoder injects HWINT into ID/EX1 (idex_valid <= '1', idex_pc_ret <= PC).
  - S_T2: HWINT in EX1 (freeze = '1').
  - S_T3: HWINT in EX2 (freeze = '1', Saved_CCR <= CCR, SP <= SP - 1, MemAddr = SP_old, WData = PC).
  - S_T4: HWINT in MEM (freeze = '1', MemWrite = '1' writes M[SP_old] <= PC, HwIntEn = '1').
  - S_T5: vec_sel = '1', vec_type = "01" (M[1]), freeze = '1'.
  - S_VEC_LOAD: vec_pc_load = '1', freeze = '1' -> PC <= q[11:0] = M[1], transitions to S_RUN.
  - ISR fetched on first S_RUN cycle, enters ID on second S_RUN cycle.

### 5.7 Package file `src/pkg/proc_pkg.vhd` (PKG-01) — exact `src/` contents

```vhdl
library ieee;
  use ieee.std_logic_1164.all;

package proc_pkg is
  constant DATA_W : natural := 32;
  constant ADDR_W : natural := 12;
  constant REG_AW : natural := 3;

  constant SP_INIT_VAL : std_logic_vector(31 downto 0) := x"00000FFF";

  subtype op_t is std_logic_vector(4 downto 0);
  constant OP_NOP  : op_t := "00000";
  constant OP_HLT  : op_t := "00001";
  constant OP_SETC : op_t := "00010";
  constant OP_NOT  : op_t := "00011";
  constant OP_INC  : op_t := "00100";
  constant OP_OUT  : op_t := "00101";
  constant OP_IN   : op_t := "00110";
  constant OP_ADD  : op_t := "01000";
  constant OP_SUB  : op_t := "01001";
  constant OP_AND  : op_t := "01010";
  constant OP_IADD : op_t := "01011";
  constant OP_CMP  : op_t := "01100";
  constant OP_SHR  : op_t := "01101";
  constant OP_SHL  : op_t := "01110";
  constant OP_MOV  : op_t := "10000";
  constant OP_SWAP : op_t := "10001";
  constant OP_LDM  : op_t := "10010";
  constant OP_LDD  : op_t := "10011";
  constant OP_STD  : op_t := "10100";
  constant OP_PUSH : op_t := "10101";
  constant OP_POP  : op_t := "10110";
  constant OP_JZ   : op_t := "11000";
  constant OP_JN   : op_t := "11001";
  constant OP_JC   : op_t := "11010";
  constant OP_JMP  : op_t := "11011";
  constant OP_CALL : op_t := "11100";
  constant OP_RET  : op_t := "11101";
  constant OP_INT  : op_t := "11110";
  constant OP_RTI  : op_t := "11111";

  subtype aluop_t is std_logic_vector(3 downto 0);
  constant ALU_ADD : aluop_t := "0000";
  constant ALU_SUB : aluop_t := "0001";
  constant ALU_AND : aluop_t := "0010";
  constant ALU_NOT : aluop_t := "0011";
  constant ALU_SHL : aluop_t := "0100";
  constant ALU_SHR : aluop_t := "0101";
  constant ALU_PSA : aluop_t := "0110";
  constant ALU_PSB : aluop_t := "0111";
  constant ALU_INC : aluop_t := "1000";

  -- ex1_ctrl(6:0)
  constant X1_ALUOP_H : natural := 6;
  constant X1_ALUOP_L : natural := 3;
  constant X1_SRCB    : natural := 2;
  constant X1_INSEL   : natural := 1;
  constant X1_NOFWD   : natural := 0;
  -- ex2_ctrl(15:0)
  constant X2_BREN   : natural := 15;
  constant X2_BRT_H  : natural := 14;
  constant X2_BRT_L  : natural := 13;
  constant X2_FWE_C  : natural := 12;
  constant X2_FWE_ZN : natural := 11;
  constant X2_SETC   : natural := 10;
  constant X2_CLRF   : natural := 9;
  constant X2_FSEL_H : natural := 8;
  constant X2_FSEL_L : natural := 7;
  constant X2_EASEL  : natural := 6;
  constant X2_ASRC_H : natural := 5;
  constant X2_ASRC_L : natural := 4;
  constant X2_SPWE   : natural := 3;
  constant X2_SPINC  : natural := 2;
  constant X2_WDSEL  : natural := 1;
  constant X2_SAVE   : natural := 0;

  -- m_ctrl(3:0)
  constant M_RD   : natural := 3;
  constant M_WR   : natural := 2;
  constant M_SINT : natural := 1;
  constant M_HINT : natural := 0;

  -- wb_ctrl(4:0)
  constant W_REGW : natural := 4;
  constant W_M2R  : natural := 3;
  constant W_OUT  : natural := 2;
  constant W_RET  : natural := 1;
  constant W_RTI  : natural := 0;

  -- Forwarding encodings
  constant FWD_IDEX : std_logic_vector(1 downto 0) := "00";
  constant FWD_E1E2 : std_logic_vector(1 downto 0) := "01";
  constant FWD_E2M  : std_logic_vector(1 downto 0) := "10";
  constant FWD_WB   : std_logic_vector(1 downto 0) := "11";

  -- AddrSrc encodings (Report §5.1 normative)
  constant ADDR_SP_OLD  : std_logic_vector(1 downto 0) := "00";
  constant ADDR_EA      : std_logic_vector(1 downto 0) := "01";
  constant ADDR_SP_NEXT : std_logic_vector(1 downto 0) := "10";
  constant ADDR_ZERO    : std_logic_vector(1 downto 0) := "11";

  -- Vector type encodings
  constant VEC_RST  : std_logic_vector(1 downto 0) := "00";
  constant VEC_INTR : std_logic_vector(1 downto 0) := "01";
  constant VEC_SOFT : std_logic_vector(1 downto 0) := "10";

  -- CCR bit indices
  constant CCR_Z : natural := 0;
  constant CCR_N : natural := 1;
  constant CCR_C : natural := 2;
end package;
```

### 5.8 Architecture report excerpts (Report §2–§6 — normative support)

These are verbatim extracts of `T18_Phase1_Report.docx` so agents never need the .docx. Where they conflict with this file, this file wins (§3, §10).

##### Report §2.1 — Functional blocks

| **Block**                                 | **Function / size**                                                                                                                                                                                     | **Inputs → outputs**                                                                       |
| ----------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| **Unified RAM**                           | 4096 × 32, single port, synchronous read (M10K). M[0] reset, M[1] HWINT, M[2..3] INT 0/1 vectors. Address priority: MemOp > Vec > PC.                                                                   | Addr[11:0], WData[31:0], WE → q[31:0] (one cycle later)                                    |
| **PC unit**                               | PC[31:0], +1, next-PC mux: Br (Target) / Ret (q[11:0]) / PC+1; PC_En. PC Sv mux gives PC_ret = PC+1 (PC for HWINT).                                                                                     | Target[11:0], q[11:0], Taken, LoadVecRet, PC_En → PC, PC_ret                               |
| **IF/ID, Inst Hold, Word-1 Reg, DEC SEL** | IF/ID = RAM output register + PC_ret + Valid. Inst Hold: 32-bit skid register for a stalled instruction. Word-1 Reg: 16 bits, keeps Word 1 while Word 2 is fetched. DEC SEL picks the fields to decode. | q[31:0], Hold_Latch, Use_Hold, Wait_Imm → Op, Rdst, Rsrc1, Rsrc2, 2W, Idx                  |
| **Register file**                         | R0–R7, 8 × 32, 2 read ports, 1 write port, write-through bypass. RD SEL selects Rd (Rdst; Rsrc1 for SWAP μOp2).                                                                                         | Rsrc1, Rsrc2, WrAddr[2:0], WrData[31:0], RegWrite → RD1, RD2                               |
| **Sign / Zero Ext**                       | 16 → 32 bit                                                                                                                                                                                             | Word2[15:0], ExtOp → Imm32                                                                 |
| **ALU (EX1)**                             | 32-bit: ADD, SUB, AND, NOT, SHL, SHR, PASS A, PASS B, INC (A+1). ALU Ctrl decodes ALUOp. Flags Z, N, C (C = carry / borrow / last bit shifted out). B mux: B_fwd / Imm32. Result mux: ALU / IN.PORT.    | A_fwd, B, ALUOp, InSel, IN.PORT[31:0] → EX1_Res, Z N C                                     |
| **Forwarding unit**                       | 4:1 priority, newest first; NoFwdEX1 disables forwarding for SWAP μOp2.                                                                                                                                 | Rsrc1/2, UsesRs1/2, Rd/RegWrite/Mem2Reg of EX1/EX2, EX2/MEM, MEM/WB → FwdA[1:0], FwdB[1:0] |
| **Hazard unit**                           | Load-use (2-stage), two-word, SWAP, HLT, RET/INT hold.                                                                                                                                                  | → id_stall, IF/ID_En, IF/ID_Flush, ID_Flush, Hold_Latch, Wait_Imm, SWAP_St                 |
| **Branch unit (EX2)**                     | JZ / JN / JC / JMP / CALL, static predict-not-taken.                                                                                                                                                    | BrEn, Type, CCR[3:0] → Taken                                                               |
| **CCR**                                   | 4 bits. Written in EX2 from EX1/EX2 Z N C; SETC; ClrFlg (flag chosen by FlgSel) on taken conditional jump; RTI restore from Saved CCR[3:0] (4-bit register, reset 0, loaded by SaveCCR on INT / HWINT). | FlagWe, SetC, ClrFlg, FlgSel, RTIEn, SaveCCR → CCR[3:0], Saved CCR                         |
| **SP**                                    | 32-bit, reset 0x00000FFF, ±1 adder (12 low bits used as address).                                                                                                                                       | SP*We, SP*±1 → SP_old, SP±1                                                                |
| **EA adder + Mem Addr mux**               | 12-bit base + offset. MemAddr = SP_old / EA / SP±1.                                                                                                                                                     | EX1_Res or B_fwd, Imm32[11:0], EASel, AddrSrc → MemAddr[11:0]                              |
| **WData MUX**                             | WDataSel: 0 EX1_Res (STD, PUSH), 1 PC_ret (CALL, INT, HWINT).                                                                                                                                           | → WData[31:0]                                                                              |
| **WB MUX, OUT.PORT**                      | Mem2Reg: 0 = EX2_Res, 1 = RAM q. OUT.PORT is a 32-bit register loaded when OutEn.                                                                                                                       | EX2_Res, q → WB_Data[31:0], OUT.PORT[31:0]                                                 |
| **Control unit, Int/Reset FSM**           | 29-instruction decoder with SWAP μOp1/2 and HWINT injection; reset / interrupt sequencer with Vector Gen (section 5).                                                                                   | Opcode, flags, events → control word, vector select                                        |

##### Report §2.2 — Dataflow interconnections

| **Connection**                                                          | **Width (bits)** |
| ----------------------------------------------------------------------- | ---------------- |
| PC[11:0] / Vec → RAM Addr (through Vec mux and MemOp mux)               | 12               |
| RAM q → IF/ID, Inst Hold, Word-1 Reg (q[31:16])                         | 32 / 32 / 16     |
| DEC SEL → decoder (Op, 2W, Idx) and register file (Rsrc1, Rsrc2, Rdst)  | 5+1+1 / 3+3+3    |
| RD1, RD2 → ID/EX1 (A, B)                                                | 32 each          |
| Word2[15:0] → Sign/Zero Ext → Imm32 → ID/EX1                            | 16 → 32          |
| PC+1 or PC → PC_ret → IF/ID → ID/EX1 → EX1/EX2                          | 32               |
| ID/EX1 A, B + three forward buses → FWD A / FWD B → A_fwd, B_fwd        | 4 × 32 each      |
| B_fwd / Imm32 → ALU SrcB mux → ALU                                      | 32               |
| ALU / IN.PORT → EX1 Res mux → EX1/EX2                                   | 32               |
| ALU Z, N, C → EX1/EX2 → CCR                                             | 3                |
| EX1_Res / B_fwd → EA Base mux → EA adder (+ Imm32[11:0]) → Mem Addr mux | 32 → 12          |
| SP[31:0] ↔ SP ±1; SP_old, SP±1[11:0] → Mem Addr mux                     | 32 / 12          |
| EX1_Res / PC_ret → WData MUX → EX2/MEM                                  | 32               |
| CCR[3:0] → Branch unit, Saved CCR                                       | 4                |
| Imm32[11:0] (Target) → Br mux → PC; Taken → flush logic                 | 12 / 1           |
| EX2/MEM MemAddr, WData, MemRead / MemWrite → RAM                        | 12 / 32 / 1+1    |
| RAM q → WB MUX → WB_Data → register file, OUT.PORT, forwarding          | 32               |
| RAM q[11:0] → PC (RET, RTI, reset, interrupt vectors)                   | 12               |
| Saved CCR[3:0] → CCR (RTI)                                              | 4                |
| EX1_Res, EX2_Res, WB_Data → forwarding muxes                            | 3 × 32           |
| Control buses: EX1 / EX2 / M / WB control words along the pipeline      | 7 / 16 / 4 / 5   |

#### Report §3 — Pipeline Stage Design

| **Stage**                  | **Operations**                                                                                                                                                                                                                                         |
| -------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **IF – Fetch**             | PC addresses the RAM (when MemOp = 0 and no vector read). PC_ret ← PC+1 (PC for HWINT). Next PC = Target (Taken) / q[11:0] (RET, RTI, vector) / PC+1. Fetch is squashed on MemOp, Ret/Int hold, HLT and drain. RAM output appears in IF/ID next cycle. |
| **ID – Decode**            | DEC SEL chooses q or Inst Hold / Word-1 Reg; decode; register read with WB bypass; Imm32 extension; RD SEL; load-use, SWAP, HLT, RET/INT checks. Word 1 of a two-word instruction waits (Wait_Imm) until Word 2 arrives.                               |
| **EX1 – ALU**              | FWD A / FWD B, ALU operation, IN.PORT select, Z N C generation.                                                                                                                                                                                        |
| **EX2 – Branch / address** | Taken = BrEn & (Type = 11 or CCR[Type]); CCR update (FlagWe, SetC, ClrFlg, RTI); SaveCCR; EA = base + offset; SP update and SP±1; Mem Addr select; WData select.                                                                                       |
| **MEM – Memory**           | RAM read / write with MemAddr and WData (priority over fetch). SoftIntEn / HwIntEn → Int FSM (vector select).                                                                                                                                          |
| **WB – Write-back**        | WB MUX (Mem2Reg) → register file; OUT.PORT on OutEn; RET / RTI: PC ← q[11:0]; RTI: CCR ← Saved CCR. Load data comes straight from RAM q (synchronous read).                                                                                            |

#### Report §4 — Pipeline Registers

| **Register (bits)** | **Contents**                                                                                                                                                                | **Written from**            | **Used by**                                                      |
| ------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------- | ---------------------------------------------------------------- |
| **IF/ID (65)**      | Inst q 32 (RAM output register), PC_ret 32, Valid 1. Side registers: Inst Hold 32, Word-1 Reg 16, Wait_Imm 1.                                                               | RAM, PC unit                | Decoder, register file, Word-1 Reg                               |
| **ID/EX1 (173)**    | A 32, B 32, Imm32 32, PC_ret 32, Rsrc1 3, Rsrc2 3, Rd 3, UsesRs1/2 2, Int_Idx 1, Valid 1; EX1 ctrl 7 (ALUOp 4, SrcB 1, InSel 1, NoFwd 1), EX2 ctrl 16, M ctrl 4, WB ctrl 5. | Register file, Ext, decoder | FWD A/B, ALU, hazard / forwarding units                          |
| **EX1/EX2 (161)**   | EX1_Res 32, B_fwd 32, Imm32 32, PC_ret 32, Z N C 3, Rd 3, Int_Idx 1, Valid 1; EX2 ctrl 16, M ctrl 4, WB ctrl 5.                                                             | ALU, forwarding             | Branch unit, CCR, Saved CCR, EA adder, SP, WData MUX, forwarding |
| **EX2/MEM (90)**    | EX2_Res 32, MemAddr 12, WData 32, Rd 3, Int_Idx 1, Valid 1; M ctrl 4, WB ctrl 5.                                                                                            | EX2 units                   | RAM, forwarding, Int FSM                                         |
| **MEM/WB (41)**     | EX2_Res 32, Rd 3, Valid 1; WB ctrl 5. Load data is not registered: RAM q is used directly.                                                                                  | EX2/MEM                     | WB MUX, register file, OUT.PORT, forwarding                      |

Total pipeline state: 530 bits plus 49 bits of side registers. EX2 ctrl (16): BrEn, Type 2, FlagWe 2, SetC, ClrFlg, FlgSel 2, EASel, AddrSrc 2, SP*We, SP*±1, WDataSel, SaveCCR. M ctrl (4): MemRead, MemWrite, SoftIntEn, HwIntEn. WB ctrl (5): RegWrite, Mem2Reg, OutEn, RetEn, RTIEn. The control word is generated once in ID and each stage consumes its own group.

#### Report §5 — Control Unit

The control unit has a combinational decoder (29 instructions, SWAP μOp1/2, HWINT injection), an ALU Ctrl, a hazard unit, a forwarding unit, a SWAP Sequencer, flush / hold logic, and an Int / Reset FSM with Vector Gen (Figure 2).

##### Report §5.1 — Control signals

| **Stage** | **Signals**                                                                                                                                                                                                                                                                                                 |
| --------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **ID**    | ExtOp (1): 0 sign, 1 zero. UsesRs1, UsesRs2 (2): operand used (gate forwarding and hazard compares). Decode flags 2W, Swap, Ret, Int, Hlt (to FSM).                                                                                                                                                         |
| **EX1**   | ALUOp[3:0] (ALU Ctrl → ALU_Func): 0000 ADD, 0001 SUB, 0010 AND, 0011 NOT, 0100 SHL, 0101 SHR, 0110 PASS A, 0111 PASS B, 1000 INC (A+1). SrcBSel: 0 B_fwd, 1 Imm32. InSel: result = IN.PORT. NoFwdEX1: SWAP μOp2. FwdA / FwdB[1:0]: 00 ID/EX1, 01 EX1/EX2, 10 EX2/MEM, 11 WB_Data.                           |
| **EX2**   | BrEn; Type[1:0]: 00 Z, 01 N, 10 C, 11 always; ClrFlg with FlgSel[1:0] (flag cleared: 00 Z, 01 N, 10 C); FlagWe[1:0] = {C, ZN}; SetC; EASel: 0 EX1*Res (LDD), 1 B_fwd (STD); AddrSrc[1:0]: 00 SP_old, 01 EA, 10 SP±1; SP_We; SP*±1: 0 = −1, 1 = +1; WDataSel: 0 EX1_Res, 1 PC_ret; SaveCCR: Saved CCR ← CCR. |
| **MEM**   | MemRead, MemWrite (MemOp), SoftIntEn, HwIntEn.                                                                                                                                                                                                                                                              |
| **WB**    | RegWrite, Mem2Reg, OutEn, RetEn, RTIEn (PC loads when RetEn or RTIEn; RTIEn also selects Saved CCR into CCR).                                                                                                                                                                                               |
| **Flow**  | Taken, IF/ID_En, IF/ID_Flush, ID_Flush, Hold_Latch, Use_Hold, PC_En, W1_En, Wait_Imm, SWAP_St, Swap_Adv, Reset_Clr, VecSel, VecType, Saved_Idx, VecPC_Load, LoadVecRet, Pipe_Empty, Drain, Freeze, HWINT_Inject, HWINT_PCSave.                                                                              |

##### Report §5.2 — Decoder truth table

| **Instr** | **Rs1** | **Rs2** | **ALUOp** | **SrcB** | **InSel** | **Ext** | **RegW** | **M2R** | **MemR** | **MemW** | **ZN** | **C** | **SetC** | **Br** | **Type** | **Clr** | **Addr** | **EA** | **SPWe** | **SP±** | **WData** | **Out** | **Ret** | **RTI** |
| --------- | ------- | ------- | --------- | -------- | --------- | ------- | -------- | ------- | -------- | -------- | ------ | ----- | -------- | ------ | -------- | ------- | -------- | ------ | -------- | ------- | --------- | ------- | ------- | ------- |
| **NOP**   | 0       | 0       | -         | -        | 0         | -       | 0        | 0       | 0        | 0        | 0      | 0     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **HLT**   | 0       | 0       | -         | -        | 0         | -       | 0        | 0       | 0        | 0        | 0      | 0     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **SETC**  | 0       | 0       | -         | -        | 0         | -       | 0        | 0       | 0        | 0        | 0      | 0     | 1        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **NOT**   | 1       | 0       | NOT       | -        | 0         | -       | 1        | 0       | 0        | 0        | 1      | 0     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **INC**   | 1       | 0       | INC       | -        | 0         | -       | 1        | 0       | 0        | 0        | 1      | 1     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **OUT**   | 1       | 0       | PA        | -        | 0         | -       | 0        | 0       | 0        | 0        | 0      | 0     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 1       | 0       | 0       |
| **IN**    | 0       | 0       | -         | -        | 1         | -       | 1        | 0       | 0        | 0        | 0      | 0     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **ADD**   | 1       | 1       | ADD       | B        | 0         | -       | 1        | 0       | 0        | 0        | 1      | 1     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **SUB**   | 1       | 1       | SUB       | B        | 0         | -       | 1        | 0       | 0        | 0        | 1      | 1     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **AND**   | 1       | 1       | AND       | B        | 0         | -       | 1        | 0       | 0        | 0        | 1      | 0     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **IADD**  | 1       | 0       | ADD       | Imm      | 0         | S       | 1        | 0       | 0        | 0        | 1      | 1     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **CMP**   | 1       | 1       | SUB       | B        | 0         | -       | 0        | 0       | 0        | 0        | 1      | 1     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **SHR**   | 1       | 0       | SHR       | Imm      | 0         | Z       | 1        | 0       | 0        | 0        | 1      | 0     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **SHL**   | 1       | 0       | SHL       | Imm      | 0         | Z       | 1        | 0       | 0        | 0        | 1      | 1     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **MOV**   | 1       | 0       | PA        | -        | 0         | -       | 1        | 0       | 0        | 0        | 0      | 0     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **SWAP**  | 1       | 1       | PA/PB     | B        | 0         | -       | 1        | 0       | 0        | 0        | 0      | 0     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **LDM**   | 0       | 0       | PB        | Imm      | 0         | Z       | 1        | 0       | 0        | 0        | 0      | 0     | 0        | 0      | -        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **LDD**   | 1       | 0       | PA        | -        | 0         | S       | 1        | 1       | 1        | 0        | 0      | 0     | 0        | 0      | -        | 0       | EA       | 0      | 0        | -       | -         | 0       | 0       | 0       |
| **STD**   | 1       | 1       | PA        | -        | 0         | S       | 0        | 0       | 0        | 1        | 0      | 0     | 0        | 0      | -        | 0       | EA       | 1      | 0        | -       | EX1       | 0       | 0       | 0       |
| **PUSH**  | 1       | 0       | PA        | -        | 0         | -       | 0        | 0       | 0        | 1        | 0      | 0     | 0        | 0      | -        | 0       | SP       | -      | 1        | −       | EX1       | 0       | 0       | 0       |
| **POP**   | 0       | 0       | -         | -        | 0         | -       | 1        | 1       | 1        | 0        | 0      | 0     | 0        | 0      | -        | 0       | SP±      | -      | 1        | +       | -         | 0       | 0       | 0       |
| **JZ**    | 0       | 0       | -         | -        | 0         | -       | 0        | 0       | 0        | 0        | 0      | 0     | 0        | 1      | Z        | 1       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **JN**    | 0       | 0       | -         | -        | 0         | -       | 0        | 0       | 0        | 0        | 0      | 0     | 0        | 1      | N        | 1       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **JC**    | 0       | 0       | -         | -        | 0         | -       | 0        | 0       | 0        | 0        | 0      | 0     | 0        | 1      | C        | 1       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **JMP**   | 0       | 0       | -         | -        | 0         | -       | 0        | 0       | 0        | 0        | 0      | 0     | 0        | 1      | 1        | 0       | -        | -      | 0        | -       | -         | 0       | 0       | 0       |
| **CALL**  | 0       | 0       | -         | -        | 0         | -       | 0        | 0       | 0        | 1        | 0      | 0     | 0        | 1      | 1        | 0       | SP       | -      | 1        | −       | PCr       | 0       | 0       | 0       |
| **RET**   | 0       | 0       | -         | -        | 0         | -       | 0        | 0       | 1        | 0        | 0      | 0     | 0        | 0      | -        | 0       | SP±      | -      | 1        | +       | -         | 0       | 1       | 0       |
| **INT**   | 0       | 0       | -         | -        | 0         | -       | 0        | 0       | 0        | 1        | 0      | 0     | 0        | 0      | -        | 0       | SP       | -      | 1        | −       | PCr       | 0       | 0       | 0       |
| **RTI**   | 0       | 0       | -         | -        | 0         | -       | 0        | 0       | 1        | 0        | 0      | 0     | 0        | 0      | -        | 0       | SP±      | -      | 1        | +       | -         | 0       | 0       | 1       |

Notes: Rs1/Rs2 = UsesRs1/UsesRs2. ALUOp PA / PB = PASS A / PASS B. SrcB: B = B_fwd, Imm = Imm32; INC = A+1 in ALU Ctrl. RegW = RegWrite, Ret = RetEn, RTI = RTIEn. Ext: S sign, Z zero. ZN, C = flag write enables. Type: Z, N, C, 1 = always. Clr = ClrFlg (FlgSel = Type). Addr: SP = SP_old, EA = effective address, SP± = SP±1. EA column = EASel (LDD: EX1_Res, STD: B_fwd). SP± column: − = decrement, + = increment. INT also sets SoftIntEn and SaveCCR; SWAP issues μOp1 (Rdst ← RD1, PASS A) then μOp2 (Rsrc1 ← RD2, PASS B, NoFwdEX1). Hold / FSM flags: HLT, RET, RTI, INT, SWAP and two-word instructions also drive the ID-stage hold logic (section 5.3).

##### Report §5.3 — Fetch control, flush and interrupt / reset sequencing

| **Event**                  | **Action**                                                                                                                                                                                                                                                                                                                                 |
| -------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Two-word, Word 1 in ID** | Word-1 Reg ← q[31:16]; Wait_Imm = 1; ID_Flush (nothing issues). Word 2 is fetched next; the instruction issues from Word-1 Reg fields with Imm = q[15:0].                                                                                                                                                                                  |
| **Load-use (id_stall)**    | PC_En = 0, IF/ID_En = 0; Hold_Latch saves the instruction in Inst Hold (Use_Hold = 1); Ctrl Flush puts a NOP in ID/EX1.                                                                                                                                                                                                                    |
| **MemOp in MEM**           | RAM address = MemAddr; IF/ID_Flush (fetch lost), PC held, so the same instruction is fetched the next cycle.                                                                                                                                                                                                                               |
| **Taken in EX2**           | Br mux loads Target; flush IF/ID, ID/EX1, EX1/EX2; clear Wait_Imm, SWAP_St, Ret_Hold; overrides freeze / hold; ClrFlg for JZ / JN / JC.                                                                                                                                                                                                    |
| **SWAP**                   | μOp1 issues, fetch held one cycle (SWAP_St), μOp2 injected in the bubble.                                                                                                                                                                                                                                                                  |
| **RET / RTI / INT in ID**  | Ret_Hold stops fetch. RET / RTI: at WB, LoadVecRet loads PC ← q[11:0]; RTIEn: CCR ← Saved CCR. INT: pushes PC_ret, SaveCCR: Saved CCR ← CCR; at MEM SoftIntEn → VecSel (M[idx+2]); VecPC_Load: PC ← q[11:0].                                                                                                                               |
| **HLT**                    | RUN → HALT on Hlt; fetch stopped until RESET.                                                                                                                                                                                                                                                                                              |
| **Reset**                  | RST0: Reset_Clr (SP = 0xFFF, CCR = Saved CCR = 0, pipeline registers, FSM flags and HLT cleared). RST1: VecSel = 0 reads M[0]; PC ← q[11:0]; then RUN.                                                                                                                                                                                     |
| **Hardware interrupt**     | RUN → DRAIN (Safe Drain): accepted only with no 2W, SWAP, RET / INT or HLT in progress; fetch stops and the pipeline empties (Pipe_Empty). T0 (PCSave): PC saved as PC_ret. T1 (Inject): HWINT injected in ID (acts as INT: pushes PC, SaveCCR). EX1, EX2 (SP−−), MEM (write, VecSel = 1). T5: PC ← M[1], back to RUN. Fetch frozen T0–T5. |

#### Report §6 — Pipeline Hazards and Solutions

##### Report §6.1 — Structural hazards

- **Single RAM port (fetch vs. MEM):** the MEM stage has priority (MemOp). The fetch of that cycle is squashed and PC is held, so no instruction is lost: one fetch bubble per LDD, STD, PUSH, POP, CALL, RET, INT, RTI.

- **Register file (1 write port):** SWAP is split into two micro-ops; the write-through bypass removes the WB-write / ID-read conflict.

- **ALU and EA adder** are used in different stages (EX1, EX2); SP and CCR change only in EX2.

##### Report §6.2 — Data hazards – forwarding

FWD A / FWD B select the operand in EX1, newest producer first. A hit needs UsesRs & RegWrite & (Rd == Rsrc).

| **Fwd** | **Source**                                   | **Case**                                   |
| ------- | -------------------------------------------- | ------------------------------------------ |
| 00      | ID/EX1 register value                        | No hazard                                  |
| 01      | EX1_Res from EX1/EX2                         | Producer 1 instruction ahead; ~Mem2Reg     |
| 10      | EX2_Res from EX2/MEM                         | Producer 2 ahead; ~Mem2Reg                 |
| 11      | WB_Data (after WB MUX, includes load data q) | Producer 3 ahead; loads allowed            |
| –       | Register file write-through                  | Producer 4 ahead (WB while consumer in ID) |

Forwarded operands include store, PUSH, OUT and shift operands. NoFwdEX1 disables forwarding for SWAP μOp2 (its operand was captured in decode). Flags need no forwarding: CCR is written at the end of EX2 and read by the next jump in EX2. WAR and WAW cannot occur (in-order, writes in WB).

##### Report §6.3 — Data hazards – load-use

A load (LDD, POP) returns data on RAM q in WB, so it can be forwarded only from WB. The hazard unit compares Rd / Mem2Reg of ID/EX1 and EX1/EX2 with the Rsrc fields of the instruction in ID; on a match it stalls (id_stall, section 5.3). Consumer right after the load: 2 stalls; one instruction between: 1 stall; two between: none.

##### Report §6.4 — Control hazards – static branch prediction

- **Prediction:** JZ / JN / JC are predicted not taken: fetch continues sequentially. JMP and CALL are always taken. All jumps resolve in EX2 (Taken = BrEn & (Type = 11 or CCR[Type])).

- **Recovery:** on Taken, PC ← Target and the three younger instructions (IF/ID, ID/EX1, EX1/EX2) are flushed, their CCR / SP / memory effects are suppressed, and Wait_Imm, SWAP_St and Ret_Hold are cleared. Taken costs 3 cycles; a not-taken jump costs none.

- **Branch and interrupt:** the hardware interrupt is accepted only after Safe Drain, so every earlier jump has already resolved and the saved PC is the next instruction to execute; RTI resumes exactly there. An interrupt never splits a two-word instruction. INT, RET, RTI and HLT stop fetch at decode, and a wrong-path one is flushed by Taken before it takes effect.

### 5.9 Software toolchain file formats & test-program rules (normative — D-14)

These formats are the contract between `asm/assemble.py` (SW-01), `asm/iss.py` (SW-02), the 20 programs (SW-03), `tb_processor` (TOP-02) and `sim/run_all.sh` (SIM-01). Nobody may invent a different format; change requests go to §10 first.

#### 5.9.1 `.asm` source syntax

- One statement per line. Comments start with `#` or `;` and run to end of line. A label is `NAME:` (letters, digits, `_`; must not start with a digit) and may share a line with an instruction. Mnemonics, registers (`R0`..`R7`) and directives are case-insensitive; labels are case-sensitive.
- Numbers: decimal (`12`, `-4`) or hex (`0x1F`).
- Directives: `.ORG <addr>` sets the location counter (word address 0..4095; default 0). `.WORD <number|label>` emits one 32-bit word at the location counter (labels resolve to their word address, zero-extended).
- **Operand grammar (exact):**

| Form               | Mnemonics                                                 |
| ------------------ | --------------------------------------------------------- |
| _(no operand)_     | `NOP`, `HLT`, `SETC`, `RET`, `RTI`                        |
| `Rd`               | `NOT`, `INC`, `IN`, `POP`                                 |
| `Rs`               | `OUT`, `PUSH`                                             |
| `Rd, Rs1, Rs2`     | `ADD`, `SUB`, `AND`                                       |
| `Rd, Rs, imm`      | `IADD`                                                    |
| `Rd, Rs`           | `CMP` (Rd → Rsrc1 field, Rs → Rsrc2 field), `MOV`, `SWAP` |
| `Rd, imm`          | `SHL`, `SHR`, `LDM`                                       |
| `Rd, off(Rs)`      | `LDD`                                                     |
| `Rs1, off(Rs2)`    | `STD`                                                     |
| `label` or `imm`   | `JZ`, `JN`, `JC`, `JMP`, `CALL`                           |
| `idx` (`0` or `1`) | `INT`                                                     |

- **Encoding:** field placement, `*` copy-fields and `Two_Word` / `Int_Index` bits exactly as §5.2. Word 2 = `{16'b0, imm16}`.
- **Range checks (error → exit code 1):** `IADD`/`LDD`/`STD` offsets −32768..32767 (stored as 16-bit two's complement); `LDM` 0..65535; `SHL`/`SHR` 0..31; jump/`CALL` targets 0..4095; `INT` idx 0 or 1; location counter ≤ 4095; two statements may not write the same word; undefined or duplicate label.
- **Scenario directives** (ignored by the assembler, read by the ISS — they are ordinary comments that start with `#@`):
  - `#@IN_PORT <hex32>` — constant value driven on `in_port` for the whole run (default `00000000`).
  - `#@INTR <cycle> <retired_n>` — one per hardware interrupt. `<cycle>` = clock cycle (counted from the first rising edge after the initial reset is released) at which `tb_processor` raises `intr` for one cycle. `<retired_n>` = number of instructions the ISS retires before it takes that interrupt (`-1` = "after HLT": the ISS ignores it).
  - `#@RST <cycle>` — `tb_processor` pulses `rst` for 5 cycles at that cycle (used only after HLT, P18). The ISS then models a reset (see §5.9.4) and runs the program a second time.

#### 5.9.2 `.mem` image

Exactly **4096 lines**, line _i_ (0-based) = word at address _i_, written as **8 uppercase hex digits**, no prefix, no blank lines. Unused words are `00000000`. This is what `unified_ram` reads through `INIT_FILE`.

#### 5.9.3 `.exp` golden file

Line-oriented text so `tb_processor` can parse it with `std.textio` (`read` for words, `hread` for hex). Lines starting with `#` are comments. Order is fixed:

```text
# P14_io_in_out  (generated by asm/iss.py - do not edit)
NAME P14_io_in_out
IN_PORT 0000002A
INTR 120 35
RST 1500
OUT 0 0000002A
OUT 1 00000054
RESET
OUT 0 0000002A
FINAL_SP 00000FFF
FINAL_CCR 0
END
```

- `NAME`, `IN_PORT` (optional), `INTR` (0..n lines), `RST` (0..1 line) are header lines copied from the `#@` directives (`INTR`/`RST` keep their cycle numbers; `retired_n` is kept for reference only).
- `OUT <k> <hex32>`: _k_ = 0-based index within the current run; value = what the program wrote to OUT.PORT. One line per executed `OUT` instruction, in order, **even if the value repeats**.
- `RESET` appears only if a `RST` header exists; it separates run 1 from run 2 (`k` restarts at 0).
- `FINAL_SP`, `FINAL_CCR` (one hex digit, bit 3 always 0) describe the end of the **last** run. `END` terminates the file.
- Registers and memory are **never** compared by the RTL testbench (the top level only exposes `out_port`, `dbg_pc`, `dbg_sp`, `dbg_ccr`, `dbg_halted`, `dbg_out_en`). Whatever must be checked is printed with `OUT` (rule S-2).

#### 5.9.4 `asm/iss.py` command line & model

`python3 asm/iss.py <in.mem> <out.exp> [--asm <prog.asm>]` — `--asm` is used only to read the `#@` directives (§5.9.1). Exit code 1 if the program does not reach `HLT` within **100 000 retired instructions**. Model = pure instruction-level ISA semantics of §5.2/§5.3 with:

- **Reset / `RST`:** R0–R7 = 0, SP = `0x00000FFF`, CCR = Saved_CCR = 0, OUT.PORT = 0, PC = `M[0][11:0]`; **memory is preserved** (RAM has no reset).
- **HWINT** after `retired_n` instructions: push `PC` (address of the next instruction to execute), `Saved_CCR ← CCR`, `SP ← SP−1`, `PC ← M[1][11:0]`; RTI restores. An `INTR` entry with `retired_n = −1` is dropped.
- **HLT:** stops the run (or, when a `RST` header exists, performs the reset above and starts run 2).

#### 5.9.5 Test-program authoring rules (apply to P01..P20)

- **S-1 Layout:** `.ORG 0` vector table `.WORD start`, `.WORD isr_hw`, `.WORD isr_int0`, `.WORD isr_int1` (unused vectors point to a `HLT` stub). Code starts at `0x010`; scratch data from `0x100`; mailbox word for interrupt tests at `0x0F0`. Stack is the default SP = `0x00000FFF`.
- **S-2 Observability:** the program must `OUT` every value that has to be verified (registers, memory words loaded back with `LDD`) and then execute `HLT`.
- **S-3 Length:** every program halts in **< 3 000 cycles** (watchdog is 10 000).
- **S-4 Self-contained:** no dependence on uninitialised registers or RAM beyond what `.WORD` / `LDM` set.
- **S-5 Timing-insensitive interrupts (P16, P17, P18, P20):** the ISS cannot know the exact pipeline cycle at which the RTL accepts `intr`, so the result must not depend on it. The ISR touches only the mailbox word `M[0x0F0]` (increment), saves/restores every register it uses with `PUSH`/`POP`, performs no `OUT`, and ends with `RTI`. Main code reads the mailbox and `OUT`s it only **after** a delay loop that is ≥ 50 cycles longer than the worst-case acceptance latency.
- **S-6 Directive consistency:** `#@INTR <cycle> <retired_n>` is chosen so that `<cycle>` falls inside the code region the test targets (mid-2W, mid-SWAP, mid-CALL/RET, mid-INT/RTI for P17); the ISS result must be identical for any `retired_n` inside the safe window.

### 5.10 Top-level wiring map — `processor.vhd` (normative — TOP-01, updated per D-21/D-23)

Every instance below is **one** instantiation in `src/top/processor.vhd`; the label is mandatory. `open` = unconnected output. Bit selects use the package constants of §5.7. Area/FF-pruning glue (`ZERO32`, `SYNC_READ => true`, `DATAPATH_RESET => false`, EA/WData folding, and control-bit reconstruction) matches `src/top/processor.vhd` verbatim.

**Group A — pins, reset, interrupts**

```text
u_rst_sync : input_sync    generic W=>1  | clk=>clk, d_async(0)=>rst,  q_sync(0)=>rst_sync
u_intr_sync: input_sync    generic W=>1  | clk=>clk, d_async(0)=>intr, q_sync(0)=>intr_sync
u_intr_edge: edge_detect                 | clk=>clk, clr=>reset_clr, sig_in=>intr_sync, pulse=>intr_pulse
u_irfsm    : int_reset_fsm               | clk=>clk, rst_sync, intr_pulse, soft_int_en=>soft_int_eff, hw_int_en=>'0',
                                           int_idx=>e2m_int_idx, safe_for_hwint, pipe_empty
                                           -> reset_clr, drain, freeze, vec_sel, vec_type, saved_idx, vec_pc_load, hwint_pcsave, hwint_inject
u_vec      : vector_gen                  | vec_type, saved_idx -> vec_addr
```

**Group B — fetch**

```text
u_ram  : unified_ram   generic INIT_FILE=>INIT_FILE | clk, addr=>ram_addr, wdata=>e2m_res, we=>mem_wr_eff -> q=>ram_q
u_amux : ram_addr_mux  | pc_addr=>pc(11 downto 0), vec_addr, mem_addr=>e2m_mem_addr, vec_sel, mem_op -> ram_addr
u_pc   : pc_unit       | clk, clr=>reset_clr, pc_en, taken, br_target, load_q, q_addr=>ram_q(11 downto 0), hwint_pcsave -> pc, pc_ret
u_ifid : if_id_reg     | clk, clr=>reset_clr, flush=>if_id_flush, en=>if_id_en, pc_save_en=>hwint_pcsave, pc_ret_in=>pc_ret, valid_in=>'1'
                         -> ifid_pc_ret, ifid_valid
```

**Group C — decode**

```text
id_valid_post    <= id_valid_eff and (not id_flush);
is_ldd_id        <= cf_m_ctrl(M_RD) and (not cf_ex2_ctrl(X2_SPWE));
idex_imm32_in    <= x"000" & "000" & id_imm32(16) & id_imm32(15 downto 0);
idex_ex1_ctrl_in <= (ALU_ADD & "100") when is_ldd_id = '1' else cf_ex1_ctrl;
idex_ex2_ctrl_in <= cf_ex2_ctrl(15 downto 10) & "000000" & cf_ex2_ctrl(X2_SPWE) & "00" & cf_ex2_ctrl(X2_SAVE);
idex_m_ctrl_in   <= cf_m_ctrl(3 downto 1) & '0';
idex_wb_ctrl_in  <= cf_wb_ctrl(W_REGW) & '0' & cf_wb_ctrl(W_OUT downto W_RTI);

u_decsel: dec_sel      | clk, clr=>reset_clr, ram_q, hold_latch, use_hold, w1_en, wait_imm, swap_state
                         -> opcode=>dec_opcode, rdst=>open, rsrc1=>dec_rsrc1, rsrc2=>dec_rsrc2, two_word=>open,
                            int_idx=>dec_int_idx, imm16=>dec_imm16, rd_out=>dec_rd
u_dec   : decoder      | opcode=>dec_opcode, swap_state, hwint_inject
                         -> ex1_ctrl=>d_ex1_ctrl, ex2_ctrl=>d_ex2_ctrl, m_ctrl=>d_m_ctrl, wb_ctrl=>d_wb_ctrl, ext_op=>d_ext_op,
                            uses_rs1=>d_uses_rs1, uses_rs2=>d_uses_rs2, is_2w, is_swap, is_ret, is_int, is_hlt
u_rf    : reg_file     generic SYNC_READ=>true
                       | clk, clr=>reset_clr, rsrc1=>dec_rsrc1, rsrc2=>dec_rsrc2, we=>rf_we, wr_addr=>mwb_rd, wr_data=>wb_data
                         -> rd1=>rf_rd1, rd2=>rf_rd2
u_ext   : sign_zero_ext| imm16=>dec_imm16, ext_op=>d_ext_op -> imm32=>id_imm32
u_cflush: ctrl_flush   | flush=>'0', ex1_ctrl_in=>d_ex1_ctrl, ex2_ctrl_in=>d_ex2_ctrl, m_ctrl_in=>d_m_ctrl, wb_ctrl_in=>d_wb_ctrl,
                         uses_rs1_in=>d_uses_rs1, uses_rs2_in=>d_uses_rs2, valid_in=>id_valid_post
                         -> ex1_ctrl_out=>cf_ex1_ctrl, ex2_ctrl_out=>cf_ex2_ctrl, m_ctrl_out=>cf_m_ctrl, wb_ctrl_out=>cf_wb_ctrl,
                            uses_rs1_out=>cf_uses_rs1, uses_rs2_out=>cf_uses_rs2, valid_out=>cf_valid
u_idex  : id_ex1_reg   generic DATAPATH_RESET=>false
                       | clk, clr=>reset_clr, flush=>taken, a_in=>ZERO32, b_in=>ZERO32, imm32_in=>idex_imm32_in, pc_ret_in=>ifid_pc_ret,
                         rsrc1_in=>dec_rsrc1, rsrc2_in=>dec_rsrc2, rd_in=>dec_rd, uses_rs1_in=>cf_uses_rs1, uses_rs2_in=>cf_uses_rs2,
                         int_idx_in=>dec_int_idx, valid_in=>cf_valid, ex1_ctrl_in=>idex_ex1_ctrl_in, ex2_ctrl_in=>idex_ex2_ctrl_in,
                         m_ctrl_in=>idex_m_ctrl_in, wb_ctrl_in=>idex_wb_ctrl_in
                         -> idex_a=>open, idex_b=>open, idex_imm32, idex_pc_ret, idex_rsrc1, idex_rsrc2, idex_rd, idex_uses_rs1,
                            idex_uses_rs2, idex_int_idx, idex_valid, idex_ex1_ctrl, idex_ex2_ctrl, idex_m_ctrl, idex_wb_ctrl

idex_imm32_eff <= (15 downto 0 => idex_imm32(16)) & idex_imm32(15 downto 0);
idex_m2r_eff   <= idex_m_ctrl(M_RD) and idex_wb_ctrl(W_REGW);
e1e2_m2r_eff   <= e1e2_m_ctrl(M_RD) and e1e2_wb_ctrl(W_REGW);
e2m_m2r_eff    <= e2m_m_ctrl(M_RD) and e2m_wb_ctrl(W_REGW);
```

**Group D — hazard / issue / swap / forwarding**

```text
u_haz  : hazard_unit   | ifid_valid, use_hold, wait_imm, ret_hold, hlt_active, swap_state, uses_rs1=>d_uses_rs1, uses_rs2=>d_uses_rs2,
                         is_2w, is_swap, is_ret, is_int, is_hlt, id_rsrc1=>dec_rsrc1, id_rsrc2=>dec_rsrc2,
                         idex_valid, idex_m2r=>idex_m2r_eff, idex_rd,
                         e1e2_valid, e1e2_m2r=>e1e2_m2r_eff, e1e2_rd, mem_op, taken, drain, vec_sel, freeze, hwint_inject
                         -> id_stall, pc_en, if_id_en, if_id_flush, id_flush, hold_latch, w1_en, swap_adv, safe_for_hwint
u_issue: issue_fsm     | clk, clr=>reset_clr, taken, ifid_valid, id_stall, hold_latch, swap_adv, swap_state, is_2w, is_ret, is_int, is_hlt,
                         freeze, ret_wb_load, vec_pc_load -> wait_imm, ret_hold, hlt_active, use_hold
u_swap : swap_sequencer| clk, clr=>reset_clr, taken, swap_in=>is_swap, swap_adv -> swap_state
u_fwd  : fwd_unit      | idex_rsrc1, idex_rsrc2, idex_uses_rs1, idex_uses_rs2, idex_no_fwd_ex1=>idex_ex1_ctrl(X1_NOFWD),
                         e1e2_valid, e1e2_reg_w=>e1e2_wb_ctrl(W_REGW), e1e2_m2r=>e1e2_m2r_eff, e1e2_rd,
                         e2m_valid, e2m_reg_w=>e2m_wb_ctrl(W_REGW), e2m_m2r=>e2m_m2r_eff, e2m_rd,
                         mwb_valid, mwb_reg_w=>mwb_wb_ctrl(W_REGW), mwb_rd -> fwd_a, fwd_b
```

**Group E — EX1**

```text
idex_b_or_imm   <= idex_imm32_eff when idex_ex1_ctrl(X1_SRCB) = '1' else rf_rd2;
idex_wdsel      <= (idex_ex2_ctrl(X2_BREN) and idex_m_ctrl(M_WR)) or idex_ex2_ctrl(X2_SAVE);
ex1_alt_in      <= (x"00000" & idex_pc_ret(11 downto 0)) when idex_wdsel = '1' else in_port;
ex1_insel_eff   <= idex_ex1_ctrl(X1_INSEL) or idex_wdsel;
ex1_ctrl_to_ex1 <= idex_ex1_ctrl(X1_ALUOP_H downto X1_ALUOP_L) & '0' & ex1_insel_eff & idex_ex1_ctrl(X1_NOFWD);

u_ex1  : ex1_stage     | idex_a=>rf_rd1, idex_b=>idex_b_or_imm, idex_imm32=>ZERO32, idex_ex1_ctrl=>ex1_ctrl_to_ex1,
                         e1e2_res, e2m_res, wb_data, fwd_a, fwd_b, in_port=>ex1_alt_in
                         -> ex1_res, b_fwd, z=>alu_z, n=>alu_n, c=>alu_c

is_ldd_ex1      <= idex_m_ctrl(M_RD) and (not idex_ex2_ctrl(X2_SPWE));
is_std_ex1      <= idex_m_ctrl(M_WR) and (not idex_ex2_ctrl(X2_SPWE));
std_ea          <= std_logic_vector(unsigned(b_fwd(11 downto 0)) + unsigned(idex_imm32(11 downto 0)));
ex1_addr_or_imm <= ex1_res(11 downto 0) when is_ldd_ex1 = '1' else
                   std_ea               when is_std_ex1 = '1' else
                   idex_imm32(11 downto 0);
e1e2_imm32_in   <= x"00000" & ex1_addr_or_imm;

u_e1e2 : ex1_ex2_reg   generic DATAPATH_RESET=>false
                       | clk, clr=>reset_clr, flush=>taken, ex1_res_in=>ex1_res, b_fwd_in=>ZERO32, imm32_in=>e1e2_imm32_in,
                         pc_ret_in=>ZERO32, z_in=>alu_z, n_in=>alu_n, c_in=>alu_c, rd_in=>idex_rd, int_idx_in=>idex_int_idx,
                         valid_in=>idex_valid, ex2_ctrl_in=>idex_ex2_ctrl, m_ctrl_in=>idex_m_ctrl, wb_ctrl_in=>idex_wb_ctrl
                         -> e1e2_res, e1e2_b_fwd, e1e2_imm32, e1e2_pc_ret, e1e2_z, e1e2_n, e1e2_c, e1e2_rd, e1e2_int_idx,
                            e1e2_valid, e1e2_ex2_ctrl, e1e2_m_ctrl, e1e2_wb_ctrl
```

**Group F — EX2**

```text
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

u_ex2  : ex2_stage     | clk, clr=>reset_clr, e1e2_res, e1e2_b_fwd, e1e2_imm32, e1e2_pc_ret, e1e2_z, e1e2_n, e1e2_c,
                         e1e2_valid, e1e2_ex2_ctrl=>ex2_ctrl_to_ex2, rti_en=>rti_en_eff
                         -> taken, br_target, mem_addr, wdata, ccr, sp
u_e2m  : ex2_mem_reg   generic DATAPATH_RESET=>false
                       | clk, clr=>reset_clr, ex2_res_in=>wdata, mem_addr_in=>mem_addr, wdata_in=>ZERO32, rd_in=>e1e2_rd,
                         int_idx_in=>e1e2_int_idx, valid_in=>e1e2_valid, m_ctrl_in=>e1e2_m_ctrl, wb_ctrl_in=>e1e2_wb_ctrl
                         -> e2m_res, e2m_mem_addr, e2m_wdata=>open, e2m_rd, e2m_int_idx, e2m_valid, e2m_m_ctrl, e2m_wb_ctrl
```

**Group G — MEM/WB**

```text
mwb_wb_ctrl_in <= e2m_wb_ctrl(W_REGW) & e2m_m2r_eff & e2m_wb_ctrl(W_OUT downto W_RTI);

u_mwb  : mem_wb_reg    generic DATAPATH_RESET=>false
                       | clk, clr=>reset_clr, ex2_res_in=>e2m_res, rd_in=>e2m_rd, valid_in=>e2m_valid, wb_ctrl_in=>mwb_wb_ctrl_in
                         -> mwb_res, mwb_rd, mwb_valid, mwb_wb_ctrl
u_wb   : wb_stage      | clk, clr=>reset_clr, mwb_res, ram_q, mwb_valid, mwb_wb_ctrl
                         -> wb_data, rf_we, ret_wb_load, rti_en_eff, out_port=>out_port
```

**Group H — glue & debug outputs** (concurrent assignments; full list also in the TOP-01 card): `mem_rd_eff`, `mem_wr_eff`, `mem_op`, `soft_int_eff`, `load_q`, `id_valid_eff`, `pipe_empty`, `dbg_pc <= pc`, `dbg_sp <= sp`, `dbg_ccr <= ccr`, `dbg_halted <= hlt_active`, `dbg_out_en <= mwb_valid and mwb_wb_ctrl(W_OUT)` (D-13). (`hw_int_eff` is removed; `u_irfsm.hw_int_en` is tied to `'0'` — D-23.)

**Single-driver rule:** every internal signal has exactly one driver (an instance output or a Group H / stage glue assignment). `ghdl --synth --std=93 processor` must report no undriven/multi-driven net.

---

## 6. ENTITY TASK CARDS

Each card = **files · interface (in/out) · port table · behaviour · tests · step checklist**. Cards are grouped by pipeline stage; the wave of each card is in its title (work in wave order, §1).

### 6.1 Foundation

<a id="PKG-01"></a>

### PKG-01 · `proc_pkg` — Wave 0 · 4.0 %

|                           |                                                                                                        |
| ------------------------- | ------------------------------------------------------------------------------------------------------ |
| **Source file**           | `src/pkg/proc_pkg.vhd`                                                                                 |
| **Report**                | `reports/proc_pkg.md`                                                                                  |
| **Gate**                  | `ghdl -a --std=93` clean, matches §5.7 verbatim                                                        |
| **Needs**                 | nothing — **compiled first**                                                                           |
| **Interface at a glance** | package only: constants, subtypes, opcodes, ALU codes, control-bit slice indices, encodings (no ports) |

**Agent step checklist**

- [ ] Write **exactly** the package in §5.7 to `src/pkg/proc_pkg.vhd` (every constant, name, width and value verbatim; include the CCR/vec/addr/fwd encodings)
- [ ] Cross-check every value against §5.4 (buses & encodings) and the ISA table in §5.2 — opcodes, ALU codes, bit indices
- [ ] Compile `ghdl -a --std=93 src/pkg/proc_pkg.vhd` → 0 errors
- [ ] SAVE `src/pkg/proc_pkg.vhd` and `reports/proc_pkg.md` (`STATUS: DONE`)
- [ ] SEND both files, complete, in the chat (Delivery Block §2.2)
- [ ] TICK `PKG-01` in §1
- [ ] PRINT the TASK COMPLETION REPORT (§2.3)

```vhdl
library ieee;
  use ieee.std_logic_1164.all;

package proc_pkg is
  constant DATA_W : natural := 32;
  constant ADDR_W : natural := 12;
  constant REG_AW : natural := 3;

  constant SP_INIT_VAL : std_logic_vector(31 downto 0) := x"00000FFF";

  subtype op_t is std_logic_vector(4 downto 0);
  constant OP_NOP  : op_t := "00000";
  constant OP_HLT  : op_t := "00001";
  constant OP_SETC : op_t := "00010";
  constant OP_NOT  : op_t := "00011";
  constant OP_INC  : op_t := "00100";
  constant OP_OUT  : op_t := "00101";
  constant OP_IN   : op_t := "00110";
  constant OP_ADD  : op_t := "01000";
  constant OP_SUB  : op_t := "01001";
  constant OP_AND  : op_t := "01010";
  constant OP_IADD : op_t := "01011";
  constant OP_CMP  : op_t := "01100";
  constant OP_SHR  : op_t := "01101";
  constant OP_SHL  : op_t := "01110";
  constant OP_MOV  : op_t := "10000";
  constant OP_SWAP : op_t := "10001";
  constant OP_LDM  : op_t := "10010";
  constant OP_LDD  : op_t := "10011";
  constant OP_STD  : op_t := "10100";
  constant OP_PUSH : op_t := "10101";
  constant OP_POP  : op_t := "10110";
  constant OP_JZ   : op_t := "11000";
  constant OP_JN   : op_t := "11001";
  constant OP_JC   : op_t := "11010";
  constant OP_JMP  : op_t := "11011";
  constant OP_CALL : op_t := "11100";
  constant OP_RET  : op_t := "11101";
  constant OP_INT  : op_t := "11110";
  constant OP_RTI  : op_t := "11111";

  subtype aluop_t is std_logic_vector(3 downto 0);
  constant ALU_ADD : aluop_t := "0000";
  constant ALU_SUB : aluop_t := "0001";
  constant ALU_AND : aluop_t := "0010";
  constant ALU_NOT : aluop_t := "0011";
  constant ALU_SHL : aluop_t := "0100";
  constant ALU_SHR : aluop_t := "0101";
  constant ALU_PSA : aluop_t := "0110";
  constant ALU_PSB : aluop_t := "0111";
  constant ALU_INC : aluop_t := "1000";

  -- ex1_ctrl(6:0)
  constant X1_ALUOP_H : natural := 6;
  constant X1_ALUOP_L : natural := 3;
  constant X1_SRCB    : natural := 2;
  constant X1_INSEL   : natural := 1;
  constant X1_NOFWD   : natural := 0;
  -- ex2_ctrl(15:0)
  constant X2_BREN   : natural := 15;
  constant X2_BRT_H  : natural := 14;
  constant X2_BRT_L  : natural := 13;
  constant X2_FWE_C  : natural := 12;
  constant X2_FWE_ZN : natural := 11;
  constant X2_SETC   : natural := 10;
  constant X2_CLRF   : natural := 9;
  constant X2_FSEL_H : natural := 8;
  constant X2_FSEL_L : natural := 7;
  constant X2_EASEL  : natural := 6;
  constant X2_ASRC_H : natural := 5;
  constant X2_ASRC_L : natural := 4;
  constant X2_SPWE   : natural := 3;
  constant X2_SPINC  : natural := 2;
  constant X2_WDSEL  : natural := 1;
  constant X2_SAVE   : natural := 0;

  -- m_ctrl(3:0)
  constant M_RD   : natural := 3;
  constant M_WR   : natural := 2;
  constant M_SINT : natural := 1;
  constant M_HINT : natural := 0;

  -- wb_ctrl(4:0)
  constant W_REGW : natural := 4;
  constant W_M2R  : natural := 3;
  constant W_OUT  : natural := 2;
  constant W_RET  : natural := 1;
  constant W_RTI  : natural := 0;

  -- Forwarding encodings
  constant FWD_IDEX : std_logic_vector(1 downto 0) := "00";
  constant FWD_E1E2 : std_logic_vector(1 downto 0) := "01";
  constant FWD_E2M  : std_logic_vector(1 downto 0) := "10";
  constant FWD_WB   : std_logic_vector(1 downto 0) := "11";

  -- AddrSrc encodings (Report §5.1 normative)
  constant ADDR_SP_OLD  : std_logic_vector(1 downto 0) := "00";
  constant ADDR_EA      : std_logic_vector(1 downto 0) := "01";
  constant ADDR_SP_NEXT : std_logic_vector(1 downto 0) := "10";
  constant ADDR_ZERO    : std_logic_vector(1 downto 0) := "11";

  -- Vector type encodings
  constant VEC_RST  : std_logic_vector(1 downto 0) := "00";
  constant VEC_INTR : std_logic_vector(1 downto 0) := "01";
  constant VEC_SOFT : std_logic_vector(1 downto 0) := "10";

  -- CCR bit indices
  constant CCR_Z : natural := 0;
  constant CCR_N : natural := 1;
  constant CCR_C : natural := 2;
end package;
```

---

### 6.2 Common Library (`src/common/` · `tb/common/`)

<a id="COM-01"></a>

### COM-01 · `reg_en` — Wave 1 · 2.0 %

|                           |                                                                                     |
| ------------------------- | ----------------------------------------------------------------------------------- |
| **Source file**           | `src/common/reg_en.vhd`                                                             |
| **Testbench**             | `tb/common/tb_reg_en.vhd` — tests T01..T05                                          |
| **Report**                | `reports/reg_en.md`                                                                 |
| **Gate**                  | `TB_RESULT reg_en PASS` + synth clean                                               |
| **Needs**                 | `proc_pkg` only                                                                     |
| **Interface at a glance** | **IN (4):** `clk[sl]`, `clr[sl]`, `en[sl]`, `d[slv(W)]`<br>**OUT (1):** `q[slv(W)]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 0 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/common/reg_en.vhd` — only `entity reg_en` + `architecture rtl of reg_en`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/common/tb_reg_en.vhd` — self-checking, implements **every** test T01..T05, prints exactly one `TB_RESULT reg_en PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT reg_en PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 reg_en` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/common/reg_en.vhd`, `tb/common/tb_reg_en.vhd`, `reports/reg_en.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `COM-01` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Generic W-bit synchronous register with active-high synchronous clear (clr) and load enable (en). Priority: clr > en > hold. Reset value configurable via `RST_VAL(W - 1 downto 0)`. Includes a simulation-only `assert (W >= 1) and (W <= 32)` under `-- synthesis translate_off/on`.
- **Generics:** `W : natural := 32; RST_VAL : std_logic_vector(31 downto 0) := (others => '0')` (fixed 32-bit for VHDL-1993 compatibility; only `RST_VAL(W - 1 downto 0)` is used, D-18).
- **Ports:**

| Port  | Dir | Type     | Signal brief                                                 |
| ----- | --- | -------- | ------------------------------------------------------------ |
| `clk` | in  | `sl`     | System clock (rising edge)                                   |
| `clr` | in  | `sl`     | Synchronous active-high clear -> loads `RST_VAL(W-1 downto 0)` |
| `en`  | in  | `sl`     | Load enable ('1' loads d, '0' holds q)                       |
| `d`   | in  | `slv(W)` | Data input                                                   |
| `q`   | out | `slv(W)` | Registered data output (initialized to `RST_VAL(W-1 downto 0)`) |

- **Tests (`tb_reg_en.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Reset/clr loads RST_VAL (test non-zero RST_VAL = x"00000FFF").
  - **T02** en='1' loads d.
  - **T03** en='0' holds q when d changes.
  - **T04** clr='1', en='1' clears (clr beats en).
  - **T05** Back-to-back updates.

---

<a id="COM-02"></a>

### COM-02 · `mux2` — Wave 1 · 2.0 %

|                           |                                                                               |
| ------------------------- | ----------------------------------------------------------------------------- |
| **Source file**           | `src/common/mux2.vhd`                                                         |
| **Testbench**             | `tb/common/tb_mux2.vhd` — tests T01..T04                                      |
| **Report**                | `reports/mux2.md`                                                             |
| **Gate**                  | `TB_RESULT mux2 PASS` + synth clean                                           |
| **Needs**                 | `proc_pkg` only                                                               |
| **Interface at a glance** | **IN (3):** `d0[slv(W)]`, `d1[slv(W)]`, `sel[sl]`<br>**OUT (1):** `y[slv(W)]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 0 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/common/mux2.vhd` — only `entity mux2` + `architecture rtl of mux2`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/common/tb_mux2.vhd` — self-checking, implements **every** test T01..T04, prints exactly one `TB_RESULT mux2 PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT mux2 PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 mux2` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/common/mux2.vhd`, `tb/common/tb_mux2.vhd`, `reports/mux2.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `COM-02` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Generic W-bit 2:1 purely combinational multiplexer (sel='0' => d0, sel='1' => d1).
- **Generics:** W : natural := 32.
- **Ports:**

| Port  | Dir | Type     | Signal brief                |
| ----- | --- | -------- | --------------------------- |
| `d0`  | in  | `slv(W)` | Input selected when sel='0' |
| `d1`  | in  | `slv(W)` | Input selected when sel='1' |
| `sel` | in  | `sl`     | 1-bit select                |
| `y`   | out | `slv(W)` | Mux output                  |

- **Tests (`tb_mux2.vhd`)** — every test below must be implemented and print PASS:
  - **T01** sel='0' selects d0.
  - **T02** sel='1' selects d1.
  - **T03** Changing unselected input leaves y unchanged.
  - **T04** All-0s and all-1s boundary patterns.

---

<a id="COM-03"></a>

### COM-03 · `mux4` — Wave 1 · 2.0 %

|                           |                                                                                                             |
| ------------------------- | ----------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/common/mux4.vhd`                                                                                       |
| **Testbench**             | `tb/common/tb_mux4.vhd` — tests T01..T05                                                                    |
| **Report**                | `reports/mux4.md`                                                                                           |
| **Gate**                  | `TB_RESULT mux4 PASS` + synth clean                                                                         |
| **Needs**                 | `proc_pkg` only                                                                                             |
| **Interface at a glance** | **IN (5):** `d0[slv(W)]`, `d1[slv(W)]`, `d2[slv(W)]`, `d3[slv(W)]`, `sel[slv2]`<br>**OUT (1):** `y[slv(W)]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 0 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/common/mux4.vhd` — only `entity mux4` + `architecture rtl of mux4`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/common/tb_mux4.vhd` — self-checking, implements **every** test T01..T05, prints exactly one `TB_RESULT mux4 PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT mux4 PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 mux4` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/common/mux4.vhd`, `tb/common/tb_mux4.vhd`, `reports/mux4.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `COM-03` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Generic W-bit 4:1 purely combinational multiplexer (00=>d0, 01=>d1, 10=>d2, 11=>d3).
- **Generics:** W : natural := 32.
- **Ports:**

| Port  | Dir | Type     | Signal brief |
| ----- | --- | -------- | ------------ |
| `d0`  | in  | `slv(W)` | Input 00     |
| `d1`  | in  | `slv(W)` | Input 01     |
| `d2`  | in  | `slv(W)` | Input 10     |
| `d3`  | in  | `slv(W)` | Input 11     |
| `sel` | in  | `slv2`   | 2-bit select |
| `y`   | out | `slv(W)` | Mux output   |

- **Tests (`tb_mux4.vhd`)** — every test below must be implemented and print PASS:
  - **T01–T04** Each sel (00, 01, 10, 11) selects its respective distinct pattern.
  - **T05** Unselected inputs toggle without affecting y.

---

<a id="COM-04"></a>

### COM-04 · `adder_n` — Wave 1 · 2.0 %

|                           |                                                                                           |
| ------------------------- | ----------------------------------------------------------------------------------------- |
| **Source file**           | `src/common/adder_n.vhd`                                                                  |
| **Testbench**             | `tb/common/tb_adder_n.vhd` — tests T01..T05                                               |
| **Report**                | `reports/adder_n.md`                                                                      |
| **Gate**                  | `TB_RESULT adder_n PASS` + synth clean                                                    |
| **Needs**                 | `proc_pkg` only                                                                           |
| **Interface at a glance** | **IN (3):** `a[slv(W)]`, `b[slv(W)]`, `cin[sl]`<br>**OUT (2):** `sum[slv(W)]`, `cout[sl]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 0 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/common/adder_n.vhd` — only `entity adder_n` + `architecture rtl of adder_n`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/common/tb_adder_n.vhd` — self-checking, implements **every** test T01..T05, prints exactly one `TB_RESULT adder_n PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT adder_n PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 adder_n` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/common/adder_n.vhd`, `tb/common/tb_adder_n.vhd`, `reports/adder_n.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `COM-04` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Generic W-bit unsigned combinational adder (sum = (a + b + cin)[W-1:0], cout = carry out).
- **Generics:** W : natural := 32.
- **Ports:**

| Port   | Dir | Type     | Signal brief    |
| ------ | --- | -------- | --------------- |
| `a`    | in  | `slv(W)` | Operand A       |
| `b`    | in  | `slv(W)` | Operand B       |
| `cin`  | in  | `sl`     | Carry-in        |
| `sum`  | out | `slv(W)` | W-bit sum       |
| `cout` | out | `sl`     | Carry-out bit W |

- **Tests (`tb_adder_n.vhd`)** — every test below must be implemented and print PASS:
  - **T01** 0 + 0 + 0.
  - **T02** Normal addition without carry.
  - **T03** cin='1' propagation across all bits (0xFFFFFFFF + 0 + 1 => sum=0, cout=1).
  - **T04** Max + Max + 1 (sum=0xFFFFFFFE, cout=1).
  - **T05** 12-bit instantiation check (EA/PC wrap).

---

<a id="COM-05"></a>

### COM-05 · `input_sync` — Wave 1 · 2.0 %

|                           |                                                                           |
| ------------------------- | ------------------------------------------------------------------------- |
| **Source file**           | `src/common/input_sync.vhd`                                               |
| **Testbench**             | `tb/common/tb_input_sync.vhd` — tests T01..T04                            |
| **Report**                | `reports/input_sync.md`                                                   |
| **Gate**                  | `TB_RESULT input_sync PASS` + synth clean                                 |
| **Needs**                 | `proc_pkg` only                                                           |
| **Interface at a glance** | **IN (2):** `clk[sl]`, `d_async[slv(W)]`<br>**OUT (1):** `q_sync[slv(W)]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 0 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/common/input_sync.vhd` — only `entity input_sync` + `architecture rtl of input_sync`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/common/tb_input_sync.vhd` — self-checking, implements **every** test T01..T04, prints exactly one `TB_RESULT input_sync PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT input_sync PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 input_sync` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/common/input_sync.vhd`, `tb/common/tb_input_sync.vhd`, `reports/input_sync.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `COM-05` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Generic W-bit 2-flip-flop metastability synchronizer for asynchronous external inputs (rst, intr). No reset/clear port (resetting a synchronizer creates metastability). Both FFs initialized to '0' for simulation determinism.
- **Generics:** W : natural := 1.
- **Ports:**

| Port      | Dir | Type     | Signal brief                          |
| --------- | --- | -------- | ------------------------------------- |
| `clk`     | in  | `sl`     | Destination clock                     |
| `d_async` | in  | `slv(W)` | Asynchronous external input           |
| `q_sync`  | out | `slv(W)` | Synchronized output (2-cycle latency) |

- **Tests (`tb_input_sync.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Initial output '0'.
  - **T02** Rising transition appears on q_sync after exactly 2 rising edges (not 1).
  - **T03** Falling transition appears after exactly 2 rising edges.
  - **T04** Single-cycle pulse propagates as a single-cycle pulse 2 cycles later.

---

<a id="COM-06"></a>

### COM-06 · `edge_detect` — Wave 1 · 2.0 %

|                           |                                                                            |
| ------------------------- | -------------------------------------------------------------------------- |
| **Source file**           | `src/common/edge_detect.vhd`                                               |
| **Testbench**             | `tb/common/tb_edge_detect.vhd` — tests T01..T05                            |
| **Report**                | `reports/edge_detect.md`                                                   |
| **Gate**                  | `TB_RESULT edge_detect PASS` + synth clean                                 |
| **Needs**                 | `proc_pkg` only                                                            |
| **Interface at a glance** | **IN (3):** `clk[sl]`, `clr[sl]`, `sig_in[sl]`<br>**OUT (1):** `pulse[sl]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 0 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/common/edge_detect.vhd` — only `entity edge_detect` + `architecture rtl of edge_detect`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/common/tb_edge_detect.vhd` — self-checking, implements **every** test T01..T05, prints exactly one `TB_RESULT edge_detect PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT edge_detect PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 edge_detect` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/common/edge_detect.vhd`, `tb/common/tb_edge_detect.vhd`, `reports/edge_detect.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `COM-06` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Synchronous rising-edge detector (pulse = sig_in and not prev; prev <= sig_in on rising clk, prev <= '0' on clr). Used on intr_sync to generate 1-cycle intr_pulse.
- **Ports:**

| Port     | Dir | Type | Signal brief                                                  |
| -------- | --- | ---- | ------------------------------------------------------------- |
| `clk`    | in  | `sl` | System clock                                                  |
| `clr`    | in  | `sl` | Synchronous active-high clear (reset_clr)                     |
| `sig_in` | in  | `sl` | Synchronized level input (intr_sync)                          |
| `pulse`  | out | `sl` | Combinational 1-cycle rising-edge pulse (sig_in and not prev) |

- **Tests (`tb_edge_detect.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Steady 0 -> pulse='0'.
  - **T02** 0->1 produces pulse='1' for exactly 1 cycle while sig_in stays 1.
  - **T03** 1->0 produces pulse='0'.
  - **T04** Second 0->1 produces a new 1-cycle pulse.
  - **T05** clr='1' resets prev so high sig_in after clr re-triggers cleanly (or sig_in='0' stays 0).

---

### 6.3 Fetch Stage (`src/fetch/` · `tb/fetch/`)

<a id="IF-01"></a>

### IF-01 · `unified_ram` — Wave 2 · 3.0 %

|                           |                                                                                           |
| ------------------------- | ----------------------------------------------------------------------------------------- |
| **Source file**           | `src/fetch/unified_ram.vhd`                                                               |
| **Testbench**             | `tb/fetch/tb_unified_ram.vhd` — tests T01..T06                                            |
| **Report**                | `reports/unified_ram.md`                                                                  |
| **Gate**                  | `TB_RESULT unified_ram PASS` + M10K synth                                                 |
| **Needs**                 | `proc_pkg` only                                                                           |
| **Interface at a glance** | **IN (4):** `clk[sl]`, `addr[slv12]`, `wdata[slv32]`, `we[sl]`<br>**OUT (1):** `q[slv32]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 1 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/fetch/unified_ram.vhd` — only `entity unified_ram` + `architecture rtl of unified_ram`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/fetch/tb_unified_ram.vhd` — self-checking, implements **every** test T01..T06, prints exactly one `TB_RESULT unified_ram PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT unified_ram PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 unified_ram` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/fetch/unified_ram.vhd`, `tb/fetch/tb_unified_ram.vhd`, `reports/unified_ram.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `IF-01` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** 4096 × 32-bit single-port synchronous **read-before-write** unified RAM (M10K compatible). Under `-- synthesis translate_off/on`, initializes from `INIT_FILE` using `std.textio` + a VHDL-1993 `hex_val`/`init_ram` helper (no `std_logic_textio`, D-18); if `INIT_FILE = "NONE"` or `""` (or file cannot open), initializes to all zeros. On rising `clk`: if `we = '1'`, writes `ram(to_integer(unsigned(addr))) <= wdata`; always latches `q_reg <= ram(to_integer(unsigned(addr)))` (read-before-write; RAM `q` is never consumed on a write cycle because `MemOp` squashes IF).
- **Generics:** `INIT_FILE : string := "NONE"`.
- **Ports:**

| Port    | Dir | Type    | Signal brief                                    |
| ------- | --- | ------- | ----------------------------------------------- |
| `clk`   | in  | `sl`    | System clock                                    |
| `addr`  | in  | `slv12` | Word address (0x000–0xFFF) from ram_addr_mux    |
| `wdata` | in  | `slv32` | 32-bit write data from EX2/MEM                  |
| `we`    | in  | `sl`    | Write enable (e2m_valid and e2m_mem_write)      |
| `q`     | out | `slv32` | Registered 32-bit read output (1-cycle latency) |

- **Tests (`tb_unified_ram.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Initialization from .mem file reads exact values at 0x000, 0x001, 0x002, 0xFFF.
  - **T02** Synchronous read latency is strictly 1 rising edge (changing addr before clock does not change q until after edge).
  - **T03** Write at 0x123, read back next cycle returns written word.
  - **T04** we='0' never modifies memory.
  - **T05** Boundary addresses 0x000 and 0xFFF do not alias.
  - **T06** `INIT_FILE = "NONE"` (or `""`) instance initialises every word to `x"00000000"` (check 0x000, 0x001, 0x123, 0xFFF).

---

<a id="IF-02"></a>

### IF-02 · `pc_unit` — Wave 2 · 2.5 %

|                           |                                                                                                                                                                                |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Source file**           | `src/fetch/pc_unit.vhd`                                                                                                                                                        |
| **Testbench**             | `tb/fetch/tb_pc_unit.vhd` — tests T01..T07                                                                                                                                     |
| **Report**                | `reports/pc_unit.md`                                                                                                                                                           |
| **Gate**                  | `TB_RESULT pc_unit PASS` + synth clean                                                                                                                                         |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                |
| **Interface at a glance** | **IN (8):** `clk[sl]`, `clr[sl]`, `pc_en[sl]`, `taken[sl]`, `br_target[slv12]`, `load_q[sl]`, `q_addr[slv12]`, `hwint_pcsave[sl]`<br>**OUT (2):** `pc[slv32]`, `pc_ret[slv32]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 1 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/fetch/pc_unit.vhd` — only `entity pc_unit` + `architecture rtl of pc_unit`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/fetch/tb_pc_unit.vhd` — self-checking, implements **every** test T01..T07, prints exactly one `TB_RESULT pc_unit PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT pc_unit PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 pc_unit` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/fetch/pc_unit.vhd`, `tb/fetch/tb_pc_unit.vhd`, `reports/pc_unit.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `IF-02` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Contains internal **12-bit** `pc_reg(11 downto 0)` register (zero-extended to 32-bit outputs `pc` and `pc_ret`, modulo-4096 wrap — D-22), combinational +1 incrementer (`pc_plus_1(11 downto 0)`), Br mux (`taken`), Ret/Int mux (`load_q`), and PC Sv mux (`hwint_pcsave`).
- **Internal Logic:**
  - `pc_plus_1 <= std_logic_vector(unsigned(pc_reg) + 1);`
  - `pc_ret_12 <= pc_reg when hwint_pcsave = '1' else pc_plus_1;`
  - `pc <= x"00000" & pc_reg;`
  - `pc_ret <= x"00000" & pc_ret_12;`
  - Next `pc_reg` on rising clk (priority `clr > load_q > taken > pc_en > hold`):
    - `clr = '1'` -> `(others => '0')`
    - `elsif load_q = '1'` -> `q_addr`
    - `elsif taken = '1'` -> `br_target`
    - `elsif pc_en = '1'` -> `pc_plus_1`
    - else hold `pc_reg`.
- **Ports:**

| Port           | Dir | Type    | Signal brief                                                   |
| -------------- | --- | ------- | -------------------------------------------------------------- |
| `clk`          | in  | `sl`    | System clock                                                   |
| `clr`          | in  | `sl`    | Synchronous clear (reset_clr)                                  |
| `pc_en`        | in  | `sl`    | Normal sequential increment enable                             |
| `taken`        | in  | `sl`    | Branch/JMP/CALL taken from EX2                                 |
| `br_target`    | in  | `slv12` | Branch target (e1e2_imm32(11 downto 0))                        |
| `load_q`       | in  | `sl`    | Load PC from RAM q (vec_pc_load or ret_wb_load)                |
| `q_addr`       | in  | `slv12` | Vector / return address (ram_q(11 downto 0))                   |
| `hwint_pcsave` | in  | `sl`    | '1' selects PC (not PC+1) onto pc_ret during HWINT S_T0        |
| `pc`           | out | `slv32` | Current 32-bit PC                                              |
| `pc_ret`       | out | `slv32` | Return PC fed to if_id_reg (PC+1 normally, PC on hwint_pcsave) |

- **Tests (`tb_pc_unit.vhd`)** — every test below must be implemented and print PASS:
  - **T01** clr zeroes pc.
  - **T02** pc_en='1' increments 0->1->2; pc_ret = pc+1.
  - **T03** pc_en='0' holds pc.
  - **T04** taken='1' loads zext(br_target) even if pc_en='0'.
  - **T05** load_q='1' beats taken='1' and loads zext(q_addr).
  - **T06** clr='1' beats load_q and taken.
  - **T07** hwint_pcsave='1' switches pc_ret combinationally from PC+1 to PC.

---

<a id="IF-03"></a>

### IF-03 · `ram_addr_mux` — Wave 2 · 1.5 %

|                           |                                                                                                                                   |
| ------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/fetch/ram_addr_mux.vhd`                                                                                                      |
| **Testbench**             | `tb/fetch/tb_ram_addr_mux.vhd` — tests T01..T04                                                                                   |
| **Report**                | `reports/ram_addr_mux.md`                                                                                                         |
| **Gate**                  | `TB_RESULT ram_addr_mux PASS` + synth clean                                                                                       |
| **Needs**                 | `proc_pkg` only                                                                                                                   |
| **Interface at a glance** | **IN (5):** `pc_addr[slv12]`, `vec_addr[slv12]`, `mem_addr[slv12]`, `vec_sel[sl]`, `mem_op[sl]`<br>**OUT (1):** `ram_addr[slv12]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 1 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/fetch/ram_addr_mux.vhd` — only `entity ram_addr_mux` + `architecture rtl of ram_addr_mux`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/fetch/tb_ram_addr_mux.vhd` — self-checking, implements **every** test T01..T04, prints exactly one `TB_RESULT ram_addr_mux PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT ram_addr_mux PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 ram_addr_mux` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/fetch/ram_addr_mux.vhd`, `tb/fetch/tb_ram_addr_mux.vhd`, `reports/ram_addr_mux.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `IF-03` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Purely combinational 12-bit RAM address arbiter implementing the two schematic muxes (V mux and M mux). Strict priority: mem_op > vec_sel > pc_addr.
- **Ports:**

| Port       | Dir | Type    | Signal brief                                                    |
| ---------- | --- | ------- | --------------------------------------------------------------- |
| `pc_addr`  | in  | `slv12` | pc(11 downto 0) from pc_unit                                    |
| `vec_addr` | in  | `slv12` | Vector address from vector_gen                                  |
| `mem_addr` | in  | `slv12` | Data/stack address from EX2/MEM                                 |
| `vec_sel`  | in  | `sl`    | Vector select from int_reset_fsm                                |
| `mem_op`   | in  | `sl`    | Active MEM stage access (e2m_valid and (mem_read or mem_write)) |
| `ram_addr` | out | `slv12` | Final address to unified_ram                                    |

- **Tests (`tb_ram_addr_mux.vhd`)** — every test below must be implemented and print PASS:
  - **T01** 00 -> pc_addr.
  - **T02** vec_sel='1', mem_op='0' -> vec_addr.
  - **T03** vec_sel='0', mem_op='1' -> mem_addr.
  - **T04** vec_sel='1', mem_op='1' -> mem_addr (mem_op wins).

---

<a id="IF-04"></a>

### IF-04 · `if_id_reg` — Wave 2 · 2.0 %

|                           |                                                                                                                                                                      |
| ------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/fetch/if_id_reg.vhd`                                                                                                                                            |
| **Testbench**             | `tb/fetch/tb_if_id_reg.vhd` — tests T01..T06                                                                                                                         |
| **Report**                | `reports/if_id_reg.md`                                                                                                                                               |
| **Gate**                  | `TB_RESULT if_id_reg PASS` + D-06 verified                                                                                                                           |
| **Needs**                 | `proc_pkg` only                                                                                                                                                      |
| **Interface at a glance** | **IN (7):** `clk[sl]`, `clr[sl]`, `flush[sl]`, `en[sl]`, `pc_save_en[sl]`, `pc_ret_in[slv32]`, `valid_in[sl]`<br>**OUT (2):** `ifid_pc_ret[slv32]`, `ifid_valid[sl]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 1 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/fetch/if_id_reg.vhd` — only `entity if_id_reg` + `architecture rtl of if_id_reg`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/fetch/tb_if_id_reg.vhd` — self-checking, implements **every** test T01..T06, prints exactly one `TB_RESULT if_id_reg PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT if_id_reg PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 if_id_reg` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/fetch/if_id_reg.vhd`, `tb/fetch/tb_if_id_reg.vhd`, `reports/if_id_reg.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `IF-04` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Stores the PC_ret and Valid half of the IF/ID pipeline register (the 32-bit instruction half is unified_ram's output register q).
- Timing & Priority (D-06 — FIXED):
  - On rising clk:
    - If clr = '1': ifid_pc_ret <= (others => '0'); ifid_valid <= '0'.
    - Else:
      - ifid_valid: if flush = '1' then '0', elsif en = '1' then valid_in, else hold.
      - ifid_pc_ret: if en = '1' or pc_save_en = '1' then pc_ret_in, else hold. (Preserves ifid_pc_ret on simultaneous id_stall + mem_op, while still capturing PC during HWINT S_T0 via pc_save_en = hwint_pcsave!)
- **Ports:**

| Port          | Dir | Type    | Signal brief                                               |
| ------------- | --- | ------- | ---------------------------------------------------------- |
| `clk`         | in  | `sl`    | System clock                                               |
| `clr`         | in  | `sl`    | Synchronous clear (reset_clr)                              |
| `flush`       | in  | `sl`    | Squashes ifid_valid <= '0' (if_id_flush)                   |
| `en`          | in  | `sl`    | Normal pipeline advance enable (if_id_en)                  |
| `pc_save_en`  | in  | `sl`    | Forces ifid_pc_ret <= pc_ret_in during S_T0 (hwint_pcsave) |
| `pc_ret_in`   | in  | `slv32` | pc_ret from pc_unit                                        |
| `valid_in`    | in  | `sl`    | '1' at top-level (bubbles injected via flush)              |
| `ifid_pc_ret` | out | `slv32` | Registered return PC in ID                                 |
| `ifid_valid`  | out | `sl`    | Registered valid bit in ID                                 |

- **Tests (`tb_if_id_reg.vhd`)** — every test below must be implemented and print PASS:
  - **T01** en='1' loads both pc_ret and valid.
  - **T02** en='0', flush='0', pc_save_en='0' holds both.
  - **T03** flush='1', en='0', pc_save_en='0' zeroes valid and holds pc_ret.
  - **T04** flush='1', pc_save_en='1' zeroes valid and loads pc_ret_in (HWINT S_T0).
  - **T05** flush='1', en='1' zeroes valid (flush beats en).
  - **T06** clr='1' beats all and zeroes both.

---

### 6.4 Decode Stage (`src/decode/` · `tb/decode/`)

<a id="ID-01"></a>

### ID-01 · `dec_sel` — Wave 3 · 2.5 %

|                           |                                                                                                                                                                                                                                                                             |
| ------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/decode/dec_sel.vhd`                                                                                                                                                                                                                                                    |
| **Testbench**             | `tb/decode/tb_dec_sel.vhd` — tests T01..T06                                                                                                                                                                                                                                 |
| **Report**                | `reports/dec_sel.md`                                                                                                                                                                                                                                                        |
| **Gate**                  | `TB_RESULT dec_sel PASS` + synth clean                                                                                                                                                                                                                                      |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                                                                                             |
| **Interface at a glance** | **IN (8):** `clk[sl]`, `clr[sl]`, `ram_q[slv32]`, `hold_latch[sl]`, `use_hold[sl]`, `w1_en[sl]`, `wait_imm[sl]`, `swap_state[sl]`<br>**OUT (8):** `opcode[slv5]`, `rdst[slv3]`, `rsrc1[slv3]`, `rsrc2[slv3]`, `two_word[sl]`, `int_idx[sl]`, `imm16[slv16]`, `rd_out[slv3]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 2 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/decode/dec_sel.vhd` — only `entity dec_sel` + `architecture rtl of dec_sel`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/decode/tb_dec_sel.vhd` — self-checking, implements **every** test T01..T06, prints exactly one `TB_RESULT dec_sel PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT dec_sel PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 dec_sel` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/decode/dec_sel.vhd`, `tb/decode/tb_dec_sel.vhd`, `reports/dec_sel.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `ID-01` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Houses the Decode-stage instruction-skid and two-word assembly datapath with the 32-bit Inst Hold and 16-bit Word-1 Reg merged into **two 16-bit registers** (`hi_reg(15 downto 0)` and `lo_reg(15 downto 0)`, 32 FFs total — D-22), DEC SEL 2:1 mux, and 3-bit RD SEL 2:1 mux (`swap_state`: `'0'` -> Rdst, `'1'` -> Rsrc1 for SWAP μOp2).
- **Internal Logic:**
  - On rising `clk`:
    - If `clr = '1'`: `hi_reg <= (others => '0'); lo_reg <= (others => '0');`
    - Else:
      - `if w1_en = '1' then if use_hold = '0' then hi_reg <= ram_q(31 downto 16); end if; elsif hold_latch = '1' and wait_imm = '0' then hi_reg <= ram_q(31 downto 16); end if;`
      - `if hold_latch = '1' then lo_reg <= ram_q(15 downto 0); end if;`
  - Combinational:
    - `dec_hi <= hi_reg when (wait_imm = '1' or use_hold = '1') else ram_q(31 downto 16);`
    - Field slice from `dec_hi`: `opcode = dec_hi(15 downto 11)`, `rdst_s = dec_hi(10 downto 8)`, `rsrc1_s = dec_hi(7 downto 5)`, `rsrc2 = dec_hi(4 downto 2)`, `two_word = dec_hi(1)`, `int_idx = dec_hi(0)`.
    - `imm16 <= lo_reg when use_hold = '1' else ram_q(15 downto 0);`
    - `rd_out <= rsrc1_s when swap_state = '1' else rdst_s;`
- **Ports:**

| Port         | Dir | Type    | Signal brief                                            |
| ------------ | --- | ------- | ------------------------------------------------------- |
| `clk`        | in  | `sl`    | System clock                                            |
| `clr`        | in  | `sl`    | Synchronous clear (reset_clr)                           |
| `ram_q`      | in  | `slv32` | Current RAM output word                                 |
| `hold_latch` | in  | `sl`    | Captures ram_q into inst_hold_reg                       |
| `use_hold`   | in  | `sl`    | Selects inst_hold_reg instead of ram_q                  |
| `w1_en`      | in  | `sl`    | Captures eff_inst(31 downto 16) into word1_reg          |
| `wait_imm`   | in  | `sl`    | Selects word1_reg as decoded header (DEC SEL)           |
| `swap_state` | in  | `sl`    | '1' selects rsrc1 onto rd_out (RD SEL)                  |
| `opcode`     | out | `slv5`  | Decoded 5-bit opcode                                    |
| `rdst`       | out | `slv3`  | Instruction Rdst[26:24]                                 |
| `rsrc1`      | out | `slv3`  | Instruction Rsrc1[23:21] (to RF port 1 & hazard)        |
| `rsrc2`      | out | `slv3`  | Instruction Rsrc2[20:18] (to RF port 2 & hazard)        |
| `two_word`   | out | `sl`    | Instruction bit [17]                                    |
| `int_idx`    | out | `sl`    | Instruction bit [16]                                    |
| `imm16`      | out | `slv16` | Word 2 immediate (eff_inst[15:0]) to sign_zero_ext      |
| `rd_out`     | out | `slv3`  | Final destination register (Rdst or Rsrc1 on SWAP μOp2) |

- **Tests (`tb_dec_sel.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Normal 1-word pass-through (use_hold=0, wait_imm=0, swap_state=0).
  - **T02** hold_latch captures ram_q, then use_hold=1 outputs held word even as ram_q changes.
  - **T03** w1_en captures Word 1 header, then wait_imm=1 combines Word 1 header with Word 2 imm16 from ram_q.
  - **T04** Simultaneous use_hold=1 + wait_imm=1 (stalled Word 2 in Inst Hold + Word 1 in Word-1 Reg).
  - **T05** swap_state=1 switches rd_out from rdst to rsrc1.
  - **T06** clr zeroes both internal registers.

---

<a id="ID-02"></a>

### ID-02 · `decoder` — Wave 3 · 3.0 %

|                           |                                                                                                                                                                                                                                                                            |
| ------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/decode/decoder.vhd`                                                                                                                                                                                                                                                   |
| **Testbench**             | `tb/decode/tb_decoder.vhd` — tests T01..T32                                                                                                                                                                                                                                |
| **Report**                | `reports/decoder.md`                                                                                                                                                                                                                                                       |
| **Gate**                  | `TB_RESULT decoder PASS` (all 29 ops + SWAP + HWINT)                                                                                                                                                                                                                       |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                                                                                            |
| **Interface at a glance** | **IN (3):** `opcode[slv5]`, `swap_state[sl]`, `hwint_inject[sl]`<br>**OUT (12):** `ex1_ctrl[slv7]`, `ex2_ctrl[slv16]`, `m_ctrl[slv4]`, `wb_ctrl[slv5]`, `ext_op[sl]`, `uses_rs1[sl]`, `uses_rs2[sl]`, `is_2w[sl]`, `is_swap[sl]`, `is_ret[sl]`, `is_int[sl]`, `is_hlt[sl]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 2 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/decode/decoder.vhd` — only `entity decoder` + `architecture rtl of decoder`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/decode/tb_decoder.vhd` — self-checking, implements **every** test T01..T32, prints exactly one `TB_RESULT decoder PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT decoder PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 decoder` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/decode/decoder.vhd`, `tb/decode/tb_decoder.vhd`, `reports/decoder.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `ID-02` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Purely combinational control decoder for all 29 ISA opcodes, 3 reserved opcodes (NOP), SWAP μOp1/μOp2 (swap_state), and Hardware Interrupt injection (hwint_inject).
- **Behavior Summary:**
  - When hwint_inject = '1' (highest priority — ignores opcode):
    - ex1_ctrl = "0000000", ex2_ctrl: addr_src="00" (SP_old), sp_we='1', sp_inc='0' (-1), wdata_sel='1' (PC_ret), save_ccr='1', all other bits '0'.
    - m_ctrl: mem_write='1', hw_int_en='1', others '0'.
    - wb_ctrl = "00000". All ID flags (uses_rs1, uses_rs2, is_2w, is_swap, is_ret, is_int, is_hlt, ext_op) = '0'.
  - When hwint_inject = '0': Decodes opcode strictly per Report §5.2 truth table:
    - SWAP (10001): uses_rs1='1', uses_rs2='1', is_swap='1', wb_ctrl(W_REGW)='1'.
      - If swap_state = '0' (μOp1): alu_op=ALU_PSA, src_b_sel='0', no_fwd_ex1='0'.
      - If swap_state = '1' (μOp2): alu_op=ALU_PSB, src_b_sel='0', no_fwd_ex1='1'.
    - is_2w = '1' for the 11 two-word opcodes (IADD, SHL, SHR, LDM, LDD, STD, JZ, JN, JC, JMP, CALL) — note: driven from opcode decode (or two_word bit; driving from opcode makes malformed instructions safe).
    - is_ret = '1' for OP_RET and OP_RTI.
    - is_int = '1' for OP_INT.
    - is_hlt = '1' for OP_HLT.
    - ext_op = '0' (sign-extend) for IADD, LDD, STD; '1' (zero-extend) for LDM, SHL, SHR, JZ, JN, JC, JMP, CALL (default '0').
    - JZ/JN/JC: br_en='1', br_type = opcode(1 downto 0), clr_flg='1', flg_sel = opcode(1 downto 0).
    - JMP: br_en='1', br_type="11", clr_flg='0'.
    - CALL: br_en='1', br_type="11", addr_src="00", sp_we='1', sp_inc='0', wdata_sel='1', mem_write='1'.
    - INT: addr_src="00", sp_we='1', sp_inc='0', wdata_sel='1', save_ccr='1', mem_write='1', soft_int_en='1'.
    - RET: addr_src="10", sp_we='1', sp_inc='1', mem_read='1', ret_en='1'.
    - RTI: addr_src="10", sp_we='1', sp_inc='1', mem_read='1', rti_en='1'.
    - LDD: uses_rs1='1', alu_op=ALU_PSA, ext_op='0', ea_sel='0', addr_src="01", mem_read='1', reg_write='1', mem2reg='1'.
    - STD: uses_rs1='1', uses_rs2='1', alu_op=ALU_PSA, ext_op='0', ea_sel='1', addr_src="01", wdata_sel='0', mem_write='1'.
    - PUSH: uses_rs1='1', alu_op=ALU_PSA, addr_src="00", sp_we='1', sp_inc='0', wdata_sel='0', mem_write='1'.
    - POP: addr_src="10", sp_we='1', sp_inc='1', mem_read='1', reg_write='1', mem2reg='1'.
    - NOT: uses_rs1='1', alu_op=ALU_NOT, flag_we_zn='1', reg_write='1'.
    - INC: uses_rs1='1', alu_op=ALU_INC, flag_we_zn='1', flag_we_c='1', reg_write='1'.
    - OUT: uses_rs1='1', alu_op=ALU_PSA, out_en='1'.
    - IN: in_sel='1', reg_write='1'.
    - SETC: set_c='1'.
    - ADD/SUB/AND: uses_rs1='1', uses_rs2='1', alu_op=ADD/SUB/AND, flag_we_zn='1', flag_we_c='1' (except AND: '0'), reg_write='1'.
    - IADD: uses_rs1='1', alu_op=ALU_ADD, src_b_sel='1', ext_op='0', flag_we_zn='1', flag_we_c='1', reg_write='1'.
    - CMP: uses_rs1='1', uses_rs2='1', alu_op=ALU_SUB, flag_we_zn='1', flag_we_c='1'.
    - SHR: uses_rs1='1', alu_op=ALU_SHR, src_b_sel='1', ext_op='1', flag_we_zn='1', reg_write='1'.
    - SHL: uses_rs1='1', alu_op=ALU_SHL, src_b_sel='1', ext_op='1', flag_we_zn='1', flag_we_c='1', reg_write='1'.
    - MOV: uses_rs1='1', alu_op=ALU_PSA, reg_write='1'.
    - LDM: alu_op=ALU_PSB, src_b_sel='1', ext_op='1', reg_write='1'.
- **Ports:**

| Port           | Dir | Type    | Signal brief                                     |
| -------------- | --- | ------- | ------------------------------------------------ |
| `opcode`       | in  | `slv5`  | 5-bit opcode from dec_sel                        |
| `swap_state`   | in  | `sl`    | '0'=μOp1, '1'=μOp2 from swap_sequencer           |
| `hwint_inject` | in  | `sl`    | '1' forces HWINT control word from int_reset_fsm |
| `ex1_ctrl`     | out | `slv7`  | EX1 control word                                 |
| `ex2_ctrl`     | out | `slv16` | EX2 control word                                 |
| `m_ctrl`       | out | `slv4`  | MEM control word                                 |
| `wb_ctrl`      | out | `slv5`  | WB control word                                  |
| `ext_op`       | out | `sl`    | '0'=sign-ext, '1'=zero-ext                       |
| `uses_rs1`     | out | `sl`    | Operand 1 used                                   |
| `uses_rs2`     | out | `sl`    | Operand 2 used                                   |
| `is_2w`        | out | `sl`    | Instruction is two-word                          |
| `is_swap`      | out | `sl`    | Instruction is SWAP                              |
| `is_ret`       | out | `sl`    | Instruction is RET or RTI                        |
| `is_int`       | out | `sl`    | Instruction is INT                               |
| `is_hlt`       | out | `sl`    | Instruction is HLT                               |

- **Tests (`tb_decoder.vhd`)** — every test below must be implemented and print PASS:
  - **T01–T29** Exhaustive check of all 29 opcodes against exact expected (ex1*ctrl, ex2_ctrl, m_ctrl, wb_ctrl, ext_op, uses_rs1/2, is*\*).
  - **T30** SWAP with swap_state='1' (ALU_PSB, no_fwd_ex1='1').
  - **T31** Reserved opcodes (00111, 01111, 10111) decode to all-zero NOP.
  - **T32** hwint_inject='1' overrides any opcode (e.g., ADD) and produces exact HWINT control word.

---

<a id="ID-03"></a>

### ID-03 · `reg_file` — Wave 3 · 2.5 %

|                           |                                                                                                                                                        |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Source file**           | `src/decode/reg_file.vhd`                                                                                                                              |
| **Testbench**             | `tb/decode/tb_reg_file.vhd` — tests T01..T05                                                                                                           |
| **Report**                | `reports/reg_file.md`                                                                                                                                  |
| **Gate**                  | `TB_RESULT reg_file PASS` (R0 writable + WB bypass)                                                                                                    |
| **Needs**                 | `proc_pkg` only                                                                                                                                        |
| **Interface at a glance** | **IN (7):** `clk[sl]`, `clr[sl]`, `rsrc1[slv3]`, `rsrc2[slv3]`, `we[sl]`, `wr_addr[slv3]`, `wr_data[slv32]`<br>**OUT (2):** `rd1[slv32]`, `rd2[slv32]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 2 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/decode/reg_file.vhd` — only `entity reg_file` + `architecture rtl of reg_file`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/decode/tb_reg_file.vhd` — self-checking, implements **every** test T01..T05, prints exactly one `TB_RESULT reg_file PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT reg_file PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 reg_file` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/decode/reg_file.vhd`, `tb/decode/tb_reg_file.vhd`, `reports/reg_file.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `ID-03` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** 8 × 32-bit general-purpose register file (R0–R7, all 8 writable including R0) controlled by generic `SYNC_READ` (D-21):
  - **`SYNC_READ = false` (`g_comb`, default — used by `tb_reg_file`):** 1 synchronous write port (rising `clk`, `clr` zeroes all 8 registers), 2 combinational read ports with same-cycle WB write-through bypass: `if we = '1' and wr_addr = rsrcK then rdK = wr_data else regs(rsrcK)`.
  - **`SYNC_READ = true` (`g_sync` — used in `processor.vhd`):** dual-copy 8×32 synchronous-read RAM (`regs_a`, `regs_b`) with registered read addresses (`raddr1_reg`, `raddr2_reg`) enabling FPGA MLAB/BRAM inference and automatic next-cycle write-through in EX1; an 8-bit `valid_mask` (cleared on `clr`, bit set on `we`) and `vld1_q`/`vld2_q` read-valid flags logically zero registers on `clr` without resetting the RAM arrays (outputs `0` when invalid). Also maintains `sim_regs` for simulation visibility.
- **Generics:** `SYNC_READ : boolean := false`.
- **Ports:**

| Port      | Dir | Type    | Signal brief                               |
| --------- | --- | ------- | ------------------------------------------ |
| `clk`     | in  | `sl`    | System clock                               |
| `clr`     | in  | `sl`    | Synchronous clear zeroes R0–R7 (reset_clr) |
| `rsrc1`   | in  | `slv3`  | Read port 1 address                        |
| `rsrc2`   | in  | `slv3`  | Read port 2 address                        |
| `we`      | in  | `sl`    | Valid-gated write enable from wb_stage     |
| `wr_addr` | in  | `slv3`  | Write address (mwb_rd)                     |
| `wr_data` | in  | `slv32` | Write data (wb_data)                       |
| `rd1`     | out | `slv32` | Read port 1 data (with WB bypass)          |
| `rd2`     | out | `slv32` | Read port 2 data (with WB bypass)          |

- **Tests (`tb_reg_file.vhd`)** — every test below must be implemented and print PASS:
  - **T01** clr zeroes all 8 registers.
  - **T02** Write & read back all 8 registers including R0 with distinct 32-bit values.
  - **T03** we='0' leaves all registers intact.
  - **T04** Same-cycle WB bypass on rd1, rd2, and both simultaneously (including R0).
  - **T05** clr='1' beats we='1'.

---

<a id="ID-04"></a>

### ID-04 · `sign_zero_ext` — Wave 3 · 1.5 %

|                           |                                                                         |
| ------------------------- | ----------------------------------------------------------------------- |
| **Source file**           | `src/decode/sign_zero_ext.vhd`                                          |
| **Testbench**             | `tb/decode/tb_sign_zero_ext.vhd` — tests T01..T05                       |
| **Report**                | `reports/sign_zero_ext.md`                                              |
| **Gate**                  | `TB_RESULT sign_zero_ext PASS` + synth clean                            |
| **Needs**                 | `proc_pkg` only                                                         |
| **Interface at a glance** | **IN (2):** `imm16[slv16]`, `ext_op[sl]`<br>**OUT (1):** `imm32[slv32]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 2 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/decode/sign_zero_ext.vhd` — only `entity sign_zero_ext` + `architecture rtl of sign_zero_ext`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/decode/tb_sign_zero_ext.vhd` — self-checking, implements **every** test T01..T05, prints exactly one `TB_RESULT sign_zero_ext PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT sign_zero_ext PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 sign_zero_ext` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/decode/sign_zero_ext.vhd`, `tb/decode/tb_sign_zero_ext.vhd`, `reports/sign_zero_ext.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `ID-04` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Combinational 16-bit to 32-bit sign/zero extender (ext_op='0': replicate imm16(15) into [31:16]; ext_op='1': fill [31:16] with '0').
- **Ports:**

| Port     | Dir | Type    | Signal brief                     |
| -------- | --- | ------- | -------------------------------- |
| `imm16`  | in  | `slv16` | 16-bit immediate from dec_sel    |
| `ext_op` | in  | `sl`    | '0'=sign-extend, '1'=zero-extend |
| `imm32`  | out | `slv32` | 32-bit extended immediate        |

- **Tests (`tb_sign_zero_ext.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Positive 0x7FFF sign-ext -> 0x00007FFF.
  - **T02** Negative 0x8000 sign-ext -> 0xFFFF8000.
  - **T03** 0xFFFF sign-ext -> 0xFFFFFFFF.
  - **T04** 0x8000 zero-ext -> 0x00008000.
  - **T05** 0xFFFF zero-ext -> 0x0000FFFF.

---

<a id="ID-05"></a>

### ID-05 · `ctrl_flush` — Wave 2 · 1.5 %

|                           |                                                                                                                                                                                                                                                                                                                               |
| ------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/decode/ctrl_flush.vhd`                                                                                                                                                                                                                                                                                                   |
| **Testbench**             | `tb/decode/tb_ctrl_flush.vhd` — tests T01..T03                                                                                                                                                                                                                                                                                |
| **Report**                | `reports/ctrl_flush.md`                                                                                                                                                                                                                                                                                                       |
| **Gate**                  | `TB_RESULT ctrl_flush PASS` + synth clean                                                                                                                                                                                                                                                                                     |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                                                                                                                                               |
| **Interface at a glance** | **IN (8):** `flush[sl]`, `ex1_ctrl_in[slv7]`, `ex2_ctrl_in[slv16]`, `m_ctrl_in[slv4]`, `wb_ctrl_in[slv5]`, `uses_rs1_in[sl]`, `uses_rs2_in[sl]`, `valid_in[sl]`<br>**OUT (7):** `ex1_ctrl_out[slv7]`, `ex2_ctrl_out[slv16]`, `m_ctrl_out[slv4]`, `wb_ctrl_out[slv5]`, `uses_rs1_out[sl]`, `uses_rs2_out[sl]`, `valid_out[sl]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 1 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/decode/ctrl_flush.vhd` — only `entity ctrl_flush` + `architecture rtl of ctrl_flush`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/decode/tb_ctrl_flush.vhd` — self-checking, implements **every** test T01..T03, prints exactly one `TB_RESULT ctrl_flush PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT ctrl_flush PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 ctrl_flush` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/decode/ctrl_flush.vhd`, `tb/decode/tb_ctrl_flush.vhd`, `reports/ctrl_flush.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `ID-05` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Purely combinational bubble insertion mux between decoder and id_ex1_reg. When flush = '1', zeroes ex1_ctrl_out, ex2_ctrl_out, m_ctrl_out, wb_ctrl_out, uses_rs1_out, uses_rs2_out, and valid_out; otherwise passes inputs through.
- **Ports:**

| Port           | Dir | Type    | Signal brief                                   |
| -------------- | --- | ------- | ---------------------------------------------- |
| `flush`        | in  | `sl`    | Bubble insert (id_flush from hazard_unit)      |
| `ex1_ctrl_in`  | in  | `slv7`  | Raw EX1 control from decoder                   |
| `ex2_ctrl_in`  | in  | `slv16` | Raw EX2 control from decoder                   |
| `m_ctrl_in`    | in  | `slv4`  | Raw MEM control from decoder                   |
| `wb_ctrl_in`   | in  | `slv5`  | Raw WB control from decoder                    |
| `uses_rs1_in`  | in  | `sl`    | Raw uses_rs1                                   |
| `uses_rs2_in`  | in  | `sl`    | Raw uses_rs2                                   |
| `valid_in`     | in  | `sl`    | Effective ID valid (eff_valid or hwint_inject) |
| `ex1_ctrl_out` | out | `slv7`  | Gated EX1 control to id_ex1_reg                |
| `ex2_ctrl_out` | out | `slv16` | Gated EX2 control to id_ex1_reg                |
| `m_ctrl_out`   | out | `slv4`  | Gated MEM control to id_ex1_reg                |
| `wb_ctrl_out`  | out | `slv5`  | Gated WB control to id_ex1_reg                 |
| `uses_rs1_out` | out | `sl`    | Gated uses_rs1 to id_ex1_reg                   |
| `uses_rs2_out` | out | `sl`    | Gated uses_rs2 to id_ex1_reg                   |
| `valid_out`    | out | `sl`    | Gated valid to id_ex1_reg                      |

- **Tests (`tb_ctrl_flush.vhd`)** — every test below must be implemented and print PASS:
  - **T01** flush='0' passes every non-zero input verbatim.
  - **T02** flush='1' zeroes all 7 outputs.
  - **T03** flush='0', valid_in='0' sets valid_out='0'.

---

<a id="ID-06"></a>

### ID-06 · `id_ex1_reg` — Wave 2 · 2.0 %

|                           |                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| ------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/decode/id_ex1_reg.vhd`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| **Testbench**             | `tb/decode/tb_id_ex1_reg.vhd` — tests T01..T04                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| **Report**                | `reports/id_ex1_reg.md`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| **Gate**                  | `TB_RESULT id_ex1_reg PASS` + synth clean                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| **Interface at a glance** | **IN (18):** `clk[sl]`, `clr[sl]`, `flush[sl]`, `a_in[slv32]`, `b_in[slv32]`, `imm32_in[slv32]`, `pc_ret_in[slv32]`, `rsrc1_in[slv3]`, `rsrc2_in[slv3]`, `rd_in[slv3]`, `uses_rs1_in[sl]`, `uses_rs2_in[sl]`, `int_idx_in[sl]`, `valid_in[sl]`, `ex1_ctrl_in[slv7]`, `ex2_ctrl_in[slv16]`, `m_ctrl_in[slv4]`, `wb_ctrl_in[slv5]`<br>**OUT (15):** `idex_a[slv32]`, `idex_b[slv32]`, `idex_imm32[slv32]`, `idex_pc_ret[slv32]`, `idex_rsrc1[slv3]`, `idex_rsrc2[slv3]`, `idex_rd[slv3]`, `idex_uses_rs1[sl]`, `idex_uses_rs2[sl]`, `idex_int_idx[sl]`, `idex_valid[sl]`, `idex_ex1_ctrl[slv7]`, `idex_ex2_ctrl[slv16]`, `idex_m_ctrl[slv4]`, `idex_wb_ctrl[slv5]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 1 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/decode/id_ex1_reg.vhd` — only `entity id_ex1_reg` + `architecture rtl of id_ex1_reg`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/decode/tb_id_ex1_reg.vhd` — self-checking, implements **every** test T01..T04, prints exactly one `TB_RESULT id_ex1_reg PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT id_ex1_reg PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 id_ex1_reg` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/decode/id_ex1_reg.vhd`, `tb/decode/tb_id_ex1_reg.vhd`, `reports/id_ex1_reg.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `ID-06` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** 173-bit ID/EX1 pipeline register. Always advances on rising `clk` (no stall port). Controlled by generic `DATAPATH_RESET` (D-21):
  - `DATAPATH_RESET = true` (default): synchronous `clr` (`reset_clr`) or `flush` (`taken`) zeroes all fields (including `idex_valid` and all control words).
  - `DATAPATH_RESET = false` (used in `processor.vhd`): `clr`/`flush` zeroes **only** `valid_r`; all other fields unconditionally latch their inputs each rising edge (relying on D-03 valid gating).
- **Generics:** `DATAPATH_RESET : boolean := true`.
- **Ports:**

| Port            | Dir | Type    | Signal brief                  |
| --------------- | --- | ------- | ----------------------------- |
| `clk`           | in  | `sl`    | System clock                  |
| `clr`           | in  | `sl`    | Synchronous clear (reset_clr) |
| `flush`         | in  | `sl`    | Branch flush (taken)          |
| `a_in`          | in  | `slv32` | rd1 from reg_file             |
| `b_in`          | in  | `slv32` | rd2 from reg_file             |
| `imm32_in`      | in  | `slv32` | Extended immediate            |
| `pc_ret_in`     | in  | `slv32` | ifid_pc_ret                   |
| `rsrc1_in`      | in  | `slv3`  | rsrc1                         |
| `rsrc2_in`      | in  | `slv3`  | rsrc2                         |
| `rd_in`         | in  | `slv3`  | rd_out from dec_sel           |
| `uses_rs1_in`   | in  | `sl`    | Gated uses_rs1                |
| `uses_rs2_in`   | in  | `sl`    | Gated uses_rs2                |
| `int_idx_in`    | in  | `sl`    | int_idx                       |
| `valid_in`      | in  | `sl`    | Gated valid                   |
| `ex1_ctrl_in`   | in  | `slv7`  | Gated EX1 ctrl                |
| `ex2_ctrl_in`   | in  | `slv16` | Gated EX2 ctrl                |
| `m_ctrl_in`     | in  | `slv4`  | Gated MEM ctrl                |
| `wb_ctrl_in`    | in  | `slv5`  | Gated WB ctrl                 |
| `idex_a`        | out | `slv32` | Registered operand A          |
| `idex_b`        | out | `slv32` | Registered operand B          |
| `idex_imm32`    | out | `slv32` | Registered Imm32              |
| `idex_pc_ret`   | out | `slv32` | Registered PC_ret             |
| `idex_rsrc1`    | out | `slv3`  | Registered Rsrc1              |
| `idex_rsrc2`    | out | `slv3`  | Registered Rsrc2              |
| `idex_rd`       | out | `slv3`  | Registered Rd                 |
| `idex_uses_rs1` | out | `sl`    | Registered UsesRs1            |
| `idex_uses_rs2` | out | `sl`    | Registered UsesRs2            |
| `idex_int_idx`  | out | `sl`    | Registered Int_Idx            |
| `idex_valid`    | out | `sl`    | Registered Valid              |
| `idex_ex1_ctrl` | out | `slv7`  | Registered EX1 ctrl           |
| `idex_ex2_ctrl` | out | `slv16` | Registered EX2 ctrl           |
| `idex_m_ctrl`   | out | `slv4`  | Registered MEM ctrl           |
| `idex_wb_ctrl`  | out | `slv5`  | Registered WB ctrl            |

- **Tests (`tb_id_ex1_reg.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Normal latch of all 15 distinct non-zero fields (173 bits total).
  - **T02** flush='1' zeroes all outputs next edge.
  - **T03** clr='1' zeroes all outputs next edge.
  - **T04** Back-to-back updates after flush.

---

### 6.5 Control, Hazard, Interrupt & Forwarding (`src/control/` · `tb/control/`)

<a id="CTL-01"></a>

### CTL-01 · `hazard_unit` — Wave 4 · 2.5 %

|                           |                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Source file**           | `src/control/hazard_unit.vhd`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| **Testbench**             | `tb/control/tb_hazard_unit.vhd` — tests T01..T13                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| **Report**                | `reports/hazard_unit.md`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| **Gate**                  | `TB_RESULT hazard_unit PASS` + synth clean                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| **Interface at a glance** | **IN (27):** `ifid_valid[sl]`, `use_hold[sl]`, `wait_imm[sl]`, `ret_hold[sl]`, `hlt_active[sl]`, `swap_state[sl]`, `uses_rs1[sl]`, `uses_rs2[sl]`, `is_2w[sl]`, `is_swap[sl]`, `is_ret[sl]`, `is_int[sl]`, `is_hlt[sl]`, `id_rsrc1[slv3]`, `id_rsrc2[slv3]`, `idex_valid[sl]`, `idex_m2r[sl]`, `idex_rd[slv3]`, `e1e2_valid[sl]`, `e1e2_m2r[sl]`, `e1e2_rd[slv3]`, `mem_op[sl]`, `taken[sl]`, `drain[sl]`, `vec_sel[sl]`, `freeze[sl]`, `hwint_inject[sl]`<br>**OUT (9):** `id_stall[sl]`, `pc_en[sl]`, `if_id_en[sl]`, `if_id_flush[sl]`, `id_flush[sl]`, `hold_latch[sl]`, `w1_en[sl]`, `swap_adv[sl]`, `safe_for_hwint[sl]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 3 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/control/hazard_unit.vhd` — only `entity hazard_unit` + `architecture rtl of hazard_unit`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/control/tb_hazard_unit.vhd` — self-checking, implements **every** test T01..T13, prints exactly one `TB_RESULT hazard_unit PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT hazard_unit PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 hazard_unit` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/control/hazard_unit.vhd`, `tb/control/tb_hazard_unit.vhd`, `reports/hazard_unit.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `CTL-01` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Purely combinational hazard & pipeline-flow controller. Detects 2-stage load-use hazards (ID/EX1 and EX1/EX2), gates SWAP advancement (swap_adv), and drives id_stall, pc_en, if_id_en, if_id_flush, id_flush, hold_latch, w1_en, and safe_for_hwint.
- **Exact Combinational Equations (Normative):**
  - eff_valid = ifid_valid or use_hold
  - word1_capture = eff_valid and is_2w and (not wait_imm) and (not swap_state) and (not ret_hold) and (not hlt_active) and (not freeze) and (not taken)
  - lu_ex1 = idex_valid and idex_m2r and ((uses_rs1 and (idex_rd = id_rsrc1)) or (uses_rs2 and (idex_rd = id_rsrc2)))
  - lu_ex2 = e1e2_valid and e1e2_m2r and ((uses_rs1 and (e1e2_rd = id_rsrc1)) or (uses_rs2 and (e1e2_rd = id_rsrc2)))
  - id_stall = eff_valid and (not word1_capture) and (not swap_state) and (not hwint_inject) and (not taken) and (lu_ex1 or lu_ex2)
  - swap_uop1_fire = eff_valid and is_swap and (not swap_state) and (not wait_imm) and (not id_stall) and (not ret_hold) and (not hlt_active) and (not freeze) and (not taken)
  - swap_adv = swap_uop1_fire
  - w1_en = word1_capture
  - id_ret_int_now = eff_valid and (is_ret or is_int) and (not wait_imm) and (not id_stall) and (not ret_hold) and (not hlt_active) and (not freeze) and (not taken)
  - id_hlt_now = eff_valid and is_hlt and (not wait_imm) and (not id_stall) and (not ret_hold) and (not hlt_active) and (not freeze) and (not taken)
  - fetch_block = id_stall or swap_uop1_fire or mem_op or ret_hold or id_ret_int_now or hlt_active or id_hlt_now or freeze or vec_sel
  - pc_en = not fetch_block (Note: pc_unit gives load_q and taken higher priority than pc_en)
  - if_id_en = not (id_stall or swap_uop1_fire)
  - if_id_flush = taken or mem_op or ret_hold or id_ret_int_now or hlt_active or id_hlt_now or freeze or vec_sel or drain (Note: if id_stall or swap_uop1_fire is '1', hold_latch captures ram_q into Inst Hold so no instruction is lost!)
  - hold_latch = (id_stall or swap_uop1_fire) and ifid_valid and (not use_hold) and (not taken)
  - id_flush = (taken or id_stall or word1_capture or (not eff_valid) or ret_hold or hlt_active) and (not hwint_inject)
  - safe_for_hwint = (not wait_imm) and (not swap_state) and (not ret_hold) and (not hlt_active) and (not (eff_valid and (is_2w or is_swap or is_ret or is_int or is_hlt)))
- **Ports:**

| Port             | Dir | Type   | Signal brief                           |
| ---------------- | --- | ------ | -------------------------------------- |
| `ifid_valid`     | in  | `sl`   | Valid bit from if_id_reg               |
| `use_hold`       | in  | `sl`   | Skid active from issue_fsm             |
| `wait_imm`       | in  | `sl`   | Waiting for Word 2 from issue_fsm      |
| `ret_hold`       | in  | `sl`   | RET/RTI/INT hold active from issue_fsm |
| `hlt_active`     | in  | `sl`   | HLT active from issue_fsm              |
| `swap_state`     | in  | `sl`   | '1' = SWAP μOp2 from swap_sequencer    |
| `uses_rs1`       | in  | `sl`   | From decoder                           |
| `uses_rs2`       | in  | `sl`   | From decoder                           |
| `is_2w`          | in  | `sl`   | From decoder                           |
| `is_swap`        | in  | `sl`   | From decoder                           |
| `is_ret`         | in  | `sl`   | From decoder                           |
| `is_int`         | in  | `sl`   | From decoder                           |
| `is_hlt`         | in  | `sl`   | From decoder                           |
| `id_rsrc1`       | in  | `slv3` | From dec_sel                           |
| `id_rsrc2`       | in  | `slv3` | From dec_sel                           |
| `idex_valid`     | in  | `sl`   | From id_ex1_reg                        |
| `idex_m2r`       | in  | `sl`   | idex_wb_ctrl(W_M2R)                    |
| `idex_rd`        | in  | `slv3` | From id_ex1_reg                        |
| `e1e2_valid`     | in  | `sl`   | From ex1_ex2_reg                       |
| `e1e2_m2r`       | in  | `sl`   | e1e2_wb_ctrl(W_M2R)                    |
| `e1e2_rd`        | in  | `slv3` | From ex1_ex2_reg                       |
| `mem_op`         | in  | `sl`   | Active MEM stage access                |
| `taken`          | in  | `sl`   | Branch taken from branch_unit          |
| `drain`          | in  | `sl`   | From int_reset_fsm                     |
| `vec_sel`        | in  | `sl`   | From int_reset_fsm                     |
| `freeze`         | in  | `sl`   | From int_reset_fsm                     |
| `hwint_inject`   | in  | `sl`   | From int_reset_fsm                     |
| `id_stall`       | out | `sl`   | Load-use stall active                  |
| `pc_en`          | out | `sl`   | Sequential PC increment enable         |
| `if_id_en`       | out | `sl`   | if_id_reg enable                       |
| `if_id_flush`    | out | `sl`   | if_id_reg valid flush                  |
| `id_flush`       | out | `sl`   | ctrl_flush bubble select               |
| `hold_latch`     | out | `sl`   | Capture ram_q into Inst Hold           |
| `w1_en`          | out | `sl`   | Capture Word 1 into Word-1 Reg         |
| `swap_adv`       | out | `sl`   | Advance swap_sequencer uop0 -> uop1    |
| `safe_for_hwint` | out | `sl`   | Safe-point flag to int_reset_fsm       |

- **Tests (`tb_hazard_unit.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Normal flow (pc_en=1, if_id_en=1, all stalls/flushes=0).
  - **T02** Load-use hit in ID/EX1 (on rsrc1, on rsrc2, including R0) asserts id_stall, hold_latch, id_flush, drops pc_en/if_id_en.
  - **T03** Load-use hit in EX1/EX2 asserts id_stall.
  - **T04** Non-load (m2r=0) or unused operand (uses_rs=0) does NOT stall.
  - **T05** Word-1 capture asserts w1_en, id_flush, keeps pc_en=1, suppresses id_stall.
  - **T06** SWAP μOp1 asserts swap_adv, hold_latch, drops pc_en/if_id_en; μOp2 resumes fetch.
  - **T07** mem_op drops pc_en and asserts if_id_flush.
  - **T08** taken overrides stalls/holds and asserts if_id_flush + id_flush.
  - **T09** hwint_inject='1' forces id_flush='0' even when eff_valid='0'.
  - **T10** safe_for_hwint is '0' on every unsafe condition (2W, SWAP, RET, INT, HLT).
  - **T11** RET/INT/HLT fetch stop: with `eff_valid='1'`, `wait_imm='0'`, `ret_hold='0'`, `hlt_active='0'`, `is_ret` (then `is_int`, then `is_hlt`) = '1' drops `pc_en` and asserts `if_id_flush`; with `ret_hold='1'` (then `hlt_active='1'`) `pc_en='0'`, `if_id_flush='1'`, `id_flush='1'` regardless of the decoder flags.
  - **T12** `freeze='1'` (then `vec_sel='1'`) drops `pc_en` and asserts `if_id_flush`; `drain='1'` alone asserts `if_id_flush` but leaves `pc_en='1'`; none of the three asserts `id_stall`.
  - **T13** Word 2 in ID: `wait_imm='1'`, `eff_valid='1'`, no hazard -> `id_flush='0'`, `w1_en='0'`, `pc_en='1'` (instruction issues); `wait_imm='1'`, `eff_valid='0'` (MemOp bubble) -> `id_flush='1'`, `id_stall='0'`, `w1_en='0'`.

---

<a id="CTL-02"></a>

### CTL-02 · `issue_fsm` — Wave 4 · 3.0 %

|                           |                                                                                                                                                                                                                                                                                                                                  |
| ------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/control/issue_fsm.vhd`                                                                                                                                                                                                                                                                                                      |
| **Testbench**             | `tb/control/tb_issue_fsm.vhd` — tests T01..T10                                                                                                                                                                                                                                                                                   |
| **Report**                | `reports/issue_fsm.md`                                                                                                                                                                                                                                                                                                           |
| **Gate**                  | `TB_RESULT issue_fsm PASS` (2-bit binary FSM + D-10)                                                                                                                                                                                                                                                                              |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                                                                                                                                                  |
| **Interface at a glance** | **IN (15):** `clk[sl]`, `clr[sl]`, `taken[sl]`, `ifid_valid[sl]`, `id_stall[sl]`, `hold_latch[sl]`, `swap_adv[sl]`, `swap_state[sl]`, `is_2w[sl]`, `is_ret[sl]`, `is_int[sl]`, `is_hlt[sl]`, `freeze[sl]`, `ret_wb_load[sl]`, `vec_pc_load[sl]`<br>**OUT (4):** `wait_imm[sl]`, `ret_hold[sl]`, `hlt_active[sl]`, `use_hold[sl]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 3 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/control/issue_fsm.vhd` — only `entity issue_fsm` + `architecture rtl of issue_fsm`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/control/tb_issue_fsm.vhd` — self-checking, implements **every** test T01..T10, prints exactly one `TB_RESULT issue_fsm PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT issue_fsm PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 issue_fsm` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/control/issue_fsm.vhd`, `tb/control/tb_issue_fsm.vhd`, `reports/issue_fsm.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `CTL-02` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Two-process **2-bit binary-encoded** FSM (`std_logic_vector(1 downto 0)`: `S_NORMAL="00"`, `S_WAIT_IMM="01"`, `S_RET_INT_HOLD="10"`, `S_HALT="11"`) with explicit sensitivity list on `p_comb` and `when others => next_state <= S_NORMAL;` (D-19), tracking Decode-stage multi-cycle states plus the 1-bit `use_hold_reg` skid-register valid flag.
- Definition: `eff_valid = ifid_valid or use_hold_reg` (same equation as `hazard_unit`; `use_hold_reg` is the registered `use_hold` output).
- State Machine (`S_NORMAL="00"`, `S_WAIT_IMM="01"`, `S_RET_INT_HOLD="10"`, `S_HALT="11"`):
  - Priority: clr > taken -> S_NORMAL (also clears use_hold_reg <= '0').
  - From S_NORMAL:
    - If eff_valid and not id_stall and not freeze:
      - If is_hlt = '1' -> S_HALT
      - Elsif is_ret = '1' or is_int = '1' -> S_RET_INT_HOLD
      - Elsif is_2w = '1' and swap_state = '0' -> S_WAIT_IMM
  - From S_WAIT_IMM:
    - Outputs wait_imm <= '1'.
    - When eff_valid = '1' and id_stall = '0' and freeze = '0' -> S_NORMAL (D-10: stays in S_WAIT_IMM on MemOp bubble eff_valid='0' or load-use stall id_stall='1').
  - From S_RET_INT_HOLD:
    - Outputs ret_hold <= '1'.
    - When ret_wb_load = '1' or vec_pc_load = '1' -> S_NORMAL.
  - From S_HALT:
    - Outputs hlt_active <= '1'.
    - Exits only on clr = '1' or taken = '1' (speculative HLT on wrong branch path).
  - use_hold_reg update (on rising clk):
    - If clr = '1' or taken = '1' -> '0'.
    - Elsif hold_latch = '1' -> '1'.
    - Elsif use_hold_reg = '1' and id_stall = '0' and swap_adv = '0' -> '0' (consumed once stall & SWAP μOp1 complete).
- **Ports:**

| Port          | Dir | Type | Signal brief                                   |
| ------------- | --- | ---- | ---------------------------------------------- |
| `clk`         | in  | `sl` | System clock                                   |
| `clr`         | in  | `sl` | Synchronous clear (reset_clr)                  |
| `taken`       | in  | `sl` | Branch taken clears FSM & use_hold             |
| `ifid_valid`  | in  | `sl` | From if_id_reg                                 |
| `id_stall`    | in  | `sl` | From hazard_unit                               |
| `hold_latch`  | in  | `sl` | From hazard_unit                               |
| `swap_adv`    | in  | `sl` | From hazard_unit                               |
| `swap_state`  | in  | `sl` | From swap_sequencer                            |
| `is_2w`       | in  | `sl` | From decoder                                   |
| `is_ret`      | in  | `sl` | From decoder                                   |
| `is_int`      | in  | `sl` | From decoder                                   |
| `is_hlt`      | in  | `sl` | From decoder                                   |
| `freeze`      | in  | `sl` | From int_reset_fsm                             |
| `ret_wb_load` | in  | `sl` | mwb_valid and (ret_en or rti_en) from wb_stage |
| `vec_pc_load` | in  | `sl` | From int_reset_fsm (releases INT hold)         |
| `wait_imm`    | out | `sl` | '1' in S_WAIT_IMM                              |
| `ret_hold`    | out | `sl` | '1' in S_RET_INT_HOLD                          |
| `hlt_active`  | out | `sl` | '1' in S_HALT                                  |
| `use_hold`    | out | `sl` | Registered skid-valid flag (use_hold_reg)      |

- **Tests (`tb_issue_fsm.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Reset enters S_NORMAL, all outputs '0'.
  - **T02** 2W transition S_NORMAL -> S_WAIT_IMM -> S_NORMAL; stays in S_WAIT_IMM when `eff_valid='0'` (`ifid_valid='0'` and `use_hold='0'`, MemOp bubble) or id_stall='1'.
  - **T03** RET enters S_RET_INT_HOLD, released by ret_wb_load.
  - **T04** INT enters S_RET_INT_HOLD, released by vec_pc_load.
  - **T05** HLT enters S_HALT, ignores everything except clr or taken.
  - **T06** taken aborts S_WAIT_IMM, S_RET_INT_HOLD, S_HALT, and use_hold.
  - **T07** use_hold sets on hold_latch, persists while id_stall='1' or swap_adv='1', clears when consumed.
  - **T08** `freeze='1'` or `id_stall='1'` (with `eff_valid='1'`) blocks every `S_NORMAL` exit for `is_hlt`, `is_ret`, `is_int` and `is_2w`; the transition happens on the first cycle in which both are '0'.
  - **T09** `eff_valid = ifid_valid or use_hold_reg`: with `ifid_valid='0'` and `use_hold_reg='1'` an `is_2w` instruction enters `S_WAIT_IMM`; with both '0' the FSM stays in `S_NORMAL`.
  - **T10** Priority from `S_NORMAL`: `is_hlt` beats `is_ret`/`is_int`, which beat `is_2w`; `is_2w='1'` with `swap_state='1'` does NOT enter `S_WAIT_IMM`.

---

<a id="CTL-03"></a>

### CTL-03 · `swap_sequencer` — Wave 4 · 2.0 %

|                           |                                                                                                               |
| ------------------------- | ------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/control/swap_sequencer.vhd`                                                                              |
| **Testbench**             | `tb/control/tb_swap_sequencer.vhd` — tests T01..T06                                                           |
| **Report**                | `reports/swap_sequencer.md`                                                                                   |
| **Gate**                  | `TB_RESULT swap_sequencer PASS` (1-bit binary FSM)                                                            |
| **Needs**                 | `proc_pkg` only                                                                                               |
| **Interface at a glance** | **IN (5):** `clk[sl]`, `clr[sl]`, `taken[sl]`, `swap_in[sl]`, `swap_adv[sl]`<br>**OUT (1):** `swap_state[sl]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 3 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/control/swap_sequencer.vhd` — only `entity swap_sequencer` + `architecture rtl of swap_sequencer`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/control/tb_swap_sequencer.vhd` — self-checking, implements **every** test T01..T06, prints exactly one `TB_RESULT swap_sequencer PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT swap_sequencer PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 swap_sequencer` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/control/swap_sequencer.vhd`, `tb/control/tb_swap_sequencer.vhd`, `reports/swap_sequencer.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `CTL-03` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Two-process **1-bit binary-encoded** 2-state FSM (`std_logic`: `S_UOP0='0'`, `S_UOP1='1'`) with explicit sensitivity list on `p_comb` and `when others => next_state <= S_UOP0;` (D-19).
- Transitions:
  - clr='1' or taken='1' -> S_UOP0.
  - S_UOP0: swap_state <= '0'. If swap_in='1' and swap_adv='1' and taken='0' -> S_UOP1.
  - S_UOP1: swap_state <= '1'. Unconditionally -> S_UOP0 next cycle.
- **Ports:**

| Port         | Dir | Type | Signal brief                                              |
| ------------ | --- | ---- | --------------------------------------------------------- |
| `clk`        | in  | `sl` | System clock                                              |
| `clr`        | in  | `sl` | Synchronous clear (reset_clr)                             |
| `taken`      | in  | `sl` | Branch taken aborts to S_UOP0                             |
| `swap_in`    | in  | `sl` | is_swap from decoder                                      |
| `swap_adv`   | in  | `sl` | Advance enable from hazard_unit                           |
| `swap_state` | out | `sl` | '0'=μOp1, '1'=μOp2 (drives decoder, dec_sel, hazard_unit) |

- **Tests (`tb_swap_sequencer.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Reset -> S_UOP0 (0).
  - **T02** swap_in=1, swap_adv=0 stays 0.
  - **T03** swap_in=1, swap_adv=1 transitions to 1 for exactly 1 cycle then returns to 0.
  - **T04** taken=1 during S_UOP0 blocks transition; taken=1 during S_UOP1 returns to 0.
  - **T05** clr=1 returns to 0.
  - **T06** `swap_in='0'` with `swap_adv='1'` stays in S_UOP0 (`swap_adv` alone never advances the FSM).

---

<a id="CTL-04"></a>

### CTL-04 · `int_reset_fsm` — Wave 4 · 3.5 %

|                           |                                                                                                                                                                                                                                                                                                                            |
| ------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/control/int_reset_fsm.vhd`                                                                                                                                                                                                                                                                                            |
| **Testbench**             | `tb/control/tb_int_reset_fsm.vhd` — tests T01..T07                                                                                                                                                                                                                                                                         |
| **Report**                | `reports/int_reset_fsm.md`                                                                                                                                                                                                                                                                                                 |
| **Gate**                  | `TB_RESULT int_reset_fsm PASS` (all 12 binary states + Mealy freeze)                                                                                                                                                                                                                                                     |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                                                                                                                                            |
| **Interface at a glance** | **IN (8):** `clk[sl]`, `rst_sync[sl]`, `intr_pulse[sl]`, `soft_int_en[sl]`, `hw_int_en[sl]`, `int_idx[sl]`, `safe_for_hwint[sl]`, `pipe_empty[sl]`<br>**OUT (9):** `reset_clr[sl]`, `drain[sl]`, `freeze[sl]`, `vec_sel[sl]`, `vec_type[slv2]`, `saved_idx[sl]`, `vec_pc_load[sl]`, `hwint_pcsave[sl]`, `hwint_inject[sl]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 3 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/control/int_reset_fsm.vhd` — only `entity int_reset_fsm` + `architecture rtl of int_reset_fsm`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/control/tb_int_reset_fsm.vhd` — self-checking, implements **every** test T01..T07, prints exactly one `TB_RESULT int_reset_fsm PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT int_reset_fsm PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 int_reset_fsm` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/control/int_reset_fsm.vhd`, `tb/control/tb_int_reset_fsm.vhd`, `reports/int_reset_fsm.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `CTL-04` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Two-process **4-bit binary-encoded** 12-state Reset / Soft-INT / Safe-Drain HWINT sequencer (`std_logic_vector(3 downto 0)`: `S_RST0="0000"`, `S_RST1="0001"`, `S_RUN="0010"`, `S_INT_VEC="0011"`, `S_VEC_LOAD="0100"`, `S_DRAIN="0101"`, `S_T0="0110"`, `S_T1="0111"`, `S_T2="1000"`, `S_T3="1001"`, `S_T4="1010"`, `S_T5="1011"`) with explicit sensitivity list on `p_comb` and `when others => next_state <= S_RST0;` (D-19). Also holds internal 1-bit registers `intr_pending` and `saved_idx_reg`.
- **Internal Registers (on rising clk):**
  - `intr_pending`: cleared when `rst_sync = '1'`; else if `intr_pulse = '1'` then `'1'` (takes priority over acceptance clear so back-to-back pulses are not lost — D-20); `elsif state = S_RUN and soft_int_en = '0' and intr_pending = '1' and safe_for_hwint = '1'` then `'0'`.
  - `saved_idx_reg`: cleared on `rst_sync = '1'`; latches `int_idx` on `S_RUN` when `soft_int_en = '1'`.
- State Output & Transition Table (Exact Match to `src/control/int_reset_fsm.vhd`):

| State        | Outputs (`'1'` / value; all others `'0'`)                                                                                                       | Next state                                                                                                       |
| ------------ | ----------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| `S_RST0`     | `reset_clr='1'`, `freeze='1'`, `vec_sel='1'`, `vec_type="00"`                                                                                   | `S_RST0` if `rst_sync='1'` else `S_RST1`                                                                         |
| `S_RST1`     | `vec_pc_load='1'`, `freeze='1'`                                                                                                                 | `S_RUN`                                                                                                          |
| `S_RUN`      | `freeze='1'` (Mealy, D-20) when `soft_int_en='0'` and `intr_pending='1'` and `safe_for_hwint='1'`; otherwise all `'0'`                          | `S_INT_VEC` if `soft_int_en='1'`; elsif `intr_pending='1'` and `safe_for_hwint='1'` then `S_DRAIN`; else `S_RUN` |
| `S_INT_VEC`  | `vec_sel='1'`, `vec_type="10"`, `freeze='1'`                  | `S_VEC_LOAD`                                                                                                     |
| `S_VEC_LOAD` | `vec_pc_load='1'`, `freeze='1'`                               | `S_RUN`                                                                                                          |
| `S_DRAIN`    | `drain='1'`, `freeze='1'`                                     | `S_T0` if `pipe_empty='1'` else `S_DRAIN`                                                                        |
| `S_T0`       | `hwint_pcsave='1'`, `freeze='1'`                              | `S_T1`                                                                                                           |
| `S_T1`       | `hwint_inject='1'`, `freeze='1'`                              | `S_T2`                                                                                                           |
| `S_T2`       | `freeze='1'`                                                  | `S_T3`                                                                                                           |
| `S_T3`       | `freeze='1'`                                                  | `S_T4`                                                                                                           |
| `S_T4`       | `freeze='1'`                                                  | `S_T5`                                                                                                           |
| `S_T5`       | `vec_sel='1'`, `vec_type="01"`, `freeze='1'`                  | `S_VEC_LOAD`                                                                                                     |

> **Note:** rst_sync = '1' in any state forces state <= S_RST0 on the rising edge (acts as the synchronous clr of this FSM).

- **Ports:**

| Port             | Dir | Type   | Signal brief                                             |
| ---------------- | --- | ------ | -------------------------------------------------------- |
| `clk`            | in  | `sl`   | System clock                                             |
| `rst_sync`       | in  | `sl`   | Synchronized external reset (input_sync output)          |
| `intr_pulse`     | in  | `sl`   | 1-cycle interrupt pulse from edge_detect                 |
| `soft_int_en`    | in  | `sl`   | e2m_valid and e2m_m_ctrl(M_SINT)                         |
| `hw_int_en`      | in  | `sl`   | e2m_valid and e2m_m_ctrl(M_HINT) (monitored/trace port; tied `'0'` in `processor.vhd`) |
| `int_idx`        | in  | `sl`   | e2m_int_idx from EX2/MEM                                 |
| `safe_for_hwint` | in  | `sl`   | Safe-point flag from hazard_unit                         |
| `pipe_empty`     | in  | `sl`   | Pipeline drained flag from top-level                     |
| `reset_clr`      | out | `sl`   | Global synchronous clear to all processor blocks         |
| `drain`          | out | `sl`   | Drain phase active                                       |
| `freeze`         | out | `sl`   | Freezes fetch & squashes IF/ID                           |
| `vec_sel`        | out | `sl`   | Selects vector address on ram_addr_mux                   |
| `vec_type`       | out | `slv2` | "00" RST, "01" HWINT, "10" Soft INT                      |
| `saved_idx`      | out | `sl`   | Latched INT index (0 or 1) to vector_gen                 |
| `vec_pc_load`    | out | `sl`   | Loads PC <= q[11:0] & clears INT hold                    |
| `hwint_pcsave`   | out | `sl`   | Captures PC into ifid_pc_ret in S_T0                     |
| `hwint_inject`   | out | `sl`   | Injects HWINT into ID decoder in S_T1                    |

- **Tests (`tb_int_reset_fsm.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Reset sequence S_RST0 (held while rst_sync=1) -> S_RST1 -> S_RUN, checking every output on every cycle.
  - **T02** Soft INT 0 and INT 1: S_RUN -> S_INT_VEC (vec_type=10, saved_idx=0/1) -> S_VEC_LOAD -> S_RUN.
  - **T03** HWINT while safe=0: latches intr_pending, waits until safe=1, then S_DRAIN waits while pipe_empty=0, then steps S_T0 -> S_T1 -> S_T2 -> S_T3 -> S_T4 -> S_T5 -> S_VEC_LOAD -> S_RUN verifying exact outputs every cycle.
  - **T04** rst_sync=1 mid-S_T3 immediately returns to S_RST0 and clears intr_pending.
  - **T05** Simultaneous soft_int_en=1 and intr_pending=1, safe=1: soft_int_en wins (S_INT_VEC) and intr_pending remains latched until returning to S_RUN.
  - **T06** `intr_pulse='1'` while `rst_sync='1'` is not latched: after reset is released `intr_pending` is '0' and the FSM goes S_RST0 -> S_RST1 -> S_RUN without entering S_DRAIN.
  - **T07** `hw_int_en` is a monitor-only input: toggling it in every state changes no output and no state transition.

---

<a id="CTL-05"></a>

### CTL-05 · `vector_gen` — Wave 4 · 1.5 %

|                           |                                                                                 |
| ------------------------- | ------------------------------------------------------------------------------- |
| **Source file**           | `src/control/vector_gen.vhd`                                                    |
| **Testbench**             | `tb/control/tb_vector_gen.vhd` — tests T01..T05                                 |
| **Report**                | `reports/vector_gen.md`                                                         |
| **Gate**                  | `TB_RESULT vector_gen PASS` + synth clean                                       |
| **Needs**                 | `proc_pkg` only                                                                 |
| **Interface at a glance** | **IN (2):** `vec_type[slv2]`, `saved_idx[sl]`<br>**OUT (1):** `vec_addr[slv12]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 3 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/control/vector_gen.vhd` — only `entity vector_gen` + `architecture rtl of vector_gen`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/control/tb_vector_gen.vhd` — self-checking, implements **every** test T01..T05, prints exactly one `TB_RESULT vector_gen PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT vector_gen PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 vector_gen` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/control/vector_gen.vhd`, `tb/control/tb_vector_gen.vhd`, `reports/vector_gen.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `CTL-05` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Purely combinational 12-bit vector table address generator (00 -> 0x000, 01 -> 0x001, 10 -> 0x002 when saved_idx='0' else 0x003, 11 -> 0x000).
- **Ports:**

| Port        | Dir | Type    | Signal brief                              |
| ----------- | --- | ------- | ----------------------------------------- |
| `vec_type`  | in  | `slv2`  | From int_reset_fsm                        |
| `saved_idx` | in  | `sl`    | Latched INT index (0 or 1)                |
| `vec_addr`  | out | `slv12` | 12-bit RAM vector address to ram_addr_mux |

- **Tests (`tb_vector_gen.vhd`)** — every test below must be implemented and print PASS:
  - **T01** 00 -> 0x000.
  - **T02** 01 -> 0x001.
  - **T03** 10, idx=0 -> 0x002.
  - **T04** 10, idx=1 -> 0x003.
  - **T05** 11 -> 0x000.

---

<a id="CTL-06"></a>

### CTL-06 · `fwd_unit` — Wave 4 · 2.5 %

|                           |                                                                                                                                                                                                                                                                                                                                                           |
| ------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/control/fwd_unit.vhd`                                                                                                                                                                                                                                                                                                                                |
| **Testbench**             | `tb/control/tb_fwd_unit.vhd` — tests T01..T06                                                                                                                                                                                                                                                                                                             |
| **Report**                | `reports/fwd_unit.md`                                                                                                                                                                                                                                                                                                                                     |
| **Gate**                  | `TB_RESULT fwd_unit PASS` (R0 + D-11 verified)                                                                                                                                                                                                                                                                                                            |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                                                                                                                                                                           |
| **Interface at a glance** | **IN (16):** `idex_rsrc1[slv3]`, `idex_rsrc2[slv3]`, `idex_uses_rs1[sl]`, `idex_uses_rs2[sl]`, `idex_no_fwd_ex1[sl]`, `e1e2_valid[sl]`, `e1e2_reg_w[sl]`, `e1e2_m2r[sl]`, `e1e2_rd[slv3]`, `e2m_valid[sl]`, `e2m_reg_w[sl]`, `e2m_m2r[sl]`, `e2m_rd[slv3]`, `mwb_valid[sl]`, `mwb_reg_w[sl]`, `mwb_rd[slv3]`<br>**OUT (2):** `fwd_a[slv2]`, `fwd_b[slv2]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 3 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/control/fwd_unit.vhd` — only `entity fwd_unit` + `architecture rtl of fwd_unit`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/control/tb_fwd_unit.vhd` — self-checking, implements **every** test T01..T06, prints exactly one `TB_RESULT fwd_unit PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT fwd_unit PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 fwd_unit` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/control/fwd_unit.vhd`, `tb/control/tb_fwd_unit.vhd`, `reports/fwd_unit.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `CTL-06` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Purely combinational EX1 forwarding controller (newest producer first). R0 is a valid forwarding target (never suppressed). idex_no_fwd_ex1 = '1' suppresses ONLY EX1/EX2 (01) forwarding (D-11), allowing EX2/MEM (10) and WB (11) forwarding for SWAP μOp2!
- Exact Priority per Operand k (k = 1 -> fwd_a, k = 2 -> fwd_b):
  - 1. If idex_uses_rsk = '1' and idex_no_fwd_ex1 = '0' and e1e2_valid = '1' and e1e2_reg_w = '1' and e1e2_m2r = '0' and e1e2_rd = idex_rsrck -> "01" (FWD_E1E2).
  - 2. Elsif idex_uses_rsk = '1' and e2m_valid = '1' and e2m_reg_w = '1' and e2m_m2r = '0' and e2m_rd = idex_rsrck -> "10" (FWD_E2M).
  - 3. Elsif idex_uses_rsk = '1' and mwb_valid = '1' and mwb_reg_w = '1' and mwb_rd = idex_rsrck -> "11" (FWD_WB, loads allowed!).
  - 4. Else -> "00" (FWD_IDEX).
- **Ports:**

| Port              | Dir | Type   | Signal brief                               |
| ----------------- | --- | ------ | ------------------------------------------ |
| `idex_rsrc1`      | in  | `slv3` | EX1 operand 1 register                     |
| `idex_rsrc2`      | in  | `slv3` | EX1 operand 2 register                     |
| `idex_uses_rs1`   | in  | `sl`   | EX1 uses operand 1                         |
| `idex_uses_rs2`   | in  | `sl`   | EX1 uses operand 2                         |
| `idex_no_fwd_ex1` | in  | `sl`   | Blocks EX1/EX2 forwarding only (SWAP μOp2) |
| `e1e2_valid`      | in  | `sl`   | EX2 valid                                  |
| `e1e2_reg_w`      | in  | `sl`   | EX2 RegWrite                               |
| `e1e2_m2r`        | in  | `sl`   | EX2 Mem2Reg (blocks non-ready loads)       |
| `e1e2_rd`         | in  | `slv3` | EX2 destination reg                        |
| `e2m_valid`       | in  | `sl`   | MEM valid                                  |
| `e2m_reg_w`       | in  | `sl`   | MEM RegWrite                               |
| `e2m_m2r`         | in  | `sl`   | MEM Mem2Reg (blocks non-ready loads)       |
| `e2m_rd`          | in  | `slv3` | MEM destination reg                        |
| `mwb_valid`       | in  | `sl`   | WB valid                                   |
| `mwb_reg_w`       | in  | `sl`   | WB RegWrite                                |
| `mwb_rd`          | in  | `slv3` | WB destination reg                         |
| `fwd_a`           | out | `slv2` | Forward select for ALU operand A           |
| `fwd_b`           | out | `slv2` | Forward select for ALU operand B           |

- **Tests (`tb_fwd_unit.vhd`)** — every test below must be implemented and print PASS:
  - **T01** No match -> 00.
  - **T02** Individual hits from EX1/EX2 (01), EX2/MEM (10), WB (11), including R0.
  - **T03** Multi-stage match priority: 01 > 10 > 11.
  - **T04** e1e2_m2r=1 and e2m_m2r=1 suppress 01/10 (falls through to older match or 00); WB still forwards loads (11).
  - **T05** idex_no_fwd_ex1=1 blocks 01 while still allowing 10 and 11 (D-11).
  - **T06** uses_rs=0 or valid=0 or reg_w=0 forces 00.

---

### 6.6 Execute 1 Stage (`src/execute1/` · `tb/execute1/`)

<a id="EX1-01"></a>

### EX1-01 · `alu_ctrl` — Wave 3 · 1.5 %

|                           |                                                             |
| ------------------------- | ----------------------------------------------------------- |
| **Source file**           | `src/execute1/alu_ctrl.vhd`                                 |
| **Testbench**             | `tb/execute1/tb_alu_ctrl.vhd` — tests T01..T02              |
| **Report**                | `reports/alu_ctrl.md`                                       |
| **Gate**                  | `TB_RESULT alu_ctrl PASS` + synth clean                     |
| **Needs**                 | `proc_pkg` only                                             |
| **Interface at a glance** | **IN (1):** `alu_op[slv4]`<br>**OUT (1):** `alu_func[slv4]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 2 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/execute1/alu_ctrl.vhd` — only `entity alu_ctrl` + `architecture rtl of alu_ctrl`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/execute1/tb_alu_ctrl.vhd` — self-checking, implements **every** test T01..T02, prints exactly one `TB_RESULT alu_ctrl PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT alu_ctrl PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 alu_ctrl` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/execute1/alu_ctrl.vhd`, `tb/execute1/tb_alu_ctrl.vhd`, `reports/alu_ctrl.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `EX1-01` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Combinational 4-bit ALU operation decoder (alu_op -> alu_func; maps valid ALU_ADD..ALU_INC 1:1, maps invalid/reserved codes safely to ALU_PSA).
- **Ports:**

| Port       | Dir | Type   | Signal brief              |
| ---------- | --- | ------ | ------------------------- |
| `alu_op`   | in  | `slv4` | idex_ex1_ctrl(6 downto 3) |
| `alu_func` | out | `slv4` | Decoded function to alu   |

- **Tests (`tb_alu_ctrl.vhd`)** — every test below must be implemented and print PASS:
  - **T01** All 9 valid ALU\_\* codes map cleanly.
  - **T02** All 7 unused codes (1001–1111) map to ALU_PSA.

---

<a id="EX1-02"></a>

### EX1-02 · `alu` — Wave 3 · 3.0 %

|                           |                                                                                                              |
| ------------------------- | ------------------------------------------------------------------------------------------------------------ |
| **Source file**           | `src/execute1/alu.vhd`                                                                                       |
| **Testbench**             | `tb/execute1/tb_alu.vhd` — tests T01..T08                                                                    |
| **Report**                | `reports/alu.md`                                                                                             |
| **Gate**                  | `TB_RESULT alu PASS` (all 9 ops + Z,N,C edge cases)                                                          |
| **Needs**                 | `proc_pkg` only                                                                                              |
| **Interface at a glance** | **IN (3):** `a[slv32]`, `b[slv32]`, `alu_func[slv4]`<br>**OUT (4):** `res[slv32]`, `z[sl]`, `n[sl]`, `c[sl]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 2 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/execute1/alu.vhd` — only `entity alu` + `architecture rtl of alu`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/execute1/tb_alu.vhd` — self-checking, implements **every** test T01..T08, prints exactly one `TB_RESULT alu PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT alu PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 alu` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/execute1/alu.vhd`, `tb/execute1/tb_alu.vhd`, `reports/alu.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `EX1-02` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Purely combinational 32-bit ALU with Z, N, C flag outputs.
- **Exact Operations:**
  - ALU_ADD: tmp33 = ('0' & unsigned(a)) + ('0' & unsigned(b)); res = tmp33(31 downto 0); c = tmp33(32).
  - ALU_SUB: tmp33 = ('0' & unsigned(a)) - ('0' & unsigned(b)); res = tmp33(31 downto 0); c = tmp33(32) ('1' iff unsigned borrow a < b).
  - ALU_AND: res = a and b; c = '0'.
  - ALU_NOT: res = not a; c = '0'.
  - ALU_SHL: shamt = to_integer(unsigned(b(4 downto 0))); res = std_logic_vector(shift_left(unsigned(a), shamt)); c = '0' if shamt = 0 else a(32 - shamt).
  - ALU_SHR: shamt = to_integer(unsigned(b(4 downto 0))); res = std_logic_vector(shift_right(unsigned(a), shamt)); c = '0'.
  - ALU_PSA: res = a; c = '0'.
  - ALU_PSB: res = b; c = '0'.
  - ALU_INC: tmp33 = ('0' & unsigned(a)) + 1; res = tmp33(31 downto 0); c = tmp33(32).
  - Common flags: z = '1' when res = x"00000000" else '0'; n = res(31).
- **Implementation Note (`src/execute1/alu.vhd`, D-22):** bit-exact with the equations above, implemented using a shared single 33-bit arithmetic+logic carry chain (34-bit `ext_a`/`ext_b` with LSB `arith_cin` injection folding ADD/SUB/INC/AND/NOT/PSA/PSB) and a unified 33-bit bit-reversed 3-stage radix barrel shifter (`shamt(4)`, `shamt(3 downto 2)`, `shamt(1 downto 0)`) folding SHL (carry at `sh3(0)`) and SHR.
- **Ports:**

| Port       | Dir | Type    | Signal brief                                       |
| ---------- | --- | ------- | -------------------------------------------------- |
| `a`        | in  | `slv32` | Forwarded operand A (a_fwd)                        |
| `b`        | in  | `slv32` | ALU SrcB mux output (b_fwd or imm32)               |
| `alu_func` | in  | `slv4`  | Function code from alu_ctrl                        |
| `res`      | out | `slv32` | 32-bit ALU result                                  |
| `z`        | out | `sl`    | Zero flag (res = 0)                                |
| `n`        | out | `sl`    | Negative flag (res(31))                            |
| `c`        | out | `sl`    | Carry / unsigned borrow / SHL last shifted-out bit |

- **Tests (`tb_alu.vhd`)** — every test below must be implemented and print PASS:
  - **T01** ADD normal, zero, negative, overflow carry (0xFFFFFFFF + 1 => res=0, Z=1, N=0, C=1).
  - **T02** SUB equal (Z=1, C=0), a>b (C=0), a<b (C=1, N=1).
  - **T03** AND non-zero & zero.
  - **T04** NOT 0x00000000, 0xFFFFFFFF, 0xA5A55A5A.
  - **T05** INC normal, 0x7FFFFFFF -> 0x80000000 (N=1, C=0), 0xFFFFFFFF -> 0 (Z=1, C=1).
  - **T06** SHL shamt=0 (C=0), shamt=1 (C=a(31)), shamt=4 (C=a(28)), shamt=31 (C=a(1)), ignores b(31 downto 5).
  - **T07** SHR shamt=0, 1, 4, 31 (logical zero-fill, C=0).
  - **T08** PSA and PSB.

---

<a id="EX1-03"></a>

### EX1-03 · `ex1_ex2_reg` — Wave 2 · 2.0 %

|                           |                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Source file**           | `src/execute1/ex1_ex2_reg.vhd`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| **Testbench**             | `tb/execute1/tb_ex1_ex2_reg.vhd` — tests T01..T03                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| **Report**                | `reports/ex1_ex2_reg.md`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| **Gate**                  | `TB_RESULT ex1_ex2_reg PASS` + synth clean                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| **Interface at a glance** | **IN (16):** `clk[sl]`, `clr[sl]`, `flush[sl]`, `ex1_res_in[slv32]`, `b_fwd_in[slv32]`, `imm32_in[slv32]`, `pc_ret_in[slv32]`, `z_in[sl]`, `n_in[sl]`, `c_in[sl]`, `rd_in[slv3]`, `int_idx_in[sl]`, `valid_in[sl]`, `ex2_ctrl_in[slv16]`, `m_ctrl_in[slv4]`, `wb_ctrl_in[slv5]`<br>**OUT (13):** `e1e2_res[slv32]`, `e1e2_b_fwd[slv32]`, `e1e2_imm32[slv32]`, `e1e2_pc_ret[slv32]`, `e1e2_z[sl]`, `e1e2_n[sl]`, `e1e2_c[sl]`, `e1e2_rd[slv3]`, `e1e2_int_idx[sl]`, `e1e2_valid[sl]`, `e1e2_ex2_ctrl[slv16]`, `e1e2_m_ctrl[slv4]`, `e1e2_wb_ctrl[slv5]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 1 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/execute1/ex1_ex2_reg.vhd` — only `entity ex1_ex2_reg` + `architecture rtl of ex1_ex2_reg`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/execute1/tb_ex1_ex2_reg.vhd` — self-checking, implements **every** test T01..T03, prints exactly one `TB_RESULT ex1_ex2_reg PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT ex1_ex2_reg PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 ex1_ex2_reg` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/execute1/ex1_ex2_reg.vhd`, `tb/execute1/tb_ex1_ex2_reg.vhd`, `reports/ex1_ex2_reg.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `EX1-03` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** 161-bit EX1/EX2 pipeline register. Always advances on rising `clk`. Controlled by generic `DATAPATH_RESET` (D-21):
  - `DATAPATH_RESET = true` (default): synchronous `clr` (`reset_clr`) or `flush` (`taken`) zeroes all fields.
  - `DATAPATH_RESET = false` (used in `processor.vhd`): `clr`/`flush` zeroes **only** `valid_r`; all other fields unconditionally latch their inputs each rising edge (relying on D-03 valid gating).
- **Generics:** `DATAPATH_RESET : boolean := true`.
- **Ports:**

| Port            | Dir | Type    | Signal brief                          |
| --------------- | --- | ------- | ------------------------------------- |
| `clk`           | in  | `sl`    | System clock                          |
| `clr`           | in  | `sl`    | Synchronous clear (reset_clr)         |
| `flush`         | in  | `sl`    | Branch flush (taken)                  |
| `ex1_res_in`    | in  | `slv32` | Selected EX1 result (alu or in_port)  |
| `b_fwd_in`      | in  | `slv32` | Forwarded operand B (for STD EA base) |
| `imm32_in`      | in  | `slv32` | Immediate / offset / branch target    |
| `pc_ret_in`     | in  | `slv32` | Return PC                             |
| `z_in`          | in  | `sl`    | ALU Z flag                            |
| `n_in`          | in  | `sl`    | ALU N flag                            |
| `c_in`          | in  | `sl`    | ALU C flag                            |
| `rd_in`         | in  | `slv3`  | Destination reg                       |
| `int_idx_in`    | in  | `sl`    | Software INT index                    |
| `valid_in`      | in  | `sl`    | Pipeline valid bit                    |
| `ex2_ctrl_in`   | in  | `slv16` | EX2 control word                      |
| `m_ctrl_in`     | in  | `slv4`  | MEM control word                      |
| `wb_ctrl_in`    | in  | `slv5`  | WB control word                       |
| `e1e2_res`      | out | `slv32` | Registered EX1 result                 |
| `e1e2_b_fwd`    | out | `slv32` | Registered B_fwd                      |
| `e1e2_imm32`    | out | `slv32` | Registered Imm32                      |
| `e1e2_pc_ret`   | out | `slv32` | Registered PC_ret                     |
| `e1e2_z`        | out | `sl`    | Registered Z                          |
| `e1e2_n`        | out | `sl`    | Registered N                          |
| `e1e2_c`        | out | `sl`    | Registered C                          |
| `e1e2_rd`       | out | `slv3`  | Registered Rd                         |
| `e1e2_int_idx`  | out | `sl`    | Registered Int_Idx                    |
| `e1e2_valid`    | out | `sl`    | Registered Valid                      |
| `e1e2_ex2_ctrl` | out | `slv16` | Registered EX2 ctrl                   |
| `e1e2_m_ctrl`   | out | `slv4`  | Registered MEM ctrl                   |
| `e1e2_wb_ctrl`  | out | `slv5`  | Registered WB ctrl                    |

- **Tests (`tb_ex1_ex2_reg.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Normal latch of all 13 fields (161 bits).
  - **T02** flush='1' zeroes all outputs.
  - **T03** clr='1' zeroes all outputs.

---

<a id="EX1-04"></a>

### EX1-04 · `ex1_stage` — Wave 4 · 2.5 %

|                           |                                                                                                                                                                                                                                                                              |
| ------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/execute1/ex1_stage.vhd`                                                                                                                                                                                                                                                 |
| **Testbench**             | `tb/execute1/tb_ex1_stage.vhd` — tests T01..T06                                                                                                                                                                                                                              |
| **Report**                | `reports/ex1_stage.md`                                                                                                                                                                                                                                                       |
| **Gate**                  | `TB_RESULT ex1_stage PASS` + synth clean                                                                                                                                                                                                                                     |
| **Needs**                 | COM-02, COM-03, EX1-01, EX1-02                                                                                                                                                                                                                                               |
| **Interface at a glance** | **IN (10):** `idex_a[slv32]`, `idex_b[slv32]`, `idex_imm32[slv32]`, `idex_ex1_ctrl[slv7]`, `e1e2_res[slv32]`, `e2m_res[slv32]`, `wb_data[slv32]`, `fwd_a[slv2]`, `fwd_b[slv2]`, `in_port[slv32]`<br>**OUT (5):** `ex1_res[slv32]`, `b_fwd[slv32]`, `z[sl]`, `n[sl]`, `c[sl]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 3 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/execute1/ex1_stage.vhd` — only `entity ex1_stage` + `architecture rtl of ex1_stage`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/execute1/tb_ex1_stage.vhd` — self-checking, implements **every** test T01..T06, prints exactly one `TB_RESULT ex1_stage PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg`, COM-02, COM-03, EX1-01, EX1-02 — 0 errors
- [ ] **Run** the testbench → `TB_RESULT ex1_stage PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 ex1_stage` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/execute1/ex1_stage.vhd`, `tb/execute1/tb_ex1_stage.vhd`, `reports/ex1_stage.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `EX1-04` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Purely combinational structural wrapper instantiating mux4 (FWD A), mux4 (FWD B), mux2 (ALU SrcB), alu_ctrl, alu, and mux2 (EX1 Res: '0' => alu_res, '1' => in_port).
- **Ports:**

| Port            | Dir | Type    | Signal brief                                 |
| --------------- | --- | ------- | -------------------------------------------- |
| `idex_a`        | in  | `slv32` | Operand A from ID/EX1                        |
| `idex_b`        | in  | `slv32` | Operand B from ID/EX1                        |
| `idex_imm32`    | in  | `slv32` | Immediate from ID/EX1                        |
| `idex_ex1_ctrl` | in  | `slv7`  | EX1 control word                             |
| `e1e2_res`      | in  | `slv32` | Forward bus 01                               |
| `e2m_res`       | in  | `slv32` | Forward bus 10                               |
| `wb_data`       | in  | `slv32` | Forward bus 11                               |
| `fwd_a`         | in  | `slv2`  | From fwd_unit                                |
| `fwd_b`         | in  | `slv2`  | From fwd_unit                                |
| `in_port`       | in  | `slv32` | External 32-bit IN.PORT                      |
| `ex1_res`       | out | `slv32` | Output to ex1_ex2_reg                        |
| `b_fwd`         | out | `slv32` | Forwarded B (before SrcB mux) to ex1_ex2_reg |
| `z`             | out | `sl`    | ALU Z flag                                   |
| `n`             | out | `sl`    | ALU N flag                                   |
| `c`             | out | `sl`    | ALU C flag                                   |

- **Tests (`tb_ex1_stage.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Normal ADD (fwd=00).
  - **T02** FWD A and FWD B from all 3 forward buses (01, 10, 11).
  - **T03** SrcB='1' (IADD uses imm32 while b_fwd still reflects forwarded B).
  - **T04** InSel='1' routes in_port onto ex1_res.
  - **T05** STD forwarding test: b_fwd forwards base register while ex1_res (PSA) forwards store data.
  - **T06** Flags pass through from the ALU: SUB equal -> Z=1,N=0,C=0; SUB a<b -> N=1,C=1; ADD 0xFFFFFFFF+1 -> Z=1,C=1.

---

### 6.7 Execute 2 Stage (`src/execute2/` · `tb/execute2/`)

<a id="EX2-01"></a>

### EX2-01 · `branch_unit` — Wave 3 · 2.0 %

|                           |                                                                                                                                  |
| ------------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/execute2/branch_unit.vhd`                                                                                                   |
| **Testbench**             | `tb/execute2/tb_branch_unit.vhd` — tests T01..T03                                                                                |
| **Report**                | `reports/branch_unit.md`                                                                                                         |
| **Gate**                  | `TB_RESULT branch_unit PASS` + synth clean                                                                                       |
| **Needs**                 | `proc_pkg` only                                                                                                                  |
| **Interface at a glance** | **IN (5):** `valid[sl]`, `br_en[sl]`, `br_type[slv2]`, `clr_flg[sl]`, `ccr[slv4]`<br>**OUT (2):** `taken[sl]`, `clr_flg_eff[sl]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 2 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/execute2/branch_unit.vhd` — only `entity branch_unit` + `architecture rtl of branch_unit`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/execute2/tb_branch_unit.vhd` — self-checking, implements **every** test T01..T03, prints exactly one `TB_RESULT branch_unit PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT branch_unit PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 branch_unit` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/execute2/branch_unit.vhd`, `tb/execute2/tb_branch_unit.vhd`, `reports/branch_unit.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `EX2-01` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Combinational branch resolver (static predict-not-taken) and conditional flag-clear generator.
- Exact Logic:
  - cond_met = ccr(0) when br_type="00" else ccr(1) when br_type="01" else ccr(2) when br_type="10" else '1' (br_type="11").
  - taken = valid and br_en and cond_met.
  - clr_flg_eff = taken and clr_flg (clears tested flag only when conditional jump is taken).
- **Ports:**

| Port          | Dir | Type   | Signal brief                           |
| ------------- | --- | ------ | -------------------------------------- |
| `valid`       | in  | `sl`   | e1e2_valid                             |
| `br_en`       | in  | `sl`   | e1e2_ex2_ctrl(X2_BREN)                 |
| `br_type`     | in  | `slv2` | 00 Z, 01 N, 10 C, 11 Always            |
| `clr_flg`     | in  | `sl`   | e1e2_ex2_ctrl(X2_CLRF)                 |
| `ccr`         | in  | `slv4` | Current CCR from ccr_unit              |
| `taken`       | out | `sl`   | Branch/JMP/CALL taken                  |
| `clr_flg_eff` | out | `sl`   | Effective clear-flag pulse to ccr_unit |

- **Tests (`tb_branch_unit.vhd`)** — every test below must be implemented and print PASS:
  - **T01** JZ/JN/JC with matching flag 0 (not taken, clr_flg_eff=0) and 1 (taken, clr_flg_eff=1).
  - **T02** JMP/CALL (br_type=11, clr_flg=0) always taken, clr_flg_eff=0.
  - **T03** valid='0' or br_en='0' forces both outputs '0'.

---

<a id="EX2-02"></a>

### EX2-02 · `ccr_unit` — Wave 3 · 2.0 %

|                           |                                                                                                                                                                                                                      |
| ------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/execute2/ccr_unit.vhd`                                                                                                                                                                                          |
| **Testbench**             | `tb/execute2/tb_ccr_unit.vhd` — tests T01..T06                                                                                                                                                                       |
| **Report**                | `reports/ccr_unit.md`                                                                                                                                                                                                |
| **Gate**                  | `TB_RESULT ccr_unit PASS` (Saved_CCR verified)                                                                                                                                                                       |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                                      |
| **Interface at a glance** | **IN (11):** `clk[sl]`, `clr[sl]`, `z_in[sl]`, `n_in[sl]`, `c_in[sl]`, `flag_we[slv2]`, `set_c[sl]`, `clr_flg_eff[sl]`, `flg_sel[slv2]`, `save_ccr[sl]`, `rti_en[sl]`<br>**OUT (2):** `ccr[slv4]`, `saved_ccr[slv4]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 2 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/execute2/ccr_unit.vhd` — only `entity ccr_unit` + `architecture rtl of ccr_unit`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/execute2/tb_ccr_unit.vhd` — self-checking, implements **every** test T01..T06, prints exactly one `TB_RESULT ccr_unit PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT ccr_unit PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 ccr_unit` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/execute2/ccr_unit.vhd`, `tb/execute2/tb_ccr_unit.vhd`, `reports/ccr_unit.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `EX2-02` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Holds internal **3-bit** `ccr_reg(2 downto 0)` and **3-bit** `saved_ccr_reg(2 downto 0)` (zero-extended to 4-bit outputs `'0' & ...`, `[0]=Z`, `[1]=N`, `[2]=C`, `[3]='0'` — D-01, D-22). All inputs are already valid-gated by `ex2_stage` / `wb_stage`.
- Exact Update on Rising clk:
  - If clr = '1': ccr_reg <= "0000"; saved_ccr_reg <= "0000".
  - Else:
    - saved_ccr_reg: if save_ccr = '1' then saved_ccr_reg <= ccr_reg.
    - ccr_reg (priority rti_en > EX2 updates):
      - If rti_en = '1': ccr_reg <= '0' & saved_ccr_reg(2 downto 0).
      - Else:
        - If flag_we(0) = '1' (ZN): ccr_reg(0) <= z_in; ccr_reg(1) <= n_in.
        - If flag_we(1) = '1' (C): ccr_reg(2) <= c_in.
        - If set_c = '1': ccr_reg(2) <= '1'.
        - If clr_flg_eff = '1': 00 => ccr_reg(0)<='0', 01 => ccr_reg(1)<='0', 10 => ccr_reg(2)<='0'.
        - ccr_reg(3) <= '0'.
- **Ports:**

| Port          | Dir | Type   | Signal brief                                |
| ------------- | --- | ------ | ------------------------------------------- |
| `clk`         | in  | `sl`   | System clock                                |
| `clr`         | in  | `sl`   | Synchronous clear (reset_clr)               |
| `z_in`        | in  | `sl`   | e1e2_z                                      |
| `n_in`        | in  | `sl`   | e1e2_n                                      |
| `c_in`        | in  | `sl`   | e1e2_c                                      |
| `flag_we`     | in  | `slv2` | {C, ZN} valid-gated flag write enables      |
| `set_c`       | in  | `sl`   | Valid-gated SETC                            |
| `clr_flg_eff` | in  | `sl`   | Taken conditional branch flag clear         |
| `flg_sel`     | in  | `slv2` | Flag index to clear (00 Z, 01 N, 10 C)      |
| `save_ccr`    | in  | `sl`   | Valid-gated save to Saved_CCR (INT/HWINT)   |
| `rti_en`      | in  | `sl`   | Valid-gated restore from Saved_CCR (WB RTI) |
| `ccr`         | out | `slv4` | Current CCR (bit 3 always '0')              |
| `saved_ccr`   | out | `slv4` | Saved CCR (exposed for testbench/debug)     |

- **Tests (`tb_ccr_unit.vhd`)** — every test below must be implemented and print PASS:
  - **T01** clr zeroes both.
  - **T02** flag_we="01" updates Z,N only (preserves C); flag_we="11" updates Z,N,C.
  - **T03** set_c='1' sets C without disturbing Z,N.
  - **T04** clr_flg_eff='1' clears only the selected flag (00, 01, 10).
  - **T05** save_ccr='1' copies CCR to saved_ccr; later CCR changes do not alter saved_ccr; rti_en='1' restores CCR (beating EX2 flags).
  - **T06** ccr(3) is always '0'.

---

<a id="EX2-03"></a>

### EX2-03 · `sp_unit` — Wave 3 · 2.0 %

|                           |                                                                                                               |
| ------------------------- | ------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/execute2/sp_unit.vhd`                                                                                    |
| **Testbench**             | `tb/execute2/tb_sp_unit.vhd` — tests T01..T05                                                                 |
| **Report**                | `reports/sp_unit.md`                                                                                          |
| **Gate**                  | `TB_RESULT sp_unit PASS` (reset 0x00000FFF)                                                                   |
| **Needs**                 | `proc_pkg` only                                                                                               |
| **Interface at a glance** | **IN (4):** `clk[sl]`, `clr[sl]`, `sp_we[sl]`, `sp_inc[sl]`<br>**OUT (2):** `sp_old[slv32]`, `sp_next[slv32]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 2 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/execute2/sp_unit.vhd` — only `entity sp_unit` + `architecture rtl of sp_unit`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/execute2/tb_sp_unit.vhd` — self-checking, implements **every** test T01..T05, prints exactly one `TB_RESULT sp_unit PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT sp_unit PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 sp_unit` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/execute2/sp_unit.vhd`, `tb/execute2/tb_sp_unit.vhd`, `reports/sp_unit.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `EX2-03` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Internal **12-bit** Stack Pointer register `sp_reg(11 downto 0)` (resets to `SP_INIT_VAL(11 downto 0) = x"FFF"` on `clr`) plus combinational 12-bit `±1` adder (`sp_delta = x"001"` when `sp_inc='1'` else `x"FFF"`, modulo-4096 wrap), zero-extended to 32-bit outputs `sp_old` and `sp_next` (D-22).
- **Ports:**

| Port      | Dir | Type    | Signal brief                                                          |
| --------- | --- | ------- | --------------------------------------------------------------------- |
| `clk`     | in  | `sl`    | System clock                                                          |
| `clr`     | in  | `sl`    | Synchronous clear -> SP <= 0x00000FFF (reset_clr)                     |
| `sp_we`   | in  | `sl`    | Valid-gated SP write enable                                           |
| `sp_inc`  | in  | `sl`    | '1' = +1 (POP/RET/RTI), '0' = -1 (PUSH/CALL/INT/ HWINT)               |
| `sp_old`  | out | `slv32` | Current SP before update (sp_old(11 downto 0) used for PUSH/CALL/INT) |
| `sp_next` | out | `slv32` | Combinational SP ± 1 (sp_next(11 downto 0) used for POP/RET/RTI)      |

- **Tests (`tb_sp_unit.vhd`)** — every test below must be implemented and print PASS:
  - **T01** clr loads 0x00000FFF.
  - **T02** sp_inc='0', sp_we='1' pushes: sp_old=0xFFF, sp_next=0xFFE, next cycle sp_old=0xFFE.
  - **T03** sp_inc='1', sp_we='1' pops: sp_old=0xFFE, sp_next=0xFFF, next cycle sp_old=0xFFF.
  - **T04** sp_we='0' holds SP while sp_next still reflects sp_inc.
  - **T05** clr beats sp_we.

---

<a id="EX2-04"></a>

### EX2-04 · `ea_adder` — Wave 3 · 2.0 %

|                           |                                                                                                                                                                   |
| ------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/execute2/ea_adder.vhd`                                                                                                                                       |
| **Testbench**             | `tb/execute2/tb_ea_adder.vhd` — tests T01..T05                                                                                                                    |
| **Report**                | `reports/ea_adder.md`                                                                                                                                             |
| **Gate**                  | `TB_RESULT ea_adder PASS` (D-09 encoding verified)                                                                                                                |
| **Needs**                 | `proc_pkg` only                                                                                                                                                   |
| **Interface at a glance** | **IN (7):** `ex1_res[slv32]`, `b_fwd[slv32]`, `imm32[slv32]`, `sp_old[slv12]`, `sp_next[slv12]`, `ea_sel[sl]`, `addr_src[slv2]`<br>**OUT (1):** `mem_addr[slv12]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 2 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/execute2/ea_adder.vhd` — only `entity ea_adder` + `architecture rtl of ea_adder`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/execute2/tb_ea_adder.vhd` — self-checking, implements **every** test T01..T05, prints exactly one `TB_RESULT ea_adder PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT ea_adder PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 ea_adder` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/execute2/ea_adder.vhd`, `tb/execute2/tb_ea_adder.vhd`, `reports/ea_adder.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `EX2-04` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Purely combinational EX2 address generator: EA Base 2:1 mux (ea_sel='0' => ex1_res(11 downto 0) for LDD, ea_sel='1' => b_fwd(11 downto 0) for STD), 12-bit EA Adder (base + imm32(11 downto 0)), and Mem Addr 4:1 mux (addr_src: 00 => sp_old, 01 => ea, 10 => sp_next, 11 => 0x000 per D-09).
- **Ports:**

| Port       | Dir | Type    | Signal brief                                   |
| ---------- | --- | ------- | ---------------------------------------------- |
| `ex1_res`  | in  | `slv32` | e1e2_res (LDD base)                            |
| `b_fwd`    | in  | `slv32` | e1e2_b_fwd (STD base)                          |
| `imm32`    | in  | `slv32` | e1e2_imm32 (sign-extended offset)              |
| `sp_old`   | in  | `slv12` | sp_old(11 downto 0)                            |
| `sp_next`  | in  | `slv12` | sp_next(11 downto 0)                           |
| `ea_sel`   | in  | `sl`    | '0'=LDD, '1'=STD                               |
| `addr_src` | in  | `slv2`  | "00"=sp_old, "01"=ea, "10"=sp_next, "11"=0x000 |
| `mem_addr` | out | `slv12` | Final 12-bit memory address to ex2_mem_reg     |

- **Tests (`tb_ea_adder.vhd`)** — every test below must be implemented and print PASS:
  - **T01** addr_src="00" -> sp_old.
  - **T02** addr_src="10" -> sp_next.
  - **T03** addr_src="01", ea_sel='0' (LDD) positive and negative (-4 = 0xFFFFFFFC) offsets.
  - **T04** addr_src="01", ea_sel='1' (STD) positive and wrap-around 12-bit offsets.
  - **T05** addr_src="11" -> 0x000.

---

<a id="EX2-05"></a>

### EX2-05 · `ex2_mem_reg` — Wave 2 · 2.0 %

|                           |                                                                                                                                                                                                                                                                                                                                                                  |
| ------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/execute2/ex2_mem_reg.vhd`                                                                                                                                                                                                                                                                                                                                   |
| **Testbench**             | `tb/execute2/tb_ex2_mem_reg.vhd` — tests T01..T03                                                                                                                                                                                                                                                                                                                |
| **Report**                | `reports/ex2_mem_reg.md`                                                                                                                                                                                                                                                                                                                                         |
| **Gate**                  | `TB_RESULT ex2_mem_reg PASS` + synth clean                                                                                                                                                                                                                                                                                                                       |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                                                                                                                                                                                  |
| **Interface at a glance** | **IN (10):** `clk[sl]`, `clr[sl]`, `ex2_res_in[slv32]`, `mem_addr_in[slv12]`, `wdata_in[slv32]`, `rd_in[slv3]`, `int_idx_in[sl]`, `valid_in[sl]`, `m_ctrl_in[slv4]`, `wb_ctrl_in[slv5]`<br>**OUT (8):** `e2m_res[slv32]`, `e2m_mem_addr[slv12]`, `e2m_wdata[slv32]`, `e2m_rd[slv3]`, `e2m_int_idx[sl]`, `e2m_valid[sl]`, `e2m_m_ctrl[slv4]`, `e2m_wb_ctrl[slv5]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 1 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/execute2/ex2_mem_reg.vhd` — only `entity ex2_mem_reg` + `architecture rtl of ex2_mem_reg`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/execute2/tb_ex2_mem_reg.vhd` — self-checking, implements **every** test T01..T03, prints exactly one `TB_RESULT ex2_mem_reg PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT ex2_mem_reg PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 ex2_mem_reg` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/execute2/ex2_mem_reg.vhd`, `tb/execute2/tb_ex2_mem_reg.vhd`, `reports/ex2_mem_reg.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `EX2-05` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** 90-bit EX2/MEM pipeline register. Always advances on rising `clk` (never flushed by `taken` because EX2 instructions are older than or equal to the branch). Controlled by generic `DATAPATH_RESET` (D-21):
  - `DATAPATH_RESET = true` (default): synchronous `clr` (`reset_clr`) zeroes all fields.
  - `DATAPATH_RESET = false` (used in `processor.vhd`): `clr` zeroes **only** `valid_r`; all other fields unconditionally latch their inputs each rising edge (relying on D-03 valid gating).
- **Generics:** `DATAPATH_RESET : boolean := true`.
- **Ports:**

| Port           | Dir | Type    | Signal brief                  |
| -------------- | --- | ------- | ----------------------------- |
| `clk`          | in  | `sl`    | System clock                  |
| `clr`          | in  | `sl`    | Synchronous clear (reset_clr) |
| `ex2_res_in`   | in  | `slv32` | Pass-through e1e2_res         |
| `mem_addr_in`  | in  | `slv12` | From ea_adder                 |
| `wdata_in`     | in  | `slv32` | From WData MUX                |
| `rd_in`        | in  | `slv3`  | e1e2_rd                       |
| `int_idx_in`   | in  | `sl`    | e1e2_int_idx                  |
| `valid_in`     | in  | `sl`    | e1e2_valid                    |
| `m_ctrl_in`    | in  | `slv4`  | e1e2_m_ctrl                   |
| `wb_ctrl_in`   | in  | `slv5`  | e1e2_wb_ctrl                  |
| `e2m_res`      | out | `slv32` | Registered EX2 result         |
| `e2m_mem_addr` | out | `slv12` | Registered MemAddr            |
| `e2m_wdata`    | out | `slv32` | Registered WData              |
| `e2m_rd`       | out | `slv3`  | Registered Rd                 |
| `e2m_int_idx`  | out | `sl`    | Registered Int_Idx            |
| `e2m_valid`    | out | `sl`    | Registered Valid              |
| `e2m_m_ctrl`   | out | `slv4`  | Registered MEM ctrl           |
| `e2m_wb_ctrl`  | out | `slv5`  | Registered WB ctrl            |

- **Tests (`tb_ex2_mem_reg.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Normal latch of all 8 fields (90 bits).
  - **T02** clr='1' zeroes all outputs.
  - **T03** Back-to-back updates.

---

<a id="EX2-06"></a>

### EX2-06 · `ex2_stage` — Wave 4 · 2.5 %

|                           |                                                                                                                                                                                                                                                                                                                                     |
| ------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/execute2/ex2_stage.vhd`                                                                                                                                                                                                                                                                                                        |
| **Testbench**             | `tb/execute2/tb_ex2_stage.vhd` — tests T01..T06                                                                                                                                                                                                                                                                                     |
| **Report**                | `reports/ex2_stage.md`                                                                                                                                                                                                                                                                                                              |
| **Gate**                  | `TB_RESULT ex2_stage PASS` + valid gating verified                                                                                                                                                                                                                                                                                  |
| **Needs**                 | COM-02, EX2-01, EX2-02, EX2-03, EX2-04                                                                                                                                                                                                                                                                                              |
| **Interface at a glance** | **IN (12):** `clk[sl]`, `clr[sl]`, `e1e2_res[slv32]`, `e1e2_b_fwd[slv32]`, `e1e2_imm32[slv32]`, `e1e2_pc_ret[slv32]`, `e1e2_z[sl]`, `e1e2_n[sl]`, `e1e2_c[sl]`, `e1e2_valid[sl]`, `e1e2_ex2_ctrl[slv16]`, `rti_en[sl]`<br>**OUT (6):** `taken[sl]`, `br_target[slv12]`, `mem_addr[slv12]`, `wdata[slv32]`, `ccr[slv4]`, `sp[slv32]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 3 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/execute2/ex2_stage.vhd` — only `entity ex2_stage` + `architecture rtl of ex2_stage`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/execute2/tb_ex2_stage.vhd` — self-checking, implements **every** test T01..T06, prints exactly one `TB_RESULT ex2_stage PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg`, COM-02, EX2-01, EX2-02, EX2-03, EX2-04 — 0 errors
- [ ] **Run** the testbench → `TB_RESULT ex2_stage PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 ex2_stage` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/execute2/ex2_stage.vhd`, `tb/execute2/tb_ex2_stage.vhd`, `reports/ex2_stage.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `EX2-06` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Structural EX2 stage instantiating branch_unit, ccr_unit, sp_unit, ea_adder, and mux2 (WData MUX: wdata_sel='0' => e1e2_res, '1' => e1e2_pc_ret). Valid-gates all stateful enables (flag_we, set_c, save_ccr, sp_we) with e1e2_valid so flushed bubbles NEVER modify CCR, Saved_CCR, or SP!
- **Ports:**

| Port            | Dir | Type    | Signal brief                                |
| --------------- | --- | ------- | ------------------------------------------- |
| `clk`           | in  | `sl`    | System clock                                |
| `clr`           | in  | `sl`    | Synchronous clear (reset_clr)               |
| `e1e2_res`      | in  | `slv32` | From ex1_ex2_reg                            |
| `e1e2_b_fwd`    | in  | `slv32` | From ex1_ex2_reg                            |
| `e1e2_imm32`    | in  | `slv32` | From ex1_ex2_reg                            |
| `e1e2_pc_ret`   | in  | `slv32` | From ex1_ex2_reg                            |
| `e1e2_z`        | in  | `sl`    | From ex1_ex2_reg                            |
| `e1e2_n`        | in  | `sl`    | From ex1_ex2_reg                            |
| `e1e2_c`        | in  | `sl`    | From ex1_ex2_reg                            |
| `e1e2_valid`    | in  | `sl`    | From ex1_ex2_reg                            |
| `e1e2_ex2_ctrl` | in  | `slv16` | From ex1_ex2_reg                            |
| `rti_en`        | in  | `sl`    | Valid-gated RTI restore pulse from wb_stage |
| `taken`         | out | `sl`    | Branch taken to PC/flush/FSMs               |
| `br_target`     | out | `slv12` | e1e2_imm32(11 downto 0)                     |
| `mem_addr`      | out | `slv12` | To ex2_mem_reg                              |
| `wdata`         | out | `slv32` | To ex2_mem_reg                              |
| `ccr`           | out | `slv4`  | Debug/monitor CCR                           |
| `sp`            | out | `slv32` | Debug/monitor SP                            |

- **Tests (`tb_ex2_stage.vhd`)** — every test below must be implemented and print PASS:
  - **T01** e1e2_valid='0' suppresses CCR, Saved_CCR, SP, and taken even when all enables are '1'.
  - **T02** ADD updates CCR -> next cycle JZ sees new Z flag, asserts taken, and clears Z.
  - **T03** PUSH/POP update SP and produce SP_old/SP_next on mem_addr and e1e2_res on wdata.
  - **T04** CALL/INT select e1e2_pc_ret onto wdata and INT saves CCR -> rti_en restores CCR.
  - **T05** LDD/STD compute correct EA.
  - **T06** `br_target = e1e2_imm32(11 downto 0)`; JMP/CALL (type 11) with `e1e2_valid='1'` assert `taken`; JZ with Z=0 does not.

---

### 6.8 MEM / WB Stage (`src/memwb/` · `tb/memwb/`)

<a id="MW-01"></a>

### MW-01 · `mem_wb_reg` — Wave 2 · 1.5 %

|                           |                                                                                                                                                                                                 |
| ------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/memwb/mem_wb_reg.vhd`                                                                                                                                                                      |
| **Testbench**             | `tb/memwb/tb_mem_wb_reg.vhd` — tests T01..T02                                                                                                                                                   |
| **Report**                | `reports/mem_wb_reg.md`                                                                                                                                                                         |
| **Gate**                  | `TB_RESULT mem_wb_reg PASS` + synth clean                                                                                                                                                       |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                 |
| **Interface at a glance** | **IN (6):** `clk[sl]`, `clr[sl]`, `ex2_res_in[slv32]`, `rd_in[slv3]`, `valid_in[sl]`, `wb_ctrl_in[slv5]`<br>**OUT (4):** `mwb_res[slv32]`, `mwb_rd[slv3]`, `mwb_valid[sl]`, `mwb_wb_ctrl[slv5]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 1 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/memwb/mem_wb_reg.vhd` — only `entity mem_wb_reg` + `architecture rtl of mem_wb_reg`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/memwb/tb_mem_wb_reg.vhd` — self-checking, implements **every** test T01..T02, prints exactly one `TB_RESULT mem_wb_reg PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT mem_wb_reg PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 mem_wb_reg` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/memwb/mem_wb_reg.vhd`, `tb/memwb/tb_mem_wb_reg.vhd`, `reports/mem_wb_reg.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `MW-01` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** 41-bit MEM/WB pipeline register (load data is NOT registered here because `unified_ram` output `q` is already registered synchronously!). Always advances on rising `clk`. Controlled by generic `DATAPATH_RESET` (D-21):
  - `DATAPATH_RESET = true` (default): synchronous `clr` (`reset_clr`) zeroes all fields.
  - `DATAPATH_RESET = false` (used in `processor.vhd`): `clr` zeroes **only** `valid_r`; all other fields unconditionally latch their inputs each rising edge (relying on D-03 valid gating).
- **Generics:** `DATAPATH_RESET : boolean := true`.
- **Ports:**

| Port          | Dir | Type    | Signal brief                  |
| ------------- | --- | ------- | ----------------------------- |
| `clk`         | in  | `sl`    | System clock                  |
| `clr`         | in  | `sl`    | Synchronous clear (reset_clr) |
| `ex2_res_in`  | in  | `slv32` | e2m_res                       |
| `rd_in`       | in  | `slv3`  | e2m_rd                        |
| `valid_in`    | in  | `sl`    | e2m_valid                     |
| `wb_ctrl_in`  | in  | `slv5`  | e2m_wb_ctrl                   |
| `mwb_res`     | out | `slv32` | Registered EX2 result         |
| `mwb_rd`      | out | `slv3`  | Registered Rd                 |
| `mwb_valid`   | out | `sl`    | Registered Valid              |
| `mwb_wb_ctrl` | out | `slv5`  | Registered WB ctrl            |

- **Tests (`tb_mem_wb_reg.vhd`)** — every test below must be implemented and print PASS:
  - **T01** Normal latch of all 4 fields (41 bits).
  - **T02** clr='1' zeroes all outputs.

---

<a id="MW-02"></a>

### MW-02 · `wb_stage` — Wave 4 · 2.0 %

|                           |                                                                                                                                                                                                                |
| ------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/memwb/wb_stage.vhd`                                                                                                                                                                                       |
| **Testbench**             | `tb/memwb/tb_wb_stage.vhd` — tests T01..T05                                                                                                                                                                    |
| **Report**                | `reports/wb_stage.md`                                                                                                                                                                                          |
| **Gate**                  | `TB_RESULT wb_stage PASS` + synth clean                                                                                                                                                                        |
| **Needs**                 | `proc_pkg` only                                                                                                                                                                                                |
| **Interface at a glance** | **IN (6):** `clk[sl]`, `clr[sl]`, `mwb_res[slv32]`, `ram_q[slv32]`, `mwb_valid[sl]`, `mwb_wb_ctrl[slv5]`<br>**OUT (5):** `wb_data[slv32]`, `rf_we[sl]`, `ret_wb_load[sl]`, `rti_en_eff[sl]`, `out_port[slv32]` |

**Agent step checklist** (do in this order; paste the ticked list into your report)

- [ ] **Gate check:** every task of Wave 3 is `[x]` (or the user explicitly released you)
- [ ] **Read** this card, §4 (standards), §5.5 (priority rules) and every `D-xx` decision it cites
- [ ] **Write** `src/memwb/wb_stage.vhd` — only `entity wb_stage` + `architecture rtl of wb_stage`; every generic/port below, exact order, name, width, direction
- [ ] **Write** `tb/memwb/tb_wb_stage.vhd` — self-checking, implements **every** test T01..T05, prints exactly one `TB_RESULT wb_stage PASS|FAIL <n>` line
- [ ] **Compile** (`ghdl -a --std=93`) after: `proc_pkg` — 0 errors
- [ ] **Run** the testbench → `TB_RESULT wb_stage PASS` (0 errors)
- [ ] **Synth** `ghdl --synth --std=93 wb_stage` → 0 latches, 0 warnings
- [ ] **SAVE** to disk: `src/memwb/wb_stage.vhd`, `tb/memwb/tb_wb_stage.vhd`, `reports/wb_stage.md` (`STATUS: DONE`)
- [ ] **SEND** all three files, complete and unabbreviated, in the chat (Delivery Block §2.2)
- [ ] **TICK** `MW-02` in the §1 master checklist
- [ ] **PRINT** the TASK COMPLETION REPORT (§2.3)

**Contract (normative — implement verbatim)**

- **Brief:** Contains WB MUX (mem2reg='0' => mwb_res, '1' => ram_q), 32-bit OUT.PORT register (loads wb_data on rising clk when mwb_valid and out_en = '1', zeroes on clr), and valid-gated WB control outputs (rf_we, ret_wb_load, rti_en_eff).
- Exact Outputs:
  - wb_data = ram_q when mwb_wb_ctrl(W_M2R) = '1' else mwb_res.
  - rf_we = mwb_valid and mwb_wb_ctrl(W_REGW).
  - ret_wb_load = mwb_valid and (mwb_wb_ctrl(W_RET) or mwb_wb_ctrl(W_RTI)).
  - rti_en_eff = mwb_valid and mwb_wb_ctrl(W_RTI).
- **Ports:**

| Port          | Dir | Type    | Signal brief                                       |
| ------------- | --- | ------- | -------------------------------------------------- |
| `clk`         | in  | `sl`    | System clock                                       |
| `clr`         | in  | `sl`    | Synchronous clear (reset_clr)                      |
| `mwb_res`     | in  | `slv32` | ALU/pass result from mem_wb_reg                    |
| `ram_q`       | in  | `slv32` | Synchronous load data directly from unified_ram    |
| `mwb_valid`   | in  | `sl`    | From mem_wb_reg                                    |
| `mwb_wb_ctrl` | in  | `slv5`  | From mem_wb_reg                                    |
| `wb_data`     | out | `slv32` | Selected WB data (to reg_file and fwd_unit bus 11) |
| `rf_we`       | out | `sl`    | Valid-gated write enable to reg_file               |
| `ret_wb_load` | out | `sl`    | Valid-gated RET/RTI PC load pulse                  |
| `rti_en_eff`  | out | `sl`    | Valid-gated RTI CCR restore pulse to ex2_stage     |
| `out_port`    | out | `slv32` | Registered 32-bit external OUT.PORT                |

- **Tests (`tb_wb_stage.vhd`)** — every test below must be implemented and print PASS:
  - **T01** clr zeroes out_port.
  - **T02** mem2reg='0' selects mwb_res; '1' selects ram_q.
  - **T03** mwb_valid='0' forces rf_we=0, ret_wb_load=0, rti_en_eff=0, holds out_port.
  - **T04** out_en='1', valid='1' latches wb_data into out_port on rising edge.
  - **T05** RET asserts ret_wb_load=1, rti_en_eff=0; RTI asserts both 1.

---

## 7. TOP LEVEL, SOFTWARE TOOLCHAIN, SIMULATION & REVIEW CARDS

> Same loop as every task: **write → verify → SAVE → SEND (Delivery Block §2.2) → TICK in §1 → REPORT (§2.3)**. For multi-file tasks (SW-03) send each finished group immediately — do not wait for the last file.

### 7.1 Top-level processor

<a id="TOP-01"></a>

### TOP-01 · `processor` — Wave 6 · 4.0 %

|                           |                                                                                                                                                                                         |
| ------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Source file**           | `src/top/processor.vhd`                                                                                                                                                                 |
| **Report**                | `reports/processor.md`                                                                                                                                                                  |
| **Gate**                  | compiles + `ghdl --synth --std=93 processor` clean                                                                                                                                      |
| **Needs**                 | all VHDL tasks (PKG-01 … MW-02); wiring contract = §5.10                                                                                                                                |
| **Interface at a glance** | **IN (4):** `clk[sl]`, `rst[sl]`, `intr[sl]`, `in_port[slv32]`<br>**OUT (6):** `out_port[slv32]`, `dbg_pc[slv32]`, `dbg_sp[slv32]`, `dbg_ccr[slv4]`, `dbg_halted[sl]`, `dbg_out_en[sl]` |

**Agent step checklist**

- [ ] Gate check: every task of Waves 0–5 is `[x]`
- [ ] Write `src/top/processor.vhd` — structural netlist + the glue equations below; generic `INIT_FILE` passed to `unified_ram`
- [ ] Instantiate **Group A** of §5.10 (`u_rst_sync`, `u_intr_sync`, `u_intr_edge`, `u_irfsm`, `u_vec`) with the exact port maps
- [ ] Instantiate **Group B** (fetch: `u_ram`, `u_amux`, `u_pc`, `u_ifid`)
- [ ] Instantiate **Group C** (decode: `u_decsel`, `u_dec`, `u_rf`, `u_ext`, `u_cflush`, `u_idex`)
- [ ] Instantiate **Group D** (`u_haz`, `u_issue`, `u_swap`, `u_fwd`)
- [ ] Instantiate **Groups E, F, G** (`u_ex1`, `u_e1e2`, `u_ex2`, `u_e2m`, `u_mwb`, `u_wb`)
- [ ] Write **Group H** glue (equations below) and the 6 debug/output assignments
- [ ] Verify **every wire** against §5.10 and each entity card's port table (name, width, direction); no port left unconnected except the ones marked `x`
- [ ] Compile the full `compile_order.txt` list; `ghdl --synth --std=93 processor` → 0 latches, 0 multi-drivers, 0 combinational loops
- [ ] SAVE `src/top/processor.vhd`, `reports/processor.md`
- [ ] SEND both
- [ ] TICK `TOP-01`
- [ ] REPORT

**Contract (normative — implement verbatim)**

- **Brief:** Structural netlist + area/FF-pruning & stage-folding glue wiring all 34 sub-entity types (36 VHDL files in total, incl. package and top) into the complete 6-stage pipelined Von-Neumann CPU (D-21, D-23).
- **Generics:** `INIT_FILE : string := "NONE"` (passed directly to `unified_ram`).
- **Top-Level Ports:**

| Port         | Dir | Type    | Signal brief                                                                                                       |
| ------------ | --- | ------- | ------------------------------------------------------------------------------------------------------------------ |
| `clk`        | in  | `sl`    | System clock                                                                                                       |
| `rst`        | in  | `sl`    | Asynchronous external active-high reset (goes into input_sync)                                                     |
| `intr`       | in  | `sl`    | Asynchronous external active-high hardware interrupt (goes into input_sync -> edge_detect)                         |
| `in_port`    | in  | `slv32` | External 32-bit input port (IN Rd)                                                                                 |
| `out_port`   | out | `slv32` | External 32-bit output port (OUT Rs)                                                                               |
| `dbg_pc`     | out | `slv32` | Debug monitor: current PC                                                                                          |
| `dbg_sp`     | out | `slv32` | Debug monitor: current SP                                                                                          |
| `dbg_ccr`    | out | `slv4`  | Debug monitor: current CCR                                                                                         |
| `dbg_halted` | out | `sl`    | Debug monitor: hlt_active (used by tb_processor to detect HLT completion!)                                         |
| `dbg_out_en` | out | `sl`    | Debug strobe: `mwb_valid and mwb_wb_ctrl(W_OUT)` — high for exactly the cycle in which `out_port` is loaded (D-13) |

- **Exact Glue Equations Inside `processor.vhd` (matching `src/top/processor.vhd` verbatim):**
  - **Group C (decode / ID→EX1 pruning):**
    - `id_valid_post    <= id_valid_eff and (not id_flush);`
    - `is_ldd_id        <= cf_m_ctrl(M_RD) and (not cf_ex2_ctrl(X2_SPWE));`
    - `idex_imm32_in    <= x"000" & "000" & id_imm32(16) & id_imm32(15 downto 0);`
    - `idex_ex1_ctrl_in <= (ALU_ADD & "100") when is_ldd_id = '1' else cf_ex1_ctrl;`
    - `idex_ex2_ctrl_in <= cf_ex2_ctrl(15 downto 10) & "000000" & cf_ex2_ctrl(X2_SPWE) & "00" & cf_ex2_ctrl(X2_SAVE);`
    - `idex_m_ctrl_in   <= cf_m_ctrl(3 downto 1) & '0';`
    - `idex_wb_ctrl_in  <= cf_wb_ctrl(W_REGW) & '0' & cf_wb_ctrl(W_OUT downto W_RTI);`
    - `idex_imm32_eff   <= (15 downto 0 => idex_imm32(16)) & idex_imm32(15 downto 0);`
    - `idex_m2r_eff     <= idex_m_ctrl(M_RD) and idex_wb_ctrl(W_REGW);`
    - `e1e2_m2r_eff     <= e1e2_m_ctrl(M_RD) and e1e2_wb_ctrl(W_REGW);`
    - `e2m_m2r_eff      <= e2m_m_ctrl(M_RD) and e2m_wb_ctrl(W_REGW);`
  - **Group E (EX1 SrcB/WData/EA folding):**
    - `idex_b_or_imm    <= idex_imm32_eff when idex_ex1_ctrl(X1_SRCB) = '1' else rf_rd2;`
    - `idex_wdsel       <= (idex_ex2_ctrl(X2_BREN) and idex_m_ctrl(M_WR)) or idex_ex2_ctrl(X2_SAVE);`
    - `ex1_alt_in       <= (x"00000" & idex_pc_ret(11 downto 0)) when idex_wdsel = '1' else in_port;`
    - `ex1_insel_eff    <= idex_ex1_ctrl(X1_INSEL) or idex_wdsel;`
    - `ex1_ctrl_to_ex1  <= idex_ex1_ctrl(X1_ALUOP_H downto X1_ALUOP_L) & '0' & ex1_insel_eff & idex_ex1_ctrl(X1_NOFWD);`
    - `is_ldd_ex1       <= idex_m_ctrl(M_RD) and (not idex_ex2_ctrl(X2_SPWE));`
    - `is_std_ex1       <= idex_m_ctrl(M_WR) and (not idex_ex2_ctrl(X2_SPWE));`
    - `std_ea           <= std_logic_vector(unsigned(b_fwd(11 downto 0)) + unsigned(idex_imm32(11 downto 0)));`
    - `ex1_addr_or_imm  <= ex1_res(11 downto 0) when is_ldd_ex1 = '1' else std_ea when is_std_ex1 = '1' else idex_imm32(11 downto 0);`
    - `e1e2_imm32_in    <= x"00000" & ex1_addr_or_imm;`
  - **Group F (EX2 control reconstruction):**
    - `e1e2_clrf_eff    <= e1e2_ex2_ctrl(X2_BREN) and (not (e1e2_ex2_ctrl(X2_BRT_H) and e1e2_ex2_ctrl(X2_BRT_L)));`
    - `e1e2_asrc_eff    <= (e1e2_ex2_ctrl(X2_SPWE) and e1e2_m_ctrl(M_RD)) & (not e1e2_ex2_ctrl(X2_SPWE));`
    - `ex2_ctrl_to_ex2  <= e1e2_ex2_ctrl(X2_BREN) & e1e2_ex2_ctrl(X2_BRT_H downto X2_BRT_L) & e1e2_ex2_ctrl(X2_FWE_C) & e1e2_ex2_ctrl(X2_FWE_ZN) & e1e2_ex2_ctrl(X2_SETC) & e1e2_clrf_eff & e1e2_ex2_ctrl(X2_BRT_H downto X2_BRT_L) & '1' & e1e2_asrc_eff & e1e2_ex2_ctrl(X2_SPWE) & e1e2_m_ctrl(M_RD) & '0' & e1e2_ex2_ctrl(X2_SAVE);`
  - **Group G (MEM/WB `W_M2R` restore):**
    - `mwb_wb_ctrl_in   <= e2m_wb_ctrl(W_REGW) & e2m_m2r_eff & e2m_wb_ctrl(W_OUT downto W_RTI);`
  - **Group H (global glue & debug outputs):**
    - `mem_rd_eff       <= e2m_valid and e2m_m_ctrl(M_RD);`
    - `mem_wr_eff       <= e2m_valid and e2m_m_ctrl(M_WR);`
    - `mem_op           <= mem_rd_eff or mem_wr_eff;`
    - `soft_int_eff     <= e2m_valid and e2m_m_ctrl(M_SINT);`
    - `load_q           <= vec_pc_load or ret_wb_load;`
    - `id_valid_eff     <= ifid_valid or use_hold or hwint_inject;`
    - `pipe_empty       <= not(ifid_valid or use_hold or idex_valid or e1e2_valid or e2m_valid or mwb_valid);`
    - `dbg_pc <= pc; dbg_sp <= sp; dbg_ccr <= ccr; dbg_halted <= hlt_active;`
    - `dbg_out_en <= mwb_valid and mwb_wb_ctrl(W_OUT);`
- **Critical Top-Level Verification Checklist (Integrator MUST verify every wire):**
  - [ ] `rst -> u_rst_sync (input_sync) -> rst_sync -> int_reset_fsm.rst_sync`.
  - [ ] `intr -> u_intr_sync (input_sync) -> intr_sync -> u_intr_edge (edge_detect, clr => reset_clr) -> intr_pulse -> int_reset_fsm.intr_pulse`.
  - [ ] `u_irfsm.hw_int_en <= '0'` (`hw_int_eff` pruned — D-23) and `u_ram.wdata <= e2m_res` (`e2m_wdata` left `open`, `wdata_in => ZERO32`).
  - [ ] `reset_clr` (from `int_reset_fsm`) drives `clr` of `pc_unit`, `if_id_reg`, `dec_sel`, `reg_file`, `id_ex1_reg`, `issue_fsm`, `swap_sequencer`, `ex1_ex2_reg`, `ex2_stage`, `ex2_mem_reg`, `mem_wb_reg`, `wb_stage`, and `u_intr_edge`.
  - [ ] `u_rf` uses `SYNC_READ => true`; `u_idex`, `u_e1e2`, `u_e2m`, `u_mwb` use `DATAPATH_RESET => false` (D-21).
  - [ ] `if_id_reg.pc_save_en <= hwint_pcsave` and `if_id_reg.valid_in <= '1'`.
  - [ ] `id_ex1_reg.flush <= taken` and `ex1_ex2_reg.flush <= taken`.
  - [ ] `u_cflush.flush <= '0'` and `u_cflush.valid_in <= id_valid_post` (`id_valid_eff and (not id_flush)`); `id_ex1_reg` receives pruned control/valid/imm17 from `u_cflush` glue (D-23).
  - [ ] `u_ex1` folds SrcB (`idex_b_or_imm`) and PC_ret/WData (`ex1_alt_in`, `ex1_insel_eff`); `u_e1e2` receives folded `ex1_addr_or_imm`; `u_ex2` receives reconstructed `ex2_ctrl_to_ex2` with `X2_EASEL => '1'` (since `e1e2_b_fwd` is tied to `ZERO32`).
  - [ ] `u_haz` and `u_fwd` receive reconstructed `idex_m2r_eff`, `e1e2_m2r_eff`, `e2m_m2r_eff`; `u_mwb` restores `W_M2R` via `mwb_wb_ctrl_in`.
  - [ ] `ex2_stage.rti_en <= wb_stage.rti_en_eff`; `unified_ram.we <= mem_wr_eff`; `ram_addr_mux.mem_op <= mem_op`.
  - [ ] `dbg_out_en` toggles exactly once per executed `OUT` (checked in `tb_processor`).

---

### 7.2 Software toolchain, simulation & review

<a id="SW-01"></a>

### SW-01 · `asm/assemble.py` — Wave 5 · 3.0 %

**Files:** `asm/assemble.py`, `reports/assemble.md` · **Gate:** assembles all 29 opcodes + labels + `.ORG` cleanly · **Depends on:** nothing (uses the §5.2 / §5.3 ISA only)

**What to build:** a two-pass Python 3 assembler.

- [ ] Syntax: `.ORG <hex_or_dec_addr>`, labels (`LOOP:`), comments (`#` or `;`), `.WORD <hex_or_dec_val>` (vector-table entries at `0x000–0x003` and data), decimal/hex (`0x..`) signed or unsigned immediates.
- [ ] All **29 mnemonics** of the ISA table (§5.2); automatically sets `Two_Word` (bit 17) and `Int_Index` (bit 16).
- [ ] Copies the `*` register fields exactly as in the ISA table (NOT, INC, CMP, SHR, SHL, SWAP) and emits 1 or 2 32-bit words per instruction (Word 2 = `Imm16/Off16/Target16` in bits `[15:0]`, upper half 0).
- [ ] Output: a **4096-line `.mem` file** (8 uppercase hex digits per line; unused words `00000000`) exactly as §5.9.2.
- [ ] Implement the operand grammar, `.WORD <label>`, range checks and `#@` scenario comments of **§5.9.1** verbatim (the assembler ignores `#@` lines).
- [ ] CLI: `python3 asm/assemble.py input.asm output.mem` — **non-zero exit code** on syntax / range / undefined-label errors.
- [ ] Range checks: shift amounts, 16-bit immediates, 12-bit targets, 4096-word limit.
- [ ] Self-test: assemble a mini program containing every mnemonic and hand-verify the bit patterns of at least one instruction per format.

**Step checklist**

- [ ] Read the §5.2 ISA table and the requirements above
- [ ] Write `asm/assemble.py`
- [ ] Run the self-test (all 29 opcodes, labels, `.ORG`, `.WORD`) — passes
- [ ] SAVE `asm/assemble.py` + `reports/assemble.md` (`STATUS: DONE`)
- [ ] SEND both files in chat (Delivery Block)
- [ ] TICK `SW-01` in §1 · print TASK COMPLETION REPORT

<a id="SW-02"></a>

### SW-02 · `asm/iss.py` — Wave 5 · 3.0 %

**Files:** `asm/iss.py`, `reports/iss.md` · **Gate:** self-tests pass on ALU, stack, branches, INT/RTI/HWINT · **Depends on:** SW-01 (to build test images)

**What to build:** an architectural golden ISA simulator in Python 3 that reads a 4096-line `.mem` file plus the optional `#@IN_PORT` / `#@INTR` / `#@RST` scenario directives of its `.asm` (§5.9), executes until `HLT` (or the max-step guard) and writes an `.exp` file in the **exact format of §5.9.3**:

- header lines copied from the `#@` directives of the `.asm` (`--asm` option, §5.9.4);
- one `OUT <k> <hex32>` per executed `OUT` instruction, in order (repeated values included); a `RESET` line between two runs when a `RST` header exists;
- `FINAL_SP`, `FINAL_CCR`, `END`. Registers and memory are not compared by the RTL testbench — programs `OUT` what must be checked (rule S-2).

CLI: `python3 asm/iss.py <in.mem> <out.exp> [--asm <prog.asm>]`; exit code 1 if `HLT` is not reached within 100 000 retired instructions.

Must match the ISA semantics 100 % :

- [ ] R0 is a normal writable register
- [ ] SUB / CMP set `C=1` on unsigned borrow (`Ra < Rb`)
- [ ] SHL carry = last shifted-out bit; `C=0` when shamt = 0
- [ ] Conditional jumps clear their tested flag **only when taken**
- [ ] INT / HWINT push `PC+1` / `PC`, save `Saved_CCR <= CCR`; RTI restores CCR
- [ ] CALL pushes `PC+2`; RET/RTI pop `zext(M[SP+1][11:0])`
- [ ] PUSH/POP move the full 32 bits; SP starts at `0x00000FFF`
- [ ] Reset / `RST` model and HWINT-after-`retired_n` model exactly as §5.9.4 (memory preserved across reset; `retired_n = −1` ignored)
- [ ] Self-tests: ALU, stack, branches, INT/RTI/HWINT

**Step checklist**

- [ ] Write `asm/iss.py`
- [ ] self-tests pass
- [ ] SAVE
- [ ] SEND
- [ ] TICK `SW-02`
- [ ] REPORT

<a id="SW-03"></a>

### SW-03 · 20-program verification suite `P01..P20` — Wave 5 · 3.0 %

**Files:** `asm/programs/P01..P20.asm`, `asm/mem/P01..P20.mem`, `asm/exp/P01..P20.exp` · **Gate:** all 20 assemble cleanly and generate golden `.exp` · **Depends on:** SW-01, SW-02

**Every program obeys the authoring rules S-1…S-6 of §5.9.5** (vector table layout, observability via `OUT` + `HLT`, < 3 000 cycles, timing-insensitive interrupt tests, `#@IN_PORT` / `#@INTR` / `#@RST` directives).

For each program: write `.asm` → `python3 asm/assemble.py in.asm out.mem` → `python3 asm/iss.py out.mem out.exp --asm in.asm`. **Send each finished program (`.asm` + `.exp`) immediately**, then tick its box. Tick `SW-03` in §1 only after all 20 are done.

- [ ] **P01_alu_basic** — LDM, ADD, SUB, AND, NOT, INC, IADD, MOV, OUT (including R0 as source & destination)
- [ ] **P02_shifts_flags** — SHL/SHR (shamt 0, 1, 4, 31), SETC, CMP, Z/N/C flag updates & preservation
- [ ] **P03_mem_ldd_std** — LDD/STD positive & negative offsets, structural MemOp fetch stalls
- [ ] **P04_stack_push_pop** — PUSH/POP full 32-bit values, SP init `0xFFF`, nested stack depth
- [ ] **P05_fwd_chains** — back-to-back distance-1, 2, 3, 4 RAW dependencies (EX1/EX2, EX2/MEM, WB, RF bypass, R0 fwd)
- [ ] **P06_load_use_1w** — LDD/POP followed immediately (2 stalls), 1-apart (1 stall), 2-apart (0 stalls) by consumer
- [ ] **P07_load_use_2w** — LDD followed immediately by a 2-word consumer (IADD, SHL, STD) + simultaneous MemOp
- [ ] **P08_swap_basic** — SWAP Rd,Rs (normal, SWAP R0,R7, SWAP R3,R3 self-swap)
- [ ] **P09_swap_hazards** — ADD→SWAP, LDD→SWAP, SWAP→ADD (verifies NoFwdEX1 blocks EX1/EX2 only, D-11)
- [ ] **P10_branches_cond** — JZ, JN, JC both taken (3-cycle flush + flag clear) and not-taken (0 penalty + flag preserved)
- [ ] **P11_jmp_speculative** — JMP flushing wrong-path STD, PUSH, SETC, SWAP, HLT, INT (zero side effects!)
- [ ] **P12_call_ret_nested** — multi-level nested CALL/RET verifying PC+2 return address and stack integrity
- [ ] **P13_soft_int_0_1** — INT 0 and INT 1 vector dispatch (`M[2]`, `M[3]`), Saved_CCR save/modify/restore via RTI
- [ ] **P14_io_in_out** — IN Rd with forwarding into ADD/OUT, back-to-back OUT
- [ ] **P15_two_word_memop** — STD/LDD in MEM colliding exactly with Word-2 fetch of IADD/LDM/CALL (D-10)
- [ ] **P16_hwint_basic** — external `intr` pulse during a normal ALU loop → Safe Drain → `M[1]` ISR → RTI exact resume
- [ ] **P17_hwint_unsafe** — `intr` asserted mid-2W, mid-SWAP, mid-CALL/RET and mid-INT/RTI → deferred until safe point
- [ ] **P18_hwint_and_hlt** — `intr` asserted after HLT (ignored until `rst`), then `rst` reloads `M[0]` cleanly
- [ ] **P19_fibonacci_loop** — algorithmic loop computing the first 16 Fibonacci numbers via OUT, using stack + branches + R0..R7
- [ ] **P20_full_stress** — combined stress: all 29 opcodes, R0, forwarding, load-use, SWAP, nested CALL, INT 0/1, HWINT, RTI, HLT

**Step checklist**

- [ ] All 20 `.asm` follow §5.9.5 (S-1..S-6) and assemble without error
- [ ] all 20 `.exp` generated
- [ ] SAVE all
- [ ] SEND all (`.asm` + `.exp`; `.mem` only via regeneration command)
- [ ] TICK `SW-03`
- [ ] REPORT

<a id="TOP-02"></a>

### TOP-02 · `tb/top/tb_processor.vhd` — Wave 6 · 3.0 %

**Files:** `tb/top/tb_processor.vhd`, `reports/tb_processor.md` · **Gate:** `TB_RESULT processor PASS` on **ALL 20 programs** P01..P20 · **Depends on:** TOP-01, SW-03

- [ ] Generics `PROG_MEM : string` (wired to `processor.INIT_FILE`) and `PROG_EXP : string`; **one simulation run = one program**; `sim/run_all.sh` loops over P01–P20 with `-gPROG_MEM=asm/mem/Pxx.mem -gPROG_EXP=asm/exp/Pxx.exp`.
- [ ] Parse the `.exp` file with `std.textio` exactly per §5.9.3 (`NAME`, `IN_PORT`, `INTR`, `RST`, `OUT`, `RESET`, `FINAL_SP`, `FINAL_CCR`, `END`).
- [ ] Pulses `rst='1'` for 5 cycles at start; drives `in_port` = `IN_PORT` constant; raises `intr` for 1 cycle at every `INTR <cycle>`; pulses `rst` for 5 cycles at `RST <cycle>` (cycles counted from the first rising edge after the initial reset is released; stimulus changes on falling edges, §4.5).
- [ ] Monitors `dbg_out_en` (D-13): whenever it is `'1'`, after the next rising edge (+1 ns) compares `out_port` with the next expected `OUT` value; checks the count of OUTs per run; waits for `dbg_halted='1'` (twice when a `RST` header exists) with a **10,000-cycle watchdog** timeout.
- [ ] Compares every expected OUT.PORT sequence and the final `dbg_sp` / `dbg_ccr` against the `.exp` file.
- [ ] Prints exactly one final line: `TB_RESULT processor PASS` or `TB_RESULT processor FAIL <n_errors>`.
- [ ] P01–P05 pass (`TB_RESULT processor PASS`, expected OUT sequence + final SP/CCR match)
- [ ] P06–P10 pass
- [ ] P11–P15 pass
- [ ] P16–P20 pass
- [ ] SAVE
- [ ] SEND
- [ ] TICK `TOP-02`
- [ ] REPORT

<a id="SIM-01"></a>

### SIM-01 · simulation scripts `sim/` — Wave 6 · 2.0 %

**Files:** `sim/compile_order.txt`, `sim/run_all.sh`, `sim/run_all.do` · **Gate:** one-command execution runs all testbenches + 20 programs · **Depends on:** all VHDL tasks, SW-01..03

- [ ] **`sim/compile_order.txt`** — exact dependency order:
  1. `src/pkg/proc_pkg.vhd`
  2. `src/common/*.vhd` (reg_en, mux2, mux4, adder_n, input_sync, edge_detect)
  3. `src/fetch/*.vhd` (unified_ram, pc_unit, ram_addr_mux, if_id_reg)
  4. `src/decode/*.vhd` (dec_sel, decoder, reg_file, sign_zero_ext, ctrl_flush, id_ex1_reg)
  5. `src/control/*.vhd` (hazard_unit, issue_fsm, swap_sequencer, int_reset_fsm, vector_gen, fwd_unit)
  6. `src/execute1/*.vhd` (alu_ctrl, alu, ex1_ex2_reg, ex1_stage)
  7. `src/execute2/*.vhd` (branch_unit, ccr_unit, sp_unit, ea_adder, ex2_mem_reg, ex2_stage)
  8. `src/memwb/*.vhd` (mem_wb_reg, wb_stage)
  9. `src/top/processor.vhd`
  10. all `tb/<stage>/tb_*.vhd`
- [ ] **`sim/run_all.sh`** — runs `ghdl -a --std=93` over `compile_order.txt`; runs every unit testbench verifying `TB_RESULT <entity> PASS`; runs `assemble.py` + `iss.py` on P01–P20; runs `tb_processor` on all 20 programs; runs `ghdl --synth --std=93 processor`; **exits non-zero on ANY failure**.
- [ ] **`sim/run_all.do`** — ModelSim/Questa equivalent batch script compiling in `compile_order.txt` order and running all unit + top-level testbenches.
- [ ] SAVE
- [ ] SEND
- [ ] TICK `SIM-01`
- [ ] REPORT

<a id="REV-01"></a>

### REV-01 · Full regression & synthesis — Wave 7 · 2.5 %

**Files:** full regression log + synthesis report (referenced from `reports/SUMMARY.md`) · **Gate:** 100 % unit TBs PASS, 20/20 programs PASS, 0 latches/errors · **Depends on:** every Wave 0–6 task

- [ ] Run `sim/run_all.sh` from a clean checkout — exits 0
- [ ] All 34 unit testbenches print `TB_RESULT <entity> PASS`
- [ ] `tb_processor` passes P01..P20 (20/20)
- [ ] `ghdl --synth --std=93 processor` (and Quartus if available): **0 latches, 0 multi-drivers, 0 combinational loops**, M10K inferred for `unified_ram` and MLAB/BRAM inferred for `reg_file` (`SYNC_READ => true`)
- [ ] SAVE log files
- [ ] SEND logs (or the key excerpts + counts)
- [ ] TICK `REV-01`
- [ ] REPORT

<a id="REV-02"></a>

### REV-02 · `reports/SUMMARY.md` & sign-off — Wave 7 · 1.5 %

**Files:** `reports/SUMMARY.md`, §9 sign-off · **Gate:** complete audit and 100.0 % completion confirmed · **Depends on:** REV-01

- [ ] Every one of the 43 boxes in §1 is `[x]`; counts add to 100.0 %
- [ ] Every `reports/<entity>.md` shows `STATUS: DONE`; deviations (if any) reference §10
- [ ] Write `reports/SUMMARY.md` (verification + synthesis summary)
- [ ] Complete §9 and sign it
- [ ] SAVE
- [ ] SEND
- [ ] TICK `REV-02`
- [ ] REPORT (should show OVERALL 100.0 %)

---

## 8. AGENT RELAY PROMPT (copy-paste to every swarm agent)

```text
INSTRUCTIONS FOR SWARM AGENT:
0. YOUR TASK: <TASK-ID> (e.g., IF-02). Do only this task.
1. Read SPEC/VHDL_SWARM_SPEC.md §0, §2, §4 completely, then your task card (§6/§7) and the
   §5 reference parts it cites (Integrator: §5.10; Assembler/Integrator: §5.9), before writing code. The file is the single normative
   source of truth.
2. Check §1 (Master Checklist). Do NOT start Wave N+1 if any task in Wave N is
   unchecked.
3. Work on ONE task/entity at a time. Match EVERY entity name, generic, port name,
   direction, width, encoding, priority rule and test case in §4, §5 and §6 verbatim.
4. Follow the Mandatory FSM Style (explicit binary state encoding + explicit sensitivity list) in §4.3 for issue_fsm,
   swap_sequencer and int_reset_fsm.
5. IMMEDIATE PERSISTENCE + SEND-ON-COMPLETE (QUOTA GUARD): the instant your entity
   compiles cleanly and its testbench prints `TB_RESULT <entity> PASS`:
     - Save src/<stage>/<entity>.vhd, tb/<stage>/tb_<entity>.vhd, reports/<entity>.md
     - SEND all three files, COMPLETE and unabbreviated, in the chat (Delivery Block §2.2)
     - Tick the task's [x] in §1
     - Print the TASK COMPLETION REPORT (§2.3) incl. COMPLETED_SO_FAR
   Do this BEFORE starting the next task so that if quota terminates at any time,
   every finished and passing file is already saved AND visible in the chat.
6. If quota is running low mid-task, STOP, flush all completed or partial files to
   disk, send them, write reports/<entity>.md with STATUS: PARTIAL and the exact
   remaining items, and print the TASK COMPLETION REPORT (0.0% earned for partial tasks).
7. Do NOT optimize for brevity or skip test cases — be 100% correct, thorough and verified.
8. If anything is ambiguous or a dependency file is missing: report BLOCKED with the
   exact question; never guess silently and never stub another task's file.
```

---

## 9. REVIEWER SIGN-OFF CHECKLIST

- [x] All 36 VHDL files in `src/` adhere strictly to §4 (VHDL-1993, no forbidden packages, lower_snake_case, explicit binary-encoded FSMs, zero latches).
- [x] All 34 unit testbenches **and** `tb_processor` pass with `TB_RESULT <entity> PASS` (0 errors).
- [x] All 20 assembly programs P01–P20 match `asm/iss.py` golden traces bit-for-bit.
- [x] `ghdl --synth --std=93 processor` (and Quartus synthesis if available) completes with 0 latches, 0 multi-drivers, 0 combinational loops, and infers M10K RAM for `unified_ram` and MLAB/BRAM for `reg_file` (`SYNC_READ => true`).
- [x] `processor.vhd` matches the §5.10 wiring map instance-for-instance (labels, port maps, Group H glue incl. `dbg_out_en`); no undriven or multi-driven net.
- [x] `.exp` files follow §5.9.3 and every program obeys §5.9.5 (S-1..S-6).
- [x] All 43 checkboxes in §1 are `[x]` (100.0 % COMPLETE).
- [x] `reports/SUMMARY.md` written and archived.

**Reviewer signature / timestamp:** ******\*\*******\_\_******\*\*******

---

## 10. NORMATIVE DECISIONS & DEVIATION LOG

Any change to a name, port, width, encoding or timing contract must be logged here **before** it is implemented.

| ID   | Topic                                                 | Normative resolution                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| ---- | ----------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| D-01 | Saved CCR vs. Figure 2 draft label                    | `T18_Phase1_Report.docx` text (§1.2, §2.1, §5.1–§5.3) and `FinitoDataflow.drawio.xml` govern: dedicated 4-bit `Saved_CCR[3:0]` loaded by `SaveCCR` in EX2 and restored by `RTIEn` in WB (overrides Figure 2's outdated `q[31:28]` draft label).                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| D-02 | External pin synchronizers                            | `rst` and `intr` pass through reset-free 2-FF `input_sync` before entering `int_reset_fsm` / `edge_detect`.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| D-03 | Explicit pipeline valid bits                          | Every pipeline register carries a valid bit; all stateful enables (RegWrite, MemRead, MemWrite, SoftIntEn, HwIntEn, FlagWe, SetC, SaveCCR, SP_We, BrEn, OutEn, RetEn, RTIEn) are gated by their stage valid.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| D-04 | R0 general-purpose register                           | R0 is fully writable and participates normally in forwarding and load-use hazard detection (never hardwired to 0).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| D-05 | SUB/CMP Carry flag & SHL shamt=0                      | SUB/CMP set `C='1'` on unsigned borrow (`unsigned(A) < unsigned(B)`). SHL with shamt = 0 sets `C='0'`.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| D-06 | `if_id_reg` pc_ret preservation                       | Dedicated `pc_save_en` (`hwint_pcsave`) loads `ifid_pc_ret` during HWINT `S_T0`; `if_id_flush` clears `ifid_valid` only, preserving `ifid_pc_ret` if `id_stall` and `mem_op` occur simultaneously.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| D-07 | Split of Hazard Unit into `hazard_unit` + `issue_fsm` | Combinational stall/flush/enable logic is isolated in `hazard_unit.vhd`; sequential multi-cycle state (`S_NORMAL`, `S_WAIT_IMM`, `S_RET_INT_HOLD`, `S_HALT`, `use_hold`) is isolated in `issue_fsm.vhd` (initially `type st`; explicit 2-bit binary per D-19).                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| D-08 | `pipe_empty` includes `use_hold`                      | `pipe_empty` requires `use_hold='0'` in addition to all 5 pipeline-register valid bits so HWINT `S_DRAIN` never leaves a skidded instruction in Inst Hold.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| D-09 | `addr_src[1:0]` encoding                              | Normative per Report §5.1: `00` = SP_old, `01` = EA, `10` = SP±1, `11` = `0x000` (overrides DrawIO visual pin order).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| D-10 | Two-word instruction + MemOp bubble                   | `issue_fsm` stays in `S_WAIT_IMM` until `eff_valid='1'` and `id_stall='0'`, preventing a MemOp bubble from corrupting Word 2 capture.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| D-11 | NoFwdEX1 forwarding scope                             | `NoFwdEX1='1'` (SWAP μOp2) blocks only EX1/EX2 (`01`) forwarding so μOp2 receives `Rd_old`, while still forwarding from EX2/MEM (`10`) and WB (`11`) for instructions preceding SWAP.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| D-12 | Reserved opcodes                                      | Opcodes `00111`, `01111`, `10111` decode identically to NOP (all write/branch/mem enables `'0'`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| D-13 | Top-level `dbg_out_en`                                | `processor` gains one output `dbg_out_en <= mwb_valid and mwb_wb_ctrl(W_OUT)` (top-level OUT = 6, was 5) so `tb_processor` can count every `OUT` even when consecutive values are equal. No other port changes.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| D-14 | Toolchain file formats                                | `.asm` grammar, `.mem`, `.exp` (§5.9.3), ISS CLI/model and test-program rules S-1..S-6 (§5.9) are normative. Registers/memory are verified only through `OUT`; HWINT tests are timing-insensitive by construction (S-5).                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| D-15 | Early start of software tasks                         | SW-01..SW-03 have no VHDL dependency and may run in parallel with Waves 0–4 (Wave Gate still applies to every VHDL task and to TOP-02 / SIM-01 / REV-\*).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| D-16 | Audit against Report + schematic                      | Report §1–§6 (ISA, decoder truth table, widths 173/161/90/41/65, events) and `_Diagram.drawio` re-verified against this file: no behavioural conflict. Schematic-only gaps (normative here, not drawn): `issue_fsm` block and its `ret_hold`/`hlt_active`/`use_hold`/`wait_imm` lines to hazard/dec_sel/Int FSM; 2-FF `input_sync` on `rst`/`intr`; valid-gating of `soft_int_eff`/`hw_int_eff`/`rf_we`/`ret_wb_load`/`rti_en_eff`; `load_q = vec_pc_load or ret_wb_load`; `pipe_empty` incl. `use_hold` (D-08); `dbg_out_en`; `freeze` to hazard/PC; `reset_clr` fan-out. Schematic typos: Mem Addr mux pin order (D-09); safe-flag label `HLT` should read `~HLT`. Tests/contract edits: see §3. |
| D-17 | Chat output & file delivery override                  | Per user directive: do **not** paste file contents, Delivery Blocks, or extra prose/reports in chat; save/edit all deliverables directly on disk and output only the terminal command(s) to run. |
| D-18 | VHDL-1993 compatibility across `src/`                 | All 36 `src/` files target VHDL-1993 (`ghdl --std=93`, compatible with VHDL-2008 and Quartus): explicit sensitivity lists instead of `process (all)`; fixed 32-bit `reg_en.RST_VAL` (uses `RST_VAL(W-1 downto 0)`, sim-only `assert (W >= 1) and (W <= 32)` under `-- synthesis translate_off/on`); `unified_ram` & `processor` default `INIT_FILE := "NONE"` (accepting `""` or `"NONE"`) with a custom VHDL-1993 `hex_val`/`init_ram` loader using `std.textio` only (no `std_logic_textio`) under `-- synthesis translate_off/on`, and explicit read-before-write M10K RAM. |
| D-19 | Explicit binary-encoded FSMs                          | Replaced enumerated `type st` with explicit binary constants, explicit `p_comb` sensitivity lists, and `when others => next_state <= <reset_state>;`: `issue_fsm` (`std_logic_vector(1 downto 0)`, `"00"`–`"11"`), `swap_sequencer` (`std_logic`, `'0'`/`'1'`), and `int_reset_fsm` (`std_logic_vector(3 downto 0)`, `"0000"`–`"1011"`). |
| D-20 | `int_reset_fsm` Mealy `freeze` & `intr_pending` prio  | On `S_RUN -> S_DRAIN` (`soft_int_en='0' and intr_pending='1' and safe_for_hwint='1'`), `int_reset_fsm` asserts Mealy `freeze='1'` immediately so fetch halts and IF/ID flushes while the safe ID instruction issues and PC stays at the exact resume address. In `p_state`, `intr_pulse='1'` takes priority over acceptance clear so back-to-back interrupt pulses are never lost. |
| D-21 | `reg_file.SYNC_READ` & pipeline `DATAPATH_RESET`      | Added `reg_file.SYNC_READ : boolean := false` (`true` in `processor.vhd`: dual-copy 8×32 synchronous-read RAM `regs_a`/`regs_b` with registered read addresses, 8-bit `valid_mask`, `vld1_q`/`vld2_q`, `sim_regs` for MLAB/BRAM inference and next-cycle EX1 write-through). Added `DATAPATH_RESET : boolean := true` on `id_ex1_reg`, `ex1_ex2_reg`, `ex2_mem_reg`, `mem_wb_reg` (`false` in `processor.vhd`: `clr`/`flush` resets only `valid_r`, relying on D-03 valid gating). |
| D-22 | Leaf-unit FPGA area optimizations                     | Internal `pc_unit.pc_reg` and `sp_unit.sp_reg` narrowed to 12 bits (modulo-4096 wrap, zero-extended to 32-bit outputs); `ccr_unit` narrowed to 3-bit `ccr_reg`/`saved_ccr_reg` (zero-extended to 4-bit); `dec_sel` merged 32-bit Inst Hold + 16-bit Word-1 Reg into two 16-bit regs (`hi_reg`, `lo_reg`, 32 FFs); `alu` implemented via a shared 33-bit carry chain and unified 33-bit bit-reversed 3-stage radix barrel shifter (bit-exact); `hazard_unit.id_flush` dropped redundant `(wait_imm and (not eff_valid))` term. |
| D-23 | `processor.vhd` top-level FF pruning & stage folding  | `u_irfsm.hw_int_en <= '0'` (`hw_int_eff` removed); `u_ram.wdata <= e2m_res` (`e2m_wdata` open, `wdata_in => ZERO32`); `u_decsel` leaves `rdst`/`two_word` open; `u_cflush.flush <= '0'` with `valid_in <= id_valid_post`; `u_idex` stores 17-bit immediate, ties `a_in`/`b_in` to `ZERO32` (uses `u_rf` `SYNC_READ => true`), forces LDD to `ALU_ADD`, prunes `M_HINT`, `W_M2R` (reconstructed as `m_ctrl(M_RD) and wb_ctrl(W_REGW)` and restored in `mwb_wb_ctrl_in`), and 8 reconstructible EX2 ctrl bits; `u_ex1` folds SrcB and PC_ret/WData muxes (`idex_b_or_imm`, `ex1_alt_in`, `ex1_insel_eff`); `u_e1e2` stores folded 12-bit EA/imm (`ex1_addr_or_imm`), ties `b_fwd_in`/`pc_ret_in` to `ZERO32`; `u_ex2` reconstructs `ex2_ctrl_to_ex2` with `X2_EASEL => '1'`; `u_e2m` latches `ex2_res_in => wdata`. |

_End of specification._
