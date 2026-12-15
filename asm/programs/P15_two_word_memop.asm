# P15_two_word_memop: STD/LDD in MEM colliding with Word-2 fetch of IADD/LDM/CALL (D-10)
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 0x0100
    LDM R2, 0x1234
    STD R2, 0(R1)       # MEM collides with Word-2 fetch of next 2W instruction
    IADD R3, R2, 0x0010 # 0x1244
    OUT R3

    LDD R4, 0(R1)       # MEM collides with Word-2 fetch of LDM
    LDM R5, 0x5678
    OUT R5
    OUT R4

    STD R5, 1(R1)       # MEM collides with Word-2 fetch of CALL
    CALL sub_check
    OUT R6
    HLT

sub_check:
    LDD R6, 1(R1)
    RET

halt_stub:
    HLT
