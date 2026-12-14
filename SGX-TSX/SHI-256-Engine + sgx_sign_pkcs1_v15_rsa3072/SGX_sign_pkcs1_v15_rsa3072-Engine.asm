; ==============================================================================
; PART D: PKCS#1 v1.5 PADDING & RSA-3072 SIGNATURE GENERATION FOR SGX SIGSTRUCT
; Inputs:
;   [SGX_SIG_DIGEST_BUF] = 32-Byte Big-Endian SHA-256(SIGSTRUCT Body + Body2)
;   [BN_EXP_D]           = 384-Byte Little-Endian RSA-3072 Private Exponent D
;   [BN_MOD_N]           = 384-Byte Little-Endian RSA-3072 Modulus N
;   RBP                  = Flat Return Address
; Output:
;   Writes 384-Byte Little-Endian RSA Signature S into SIGSTRUCT.signature (+0x204)
; ==============================================================================

sgx_sign_pkcs1_v15_rsa3072:
    mov r15, rbp        ; Save flat return address

    ; 1. Clear BN_REG_A (1152 Bytes = 144 QWORDs) to prepare Little-Endian RSA Message
    mov rdi, BN_REG_A
    xor eax, eax
    mov ecx, 144
    rep stosq

    ; 2. Build 384-Byte Little-Endian PKCS#1 v1.5 Block inside [BN_REG_A]:
    ;    Big-Endian Layout:  [0x00][0x01][330 x 0xFF][0x00][19B DER Prefix][32B Digest]
    ;    Little-Endian Map:  [383]=0x00, [382]=0x01, [381..52]=0xFF, [51]=0x00,
    ;                        [50..32]=DER Prefix (reversed), [31..0]=Digest (reversed)

    ; 2.1 Copy 32-Byte SHA-256 Digest in Reverse Order -> [BN_REG_A + 0..31]
    mov rsi, SGX_SIG_DIGEST_BUF
    mov rdi, BN_REG_A
    mov ecx, 32
.rev_digest_loop:
    mov al, [rsi + rcx - 1]
    mov [rdi], al
    inc rdi
    dec ecx
    jnz .rev_digest_loop

    ; 2.2 Copy 19-Byte SHA-256 DER Prefix in Reverse Order -> [BN_REG_A + 32..50]
    lea rsi, [rel pkcs1_sha256_der_prefix]
    mov ecx, 19
.rev_der_loop:
    mov al, [rsi + rcx - 1]
    mov [rdi], al
    inc rdi
    dec ecx
    jnz .rev_der_loop

    ; 2.3 Write 0x00 Separator at, 330 x 0xFF at [52..381], and 0x01, 0x00 at [382..383]
    mov byte [BN_REG_A + 51], 0x00
    mov rdi, (BN_REG_A + 52)
    mov al, 0xFF
    mov ecx, 330
    rep stosb
    mov byte [BN_REG_A + 382], 0x01
    mov byte [BN_REG_A + 383], 0x00

    ; 3. Compute RSA-3072 Signature: [BN_SIG_S] = ([BN_REG_A] ^ [BN_EXP_D]) mod [BN_MOD_N]
    lea rbp, [rel .ret_modexp_sign]
    jmp bn_modexp_3072
.ret_modexp_sign:

    ; 4. Copy 384-Byte Signature S into SIGSTRUCT.signature (+0x204)
    mov rsi, BN_SIG_S
    mov rdi, (SGX_SIGSTRUCT_ADDRESS + SGX_SIGSTRUCT.signature)
    mov ecx, 48                             ; 48 QWORDs = 384 Bytes
    rep movsq

    jmp r15

; Standard PKCS#1 v1.5 ASN.1 DER DigestInfo Prefix for SHA-256 (19 Bytes, Big-Endian)
pkcs1_sha256_der_prefix:
    db 0x30, 0x31, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01
    db 0x65, 0x03, 0x04, 0x02, 0x01, 0x05, 0x00, 0x04, 0x20
