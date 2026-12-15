# P11_jmp_speculative: JMP flushing wrong-path STD, PUSH, SETC, SWAP, HLT, INT
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD err_isr
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 0x0100
    LDM R2, 0x1111
    LDM R3, 0x2222
    STD R2, 0(R1)       # M[0x100] = 0x1111

    JMP skip1
    STD R3, 0(R1)       # wrong path: must NOT overwrite M[0x100]
    SETC                # wrong path: must NOT set C
    HLT                 # wrong path: must NOT halt
skip1:
    JC err              # C must still be 0

    JMP skip2
    PUSH R3             # wrong path: must NOT change SP
    SWAP R2, R3         # wrong path: must NOT swap
skip2:
    JMP skip3
    INT 0               # wrong path: must NOT take INT 0
skip3:
    LDD R4, 0(R1)
    OUT R4              # 0x1111
    OUT R2              # 0x1111
    OUT R3              # 0x2222
    HLT
err_isr:
    LDM R7, 0xBAD
    OUT R7
    RTI
err:
    LDM R7, 0xBAD
    OUT R7
halt_stub:
    HLT
