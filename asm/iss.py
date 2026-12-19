#!/usr/bin/env python3
"""Golden ISA simulator for the T18 6-stage pipelined Von-Neumann processor."""

from __future__ import annotations

import sys
from pathlib import Path
from typing import Dict, List, Optional, Tuple

MEM_SIZE = 4096
MAX_RETIRED = 100_000


class SimError(Exception):
    pass


def sext16(val: int) -> int:
    v = val & 0xFFFF
    return (v | 0xFFFF0000) if (v & 0x8000) else v


def zext16(val: int) -> int:
    return val & 0xFFFF


def parse_directives(asm_path: Optional[Path]) -> Tuple[Optional[int], List[Tuple[int, int]], Optional[int]]:
    in_port: Optional[int] = None
    intrs: List[Tuple[int, int]] = []
    rst_cycle: Optional[int] = None

    if asm_path is None or not asm_path.exists():
        return in_port, intrs, rst_cycle

    for raw in asm_path.read_text(encoding="utf-8").splitlines():
        s = raw.strip()
        if not s.startswith("#@"):
            continue
        parts = s[2:].strip().split()
        if not parts:
            continue
        cmd = parts[0].upper()
        if cmd == "IN_PORT" and len(parts) >= 2:
            in_port = int(parts[1], 16) & 0xFFFFFFFF
        elif cmd == "INTR" and len(parts) >= 3:
            intrs.append((int(parts[1], 10), int(parts[2], 10)))
        elif cmd == "RST" and len(parts) >= 2:
            rst_cycle = int(parts[1], 10)

    return in_port, intrs, rst_cycle


def load_mem(mem_path: Path) -> List[int]:
    lines = [ln.strip() for ln in mem_path.read_text(encoding="utf-8").splitlines() if ln.strip()]
    if len(lines) != MEM_SIZE:
        raise SimError(f"{mem_path}: expected {MEM_SIZE} lines, got {len(lines)}")
    return [int(ln, 16) & 0xFFFFFFFF for ln in lines]


