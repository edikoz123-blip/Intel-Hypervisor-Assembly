;------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; [SGX-ASM-PART-3A] 1536-BIT PRIME GENERATOR (RDSEED) & RSA-3072 KEYGEN (N, D)
; Generates two 1536-bit primes P, Q (where P mod 3 == 2, Q mod 3 == 2),
; computes N = P * Q (3072-bit) and Private Exponent D = (2*phi(N) + 1) / 3.
; Zero-Stack, Flat Execution inside MEM_HOST_FREE_POOL_BASE.
; ==============================================================================
;Defines:
BN_PRIME_QWORDS                         EQU 24          ; 24 * 64-bit = 1536-bit Prime
BN_PRIME_P                              EQU 0x0002D380  ; 192B (24 QWORDs): Prime P
BN_PRIME_Q                              EQU 0x0002D440  ; 192B (24 QWORDs): Prime Q
BN_PHI_N                                EQU 0x0002D500  ; 384B (48 QWORDs): phi(N) = (P-1)*(Q-1)
;------------------------------------------------------------------------------------------------------------------------



; 1.                GENERATE TWO 1536-BIT PRIMES (P & Q) VIA RDSEED + FERMAT PRIMALITY TEST
;------------------------------------------------------------------------------------------------------------------------
sgx_generate_rsa3072_keypair:
    mov r13, BN_PRIME_P                     ; Target #1 = Prime P (1536-bit)

.gen_next_prime:
    ; 1.1 Fill 24 QWORDs (1536 bits) with true thermal entropy from RDSEED
    mov rdi, r13
    mov ecx, BN_PRIME_QWORDS
.fill_prime_rdseed:
    rdseed rax
    jnc .fill_prime_rdseed                  ; Wait for fresh silicon thermal noise
    mov [rdi], rax
    add rdi, 8
    dec ecx
    jnz .fill_prime_rdseed

    ; Enforce odd number (Bit 0 = 1) & full 1536-bit magnitude (Top 2 bits = 1)
    or  qword [r13 + 0], 1                  ; Odd candidate
    mov rax, 0xC000000000000000             ; Ensure P * Q is strictly 3072 bits
    or  [r13 + (23 * 8)], rax

    ; 1.2 Fast Divisibility Sieve (Check Candidate mod 3 == 2 and Small Primes)
.candidate_step:
    ; Clear [BN_REG_A] (144 QWORDs) & copy 24 QWORD candidate into it
    mov rdi, BN_REG_A
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq
    mov rsi, r13
    mov rdi, BN_REG_A
    mov ecx, BN_PRIME_QWORDS
    rep movsq

    ; Check Candidate mod 3 == 2 (Required so gcd(3, phi(N)) == 1!)
    mov rdi, BN_REG_B
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq
    mov qword [BN_REG_B], 3
    ; Invoke bn_div_mod_core -> Remainder in [BN_REG_REM]
    lea rbp, [rel .ret_mod3]
    jmp bn_div_mod_core
.ret_mod3:
    cmp qword [BN_REG_REM], 2
    jne .advance_candidate_by_2             ; Must be 2 (mod 3)!

    ; Quick Sieve against Small Primes Table (5, 7, 11, 13, 17, 19, 23, 29, 31)
    lea rbx, [rel small_primes_sieve]
    mov r12d, 9
.sieve_loop:
    movzx rax, byte [rbx]
    mov [BN_REG_B], rax
    lea rbp, [rel .ret_sieve]
    jmp bn_div_mod_core
.ret_sieve:
    cmp qword [BN_REG_REM], 0
    je  .advance_candidate_by_2             ; Composite! Skip immediately
    inc rbx
    dec r12d
    jnz .sieve_loop

    ; 1.3 Fermat Primality Test Base 2: Verify 2^(Candidate - 1) mod Candidate == 1
    ;     Set [BN_EXP_D] = Candidate - 1, [BN_MOD_N] = Candidate, [BN_REG_A] = 2
    mov rdi, BN_MOD_N
    mov ecx, BN_RSA_QWORDS
    xor eax, eax
    rep stosq
    mov rsi, r13
    mov rdi, BN_MOD_N
    mov ecx, BN_PRIME_QWORDS
    rep movsq

    mov rdi, BN_EXP_D
    mov ecx, BN_RSA_QWORDS
    xor eax, eax
    rep stosq
    mov rsi, r13
    mov rdi, BN_EXP_D
    mov ecx, BN_PRIME_QWORDS
    rep movsq
    sub qword [BN_EXP_D], 1                 ; Exponent = Candidate - 1 (Candidate is odd!)

    mov rdi, BN_REG_A
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq
    mov qword [BN_REG_A], 2                 ; Base = 2

    lea rbp, [rel .ret_fermat]
    jmp bn_modexp_3072                      ; Computes [BN_SIG_S] = 2^(P-1) mod P
