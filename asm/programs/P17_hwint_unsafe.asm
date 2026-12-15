# P17_hwint_unsafe: intr asserted mid-2W, mid-SWAP, mid-CALL/RET, mid-INT/RTI -> deferred until safe
#@INTR 20 5
#@INTR 65 18
#@INTR 110 31
#@INTR 155 44
.ORG 0
    .WORD start
    .WORD isr_hw
    .WORD soft_isr
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 0x00F0
    LDM R2, 0
    STD R2, 0(R1)       # clear mailbox
    LDM R3, 10          # 2W region
    IADD R3, R3, 5      # 2W
    LDM R4, 20          # 2W
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    SWAP R3, R4         # SWAP region
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    CALL helper         # CALL/RET region
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    INT 0               # INT/RTI region
    LDM R5, 50          # delay loop
delay:
    IADD R5, R5, -1
    JZ done
    JMP delay
done:
    LDD R6, 0(R1)
    OUT R6              # should be 4
    OUT R3              # 20
    OUT R4              # 15
    HLT

helper:
    NOP
    NOP
    RET

soft_isr:
    NOP
    NOP
    RTI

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

halt_stub:
    HLT
