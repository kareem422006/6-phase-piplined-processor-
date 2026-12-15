# P06_load_use_1w: LDD/POP followed 0, 1, 2 apart by 1-word consumer
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 0x0100
    LDD R2, 0(R1)       # 0x1111
    ADD R3, R2, R2      # 0 apart (2 stalls) -> 0x2222
    OUT R3

    LDD R4, 1(R1)       # 0x2222
    LDM R5, 10          # 1 between (1 stall)
    ADD R6, R4, R5      # 0x222C
    OUT R6

    PUSH R3
    POP R7              # 0x2222
    NOP                 # 2 between (0 stalls)
    NOP
    INC R7              # 0x2223
    OUT R7
halt_stub:
    HLT

.ORG 0x100
    .WORD 0x00001111
    .WORD 0x00002222
