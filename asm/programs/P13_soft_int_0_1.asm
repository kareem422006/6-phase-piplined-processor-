# P13_soft_int_0_1: INT 0 and INT 1 vector dispatch, Saved_CCR save/restore via RTI
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD isr0
    .WORD isr1

.ORG 0x010
start:
    SETC                # C = 1
    INT 0               # M[2]: saves C=1
    JC c_ok
    JMP err
c_ok:
    LDM R1, 5
    OUT R1              # 5
    LDM R2, 0
    INC R2              # Z=0, N=0, C=0
    IADD R2, R2, -5     # N=1
    INT 1               # M[3]: saves N=1
    JN n_ok
    JMP err
n_ok:
    LDM R3, 99
    OUT R3              # 99
    HLT
err:
    LDM R7, 0xBAD
    OUT R7
    HLT

.ORG 0x050
isr0:
    LDM R4, 0
    ADD R4, R4, R4      # clears C, sets Z=1
    OUT R4              # 0
    RTI

.ORG 0x070
isr1:
    LDM R5, 1
    OUT R5              # 1
    RTI

halt_stub:
    HLT
