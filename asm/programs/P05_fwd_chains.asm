# P05_fwd_chains: back-to-back distance-1,2,3,4 RAW dependencies + R0 fwd
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R0, 1
    ADD R0, R0, R0      # dist 1 (R0=2)
    ADD R1, R0, R0      # dist 1 (R1=4)
    ADD R2, R1, R0      # dist 1 & 2 (R2=6)
    ADD R3, R2, R0      # dist 1 & 3 (R3=8)
    ADD R4, R3, R0      # dist 1 & 4 (R4=10)
    OUT R0
    OUT R1
    OUT R2
    OUT R3
    OUT R4
halt_stub:
    HLT
