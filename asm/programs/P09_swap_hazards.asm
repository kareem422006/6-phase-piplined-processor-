# P09_swap_hazards: ADD->SWAP, LDD->SWAP, SWAP->ADD (D-11 NoFwdEX1)
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 10
    LDM R2, 20
    ADD R1, R1, R2      # R1 = 30
    SWAP R1, R2         # R1=20, R2=30 (ADD->SWAP)
    ADD R3, R1, R2      # 50 (SWAP->ADD)
    OUT R1              # 20
    OUT R2              # 30
    OUT R3              # 50

    LDM R4, 0x0100
    LDD R5, 0(R4)       # R5 = 0x55
    LDM R6, 0x66
    SWAP R5, R6         # LDD->SWAP: R5=0x66, R6=0x55
    OUT R5
    OUT R6
halt_stub:
    HLT

.ORG 0x100
    .WORD 0x00000055