.ret_fermat:
    cmp qword [BN_SIG_S], 1                 ; Lowest QWORD must be 1
    jne .advance_candidate_by_2
    ; Verify upper 23 QWORDs of [BN_SIG_S] are strictly 0
    mov ecx, 1
.check_fermat_zero:
    cmp qword [BN_SIG_S + rcx*8], 0
    jne .advance_candidate_by_2
    inc ecx
    cmp ecx, BN_PRIME_QWORDS
    jb  .check_fermat_zero

    ; Prime Found! Check if we also generated Q yet
    cmp r13, BN_PRIME_Q
    je  .compute_n_and_d                    ; Both P and Q are ready!
    mov r13, BN_PRIME_Q                     ; Now generate Prime Q
    jmp .gen_next_prime

.advance_candidate_by_2:
    ; Candidate += 2 (with 1536-bit carry propagation)
    mov rdi, r13
    add qword [rdi], 2
    mov ecx, 1
.inc_carry:
    adc qword [rdi + rcx*8], 0
    inc ecx
    cmp ecx, BN_PRIME_QWORDS
    jb  .inc_carry
    jmp .candidate_step

; ------------------------------------------------------------------------------
; 2. COMPUTE MODULUS N = P * Q (3072-BIT) & PRIVATE EXPONENT D = (2*phi(N)+1)/3
; ------------------------------------------------------------------------------
.compute_n_and_d:
    ; 2.1 Compute N = P * Q -> Store in [BN_MOD_N] (48 QWORDs = 384 Bytes)
    mov rdi, BN_REG_A
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq
    mov rsi, BN_PRIME_P
    mov rdi, BN_REG_A
    mov ecx, BN_PRIME_QWORDS
    rep movsq

    mov rdi, BN_REG_B
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq
    mov rsi, BN_PRIME_Q
    mov rdi, BN_REG_B
    mov ecx, BN_PRIME_QWORDS
    rep movsq

    mov r14d, BN_PRIME_QWORDS               ; 24 QWORDs
    mov r15d, BN_PRIME_QWORDS               ; 24 QWORDs
    lea rbp, [rel .ret_mul_n]
    jmp bn_mul_core                         ; [BN_REG_RES] = N (48 QWORDs)
.ret_mul_n:
    mov rsi, BN_REG_RES
    mov rdi, BN_MOD_N
    mov ecx, BN_RSA_QWORDS
    rep movsq

    ; 2.2 Compute phi(N) = (P - 1) * (Q - 1) -> Store in [BN_PHI_N]
    sub qword [BN_PRIME_P], 1               ; P - 1
    sub qword [BN_PRIME_Q], 1               ; Q - 1

    mov rsi, BN_PRIME_P
    mov rdi, BN_REG_A
    mov ecx, BN_PRIME_QWORDS
    rep movsq
    mov rsi, BN_PRIME_Q
    mov rdi, BN_REG_B
    mov ecx, BN_PRIME_QWORDS
    rep movsq

    mov r14d, BN_PRIME_QWORDS
    mov r15d, BN_PRIME_QWORDS
    lea rbp, [rel .ret_mul_phi]
    jmp bn_mul_core                         ; [BN_REG_RES] = phi(N)
.ret_mul_phi:
    ; 2.3 Compute D = (2 * phi(N) + 1) / 3 -> Store in [BN_EXP_D]
    mov rdi, BN_REG_A
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq

    ; [BN_REG_A] = 2 * phi(N) (Left-shift 48 QWORDs by 1 bit)
    xor ecx, ecx
    clc
.shl_phi_loop:
    mov rax, [BN_REG_RES + rcx*8]
    rcl rax, 1
    mov [BN_REG_A + rcx*8], rax
    inc ecx
    cmp ecx, BN_RSA_QWORDS
    jb  .shl_phi_loop
    adc qword [BN_REG_A + (48 * 8)], 0
    or  qword [BN_REG_A], 1                 ; + 1 (since 2*phi(N) is even!)

    ; Divide [BN_REG_A] by 3 -> Exact Quotient in [BN_REG_RES] = D!
    mov rdi, BN_REG_B
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq
    mov qword [BN_REG_B], 3
    lea rbp, [rel .ret_div_d]
    jmp bn_div_mod_core
.ret_div_d:
    mov rsi, BN_REG_RES
    mov rdi, BN_EXP_D
    mov ecx, BN_RSA_QWORDS
    rep movsq                               ; [BN_EXP_D] = Exact 3072-bit Private Key D!

    ; Scrub raw primes P and Q immediately after key generation!
    mov rdi, BN_PRIME_P
    mov ecx, 48
    xor eax, eax
    rep stosq