def run_once(
    mem: List[int],
    in_port_val: int,
    intr_targets: List[int],
    in_seq: Optional[List[int]] = None,
) -> Tuple[List[int], int, int]:
    regs = [0] * 8
    sp = 0x00000FFF
    ccr = 0  # bit0=Z, bit1=N, bit2=C
    saved_ccr = 0
    pc = mem[0] & 0xFFF
    outs: List[int] = []
    retired = 0
    intr_idx = 0
    in_vals = in_seq if in_seq else [in_port_val & 0xFFFFFFFF]
    in_idx = 0

    def set_zn(res: int) -> None:
        nonlocal ccr
        z = 1 if (res & 0xFFFFFFFF) == 0 else 0
        n = 1 if (res & 0x80000000) != 0 else 0
        ccr = (ccr & 0b100) | (n << 1) | z

    def set_znc(res: int, c: int) -> None:
        nonlocal ccr
        z = 1 if (res & 0xFFFFFFFF) == 0 else 0
        n = 1 if (res & 0x80000000) != 0 else 0
        ccr = ((c & 1) << 2) | (n << 1) | z

    while retired < MAX_RETIRED:
        while intr_idx < len(intr_targets) and intr_targets[intr_idx] < 0:
            intr_idx += 1
        if intr_idx < len(intr_targets) and retired == intr_targets[intr_idx]:
            mem[sp & 0xFFF] = pc & 0xFFFFFFFF
            saved_ccr = ccr & 0x7
            sp = (sp - 1) & 0xFFFFFFFF
            pc = mem[1] & 0xFFF
            intr_idx += 1
            continue

        w1 = mem[pc & 0xFFF]
        op = (w1 >> 27) & 0x1F
        rdst = (w1 >> 24) & 0x7
        rsrc1 = (w1 >> 21) & 0x7
        rsrc2 = (w1 >> 18) & 0x7
        two_w = (w1 >> 17) & 0x1
        idx = (w1 >> 16) & 0x1
        w2 = mem[(pc + 1) & 0xFFF] if two_w else 0

        next_pc = (pc + (2 if two_w else 1)) & 0xFFF
        retired += 1

        if op == 0b00000:  # NOP
            pass
        elif op == 0b00001:  # HLT
            return outs, sp, ccr & 0x7
        elif op == 0b00010:  # SETC
            ccr = (ccr | 0b100) & 0x7
        elif op == 0b00011:  # NOT
            res = (~regs[rsrc1]) & 0xFFFFFFFF
            regs[rdst] = res
            set_zn(res)
        elif op == 0b00100:  # INC
            tmp = regs[rsrc1] + 1
            res = tmp & 0xFFFFFFFF
            c = (tmp >> 32) & 1
            regs[rdst] = res
            set_znc(res, c)
        elif op == 0b00101:  # OUT
            outs.append(regs[rsrc1] & 0xFFFFFFFF)
        elif op == 0b00110:  # IN
            regs[rdst] = in_vals[in_idx] & 0xFFFFFFFF
            if in_idx + 1 < len(in_vals):
                in_idx += 1
        elif op == 0b01000:  # ADD
            tmp = regs[rsrc1] + regs[rsrc2]
            res = tmp & 0xFFFFFFFF
            c = (tmp >> 32) & 1
            regs[rdst] = res
            set_znc(res, c)
        elif op == 0b01001:  # SUB
            a, b = regs[rsrc1], regs[rsrc2]
            res = (a - b) & 0xFFFFFFFF
            c = 1 if a < b else 0
            regs[rdst] = res
            set_znc(res, c)
        elif op == 0b01010:  # AND
            res = (regs[rsrc1] & regs[rsrc2]) & 0xFFFFFFFF
            regs[rdst] = res
            set_zn(res)
        elif op == 0b01011:  # IADD
            tmp = regs[rsrc1] + sext16(w2)
            res = tmp & 0xFFFFFFFF
            c = (tmp >> 32) & 1
            regs[rdst] = res
            set_znc(res, c)
        elif op == 0b01100:  # CMP
            a, b = regs[rsrc1], regs[rsrc2]
            res = (a - b) & 0xFFFFFFFF
            c = 1 if a < b else 0
            set_znc(res, c)
        elif op == 0b01101:  # SHR
            sh = w2 & 0x1F
            res = (regs[rsrc1] >> sh) & 0xFFFFFFFF
            regs[rdst] = res
            set_zn(res)
        elif op == 0b01110:  # SHL
            sh = w2 & 0x1F
            a = regs[rsrc1]
            res = (a << sh) & 0xFFFFFFFF
            c = 0 if sh == 0 else ((a >> (32 - sh)) & 1)
            regs[rdst] = res
            set_znc(res, c)
        elif op == 0b10000:  # MOV
            regs[rdst] = regs[rsrc1]
        elif op == 0b10001:  # SWAP
            v1, v2 = regs[rsrc1], regs[rsrc2]
            regs[rdst] = v1
            regs[rsrc1] = v2
        elif op == 0b10010:  # LDM
            regs[rdst] = zext16(w2)
        elif op == 0b10011:  # LDD
            ea = (regs[rsrc1] + sext16(w2)) & 0xFFF
            regs[rdst] = mem[ea]
        elif op == 0b10100:  # STD
            ea = (regs[rsrc2] + sext16(w2)) & 0xFFF
            mem[ea] = regs[rsrc1] & 0xFFFFFFFF
        elif op == 0b10101:  # PUSH
            mem[sp & 0xFFF] = regs[rsrc1] & 0xFFFFFFFF
            sp = (sp - 1) & 0xFFFFFFFF
        elif op == 0b10110:  # POP
            sp = (sp + 1) & 0xFFFFFFFF
            regs[rdst] = mem[sp & 0xFFF]
        elif op == 0b11000:  # JZ
            if (ccr & 0b001) != 0:
                ccr &= ~0b001
                next_pc = w2 & 0xFFF
        elif op == 0b11001:  # JN
            if (ccr & 0b010) != 0:
                ccr &= ~0b010
                next_pc = w2 & 0xFFF
        elif op == 0b11010:  # JC
            if (ccr & 0b100) != 0:
                ccr &= ~0b100
                next_pc = w2 & 0xFFF
        elif op == 0b11011:  # JMP
            next_pc = w2 & 0xFFF
        elif op == 0b11100:  # CALL
            mem[sp & 0xFFF] = (pc + 2) & 0xFFFFFFFF
            sp = (sp - 1) & 0xFFFFFFFF
            next_pc = w2 & 0xFFF
        elif op == 0b11101:  # RET
            sp = (sp + 1) & 0xFFFFFFFF
            next_pc = mem[sp & 0xFFF] & 0xFFF
        elif op == 0b11110:  # INT
            mem[sp & 0xFFF] = (pc + 1) & 0xFFFFFFFF
            saved_ccr = ccr & 0x7
            sp = (sp - 1) & 0xFFFFFFFF
            next_pc = mem[2 + idx] & 0xFFF
        elif op == 0b11111:  # RTI
            sp = (sp + 1) & 0xFFFFFFFF
            next_pc = mem[sp & 0xFFF] & 0xFFF
            ccr = saved_ccr & 0x7
        else:
            pass  # Reserved opcodes behave as NOP

        pc = next_pc

    raise SimError(f"Program did not reach HLT within {MAX_RETIRED} instructions")


