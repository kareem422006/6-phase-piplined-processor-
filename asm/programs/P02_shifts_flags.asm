# P02_shifts_flags: SHL/SHR (0,1,4,31), SETC, CMP, Z/N/C flag updates
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 0x8001
    SHL R1, 16          # R1 = 0x80010000
    SHL R1, 0           # C=0, R1 unchanged
    JC err
    OUT R1
    SHL R1, 1           # C=1 (bit31 was 1), R1 = 0x00020000
    JC c1_ok
    JMP err
c1_ok:
    OUT R1
    SHL R1, 14          # R1 = 0x80000000
    SHR R1, 4           # R1 = 0x08000000, C unchanged
    OUT R1
    SHR R1, 27          # R1 = 1
    OUT R1
    SHL R1, 31          # R1 = 0x80000000, N=1, C=0
    JN n_ok
    JMP err
n_ok:
    SETC
    JC setc_ok
    JMP err
setc_ok:
    LDM R2, 10
    LDM R3, 20
    CMP R2, R3          # 10 - 20 => C=1, N=1
    JC cmp_c_ok
    JMP err
cmp_c_ok:
    LDM R4, 1
    OUT R4
    HLT
err:
    LDM R4, 0xDEAD
    OUT R4
halt_stub:
    HLT
