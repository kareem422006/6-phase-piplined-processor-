# P01_alu_basic: LDM, ADD, SUB, AND, NOT, INC, IADD, MOV, OUT (incl. R0)
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R0, 15
    LDM R1, 25
    ADD R2, R0, R1
    OUT R2              # 40 (0x28)
    SUB R3, R1, R0
    OUT R3              # 10 (0x0A)
    AND R4, R0, R1
    OUT R4              # 15 & 25 = 9
    NOT R0
    OUT R0              # ~15 = 0xFFFFFFF0
    INC R0
    OUT R0              # 0xFFFFFFF1
    IADD R5, R1, -5
    OUT R5              # 20 (0x14)
    MOV R6, R5
    OUT R6              # 20 (0x14)
    IADD R0, R0, 15
    OUT R0              # 0
halt_stub:
    HLT
