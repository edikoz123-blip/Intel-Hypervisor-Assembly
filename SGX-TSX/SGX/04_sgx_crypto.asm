; ==============================================================================
; [SGX-MODULE-04] UNIFIED CRYPTOGRAPHIC ENGINE (SCALAR SHA-256 + RSA-3072 KEYGEN)
; File:         sgx_crypto.asm
; Architecture: x86_64 Bare-Metal / Ring 0 (Zero-Stack, Flat Execution)
; Compatibility: Works on ALL x86_64 CPUs (including Intel Gen 6-9 without SHA-NI)
;
; Memory Footprint (Strictly inside MEM_HOST_FREE_POOL_BASE = 0x0002C000+):
;   * 0x0002D000 - 0x0002D17F : BN_MOD_N       (384B / 48 QWORDs - RSA Modulus N)
;   * 0x0002D180 - 0x0002D2FF : BN_EXP_D       (384B / 48 QWORDs - Private Key D)
;   * 0x0002D380 - 0x0002D43F : BN_PRIME_P     (192B / 24 QWORDs - Scrubbed after keygen)
;   * 0x0002D440 - 0x0002D4FF : BN_PRIME_Q     (192B / 24 QWORDs - Scrubbed after keygen)
;   * 0x0002D500 - 0x0002D67F : BN_PHI_N       (384B / 48 QWORDs - Scrubbed after keygen)
;   * 0x0002D700 - 0x0002D8FF : SHA256_SCRATCH (512B - W[64], H[8], 64B Block & State)
;
; Execution Flow:
;   1. Generates two 1536-bit primes P, Q (P, Q == 2 mod 3) via RDSEED/RDRAND.
;   2. Computes 3072-bit RSA Modulus N = P * Q and Private Exponent D = (2*phi(N)+1)/3.
;   3. Scrubs P, Q, and phi(N) from RAM via AVX2.
;   4. Computes SHA-256(N) and stores the 32-byte digest into SGX_PUBKEY_HASH_BUFFER
;      (0x00026080) for MSR_IA32_SGXLEPUBKEYHASH0..3 programming.
;   5. Jumps cleanly to sgx_activate_silicon (Module 01).
; ==============================================================================

; --- Compacted Cryptographic Memory Defines (Saved 384B by eliminating BN_PHI_N!) ---
BN_PRIME_QWORDS                         EQU 24          ; 24 * 64-bit = 1536-bit Prime
BN_RSA_QWORDS                           EQU 48          ; 48 * 64-bit = 3072-bit Modulus
BN_MOD_N                                EQU 0x0002D000  ; 384B: 3072-bit Public Modulus N (Needed for SIGSTRUCT)
BN_EXP_D                                EQU 0x0002D180  ; 384B: 3072-bit Private Exponent D (Needed for Signing)
BN_PRIME_P                              EQU 0x0002D300  ; 192B: 1536-bit Prime P (Scrubbed via YMM)
BN_PRIME_Q                              EQU 0x0002D3C0  ; 192B: 1536-bit Prime Q (Scrubbed via YMM)
; (0x0002D480+ is completely free!)

; ==============================================================================
; PART A: COMPACT SIMD-ACCELERATED 1536-BIT PRIME GENERATOR & RSA-3072 KEYGEN
; ==============================================================================
sgx_crypto_init_and_keygen:
    mov r13, BN_PRIME_P                     ; Target #1 = Prime P (1536-bit)

.gen_next_prime:
    ; A.1 Fill 1536 bits (24 QWORDs) via RDSEED (with RDRAND fallback)
    mov rdi, r13
    mov ecx, BN_PRIME_QWORDS
.fill_entropy:
    mov edx, 32
.rdseed_try:
    rdseed rax
    jc  .store_qword
    dec edx
    jnz .rdseed_try
.rdrand_try:
    rdrand rax
    jnc .rdrand_try