def simulate(
    mem: List[int],
    name: str,
    asm_path: Optional[Path] = None,
    in_init: Optional[int] = None,
    in_at: Optional[List[Tuple[int, int]]] = None,
) -> str:
    in_port, intrs, rst_cycle = parse_directives(asm_path)
    if in_init is not None:
        in_port = in_init & 0xFFFFFFFF
    in_val = 0 if in_port is None else in_port
    in_at_list = in_at if in_at is not None else []
    in_seq = [in_val] + [v & 0xFFFFFFFF for _, v in in_at_list]

    lines: List[str] = [
        f"# {name}  (generated by asm/iss.py - do not edit)",
        f"NAME {name}",
    ]
    if in_port is not None:
        lines.append(f"IN_PORT {in_port:08X}")
    for cyc, val in in_at_list:
        lines.append(f"IN_AT {cyc} {val & 0xFFFFFFFF:08X}")
    for cyc, ret_n in intrs:
        lines.append(f"INTR {cyc} {ret_n}")
    if rst_cycle is not None:
        lines.append(f"RST {rst_cycle}")

    intr_targets = [ret_n for _, ret_n in intrs]
    outs1, sp, ccr = run_once(mem, in_val, intr_targets, in_seq=in_seq)
    for k, v in enumerate(outs1):
        lines.append(f"OUT {k} {v:08X}")

    if rst_cycle is not None:
        lines.append("RESET")
        outs2, sp, ccr = run_once(mem, in_val, [], in_seq=in_seq)
        for k, v in enumerate(outs2):
            lines.append(f"OUT {k} {v:08X}")

    lines.append(f"FINAL_SP {sp:08X}")
    lines.append(f"FINAL_CCR {ccr & 0x7:X}")
    lines.append("END")
    return "\n".join(lines) + "\n"


