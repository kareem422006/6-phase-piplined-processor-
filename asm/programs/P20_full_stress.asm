# P20_full_stress: all 29 opcodes, R0, fwd, load-use, SWAP, nested CALL, INT 0/1, HWINT, RTI, HLT
#@IN_PORT 00000007
#@INTR 60 15
.ORG 0
    .WORD start
    .WORD isr_hw
    .WORD isr_s0
    .WORD isr_s1

.ORG 0x010
start:
    NOP
    LDM R1, 0x00F0
    LDM R2, 0
    STD R2, 0(R1)       # clear mailbox
    IN R0               # R0 = 7
    LDM R3, 3
    ADD R4, R0, R3      # 10
    SUB R5, R0, R3      # 4
    AND R6, R0, R3      # 3
    NOT R6              # ~3
    INC R6              # -3 = 0xFFFFFFFD
    SHL R3, 2           # 12
    SHR R3, 1           # 6
    MOV R7, R3          # 6
    SWAP R4, R7         # R4=6, R7=10
    PUSH R7
    POP R2              # R2=10
    STD R2, 1(R1)       # M[0xF1] = 10
    LDD R2, 1(R1)       # load-use
    IADD R2, R2, 5      # 15
    SETC
    JC c_ok
    JMP err
c_ok:
    CMP R0, R3          # 7 - 6 => C=0, N=0, Z=0
    JC err
    JN err
    JZ err
    CALL sub_fn
    INT 0
    INT 1
    LDM R5, 30          # delay loop
wait_hw:
    IADD R5, R5, -1
    JZ finish
    JMP wait_hw
finish:
    LDD R6, 0(R1)       # mailbox = 1
    OUT R6
    OUT R0
    OUT R2
    OUT R4
    HLT

sub_fn:
    IADD R4, R4, 1      # R4 = 7
    RET

isr_s0:
    IADD R4, R4, 2      # R4 = 9
    RTI

isr_s1:
    IADD R4, R4, 3      # R4 = 12
    RTI

.ORG 0x090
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

err:
    LDM R7, 0xBAD
    OUT R7
halt_stub:
    HLT