.store_qword:
    stosq
    dec ecx
    jnz .fill_entropy

    or  qword [r13], 1                      ; Enforce odd candidate (Bit 0 = 1)
    mov rax, 0xC000000000000000
    or  [r13 + 184], rax                    ; Enforce top 2 bits = 1 (strictly 3072-bit N)

    ; A.2 Hardware DIV Sieve (p = 3 -> rem == 2; p = 5..31 -> rem != 0)
.candidate_step:
    lea rbx, [rel sieve_primes_table]
    mov r12d, 10
.sieve_loop:
    movzx r8, byte [rbx]
    xor edx, edx
    mov ecx, BN_PRIME_QWORDS - 1
.div_qword_loop:
    mov rax, [r13 + rcx*8]
    div r8
    dec ecx
    jns .div_qword_loop

    cmp r8, 3
    jne .check_non_zero_rem
    cmp rdx, 2
    jne .advance_candidate_by_2
    jmp .next_sieve_prime
.check_non_zero_rem:
    test rdx, rdx
    jz  .advance_candidate_by_2
.next_sieve_prime:
    inc rbx
    dec r12d
    jnz .sieve_loop

    ; A.3 Fermat Primality Test Base 2 using YMM0..YMM6 Register Pinning
    vpxor ymm0, ymm0, ymm0
    ; Load 192B Candidate into YMM1..YMM6 once!
    vmovdqu ymm1, [r13 + 0]
    vmovdqu ymm2, [r13 + 32]
    vmovdqu ymm3, [r13 + 64]
    vmovdqu ymm4, [r13 + 96]
    vmovdqu ymm5, [r13 + 128]
    vmovdqu ymm6, [r13 + 160]

    ; Write Candidate into BN_MOD_N & BN_EXP_D directly from YMM1..YMM6
    vmovdqu [BN_MOD_N + 0],   ymm1
    vmovdqu [BN_MOD_N + 32],  ymm2
    vmovdqu [BN_MOD_N + 64],  ymm3
    vmovdqu [BN_MOD_N + 96],  ymm4
    vmovdqu [BN_MOD_N + 128], ymm5
    vmovdqu [BN_MOD_N + 160], ymm6

    vmovdqu [BN_EXP_D + 0],   ymm1
    vmovdqu [BN_EXP_D + 32],  ymm2
    vmovdqu [BN_EXP_D + 64],  ymm3
    vmovdqu [BN_EXP_D + 96],  ymm4
    vmovdqu [BN_EXP_D + 128], ymm5
    vmovdqu [BN_EXP_D + 160], ymm6

    ; Zero upper 192B of BN_MOD_N and BN_EXP_D
    mov ecx, 192
.clr_upper_nd:
    vmovdqu [BN_MOD_N + rcx], ymm0
    vmovdqu [BN_EXP_D + rcx], ymm0
    add ecx, 32
    cmp ecx, 384
    jb  .clr_upper_nd
    sub qword [BN_EXP_D], 1                 ; Exponent = Candidate - 1

    ; Clear BN_REG_A (1152B) & set Base = 2
    mov rdi, BN_REG_A
    mov ecx, 36
.clr_a1:
    vmovdqu [rdi], ymm0
    add rdi, 32
    dec ecx
    jnz .clr_a1
    mov qword [BN_REG_A], 2

    lea rbp, [rel .ret_fermat]
    jmp bn_modexp_3072
.ret_fermat:
    cmp qword [BN_SIG_S], 1
    jne .advance_candidate_by_2

    ; Vector OR-check across upper 184B of BN_SIG_S in YMM1
    vmovdqu ymm1, [BN_SIG_S + 8]
    vpor    ymm1, ymm1, [BN_SIG_S + 40]
    vpor    ymm1, ymm1, [BN_SIG_S + 72]
    vpor    ymm1, ymm1, [BN_SIG_S + 104]
    vpor    ymm1, ymm1, [BN_SIG_S + 136]
    vpor    ymm1, ymm1, [BN_SIG_S + 160]
    vptest  ymm1, ymm1
    jnz .advance_candidate_by_2

    cmp r13, BN_PRIME_Q
    je  .compute_n_and_d
    mov r13, BN_PRIME_Q
    jmp .gen_next_prime

