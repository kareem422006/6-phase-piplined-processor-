#!/usr/bin/env python3
"""Two-pass assembler for the T18 6-stage pipelined Von-Neumann processor."""

from __future__ import annotations

import re
import sys
from pathlib import Path
from typing import Dict, List, Optional, Tuple

MEM_SIZE = 4096

OPCODES: Dict[str, int] = {
    "NOP": 0b00000,
    "HLT": 0b00001,
    "SETC": 0b00010,
    "NOT": 0b00011,
    "INC": 0b00100,
    "OUT": 0b00101,
    "IN": 0b00110,
    "ADD": 0b01000,
    "SUB": 0b01001,
    "AND": 0b01010,
    "IADD": 0b01011,
    "CMP": 0b01100,
    "SHR": 0b01101,
    "SHL": 0b01110,
    "MOV": 0b10000,
    "SWAP": 0b10001,
    "LDM": 0b10010,
    "LDD": 0b10011,
    "STD": 0b10100,
    "PUSH": 0b10101,
    "POP": 0b10110,
    "JZ": 0b11000,
    "JN": 0b11001,
    "JC": 0b11010,
    "JMP": 0b11011,
    "CALL": 0b11100,
    "RET": 0b11101,
    "INT": 0b11110,
    "RTI": 0b11111,
}

TWO_WORD_OPS = {"IADD", "SHR", "SHL", "LDM", "LDD", "STD", "JZ", "JN", "JC", "JMP", "CALL"}
LABEL_RE = re.compile(r"^([A-Za-z_][A-Za-z0-9_]*):\s*(.*)$")
MEM_OP_RE = re.compile(r"^([^()]+)\(\s*([Rr][0-7])\s*\)$")
HEX_WORD_RE = re.compile(r"^[+-]?(?:0[xX])?[0-9A-Fa-f]+$")


class AsmError(Exception):
    pass


def strip_comment(line: str) -> str:
    cut = len(line)
    for tok in ("//", "#", ";"):
        idx = line.find(tok)
        if idx != -1 and idx < cut:
            cut = idx
    return line[:cut]


def parse_reg(tok: str, lineno: int) -> int:
    t = tok.strip().upper()
    if len(t) == 2 and t[0] == "R" and t[1] in "01234567":
        return int(t[1])
    raise AsmError(f"Line {lineno}: invalid register '{tok}'")


def parse_num(tok: str, lineno: int, default_base: int = 16) -> int:
    t = tok.strip()
    try:
        if t.lower().startswith(("0x", "-0x", "+0x")):
            return int(t, 16)
        return int(t, default_base)
    except ValueError as exc:
        raise AsmError(f"Line {lineno}: invalid number '{tok}'") from exc


def parse_num_or_label(tok: str, labels: Dict[str, int], lineno: int, default_base: int = 16) -> int:
    t = tok.strip()
    if t in labels:
        return labels[t]
    try:
        return parse_num(t, lineno, default_base)
    except AsmError:
        raise AsmError(f"Line {lineno}: undefined label or invalid number '{tok}'")


def split_operands(op_str: str) -> List[str]:
    if not op_str.strip():
        return []
    return [p.strip() for p in op_str.split(",")]


def encode_w1(op: int, rdst: int = 0, rsrc1: int = 0, rsrc2: int = 0, two_w: int = 0, idx: int = 0) -> int:
    return (
        ((op & 0x1F) << 27)
        | ((rdst & 0x7) << 24)
        | ((rsrc1 & 0x7) << 21)
        | ((rsrc2 & 0x7) << 18)
        | ((two_w & 0x1) << 17)
        | ((idx & 0x1) << 16)
    )


