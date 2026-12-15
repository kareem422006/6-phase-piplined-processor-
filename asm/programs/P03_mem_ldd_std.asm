# P03_mem_ldd_std: LDD/STD positive & negative offsets
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 0x0104
    LDM R2, 0xABCD
    LDM R3, 0x1234
    STD R2, 0(R1)       # M[0x104] = 0xABCD
    STD R3, -4(R1)      # M[0x100] = 0x1234
    STD R2, 4(R1)       # M[0x108] = 0xABCD
    LDD R4, -4(R1)
    OUT R4              # 0x1234
    LDD R5, 0(R1)
    OUT R5              # 0xABCD
    LDD R6, 4(R1)
    OUT R6              # 0xABCD
    LDD R7, 8(R1)       # M[0x10C] = 0x55AA (initialized below)
    OUT R7
halt_stub:
    HLT

.ORG 0x10C
    .WORD 0x000055AA