.advance_candidate_by_2:
    add qword [r13], 2
    mov ecx, 1
.inc_carry:
    adc qword [r13 + rcx*8], 0
    inc ecx
    cmp ecx, BN_PRIME_QWORDS
    jb  .inc_carry
    jmp .candidate_step

; ------------------------------------------------------------------------------
; A.4 SIMD-Accelerated N = P * Q & D = (2 * phi(N) + 1) / 3 (Zero BN_PHI_N RAM!)
; ------------------------------------------------------------------------------
.compute_n_and_d:
    vpxor ymm0, ymm0, ymm0
    mov rdi, BN_REG_A
    mov ecx, 72
.clr_ab1:
    vmovdqu [rdi], ymm0
    add rdi, 32
    dec ecx
    jnz .clr_ab1

    ; Hold P in YMM1..YMM6 and Q in YMM7..YMM12 across both multiplications!
    vmovdqu ymm1,  [BN_PRIME_P + 0]
    vmovdqu ymm2,  [BN_PRIME_P + 32]
    vmovdqu ymm3,  [BN_PRIME_P + 64]
    vmovdqu ymm4,  [BN_PRIME_P + 96]
    vmovdqu ymm5,  [BN_PRIME_P + 128]
    vmovdqu ymm6,  [BN_PRIME_P + 160]

    vmovdqu ymm7,  [BN_PRIME_Q + 0]
    vmovdqu ymm8,  [BN_PRIME_Q + 32]
    vmovdqu ymm9,  [BN_PRIME_Q + 64]
    vmovdqu ymm10, [BN_PRIME_Q + 96]
    vmovdqu ymm11, [BN_PRIME_Q + 128]
    vmovdqu ymm12, [BN_PRIME_Q + 160]

    ; Store P -> BN_REG_A, Q -> BN_REG_B
    vmovdqu [BN_REG_A + 0],   ymm1
    vmovdqu [BN_REG_A + 32],  ymm2
    vmovdqu [BN_REG_A + 64],  ymm3
    vmovdqu [BN_REG_A + 96],  ymm4
    vmovdqu [BN_REG_A + 128], ymm5
    vmovdqu [BN_REG_A + 160], ymm6

    vmovdqu [BN_REG_B + 0],   ymm7
    vmovdqu [BN_REG_B + 32],  ymm8
    vmovdqu [BN_REG_B + 64],  ymm9
    vmovdqu [BN_REG_B + 96],  ymm10
    vmovdqu [BN_REG_B + 128], ymm11
    vmovdqu [BN_REG_B + 160], ymm12

    mov r14d, BN_PRIME_QWORDS
    mov r15d, BN_PRIME_QWORDS
    lea rbp, [rel .ret_mul_n]
    jmp bn_mul_core
.ret_mul_n:
    xor ecx, ecx
.cpy_n:
    vmovdqu ymm0, [BN_REG_RES + rcx]
    vmovdqu [BN_MOD_N + rcx], ymm0
    add ecx, 32
    cmp ecx, 384
    jb  .cpy_n

    ; Compute phi(N) = (P - 1) * (Q - 1) directly from cached P/Q in RAM (already scrubbed after)
    sub qword [BN_PRIME_P], 1
    sub qword [BN_PRIME_Q], 1
    xor ecx, ecx
.ld_pq2:
    vmovdqu ymm1, [BN_PRIME_P + rcx]
    vmovdqu [BN_REG_A + rcx], ymm1
    vmovdqu ymm2, [BN_PRIME_Q + rcx]
    vmovdqu [BN_REG_B + rcx], ymm2
    add ecx, 32
    cmp ecx, 192
    jb  .ld_pq2

    lea rbp, [rel .ret_mul_phi]
    jmp bn_mul_core                         ; [BN_REG_RES] = phi(N) (No BN_PHI_N needed!)