def assemble_lines(lines: List[str], default_base: int = 16) -> List[int]:
    labels: Dict[str, int] = {}
    items: List[Tuple[int, str, str]] = []  # (lineno, kind, text)
    loc = 0

    # Pass 1: collect labels & locations
    for lineno, raw in enumerate(lines, start=1):
        s = strip_comment(raw).strip()
        if not s:
            continue

        while True:
            m = LABEL_RE.match(s)
            if not m:
                break
            lbl, rest = m.group(1), m.group(2).strip()
            if lbl in labels:
                raise AsmError(f"Line {lineno}: duplicate label '{lbl}'")
            labels[lbl] = loc
            s = rest
            if not s:
                break
        if not s:
            continue

        parts = s.split(None, 1)
        head = parts[0].upper()
        tail = parts[1].strip() if len(parts) > 1 else ""

        if head == ".ORG":
            if not tail:
                raise AsmError(f"Line {lineno}: .ORG requires an address")
            addr = parse_num(tail, lineno, default_base)
            if not (0 <= addr < MEM_SIZE):
                raise AsmError(f"Line {lineno}: .ORG address 0x{addr:X} out of range 0..FFF")
            loc = addr
        elif head == ".WORD":
            if loc >= MEM_SIZE:
                raise AsmError(f"Line {lineno}: address 0x{loc:X} exceeds FFF")
            items.append((lineno, "WORD", tail))
            loc += 1
        elif head in OPCODES:
            nwords = 2 if head in TWO_WORD_OPS else 1
            if loc + nwords - 1 >= MEM_SIZE:
                raise AsmError(f"Line {lineno}: instruction at 0x{loc:X} exceeds FFF")
            items.append((lineno, head, tail))
            loc += nwords
        elif tail == "" and HEX_WORD_RE.match(head):
            if loc >= MEM_SIZE:
                raise AsmError(f"Line {lineno}: address 0x{loc:X} exceeds FFF")
            items.append((lineno, "WORD", head))
            loc += 1
        else:
            raise AsmError(f"Line {lineno}: unknown mnemonic or directive '{parts[0]}'")

    # Pass 2: encode words
    mem: List[Optional[int]] = [None] * MEM_SIZE
    loc = 0

    def emit(addr: int, val: int, lineno: int) -> None:
        if not (0 <= addr < MEM_SIZE):
            raise AsmError(f"Line {lineno}: address 0x{addr:X} out of range 0..FFF")
        if mem[addr] is not None:
            raise AsmError(f"Line {lineno}: memory overlap at address 0x{addr:03X}")
        mem[addr] = val & 0xFFFFFFFF

    # Re-walk with .ORG tracking
    loc = 0
    for lineno, raw in enumerate(lines, start=1):
        s = strip_comment(raw).strip()
        if not s:
            continue
        while True:
            m = LABEL_RE.match(s)
            if not m:
                break
            s = m.group(2).strip()
            if not s:
                break
        if not s:
            continue

        parts = s.split(None, 1)
        head = parts[0].upper()
        tail = parts[1].strip() if len(parts) > 1 else ""

        if head == ".ORG":
            loc = parse_num(tail, lineno, default_base)
            continue

        if head == ".WORD" or (head not in OPCODES and tail == "" and HEX_WORD_RE.match(head)):
            val_tok = tail if head == ".WORD" else head
            ops = split_operands(val_tok)
            if len(ops) != 1:
                raise AsmError(f"Line {lineno}: .WORD expects 1 operand")
            val = parse_num_or_label(ops[0], labels, lineno, default_base)
            if not (-0x80000000 <= val <= 0xFFFFFFFF):
                raise AsmError(f"Line {lineno}: .WORD value {val} out of 32-bit range")
            emit(loc, val, lineno)
            loc += 1
            continue

        op_code = OPCODES[head]
        ops = split_operands(tail)

        if head in ("NOP", "HLT", "SETC", "RET", "RTI"):
            if len(ops) != 0:
                raise AsmError(f"Line {lineno}: {head} takes no operands")
            emit(loc, encode_w1(op_code), lineno)
            loc += 1

        elif head in ("NOT", "INC"):
            if len(ops) != 1:
                raise AsmError(f"Line {lineno}: {head} expects 1 operand (Rd)")
            rd = parse_reg(ops[0], lineno)
            emit(loc, encode_w1(op_code, rdst=rd, rsrc1=rd), lineno)
            loc += 1

        elif head in ("IN", "POP"):
            if len(ops) != 1:
                raise AsmError(f"Line {lineno}: {head} expects 1 operand (Rd)")
            rd = parse_reg(ops[0], lineno)
            emit(loc, encode_w1(op_code, rdst=rd), lineno)
            loc += 1

        elif head in ("OUT", "PUSH"):
            if len(ops) != 1:
                raise AsmError(f"Line {lineno}: {head} expects 1 operand (Rs)")
            rs = parse_reg(ops[0], lineno)
            emit(loc, encode_w1(op_code, rsrc1=rs), lineno)
            loc += 1

        elif head in ("ADD", "SUB", "AND"):
            if len(ops) != 3:
                raise AsmError(f"Line {lineno}: {head} expects 3 operands (Rd, Rs1, Rs2)")
            rd = parse_reg(ops[0], lineno)
            rs1 = parse_reg(ops[1], lineno)
            rs2 = parse_reg(ops[2], lineno)
            emit(loc, encode_w1(op_code, rdst=rd, rsrc1=rs1, rsrc2=rs2), lineno)
            loc += 1

        elif head == "IADD":
            if len(ops) != 3:
                raise AsmError(f"Line {lineno}: IADD expects 3 operands (Rd, Rs, imm)")
            rd = parse_reg(ops[0], lineno)
            rs = parse_reg(ops[1], lineno)
            imm = parse_num(ops[2], lineno, default_base)
            if not (-32768 <= imm <= 65535):
                raise AsmError(f"Line {lineno}: IADD immediate {imm} out of 16-bit range")
            emit(loc, encode_w1(op_code, rdst=rd, rsrc1=rs, two_w=1), lineno)
            emit(loc + 1, imm & 0xFFFF, lineno)
            loc += 2

        elif head == "CMP":
            if len(ops) != 2:
                raise AsmError(f"Line {lineno}: CMP expects 2 operands (Rd, Rs)")
            rd = parse_reg(ops[0], lineno)
            rs = parse_reg(ops[1], lineno)
            emit(loc, encode_w1(op_code, rdst=0, rsrc1=rd, rsrc2=rs), lineno)
            loc += 1

        elif head == "MOV":
            if len(ops) != 2:
                raise AsmError(f"Line {lineno}: MOV expects 2 operands (Rd, Rs)")
            rd = parse_reg(ops[0], lineno)
            rs = parse_reg(ops[1], lineno)
            emit(loc, encode_w1(op_code, rdst=rd, rsrc1=rs), lineno)
            loc += 1

        elif head == "SWAP":
            if len(ops) != 2:
                raise AsmError(f"Line {lineno}: SWAP expects 2 operands (Rd, Rs)")
            rd = parse_reg(ops[0], lineno)
            rs = parse_reg(ops[1], lineno)
            emit(loc, encode_w1(op_code, rdst=rd, rsrc1=rs, rsrc2=rd), lineno)
            loc += 1

        elif head in ("SHL", "SHR"):
            if len(ops) != 2:
                raise AsmError(f"Line {lineno}: {head} expects 2 operands (Rd, shamt)")
            rd = parse_reg(ops[0], lineno)
            sh = parse_num(ops[1], lineno, default_base)
            if not (0 <= sh <= 31):
                raise AsmError(f"Line {lineno}: {head} shift amount {sh} out of range 0..1F")
            emit(loc, encode_w1(op_code, rdst=rd, rsrc1=rd, two_w=1), lineno)
            emit(loc + 1, sh & 0xFFFF, lineno)
            loc += 2

        elif head == "LDM":
            if len(ops) != 2:
                raise AsmError(f"Line {lineno}: LDM expects 2 operands (Rd, imm)")
            rd = parse_reg(ops[0], lineno)
            imm = parse_num(ops[1], lineno, default_base)
            if not (0 <= imm <= 65535):
                raise AsmError(f"Line {lineno}: LDM immediate {imm} out of range 0..FFFF")
            emit(loc, encode_w1(op_code, rdst=rd, two_w=1), lineno)
            emit(loc + 1, imm & 0xFFFF, lineno)
            loc += 2

        elif head == "LDD":
            if len(ops) != 2:
                raise AsmError(f"Line {lineno}: LDD expects Rd, off(Rs)")
            rd = parse_reg(ops[0], lineno)
            m = MEM_OP_RE.match(ops[1])
            if not m:
                raise AsmError(f"Line {lineno}: LDD expects off(Rs), got '{ops[1]}'")
            off = parse_num(m.group(1), lineno, default_base)
            rs = parse_reg(m.group(2), lineno)
            if not (-32768 <= off <= 65535):
                raise AsmError(f"Line {lineno}: LDD offset {off} out of 16-bit range")
            emit(loc, encode_w1(op_code, rdst=rd, rsrc1=rs, two_w=1), lineno)
            emit(loc + 1, off & 0xFFFF, lineno)
            loc += 2

        elif head == "STD":
            if len(ops) != 2:
                raise AsmError(f"Line {lineno}: STD expects Rs1, off(Rs2)")
            rs1 = parse_reg(ops[0], lineno)
            m = MEM_OP_RE.match(ops[1])
            if not m:
                raise AsmError(f"Line {lineno}: STD expects off(Rs2), got '{ops[1]}'")
            off = parse_num(m.group(1), lineno, default_base)
            rs2 = parse_reg(m.group(2), lineno)
            if not (-32768 <= off <= 65535):
                raise AsmError(f"Line {lineno}: STD offset {off} out of 16-bit range")
            emit(loc, encode_w1(op_code, rdst=0, rsrc1=rs1, rsrc2=rs2, two_w=1), lineno)
            emit(loc + 1, off & 0xFFFF, lineno)
            loc += 2

        elif head in ("JZ", "JN", "JC", "JMP", "CALL"):
            if len(ops) != 1:
                raise AsmError(f"Line {lineno}: {head} expects 1 operand (target)")
            tgt = parse_num_or_label(ops[0], labels, lineno, default_base)
            if not (0 <= tgt <= 4095):
                raise AsmError(f"Line {lineno}: {head} target 0x{tgt:X} out of range 0..FFF")
            emit(loc, encode_w1(op_code, two_w=1), lineno)
            emit(loc + 1, tgt & 0xFFFF, lineno)
            loc += 2

        elif head == "INT":
            if len(ops) != 1:
                raise AsmError(f"Line {lineno}: INT expects 1 operand (0 or 1)")
            idx = parse_num(ops[0], lineno, default_base)
            if idx not in (0, 1):
                raise AsmError(f"Line {lineno}: INT index {idx} must be 0 or 1")
            emit(loc, encode_w1(op_code, idx=idx), lineno)
            loc += 1

    return [0 if w is None else w for w in mem]