def self_test() -> None:
    from assemble import assemble_lines

    # Self-test: ALU (R0 writable, SUB borrow, SHL carry), stack, branches (flag clear), INT/RTI/HWINT
    prog = [
        ".ORG 0",
        ".WORD start",
        ".WORD isr_hw",
        ".WORD isr_s0",
        ".ORG 0x10",
        "start: LDM R0, 5",
        "LDM R1, 10",
        "SUB R2, R0, R1",     # 5 - 10 => C=1, N=1
        "JC c_taken",
        "HLT",
        "c_taken: JC should_not", # C was cleared by taken JC
        "SHL R0, 0",          # C=0
        "JC should_not",
        "LDM R3, 0x1234",
        "PUSH R3",
        "POP R4",
        "OUT R4",             # OUT 0: 00001234
        "SETC",
        "INT 0",              # saves C=1, jumps to isr_s0
        "JC after_rti",       # C restored by RTI!
        "HLT",
        "after_rti: OUT R0",  # OUT 1: 00000005
        "HLT",
        "should_not: HLT",
        ".ORG 0x40",
        "isr_s0: LDM R5, 1",
        "ADD R5, R5, R5",     # clears C to 0
        "OUT R5",             # OUT from isr_s0? Wait: check order: OUT 1 is 00000002, OUT 2 is 00000005
        "RTI",
        ".ORG 0x50",
        "isr_hw: INC R0",
        "RTI",
    ]
    mem = assemble_lines(prog)
    # Run without HWINT
    outs, sp, ccr = run_once(list(mem), 0, [])
    assert outs == [0x1234, 0x2, 0x5], f"Expected [0x1234, 2, 5], got {outs}"
    assert sp == 0xFFF
    assert ccr == 0  # JC cleared C

    # Run with HWINT after 5 instructions
    outs_hw, sp_hw, _ = run_once(list(mem), 0, [5])
    assert outs_hw == [0x1234, 0x2, 0x6], f"Expected [0x1234, 2, 6], got {outs_hw}"
    assert sp_hw == 0xFFF
    print("SW-02 iss.py self-test PASS")


def main(argv: List[str]) -> int:
    if len(argv) == 2 and argv[1] == "--selftest":
        self_test()
        return 0

    if len(argv) < 3:
        print(
            "Usage: python asm/iss.py <in.mem> <out.exp> [--asm <prog.asm>] [--in-init <hex32>] [--in-at <cyc>:<hex32> ...]",
            file=sys.stderr,
        )
        return 1

    mem_path = Path(argv[1])
    exp_path = Path(argv[2])
    asm_path: Optional[Path] = None
    in_init: Optional[int] = None
    in_at: List[Tuple[int, int]] = []

    i = 3
    while i < len(argv):
        flag = argv[i]
        if flag == "--asm" and i + 1 < len(argv):
            asm_path = Path(argv[i + 1])
            i += 2
        elif flag == "--in-init" and i + 1 < len(argv):
            try:
                in_init = int(argv[i + 1], 16) & 0xFFFFFFFF
            except ValueError as exc:
                print(f"ERROR: invalid --in-init value '{argv[i + 1]}': {exc}", file=sys.stderr)
                return 1
            i += 2
        elif flag == "--in-at" and i + 1 < len(argv):
            tok = argv[i + 1]
            if ":" not in tok:
                print(f"ERROR: --in-at expects <cycle>:<hex32>, got '{tok}'", file=sys.stderr)
                return 1
            cyc_s, val_s = tok.split(":", 1)
            try:
                in_at.append((int(cyc_s, 10), int(val_s, 16) & 0xFFFFFFFF))
            except ValueError as exc:
                print(f"ERROR: invalid --in-at '{tok}': {exc}", file=sys.stderr)
                return 1
            i += 2
        else:
            print(
                "Usage: python asm/iss.py <in.mem> <out.exp> [--asm <prog.asm>] [--in-init <hex32>] [--in-at <cyc>:<hex32> ...]",
                file=sys.stderr,
            )
            return 1

    name = asm_path.stem if asm_path is not None else mem_path.stem

    try:
        mem = load_mem(mem_path)
        exp_text = simulate(mem, name, asm_path, in_init=in_init, in_at=in_at)
    except (OSError, SimError, ValueError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1

    exp_path.parent.mkdir(parents=True, exist_ok=True)
    exp_path.write_text(exp_text, encoding="utf-8", newline="\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