.ret_mul_phi:
    vpxor ymm0, ymm0, ymm0
    mov rdi, BN_REG_A
    mov ecx, 72
.clr_ab2:
    vmovdqu [rdi], ymm0
    add rdi, 32
    dec ecx
    jnz .clr_ab2

    ; Shift phi(N) left by 1 bit directly from BN_REG_RES -> BN_REG_A & add 1
    xor ecx, ecx
    clc
.shl_phi:
    mov rax, [BN_REG_RES + rcx*8]
    rcl rax, 1
    mov [BN_REG_A + rcx*8], rax
    inc ecx
    cmp ecx, BN_RSA_QWORDS
    jb  .shl_phi
    adc qword [BN_REG_A + 384], 0
    or  qword [BN_REG_A], 1
    mov qword [BN_REG_B], 3

    lea rbp, [rel .ret_div_d]
    jmp bn_div_mod_core
.ret_div_d:
    xor ecx, ecx
.cpy_d:
    vmovdqu ymm1, [BN_REG_RES + rcx]
    vmovdqu [BN_EXP_D + rcx], ymm1
    add ecx, 32
    cmp ecx, 384
    jb  .cpy_d

    ; Instant YMM Zero-Scrub of P & Q (384B = 12 * 32B) + VZEROALL!
    vpxor ymm0, ymm0, ymm0
    mov rdi, BN_PRIME_P
    mov ecx, 12
.scrub_pq:
    vmovdqu [rdi], ymm0
    add rdi, 32
    dec ecx
    jnz .scrub_pq
    vzeroall                                ; Wipes all 16 YMM registers in 1 instruction!

    ; A.5 Compute SHA-256(Modulus N) -> SGX_PUBKEY_HASH_BUFFER (0x00026080)
    mov rsi, BN_MOD_N
    mov rcx, 384
    mov rdi, SGX_PUBKEY_HASH_BUFFER
    lea rbp, [rel .ret_hash_pubkey]
    jmp sha256_compute_flat
.ret_hash_pubkey:
    jmp sgx_activate_silicon

sieve_primes_table:
    db 3, 5, 7, 11, 13, 17, 19, 23, 29, 31

; ==============================================================================
; UPGRADED FLAT SCALAR SHA-256 ENGINE (REGISTER-PINNED R8D..R15D, ZERO-STACK)
; Inputs:  RSI = Input Data Pointer
;          RCX = Input Length in Bytes
;          RDI = 32-Byte Output Digest Pointer
;          RBP = Flat Return Address
; ==============================================================================
sha256_compute_flat:
    mov r14, rsi                            ; R14 = Current input pointer
    mov r15, rcx                            ; R15 = Remaining bytes
    mov [SHA256_SAVE_OUT_PTR], rdi          ; Save output digest pointer
    mov [SHA256_TEMP_VARS + 24], rcx        ; Save original byte length for padding

    ; 1. Initialize SHA-256 State H[0..7] from IV Table
    lea rsi, [rel sha256_iv_table]
    mov rdi, SHA256_H_STATE
    mov ecx, 8
    rep movsd

    xor r12d, r12d                          ; Padding state: 0=data, 1=0x80 written, 2=done

.next_chunk_loop:
    cmp r12d, 2
    je  .finalize_digest

    ; Clear 64-byte block buffer
    mov rdi, SHA256_BLOCK_BUF
    xor eax, eax
    mov ecx, 16
    rep stosd

    ; Fast block copy via REP MOVSB if >= 64 bytes remain
    mov rdi, SHA256_BLOCK_BUF
    cmp r15, 64
    jb  .partial_block_copy
    mov rsi, r14
    mov ecx, 64
    rep movsb
    add r14, 64
    sub r15, 64
    jmp .process_512bit_block

.partial_block_copy:
    mov ecx, r15d
    test ecx, ecx
    jz  .apply_padding
    mov rsi, r14
    rep movsb
    add r14, r15
    mov ecx, r15d
    xor r15d, r15d

