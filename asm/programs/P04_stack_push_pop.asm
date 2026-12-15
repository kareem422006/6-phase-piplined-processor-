# P04_stack_push_pop: PUSH/POP full 32-bit values, SP init 0xFFF, nested depth
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 0x1234
    SHL R1, 16
    IADD R1, R1, 0x5678 # R1 = 0x12345678
    LDM R2, 0x9ABC
    SHL R2, 16
    IADD R2, R2, 0x7FFF # R2 = 0x9ABC7FFF
    LDM R3, 0x0042
    PUSH R1
    PUSH R2
    PUSH R3
    POP R4
    OUT R4              # 0x00000042
    POP R5
    OUT R5              # 0x9ABC7FFF
    POP R6
    OUT R6              # 0x12345678
halt_stub:
    HLT
