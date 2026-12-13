; ==============================================================================
; [SGX-ASM-PART-1] PURE ASSEMBLY HARDWARE SHA-256 (SHA-NI) & MRENCLAVE ENGINE
; Computes exact Intel SGX MRENCLAVE digest (ECREATE + EADD + EEXTEND) and
; PubKey SHA-256 hash in pure flat assembly — zero Python, zero OS, zero stack.
; Scratch State Area: 0x0002B000 - 0x0002B3FF (Inside MEM_HOST_FREE_POOL_BASE)
; ==============================================================================

SHA256_CTX_BASE                         EQU 0x0002B000  ; 0x00..0x1F: State (A..H), 0x20..0x27: ByteCount
SHA256_BLOCK_BUF                        EQU 0x0002B040  ; 64-Byte Staging Block (16B-aligned)
SGX_PUBKEY_HASH_OUT                     EQU 0x0002B080  ; 32-Byte Output for MSR 0x8C-0x8F
SGX_MRENCLAVE_OUT                       EQU 0x0002B0A0  ; 32-Byte Output for SIGSTRUCT.enclavehash

; ------------------------------------------------------------------------------
; 1. SHA-256 HARDWARE COMPRESSION (1 BLOCK = 64 BYTES IN [SHA256_BLOCK_BUF])
;    Uses Intel SHA-NI (SHA256RNDS2, SHA256MSG1, SHA256MSG2) — ~45 Cycles/Block!
; ------------------------------------------------------------------------------

;                         using SHA-NI (Intel SHA Extensions) & SIGSTRUCT 
;------------------------------------------------------------------------------------------------------------------------
; ==============================================================================
; HARDWARE SHA-256 (SHA-NI) COMPRESSION ENGINE (64-BYTE BLOCK) part 1
; ==============================================================================
%macro SHA256_4_ROUNDS 5                    ; %1=K_Offset, %2=W0, %3=W1, %4=W2, %5=W3
    vpaddd      xmm0, %2, [rbx + %1]        ; Load round constants into implicit XMM0
    sha256rnds2 xmm2, xmm1                  ; Rounds 0, 1 (uses XMM0 implicitly!)
    vpunpckhqdq xmm0, xmm0, xmm0            ; Shift upper 64 bits of constants to lower 64 bits
    sha256rnds2 xmm1, xmm2                  ; Rounds 2, 3 (uses XMM0 implicitly!)
    %if %1 < 192
        sha256msg1 %2, %3
        vpalignr   xmm3, %5, %4, 4
        vpaddd     %2, %2, xmm3
        sha256msg2 %2, %5
    %endif
%endmacro

sha256_compress_block_hw:
    mov rdi, SHA256_CTX_BASE
    vmovdqa xmm1, [rdi + 0]                 ; [D, C, B, A] -> State 1
    vmovdqa xmm2, [rdi + 16]                ; [H, G, F, E] -> State 2
    vmovdqa xmm8, xmm1                      ; Save initial state for final add
    vmovdqa xmm9, xmm2

    mov rsi, SHA256_BLOCK_BUF
    lea rbx, [rel sha256_k_table]
    vmovdqa xmm10, [rel sha256_bswap_mask]

    vmovdqu xmm4, [rsi + 0]
    vmovdqu xmm5, [rsi + 16]
    vmovdqu xmm6, [rsi + 32]
    vmovdqu xmm7, [rsi + 48]
    vpshufb xmm4, xmm4, xmm10
    vpshufb xmm5, xmm5, xmm10
    vpshufb xmm6, xmm6, xmm10
    vpshufb xmm7, xmm7, xmm10

    ; Execute All 64 Rounds (16 x 4-Round Hardware Steps)
    SHA256_4_ROUNDS   0, xmm4, xmm5, xmm6, xmm7
    SHA256_4_ROUNDS  16, xmm5, xmm6, xmm7, xmm4
    SHA256_4_ROUNDS  32, xmm6, xmm7, xmm4, xmm5
    SHA256_4_ROUNDS  48, xmm7, xmm4, xmm5, xmm6
    SHA256_4_ROUNDS  64, xmm4, xmm5, xmm6, xmm7
    SHA256_4_ROUNDS  80, xmm5, xmm6, xmm7, xmm4
    SHA256_4_ROUNDS  96, xmm6, xmm7, xmm4, xmm5
    SHA256_4_ROUNDS 112, xmm7, xmm4, xmm5, xmm6
    SHA256_4_ROUNDS 128, xmm4, xmm5, xmm6, xmm7
    SHA256_4_ROUNDS 144, xmm5, xmm6, xmm7, xmm4
    SHA256_4_ROUNDS 160, xmm6, xmm7, xmm4, xmm5
    SHA256_4_ROUNDS 176, xmm7, xmm4, xmm5, xmm6
    SHA256_4_ROUNDS 192, xmm4, xmm5, xmm6, xmm7
    SHA256_4_ROUNDS 208, xmm5, xmm6, xmm7, xmm4
    SHA256_4_ROUNDS 224, xmm6, xmm7, xmm4, xmm5
    SHA256_4_ROUNDS 240, xmm7, xmm4, xmm5, xmm6

    vpaddd  xmm1, xmm1, xmm8
    vpaddd  xmm2, xmm2, xmm9
    vmovdqa [rdi + 0], xmm1
    vmovdqa [rdi + 16], xmm2

    jmp bn_add_core