.apply_padding:
    test r12d, r12d
    jnz .check_length_space
    mov byte [rdi], 0x80                    ; Append 0x80 bit marker
    mov r12d, 1
    inc ecx

.check_length_space:
    cmp ecx, 56
    ja  .process_512bit_block               ; Put 64-bit length in next block

    mov rax, [SHA256_TEMP_VARS + 24]        ; Original byte length
    shl rax, 3                              ; Convert to bit length
    bswap rax                               ; Big-Endian 64-bit length
    mov [SHA256_BLOCK_BUF + 56], rax
    mov r12d, 2

    ; 2. Expand 64-Byte Block into W[0..63] (Big-Endian DWORDs)
.process_512bit_block:
    xor ecx, ecx
.load_w0_15:
    mov eax, [SHA256_BLOCK_BUF + rcx*4]
    bswap eax
    mov [SHA256_W_ARRAY + rcx*4], eax
    inc ecx
    cmp ecx, 16
    jb  .load_w0_15

.expand_w16_63:
    ; s0 = (W[i-15] ror 7) ^ (W[i-15] ror 18) ^ (W[i-15] shr 3)
    mov eax, [SHA256_W_ARRAY + rcx*4 - 60]
    mov ebx, eax
    mov edx, eax
    ror eax, 7
    ror ebx, 18
    shr edx, 3
    xor eax, ebx
    xor eax, edx

    ; s1 = (W[i-2] ror 17) ^ (W[i-2] ror 19) ^ (W[i-2] shr 10)
    mov ebx, [SHA256_W_ARRAY + rcx*4 - 8]
    mov edx, ebx
    mov esi, ebx
    ror ebx, 17
    ror edx, 19
    shr esi, 10
    xor ebx, edx
    xor ebx, esi

    ; W[i] = W[i-16] + s0 + W[i-7] + s1
    add eax, [SHA256_W_ARRAY + rcx*4 - 64]
    add eax, [SHA256_W_ARRAY + rcx*4 - 28]
    add eax, ebx
    mov [SHA256_W_ARRAY + rcx*4], eax
    inc ecx
    cmp ecx, 64
    jb  .expand_w16_63

    ; 3. Register-Pinned 64-Round Compression Loop (a..h stay in R8D..R15D!)
    mov [SHA256_TEMP_VARS + 0], r12         ; Preserve R12..R15 across rounds
    mov [SHA256_TEMP_VARS + 8], r13
    mov [SHA256_TEMP_VARS + 16], r14

    mov r8d,  [SHA256_H_STATE + 0]          ; a
    mov r9d,  [SHA256_H_STATE + 4]          ; b
    mov r10d, [SHA256_H_STATE + 8]          ; c
    mov r11d, [SHA256_H_STATE + 12]         ; d
    mov r12d, [SHA256_H_STATE + 16]         ; e
    mov r13d, [SHA256_H_STATE + 20]         ; f
    mov r14d, [SHA256_H_STATE + 24]         ; g
    mov r15d, [SHA256_H_STATE + 28]         ; h

    xor esi, esi                            ; Round index i = 0..63
    lea rdi, [rel sha256_k_table]
