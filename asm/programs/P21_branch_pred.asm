# P21_branch_pred: comprehensive dynamic 2-bit branch predictor stress test
# Covers:
#   (a) hot taken loop + exit misprediction to B+2
#   (b) cold not-taken branch sharing loop with hot JMP
#   (c) alternating T,N,T,N,T,N,T,N branch (hysteresis + both-way recovery)
#   (d) CALL/RET inside loop + RET returning to multiple call sites (never in BTB)
#   (e) mispredicted-taken branch whose predicted target (e_safe) would corrupt R4 if not flushed
#   (f) self-modifying JMP Word-2 target via STD (T->T target mismatch recovery + BTB update)
#   (g) INT 0/RTI + HWINT inside predicted-taken loop
#@INTR 120 35
.ORG 0
    .WORD start
    .WORD isr_hw
    .WORD isr_s0
    .WORD halt_stub

.ORG 0x010
start:
    # Clear mailbox M[0x0F0] and guard word M[0x0F1]
    LDM R1, 0x00F0
    LDM R2, 0
    STD R2, 0(R1)
    STD R2, 1(R1)

    # (a) + (b) + (c) + (d) Hot loop (8 iters)
    LDM R3, 8           # count = 8
    LDM R4, 0           # alternating sum: 4*1 (even) + 4*10 (odd) = 44
    LDM R5, 1           # mask 1
    LDM R6, 0           # accumulator
loop_a:
    AND R7, R3, R5      # 0 when R3 even (8,6,4,2), 1 when odd (7,5,3,1)
    JZ alt_t            # T, N, T, N, T, N, T, N
    IADD R4, R4, 10
    JMP alt_join
alt_t:
    IADD R4, R4, 1
alt_join:
    CALL sub_inc        # (d) CALL inside loop (+1 * 8 = 8)
    IADD R3, R3, -1
    JZ after_a          # cold N x7, then T on exit (R3=0)
    JMP loop_a          # hot T x7

after_a:
    # (d) Two more CALL/RET from distinct call sites (+2 -> R6=10)
    CALL sub_inc
    CALL sub_inc

    # (e) Train JZ e_br TAKEN x2 to e_safe (ST=11). On iter 2, e_safe overwrites
    #     e_br's Word-2 target to e_trap (SETC, STD M[0x0F1]=0xBAD, HLT).
    #     On iter 3, JZ e_br is NOT taken -> BTB predicts taken to e_trap!
    #     Speculative SETC/STD/HLT MUST all be flushed; program resumes at e_br+2.
    LDM R3, 3
e_loop:
    IADD R3, R3, -1     # iter1: R3=2, iter2: R3=1, iter3: R3=0
    LDM R7, 0
    CMP R3, R7          # Z=1 only when R3=0
    JZ e_not_taken
    LDM R7, 0
    ADD R7, R7, R7      # Z=1 -> e_br TAKEN on iter1, iter2
    JMP e_br
e_not_taken:
    LDM R7, 1
    ADD R7, R7, R7      # Z=0 -> e_br NOT taken on iter3 (predicted TAKEN -> e_trap!)
e_br:
    JZ e_safe
    JMP e_done          # fall-through taken only on iter3

e_safe:
    IADD R4, R4, 5      # runs twice (iter1, iter2): R4 = 44 + 10 = 54
    LDD R7, 8(R1)       # R7 = addr(e_trap) from M[0x0F8]
    LDD R0, 9(R1)       # R0 = addr(e_br)   from M[0x0F9]
    STD R7, 1(R0)       # on iter1 & iter2 sets Word 2 of e_br -> e_trap
    JMP e_loop

e_trap:
    # MUST NEVER COMMIT!
    SETC
    LDM R7, 0x0BAD
    STD R7, 1(R1)
    HLT

e_done:
    # (f) Self-modifying JMP Word-2 target (tests pred_taken=1, actual_taken=1, tgt mismatch)
    LDM R3, 2
mod_loop:
    IADD R3, R3, -1
    JN mod_done         # exits after R3=1 (tgt_old) and R3=0 (tgt_new)
mod_jmp:
    JMP tgt_old
mod_done:
    # (g) Software INT 0 (+100 -> R6=140) + delay loop for HWINT
    INT 0
    LDM R5, 50
delay_g:
    IADD R5, R5, -1
    JZ finish
    JMP delay_g

finish:
    LDD R0, 0(R1)       # mailbox M[0x0F0] = 1
    LDD R2, 1(R1)       # guard M[0x0F1] = 0
    OUT R0              # OUT 0: 1
    OUT R2              # OUT 1: 0
    OUT R4              # OUT 2: 54 (0x36)
    OUT R6              # OUT 3: 140 (0x8C = 8 + 2 + 10 + 20 + 100)
    OUT R3              # OUT 4: 0xFFFFFFFF
    HLT

sub_inc:
    IADD R6, R6, 1
    RET

isr_s0:
    IADD R6, R6, 100
    RTI

.ORG 0x0A0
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

.ORG 0x0C0
tgt_old:
    IADD R6, R6, 10
    LDD R7, 10(R1)      # R7 = addr(tgt_new) from M[0x0FA]
    LDD R0, 11(R1)      # R0 = addr(mod_jmp) from M[0x0FB]
    STD R7, 1(R0)       # overwrite Word 2 of mod_jmp -> tgt_new
    JMP mod_loop

tgt_new:
    IADD R6, R6, 20
    JMP mod_loop

halt_stub:
    HLT

.ORG 0x0F8
    .WORD e_trap
    .WORD e_br
    .WORD tgt_new
    .WORD mod_jmp
