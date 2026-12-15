# P19_fibonacci_loop: first 16 Fibonacci numbers via OUT using stack + branches + R0..R7
.ORG 0
    .WORD start
    .WORD halt_stub
    .WORD halt_stub
    .WORD halt_stub

.ORG 0x010
start:
    LDM R0, 0           # F(0) = 0
    LDM R1, 1           # F(1) = 1
    LDM R2, 16          # count = 16
fib_loop:
    OUT R0
    ADD R3, R0, R1
    PUSH R1
    POP R0
    MOV R1, R3
    IADD R2, R2, -1
    JZ fib_done
    JMP fib_loop
fib_done:
halt_stub:
    HLT