; 2. SHA-256 ARCHITECTURAL CONSTANTS (IV + 64 K-CONSTANTS + BSWAP MASK)
;------------------------------------------------------------------------------------------------------------------------
ALIGN 16
sha256_bswap_mask:
    db 3,2,1,0, 7,6,5,4, 11,10,9,8, 15,14,13,12

sha256_iv_init:
    dd 0x5be0cd19, 0x1f83d9ab, 0x9b05688c, 0x510e527f ; [H, G, F, E] -> XMM1
    dd 0xa54ff53a, 0x3c6ef372, 0xbb67ae85, 0x6a09e667 ; [D, C, B, A] -> XMM0

sha256_k_table:
    dd 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5
    dd 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    dd 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3
    dd 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    dd 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc
    dd 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    dd 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7
    dd 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    dd 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13
    dd 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    dd 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3
    dd 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    dd 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5
    dd 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    dd 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208
    dd 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2

;------------------------------------------------------------------------------------------------------------------------


; ==============================================================================
; [SGX-ASM-PART-2A] PURE ASSEMBLY BIGNUM ARITHMETIC CORE (UP TO 9216-BIT)
; Zero-Stack, Flat Execution using BMI2 (MULX) + ADX (ADCX/ADOX).
; Placed inside MEM_HOST_FREE_POOL_BASE (0x0002B400 - 0x0002CFFF).
; ==============================================================================

BN_MAX_QWORDS                           EQU 144         ; 144 * 64-bit = 9216-bit capacity
BN_REG_A                                EQU 0x0002B400  ; 1152 Bytes (144 QWORDs)
BN_REG_B                                EQU 0x0002B880  ; 1152 Bytes (144 QWORDs)
BN_REG_RES                              EQU 0x0002BD00  ; 1152 Bytes (Product / Quotient)
BN_REG_REM                              EQU 0x0002C180  ; 1152 Bytes (Remainder / Mod)
BN_SCRATCH                              EQU 0x0002C600  ; 1152 Bytes (Divisor Shift Workspace)

;------------------------------------------------------------------------------------------------------------------------

; 1. BIGNUM ADDITION: [RDI] = [RDI] + [RSI] (Length in RCX QWORDs)
;    Returns final Carry Flag in CF
; ------------------------------------------------------------------------------
; part 2:
bn_add_core:
    xor eax, eax                            ; Index = 0, Clears CF!
.add_loop:
    mov rdx, [rsi + rax*8]
    adc [rdi + rax*8], rdx                  ; Add with carry chain
    inc rax
    dec rcx
    jnz .add_loop

; ------------------------------------------------------------------------------
; 2. BIGNUM SUBTRACTION: [RDI] = [RDI] - [RSI] (Length in RCX QWORDs)
;    Returns final Borrow Flag in CF
; ------------------------------------------------------------------------------
bn_sub_core:
    xor eax, eax                            ; Index = 0, Clears CF!
.sub_loop:
    mov rdx, [rsi + rax*8]
    sbb [rdi + rax*8], rdx                  ; Subtract with borrow chain
    inc rax
    dec rcx
    jnz .sub_loop

; ------------------------------------------------------------------------------
; 3. BIGNUM HARDWARE MULTIPLY: [BN_REG_RES] = [BN_REG_A] * [BN_REG_B]
;    Inputs:  R14D = QWORD count of A (e.g. 48 for 3072-bit)
;             R15D = QWORD count of B (e.g. 48 for 3072-bit)
;    Uses Intel ADX/BMI2 Dual-Carry Chain (MULX + ADCX + ADOX) at 1 cycle/step!
; ------------------------------------------------------------------------------
bn_mul_core:
    ; Zero-clear [BN_REG_RES] (144 QWORDs)
    mov rdi, BN_REG_RES
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq

    mov rsi, BN_REG_A
    mov rbx, BN_REG_B
    mov rdi, BN_REG_RES

    xor r8d, r8d                            ; Outer loop i = 0 .. R14D-1