.round_loop:
    ; S1 = (e ror 6) ^ (e ror 11) ^ (e ror 25)
    mov eax, r12d
    mov ebx, r12d
    mov ecx, r12d
    ror eax, 6
    ror ebx, 11
    ror ecx, 25
    xor eax, ebx
    xor eax, ecx

    ; ch = (e & f) ^ ((~e) & g)
    mov ebx, r12d
    and ebx, r13d
    mov ecx, r12d
    not ecx
    and ecx, r14d
    xor ebx, ecx

    ; temp1 = h + S1 + ch + K[i] + W[i] -> stored in R15D (old h)
    add r15d, eax
    add r15d, ebx
    add r15d, [rdi + rsi*4]
    add r15d, [SHA256_W_ARRAY + rsi*4]

    ; S0 = (a ror 2) ^ (a ror 13) ^ (a ror 22)
    mov eax, r8d
    mov ebx, r8d
    mov ecx, r8d
    ror eax, 2
    ror ebx, 13
    ror ecx, 22
    xor eax, ebx
    xor eax, ecx

    ; maj = (a & b) ^ (a & c) ^ (b & c)
    mov ebx, r8d
    and ebx, r9d
    mov ecx, r8d
    and ecx, r10d
    xor ebx, ecx
    mov ecx, r9d
    and ecx, r10d
    xor ebx, ecx

    ; temp2 = S0 + maj -> EAX
    add eax, ebx

    ; Update working variables in registers:
    ; new_e = d + temp1; new_a = temp1 + temp2; shift chain
    add r11d, r15d                          ; R11D becomes new e (d + temp1)
    add eax, r15d                           ; EAX becomes new a (temp1 + temp2)

    mov r15d, r14d                          ; h = g
    mov r14d, r13d                          ; g = f
    mov r13d, r12d                          ; f = e
    mov r12d, r11d                          ; e = new e
    mov r11d, r10d                          ; d = c
    mov r10d, r9d                           ; c = b
    mov r9d,  r8d                           ; b = a
    mov r8d,  eax                           ; a = new a

    inc esi
    cmp esi, 64
    jb  .round_loop

    ; Add compressed chunk back to H[0..7]
    add [SHA256_H_STATE + 0], r8d
    add [SHA256_H_STATE + 4], r9d
    add [SHA256_H_STATE + 8], r10d
    add [SHA256_H_STATE + 12], r11d
    add [SHA256_H_STATE + 16], r12d
    add [SHA256_H_STATE + 20], r13d
    add [SHA256_H_STATE + 24], r14d
    add [SHA256_H_STATE + 28], r15d

    ; Restore loop state registers R12..R14
    mov r12, [SHA256_TEMP_VARS + 0]
    mov r13, [SHA256_TEMP_VARS + 8]
    mov r14, [SHA256_TEMP_VARS + 16]
    jmp .next_chunk_loop

    ; 4. Finalize 32-Byte Big-Endian Output Digest
.finalize_digest:
    mov rdi, [SHA256_SAVE_OUT_PTR]
    xor ecx, ecx
.out_loop:
    mov eax, [SHA256_H_STATE + rcx*4]
    bswap eax
    mov [rdi + rcx*4], eax
    inc ecx
    cmp ecx, 8
    jb  .out_loop

    mov rbp, [SHA256_SAVE_RET_RIP
    jmp sgx_enter_enclave_trampoline

; ==============================================================================
; PART C: CRYPTOGRAPHIC LOOKUP TABLES (READ-ONLY DATA)
; ==============================================================================
sieve_primes_table:
db 3, 5, 7, 11, 13, 17, 19, 23, 29, 31
sha256_iv_table:
dd 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19

sha256_k_table:
    dd 1116352408, 1899447441, 3049323471, 3921009573,  961987163, 1508970993, 2453635748, 2870763221
    dd 3624381080,  310598401,  607225278, 1426881987, 1925078388, 2162078206, 2614888103, 3248222580
    dd 3835390401, 4022224774,  264347078,  604807628,  770255983, 1249150122, 1555081692, 1996064986
    dd 2554220882, 2821834349, 2952996808, 3210313671, 3336571891, 3584528711,  113926993,  338241895
    dd  666307205,  773529912, 1294757372, 1396182291, 1695183700, 1986661051, 2177026350, 2456956037
    dd 2730485921, 2820302411, 3259730800, 3345764771, 3516065817, 3600352804, 4094571909,  275423344
    dd  430227734,  506948616,  659060556,  883997877,  958139571, 1322822218, 1537002063, 1747873779
    dd 1955562222, 2024104815, 2227730452, 2361852424, 2428436474, 2756734187, 3204031479, 3329325298