def self_test() -> None:
    # 1. TA hex-default format (bare vectors, // comments, hex immediates)
    hex_prog = [
        ".ORG 0 // reset vector",
        "200",
        ".ORG 1",
        "0C00",
        ".ORG 10",
        "start: NOP",
        "SETC",
        "NOT R1",
        "INC R2",
        "OUT R3",
        "IN R4",
        "ADD R1, R2, R3",
        "SUB R4, R5, R6",
        "AND R7, R0, R1",
        "IADD R2, R3, FFFC",
        "CMP R1, R2",
        "SHR R3, 4",
        "SHL R4, 1F",
        "MOV R5, R6",
        "SWAP R1, R7",
        "LDM R0, 1234",
        "LDD R1, FFFC(R2)",
        "STD R3, 8(R4)",
        "PUSH R5",
        "POP R6",
        "JZ 200",
        "JN start",
        "JC start",
        "JMP start",
        "CALL start",
        "RET",
        "INT 0",
        "INT 1",
        "RTI",
        "HLT",
    ]
    mem = assemble_lines(hex_prog, default_base=16)
    assert len(mem) == 4096
    assert mem[0] == 0x200
    assert mem[1] == 0x0C00
    assert mem[0x10] == encode_w1(OPCODES["NOP"])
    assert mem[0x13] == encode_w1(OPCODES["INC"], rdst=2, rsrc1=2)
    assert mem[0x19] == encode_w1(OPCODES["IADD"], rdst=2, rsrc1=3, two_w=1)
    assert mem[0x1A] == 0xFFFC
    assert mem[0x1F] == 31
    assert mem[0x21] == encode_w1(OPCODES["SWAP"], rdst=1, rsrc1=7, rsrc2=1)
    assert mem[0x23] == 0x1234

    # 2. Legacy decimal mode (--dec)
    dec_prog = [
        ".ORG 0",
        ".WORD start",
        ".ORG 0x10",
        "start: SHL R4, 31",
        "IADD R2, R3, -4",
    ]
    mem_dec = assemble_lines(dec_prog, default_base=10)
    assert mem_dec[0] == 0x10
    assert mem_dec[0x11] == 31
    assert mem_dec[0x13] == 0xFFFC
    print("SW-01 assemble.py self-test PASS")


def detect_default_base(lines: List[str]) -> int:
    for ln in lines[:5]:
        if "hex format" in ln.lower():
            return 16
    return 10


def main(argv: List[str]) -> int:
    if len(argv) == 2 and argv[1] == "--selftest":
        self_test()
        return 0

    default_base: Optional[int] = None
    args = argv[1:]
    if args and args[0] == "--dec":
        default_base = 10
        args = args[1:]
    elif args and args[0] == "--hex":
        default_base = 16
        args = args[1:]

    if len(args) != 2:
        print("Usage: python asm/assemble.py [--hex|--dec] <input.asm> <output.mem>", file=sys.stderr)
        return 1

    in_path = Path(args[0])
    out_path = Path(args[1])
    try:
        lines = in_path.read_text(encoding="utf-8").splitlines()
        base = detect_default_base(lines) if default_base is None else default_base
        mem = assemble_lines(lines, default_base=base)
    except (OSError, AsmError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text("".join(f"{w:08X}\n" for w in mem), encoding="utf-8", newline="\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))