small_primes_sieve:
    db 5, 7, 11, 13, 17, 19, 23, 29, 31

;------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; [SGX-ASM-PART-3C] RING 0 -> RING 3 TRAMPOLINE & ENCLU [EENTER] EXECUTION
; Transitions CPU to Ring 3 via IRETQ, enters encrypted SGX Enclave at
; 0x80001000 (TCS), executes secret payload in silicon, and returns via INT 0x80.
; ==============================================================================

GDT_RING3_DATA_SEL                      EQU (0x18 | 3)  ; 0x1B: Ring 3 Data Selector
GDT_RING3_CODE64_SEL                    EQU (0x20 | 3)  ; 0x23: Ring 3 64-Bit Code Selector
RING3_TEMP_STACK_TOP                    EQU 0x0002E000  ; 4KB User-accessible scratch page
RING0_RETURN_STACK_TOP                  EQU 0x0002F000  ; 4KB Ring 0 TSS.RSP0 recovery frame

;------------------------------------------------------------------------------------------------------------------------

sgx_enter_enclave_trampoline:
    ; 1. Arm TSS.RSP0 (at TSS_BASE_ADDRESS + 0x04) so Ring 3 -> Ring 0 INT 0x80 works!
    mov qword [TSS_BASE_ADDRESS + 4], RING0_RETURN_STACK_TOP

    ; 2. Build 5-QWORD Hardware IRETQ Frame at RING0_RETURN_STACK_TOP - 40
    ;    (Temporary 40-byte hardware frame required strictly by x86_64 IRETQ instruction)
    mov rsp, (RING0_RETURN_STACK_TOP - 40)
    lea rax, [rel .ring3_enclave_launcher]
    mov [rsp + 0], rax                      ; Target RIP (Ring 3 Code)
    mov qword [rsp + 8], GDT_RING3_CODE64_SEL ; Target CS (0x23)
    mov qword [rsp + 16], 0x0000000000000002  ; RFLAGS (Interrupts masked, IF=0)
    mov qword [rsp + 24], RING3_TEMP_STACK_TOP; Target RSP (Ring 3 Stack)
    mov qword [rsp + 32], GDT_RING3_DATA_SEL  ; Target SS (0x1B)

    ; 3. Drop Privilege to Ring 3 & Jump to Enclave Entry!
    iretq

; ------------------------------------------------------------------------------
; RING 3 EXECUTION ZONE (CPL = 3 — Mandatory for Intel SGX ENCLU [EENTER])
; ------------------------------------------------------------------------------
ALIGN 16
.ring3_enclave_launcher:
    endbr64                                 ; CET/IBT safe landing pad
    mov eax, 0x00000002                     ; ENCLU Leaf 0x02 = EENTER
    mov rbx, SGX_EPC_TCS_ADDRESS            ; 0x80001000 (Encrypted Thread Control Struct)
    lea rcx, [rel .sgx_aep_handler]         ; RCX = Asynchronous Exit Pointer (AEP)
    enclu                                   ; CPU enters Silicon-Encrypted SGX Enclave!

    ; Execution resumes right here when Enclave finishes and runs ENCLU [EEXIT]:
.enclave_clean_exit:
    int 0x80                                ; Trigger Ring 0 Gate (IDT Vector 0x80, DPL=3)

; Asynchronous Exit Pointer (CPU jumps here if an interrupt/exception occurs inside SGX)
ALIGN 16
.sgx_aep_handler:
    endbr64
    mov eax, 0x00000003                     ; ENCLU Leaf 0x03 = ERESUME
    mov rbx, SGX_EPC_TCS_ADDRESS
    lea rcx, [rel .sgx_aep_handler]
    enclu

; ------------------------------------------------------------------------------
; INSIDE ENCLAVE SECRET CODE PAYLOAD (4KB Page copied into 0x80002000 via EADD)
; ------------------------------------------------------------------------------
ALIGN 4096
enclave_secret_payload:
    ; Runs 100% encrypted inside CPU EPC cache!
    ; RBX = Return RIP (passed by EENTER in RCX), RCX = CSSA
    mov r10, rbx                            ; Save caller return address
    ; ---> [PERFORM SECRET VAULT OPERATIONS INSIDE ENCRYPTED EPC HERE] <---
    mov rbx, r10                            ; Target RIP outside enclave for EEXIT
    mov eax, 0x00000004                     ; ENCLU Leaf 0x04 = EEXIT
    enclu                                   ; Exit enclave & zero-scrub enclave CPU state!
times 4096 - ($ - enclave_secret_payload) db 0x90