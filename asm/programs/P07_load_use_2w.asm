# P07_load_use_2w: LDD followed immediately by 2-word consumer (IADD, SHL, STD)
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 0x0100
    LDD R2, 0(R1)       # 0x0010
    IADD R3, R2, 5      # 2W consumer -> 0x0015
    OUT R3

    LDD R4, 1(R1)       # 0x0003
    SHL R4, 4           # 2W consumer -> 0x0030
    OUT R4

    LDD R5, 0(R1)       # 0x0010
    STD R5, 2(R1)       # 2W consumer -> M[0x102] = 0x0010
    LDD R6, 2(R1)
    OUT R6
halt_stub:
    HLT

.ORG 0x100
    .WORD 0x00000010
    .WORD 0x00000003
