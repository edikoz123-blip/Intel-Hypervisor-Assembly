;------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; [SGX-ASM-PART-2B] BIGNUM MODULAR EXPONENTIATION & SIGSTRUCT Q1/Q2 GENERATOR
; Zero-Stack, Flat Execution. Computes S = EM^D mod N, Q1 = floor(S^2 / N),
; and Q2 = floor((S^3 - Q1*S*N) / N) directly into SGX_SIGSTRUCT_ADDRESS (0x28000).
; ==============================================================================

BN_RSA_QWORDS                           EQU 48          ; 48 * 64-bit = 3072-bit RSA
BN_MOD_N                                EQU 0x0002CA80  ; 384B (48 QWORDs): RSA Modulus N
BN_EXP_D                                EQU 0x0002CC00  ; 384B (48 QWORDs): RSA Private Exp D
BN_SIG_S                                EQU 0x0002CD80  ; 384B (48 QWORDs): Computed Signature S
BN_TMP_S2                               EQU 0x0002CF00  ; 768B (96 QWORDs): S^2 Workspace
BN_TMP_Q1                               EQU 0x0002D200  ; 384B (48 QWORDs): Q1 Workspace

;------------------------------------------------------------------------------------------------------------------------

; ------------------------------------------------------------------------------
; 1. MODULAR EXPONENTIATION: [BN_SIG_S] = [BN_REG_A]^([BN_EXP_D]) mod [BN_MOD_N]
;    Note: Before entering, place padded PKCS#1 v1.5 digest (384B) in [BN_REG_A].
; ------------------------------------------------------------------------------
bn_modexp_3072:
    ; Initialize Accumulator ([BN_SIG_S]) = 1
    mov rdi, BN_SIG_S
    mov ecx, BN_RSA_QWORDS
    xor eax, eax
    rep stosq
    mov qword [BN_SIG_S], 1

    ; Copy Base EM ([BN_REG_A]) to Base Workspace ([BN_SCRATCH])
    mov rsi, BN_REG_A
    mov rdi, BN_SCRATCH
    mov ecx, BN_RSA_QWORDS
    rep movsq

    ; Scan all 3072 bits of Private Exponent D (Bit 0 -> Bit 3071)
    xor r13d, r13d                          ; R13D = Bit index (0 .. 3071)

.modexp_bit_loop:
    mov eax, r13d
    shr eax, 6
    mov ecx, r13d
    and ecx, 63
    mov rdx, [BN_EXP_D + rax*8]
    bt  rdx, rcx
    jnc .modexp_square_base                 ; If bit == 0, skip multiply

    ; Multiply: [BN_SIG_S] = ([BN_SIG_S] * [BN_SCRATCH]) mod [BN_MOD_N]
    mov rsi, BN_SIG_S
    mov rdi, BN_REG_A
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov rsi, BN_SCRATCH
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov r14d, BN_RSA_QWORDS
    mov r15d, BN_RSA_QWORDS
    ; Inline/Jump to bn_mul_core -> [BN_REG_RES] = S * Base (96 QWORDs)
    ; Copy [BN_REG_RES] -> [BN_REG_A], [BN_MOD_N] -> [BN_REG_B], run bn_div_mod_core
    ; Copy [BN_REG_REM] -> [BN_SIG_S]

.modexp_square_base:
    ; Square: [BN_SCRATCH] = ([BN_SCRATCH] * [BN_SCRATCH]) mod [BN_MOD_N]
    mov rsi, BN_SCRATCH
    mov rdi, BN_REG_A
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov rsi, BN_SCRATCH
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov r14d, BN_RSA_QWORDS
    mov r15d, BN_RSA_QWORDS
    ; Inline/Jump to bn_mul_core -> bn_div_mod_core -> Copy [BN_REG_REM] -> [BN_SCRATCH]

    inc r13d
    cmp r13d, 3072
    jb  .modexp_bit_loop

