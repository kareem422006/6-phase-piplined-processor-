# P10_branches_cond: JZ, JN, JC taken (flag clear) and not-taken (flag preserved)
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 0
    INC R1              # Z=0, N=0, C=0
    JZ err              # not taken
    JN err              # not taken
    JC err              # not taken

    LDM R2, 1
    SUB R2, R2, R1      # Z=1, N=0, C=0
    JZ jz_ok            # taken, clears Z
    JMP err
jz_ok:
    JZ err              # Z must be 0 now!
    OUT R1              # 1

    LDM R3, 0
    IADD R3, R3, -1     # N=1, Z=0, C=0
    JN jn_ok            # taken, clears N
    JMP err
jn_ok:
    JN err              # N must be 0 now!
    OUT R3              # 0xFFFFFFFF

    SETC                # C=1
    JZ err              # not taken, C preserved!
    JC jc_ok            # taken, clears C
    JMP err
jc_ok:
    JC err              # C must be 0 now!
    LDM R4, 99
    OUT R4
    HLT
err:
    LDM R4, 0xBAD
    OUT R4
halt_stub:
    HLT
