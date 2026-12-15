# P16_hwint_basic: external intr pulse during ALU loop -> Safe Drain -> M[1] ISR -> RTI
#@INTR 45 12
.ORG 0
    .WORD start
    .WORD isr_hw
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 0x00F0
    LDM R2, 0
    STD R2, 0(R1)       # clear mailbox M[0x0F0]
    LDM R3, 40          # delay loop >= 60 cycles
loop:
    IADD R3, R3, -1
    JZ done
    JMP loop
done:
    LDD R4, 0(R1)
    OUT R4              # should be 1
halt_stub:
    HLT

.ORG 0x080
isr_hw:
    PUSH R1
    PUSH R2
    LDM R1, 0x00F0
    LDD R2, 0(R1)
    INC R2
    STD R2, 0(R1)
    POP R2
    POP R1
    RTI