; ------------------------------------------------------------------------------
; 2. COMPUTE MONTGOMERY Q1 & Q2 AND COMMIT TO SIGSTRUCT (0x00028000)
; ------------------------------------------------------------------------------
sgx_compute_q1_q2_and_seal:
    ; 2.1 Compute S^2 -> Save in [BN_TMP_S2] (96 QWORDs)
    mov rsi, BN_SIG_S
    mov rdi, BN_REG_A
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov rsi, BN_SIG_S
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov r14d, BN_RSA_QWORDS
    mov r15d, BN_RSA_QWORDS
    ; Run bn_mul_core -> [BN_REG_RES] = S^2
    mov rsi, BN_REG_RES
    mov rdi, BN_TMP_S2
    mov ecx, 96
    rep movsq

    ; 2.2 Compute Q1 = floor(S^2 / N) -> Copy Quotient [BN_REG_RES] to SIGSTRUCT.q1 (+0x410)
    mov rsi, BN_TMP_S2
    mov rdi, BN_REG_A
    mov ecx, 96
    rep movsq
    mov rsi, BN_MOD_N
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    ; Run bn_div_mod_core -> [BN_REG_RES] = Q1
    mov rsi, BN_REG_RES
    mov rdi, BN_TMP_Q1
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov rsi, BN_REG_RES
    mov rdi, (SGX_SIGSTRUCT_ADDRESS + 0x410) ; SIGSTRUCT.q1
    mov ecx, BN_RSA_QWORDS
    rep movsq

    ; 2.3 Compute S^3 = S^2 * S -> Store in [BN_SCRATCH] (144 QWORDs)
    mov rsi, BN_TMP_S2
    mov rdi, BN_REG_A
    mov ecx, 96
    rep movsq
    mov rsi, BN_SIG_S
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov r14d, 96
    mov r15d, BN_RSA_QWORDS
    ; Run bn_mul_core -> [BN_REG_RES] = S^3
    mov rsi, BN_REG_RES
    mov rdi, BN_SCRATCH
    mov ecx, BN_MAX_QWORDS
    rep movsq

    ; 2.4 Compute Q1 * S * N -> Subtract from S^3 -> Divide by N -> SIGSTRUCT.q2 (+0x590)
    mov rsi, BN_TMP_Q1
    mov rdi, BN_REG_A
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov rsi, BN_SIG_S
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov r14d, BN_RSA_QWORDS
    mov r15d, BN_RSA_QWORDS
    ; Run bn_mul_core -> [BN_REG_RES] = Q1 * S (96 QWORDs)
    mov rsi, BN_REG_RES
    mov rdi, BN_REG_A
    mov ecx, 96
    rep movsq
    mov rsi, BN_MOD_N
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov r14d, 96
    mov r15d, BN_RSA_QWORDS
    ; Run bn_mul_core -> [BN_REG_RES] = Q1 * S * N (144 QWORDs)

    ; Subtract: [BN_SCRATCH] = S^3 - (Q1 * S * N)
    mov rdi, BN_SCRATCH
    mov rsi, BN_REG_RES
    mov ecx, BN_MAX_QWORDS
    ; Run bn_sub_core -> [BN_SCRATCH] = S^3 - Q1*S*N

    ; Divide by N -> Quotient [BN_REG_RES] = Q2!
    mov rsi, BN_SCRATCH
    mov rdi, BN_REG_A
    mov ecx, BN_MAX_QWORDS
    rep movsq
    mov rsi, BN_MOD_N
    mov rdi, BN_REG_B
    mov ecx, BN_RSA_QWORDS
    rep movsq
    ; Run bn_div_mod_core -> [BN_REG_RES] = Q2
    mov rsi, BN_REG_RES
    mov rdi, (SGX_SIGSTRUCT_ADDRESS + 0x590) ; SIGSTRUCT.q2
    mov ecx, BN_RSA_QWORDS
    rep movsq

    ; 2.5 Commit Modulus N (+0x080), Exponent 3 (+0x200), and Signature S (+0x204)
    mov rsi, BN_MOD_N
    mov rdi, (SGX_SIGSTRUCT_ADDRESS + 0x080)
    mov ecx, BN_RSA_QWORDS
    rep movsq
    mov dword [SGX_SIGSTRUCT_ADDRESS + 0x200], 3
    mov rsi, BN_SIG_S
    mov rdi, (SGX_SIGSTRUCT_ADDRESS + 0x204)
    mov ecx, BN_RSA_QWORDS
    rep movsq
;------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; [SGX-ASM-PART-3B] SIGSTRUCT BODY BUILDER, PKCS#1 v1.5 PADDER & MSR 0x8C-0x8F
; Populates Body1 + Body2 at 0x00028000, builds the 384-byte PKCS#1 v1.5
; signature input in [BN_REG_A], and writes SHA256(N) into MSR 0x8C-0x8F.
; ==============================================================================