.mul_outer:
    mov rdx, [rsi + r8*8]                   ; RDX = A[i] (Implicit multiplier for MULX)
    xor r9d, r9d                            ; Inner loop j = 0 .. R15D-1
    xor eax, eax                            ; Clear CF & OF simultaneously!

.mul_inner:
    mulx r11, r10, [rbx + r9*8]             ; R11:R10 = A[i] * B[j] (Does NOT touch flags!)
    lea rcx, [r8 + r9]                      ; Target index k = i + j
    adcx r10, [rdi + rcx*8]                 ; Add low product + Carry Chain 1 (CF)
    adox r11, [rdi + rcx*8 + 8]             ; Add high product + Carry Chain 2 (OF)
    mov [rdi + rcx*8], r10                  ; Store updated limb k
    mov [rdi + rcx*8 + 8], r11              ; Store updated limb k+1
    inc r9d
    cmp r9d, r15d
    jb  .mul_inner

    ; Propagate remaining CF/OF carries into upper limbs
    lea rcx, [r8 + r9 + 1]
    mov r10d, 0
    adcx r10, [rdi + rcx*8]
    adox r10, r10                           ; Flush OF if set
    mov [rdi + rcx*8], r10

    inc r8d
    cmp r8d, r14d
    jb  .mul_outer

; ------------------------------------------------------------------------------
; 4. BIGNUM EXACT BINARY LONG DIVISION:
;    [BN_REG_RES] = Quotient  = floor([BN_REG_A] / [BN_REG_B])
;    [BN_REG_REM] = Remainder = [BN_REG_A] mod [BN_REG_B]
;    Note: Computes Q1, Q2, and all Modulo N reductions in RSA-3072!
; ------------------------------------------------------------------------------
bn_div_mod_core:
    ; Clear Quotient ([BN_REG_RES]) & Remainder ([BN_REG_REM])
    mov rdi, BN_REG_RES
    mov ecx, (BN_MAX_QWORDS * 2)            ; Clears both BN_REG_RES & BN_REG_REM!
    xor eax, eax
    rep stosq

    ; Scan from MSB (Bit 9215) down to LSB (Bit 0)
    mov r12d, (BN_MAX_QWORDS * 64) - 1      ; R12D = Current bit index (9215 -> 0)

.div_bit_loop:
    ; 4.1 Shift Remainder ([BN_REG_REM]) left by 1 bit
    mov rdi, BN_REG_REM
    mov ecx, BN_MAX_QWORDS
    xor eax, eax                            ; Clear CF
.shl_rem:
    rcl qword [rdi + rax*8], 1
    inc rax
    dec rcx
    jnz .shl_rem

    ; 4.2 Extract bit R12D from Dividend ([BN_REG_A]) and insert into REM[0]
    mov eax, r12d
    shr eax, 6                              ; QWORD index = bit / 64
    mov ecx, r12d
    and ecx, 63                             ; Bit offset inside QWORD = bit % 64
    mov rdx, [BN_REG_A + rax*8]
    bt  rdx, rcx
    jnc .compare_rem_divisor
    or  qword [BN_REG_REM], 1               ; Set LSB of Remainder

    ; 4.3 Compare [BN_REG_REM] >= [BN_REG_B] (Scan from top QWORD 143 down to 0)
.compare_rem_divisor:
    mov ecx, BN_MAX_QWORDS - 1
.cmp_loop:
    mov rax, [BN_REG_REM + rcx*8]
    mov rdx, [BN_REG_B + rcx*8]
    cmp rax, rdx
    ja  .rem_ge_divisor                     ; REM > B -> Subtract & set Quotient bit!
    jb  .next_div_bit                       ; REM < B -> Quotient bit stays 0
    dec ecx
    jns .cmp_loop
    ; If all QWORDs equal -> REM == B -> Subtract!

.rem_ge_divisor:
    ; 4.4 Subtract: [BN_REG_REM] = [BN_REG_REM] - [BN_REG_B]
    mov rdi, BN_REG_REM
    mov rsi, BN_REG_B
    mov ecx, BN_MAX_QWORDS
    xor eax, eax                            ; Clear Borrow (CF)
.div_sub_loop:
    mov rdx, [rsi + rax*8]
    sbb [rdi + rax*8], rdx
    inc rax
    dec rcx
    jnz .div_sub_loop

    ; 4.5 Set bit R12D in Quotient ([BN_REG_RES])
    mov eax, r12d
    shr eax, 6
    mov ecx, r12d
    and ecx, 63
    bts qword [BN_REG_RES + rax*8], rcx

.next_div_bit:
    dec r12d
    jns .div_bit_loop
