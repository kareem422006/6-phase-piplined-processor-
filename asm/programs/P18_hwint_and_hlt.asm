# P18_hwint_and_hlt: intr asserted after HLT (ignored), then rst reloads M[0] cleanly
#@INTR 120 -1
#@RST 150
.ORG 0
    .WORD start
    .WORD isr_hw
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 0x00F0
    LDD R2, 0(R1)       # 0 initially; still 0 on run 2 since intr after HLT is ignored
    OUT R2
    LDM R3, 0x1234
    OUT R3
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
