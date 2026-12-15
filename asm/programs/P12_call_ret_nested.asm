# P12_call_ret_nested: multi-level nested CALL/RET verifying PC+2 & stack
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R1, 10
    CALL fn_a
    OUT R1              # 10 + 1 + 2 + 3 = 16
    HLT

fn_a:
    IADD R1, R1, 1
    CALL fn_b
    IADD R1, R1, 2
    RET

fn_b:
    IADD R1, R1, 3
    CALL fn_c
    RET

fn_c:
    OUT R1              # 14
    RET

halt_stub:
    HLT
