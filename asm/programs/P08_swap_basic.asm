# P08_swap_basic: SWAP Rd,Rs (normal, SWAP R0,R7, SWAP R3,R3 self-swap)
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 100
    LDM R2, 200
    SWAP R1, R2
    OUT R1              # 200
    OUT R2              # 100

    LDM R0, 0xAA
    LDM R7, 0xBB
    SWAP R0, R7
    OUT R0              # 0xBB
    OUT R7              # 0xAA

    LDM R3, 0x77
    SWAP R3, R3
    OUT R3              # 0x77
halt_stub:
    HLT