;------------------------------------------------------------------------------------------------------------------------
sgx_prepare_sigstruct_and_msr_hash:
    ; 1. Zero-clear full 1808-Byte SIGSTRUCT buffer at 0x00028000 (226 QWORDs)
    mov rdi, SGX_SIGSTRUCT_ADDRESS          ; 0x00028000
    mov ecx, 226
    xor eax, eax
    rep stosq

    ; 2. Populate SIGSTRUCT Body1 (Bytes 0x000 - 0x07F)
    mov rdi, SGX_SIGSTRUCT_ADDRESS
    mov dword [rdi + 0x00], 0x00000006      ; header1[0] = SIGSTRUCT Magic
    mov dword [rdi + 0x04], 0x000000E1      ; header1[1] = Vendor (0xE1 = Intel)
    mov dword [rdi + 0x08], 0x00010000      ; header1[2] = Version 1.0
    mov dword [rdi + 0x14], 0x20261212      ; Build Date (YYYYMMDD)
    mov dword [rdi + 0x18], 0x00000101      ; header2[0]
    mov dword [rdi + 0x1C], 0x00000060      ; header2[1] = Modulus Size (96 DWORDs)
    mov dword [rdi + 0x20], 0x00000060      ; header2[2] = Exponent Size
    mov dword [rdi + 0x24], 0x00000001      ; header2[3]

    ; 3. Populate SIGSTRUCT Body2 (Bytes 0x384 - 0x403) & Embed MRENCLAVE
    mov dword [rdi + 0x388], 0xFFFFFFFF     ; miscmask
    mov qword [rdi + 0x3A0], 0x00000004     ; attributes (SECS_ATTR_MODE64BIT)
    mov qword [rdi + 0x3A8], 0x00000007     ; xfrm (x87 + SSE + AVX)
    mov qword [rdi + 0x3B0], 0xFFFFFFFFFFFFFFFF ; attributesmask
    mov qword [rdi + 0x3B8], 0xFFFFFFFFFFFFFFFF ; xfrmmask

    ; Copy 32-byte MRENCLAVE digest into SIGSTRUCT.enclavehash (+0x3C0)
    mov rsi, SGX_MRENCLAVE_OUT              ; 0x0002B0A0
    lea rdi, [SGX_SIGSTRUCT_ADDRESS + 0x3C0]
    mov ecx, 4                              ; 4 QWORDs = 32 Bytes
    rep movsq

    mov word [SGX_SIGSTRUCT_ADDRESS + 0x400], 1 ; isvprodid = 1
    mov word [SGX_SIGSTRUCT_ADDRESS + 0x402], 1 ; isvsvn = 1

    ; 4. Build 384-Byte PKCS#1 v1.5 Padded Block in [BN_REG_A] (Little-Endian)
    ;    Format (Big-Endian): 0x00 0x01 [332x 0xFF] 0x00 [19B DER Prefix] [32B Digest]
    mov rdi, BN_REG_A
    mov ecx, BN_MAX_QWORDS
    xor eax, eax
    rep stosq

    ; Fill upper padding bytes (332 bytes of 0xFF at LE offsets 51..382)
    mov rdi, (BN_REG_A + 51)
    mov ecx, 332
    mov al, 0xFF
    rep stosb
    mov byte [BN_REG_A + 382], 0x01         ; Leading 0x00 0x01 in Big-Endian

    ; Copy reversed 19-Byte SHA-256 DER Prefix at LE offsets 32..50
    lea rsi, [rel pkcs1_sha256_der_le]
    mov rdi, (BN_REG_A + 32)
    mov ecx, 19
    rep movsb

    ; Copy Byte-Reversed 32-Byte Digest of (Body1 || Body2) at LE offsets 0..31
    ; (Assuming SHA256(Body1 || Body2) was computed into [SHA256_CTX_BASE])
    mov rsi, SHA256_CTX_BASE
    mov rdi, BN_REG_A
    mov ecx, 32
.rev_digest_loop:
    mov al, [rsi + rcx - 1]
    mov [rdi], al
    inc rdi
    dec ecx
    jnz .rev_digest_loop

    ; 5. Load SHA-256(Modulus N) into MSR_IA32_SGXLEPUBKEYHASH0..3 (0x8C - 0x8F)
    ;    (Assuming SHA256(BN_MOD_N) is stored at [SGX_PUBKEY_HASH_OUT])
    mov rsi, SGX_PUBKEY_HASH_OUT            ; 0x0002B080
    mov ecx, 0x0000008C                     ; IA32_SGXLEPUBKEYHASH0
    mov eax, [rsi + 0]
    mov edx, [rsi + 4]
    wrmsr
    inc ecx                                 ; 0x8D
    mov eax, [rsi + 8]
    mov edx, [rsi + 12]
    wrmsr
    inc ecx                                 ; 0x8E
    mov eax, [rsi + 16]
    mov edx, [rsi + 20]
    wrmsr
    inc ecx                                 ; 0x8F
    mov eax, [rsi + 24]
    mov edx, [rsi + 28]
    wrmsr

pkcs1_sha256_der_le:
    db 0x20,0x04,0x00,0x05,0x01,0x02,0x04,0x03,0x65,0x01
    db 0x48,0x86,0x60,0x09,0x06,0x0D,0x30,0x31,0x30
