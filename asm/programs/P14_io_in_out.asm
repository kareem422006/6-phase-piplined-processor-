# P14_io_in_out: IN Rd with forwarding into ADD/OUT, back-to-back OUT
#@IN_PORT 0000002A
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    IN R1               # 0x2A
    OUT R1              # 0x2A (fwd from EX1/EX2)
    ADD R2, R1, R1      # 0x54
    OUT R2              # 0x54
    OUT R2              # 0x54 (repeated OUT)
    IADD R3, R2, 1      # 0x55
    OUT R3              # 0x55
halt_stub:
    HLT
