; ==============================================================================
; [SGX-MODULE-03] ENCLAVE EPC BUILDER, MRENCLAVE MEASUREMENT & EINIT SIGNING
; File:         04_sgx_build_init.asm
; Architecture: x86_64 Bare-Metal / Ring 0 (Zero-Stack, Flat Execution)
;
; Execution Flow:
;   1. Populates SECS template (0x27000) & executes ENCLS[ECREATE] -> EPC 0x80000000.
;   2. Populates TCS template (0x28000) & adds it via ENCLS[EADD] -> EPC 0x80001000.
;   3. Adds Enclave Code Page (enclave_secret_payload) via ENCLS[EADD] -> EPC 0x80002000.
;   4. Adds Enclave Data Vault Page (zeroed) via ENCLS[EADD] -> EPC 0x80003000.
;   5. Measures TCS, Code, and Data pages (16 * 256B chunks each) via ENCLS[EEXTEND]
;      while mirroring the exact MRENCLAVE SHA-256 digest in software.
;   6. Builds RSA-3072 SIGSTRUCT (0x29000), signs Body+Body2 with Private Key D,
;      and populates EINITTOKEN (0x2A000).
;   7. Executes ENCLS[EINIT] to verify cryptographic signature in silicon & unlock enclave.
;   8. Jumps cleanly to sgx_enter_enclave_trampoline (Module 05).
; ==============================================================================

; --- Architectural Constants & Scratch Buffers ---
ENCLS_OPCODE                    EQU 0x0F01CF      ; ENCLS Machine Instruction (0F 01 CF)
SGX_ENCLAVE_VIRTUAL_BASE        EQU 0x80000000  ; Enclave Linear Base Address (Aligned to 16KB)
SGX_ENCLAVE_VIRTUAL_SIZE        EQU 0x00004000  ; 16KB Total Enclave Footprint (4 * 4KB Pages)

; Scratch buffers inside MEM_HOST_FREE_POOL_BASE (0x0002D900 - 0x0002DCFF)
SGX_SIG_HASH_INPUT_BUF          EQU 0x0002D900  ; 256B: Concatenated SIGSTRUCT Body (128B) + Body2 (128B)
SGX_SIG_DIGEST_BUF              EQU 0x0002DA00  ; 32B:  SHA-256(SIGSTRUCT Body + Body2)
SGX_PKCS1_BLOCK_BUF             EQU 0x0002DA40  ; 384B: PKCS#1 v1.5 Padded RSA-3072 Message (Little-Endian)
SGX_DATA_STAGING_PAGE           EQU 0x0002DC00  ; 4KB:  Zeroed staging page for EPC Data Vault

; ==============================================================================
; ENTRY POINT: sgx_build_and_init_enclave (SIMD + UNIFIED EADD/EEXTEND COMPACT)
; ==============================================================================
sgx_build_and_init_enclave:

    ; --------------------------------------------------------------------------
    ; STEP 1: Fast AVX2 Zero-Clear of Staging Buffers (20KB) & Data Page (4KB)
    ; --------------------------------------------------------------------------
    vpxor ymm0, ymm0, ymm0
    mov rdi, MEM_SGX_STAGING_BASE           ; 0x00026000 (20KB = 640 * 32B YMM)
    mov ecx, 640
.clr_staging_ymm:
    vmovdqu [rdi], ymm0
    add rdi, 32
    dec ecx
    jnz .clr_staging_ymm

    mov rdi, SGX_DATA_STAGING_PAGE          ; 0x0002DC00 (4KB = 128 * 32B YMM)
    mov ecx, 128
.clr_data_ymm:
    vmovdqu [rdi], ymm0
    add rdi, 32
    dec ecx
    jnz .clr_data_ymm

    ; Compute SHA-256(Modulus N) -> EINITTOKEN.mrsigner (+0x080)
    mov rsi, BN_MOD_N
    mov rcx, 384
    mov rdi, (SGX_EINITTOKEN_ADDRESS + SGX_EINITTOKEN.mrsigner)
    lea rbp, [rel .ret_rehash_n]
    jmp sha256_compute_flat
.ret_rehash_n:

    ; --------------------------------------------------------------------------
    ; STEP 2: Populate SECS Template (0x00027000) & Execute ENCLS[ECREATE]
    ; --------------------------------------------------------------------------
    mov rdi, SGX_SECS_TEMPLATE_ADDRESS
    mov qword [rdi + SGX_SECS.size],         SGX_ENCLAVE_VIRTUAL_SIZE
    mov qword [rdi + SGX_SECS.baseaddr],     SGX_ENCLAVE_VIRTUAL_BASE
    mov dword [rdi + SGX_SECS.ssaframesize], 1
    mov qword [rdi + SGX_SECS.attributes],   SECS_ATTR_MODE64BIT
    mov qword [rdi + SGX_SECS.xfrm],         0x0000000000000007
    mov word  [rdi + SGX_SECS.isvprodid],    1
    mov word  [rdi + SGX_SECS.isvsvn],       1

    ; PAGEINFO for ECREATE (linaddr, secinfo, secs already zeroed by Step 1)
    mov rbx, SGX_PAGEINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.srcpge],   SGX_SECS_TEMPLATE_ADDRESS

    mov eax, ENCLS_ECREATE
    mov rcx, SGX_EPC_SECS_ADDRESS
    encls

    ; --------------------------------------------------------------------------
    ; STEP 3: Populate TCS Template (0x00028000) & Add All 3 EPC Pages via Helper
    ; --------------------------------------------------------------------------
    mov rdi, SGX_TCS_TEMPLATE_ADDRESS
    mov qword [rdi + SGX_TCS.ossa],          0x3000
    mov dword [rdi + SGX_TCS.nssa],          1
    mov qword [rdi + SGX_TCS.oentry],        0x2000
    mov dword [rdi + SGX_TCS.fslimit],       0xFFFFFFFF
    mov dword [rdi + SGX_TCS.gslimit],       0xFFFFFFFF

    ; 3.1 Add & Measure TCS Page (0x80001000)
    mov r12, SGX_EPC_TCS_ADDRESS
    mov r13, SGX_TCS_TEMPLATE_ADDRESS
    mov r14, SECINFO_PT_TCS
    lea rbp, [rel .ret_page_tcs]
    jmp .add_and_measure_epc_page
.ret_page_tcs:

    ; 3.2 Add & Measure Code Page (0x80002000)
    mov r12, SGX_EPC_CODE_ADDRESS
    lea r13, [rel enclave_secret_payload]
    mov r14, (SECINFO_PT_REG | SECINFO_FLAGS_R | SECINFO_FLAGS_X)
    lea rbp, [rel .ret_page_code]
    jmp .add_and_measure_epc_page
.ret_page_code:

    ; 3.3 Add & Measure Data/SSA Page (0x80003000)
    mov r12, SGX_EPC_DATA_ADDRESS
    mov r13, SGX_DATA_STAGING_PAGE
    mov r14, (SECINFO_PT_REG | SECINFO_FLAGS_R | SECINFO_FLAGS_W)
    lea rbp, [rel .ret_page_data]
    jmp .add_and_measure_epc_page
.ret_page_data:

    ; --------------------------------------------------------------------------
    ; STEP 4: Populate SIGSTRUCT (0x00029000) & Sign with RSA-3072 Private Key D
    ; --------------------------------------------------------------------------
    mov rdi, SGX_SIGSTRUCT_ADDRESS
    mov qword [rdi + 0x000], 0x000000E100000006
    mov qword [rdi + 0x008], 0x0000000000010000
    mov dword [rdi + SGX_SIGSTRUCT.date],   0x20261214
    mov qword [rdi + 0x018], 0x0000006000000101
    mov qword [rdi + 0x020], 0x0000000100000060

    ; Fast AVX2 Copy of 384B RSA-3072 Modulus N -> SIGSTRUCT.modulus (+0x080)
    xor ecx, ecx
.cpy_sig_mod:
    vmovdqu ymm0, [BN_MOD_N + rcx]
    vmovdqu [SGX_SIGSTRUCT_ADDRESS + SGX_SIGSTRUCT.modulus + rcx], ymm0
    add ecx, 32
    cmp ecx, 384
    jb  .cpy_sig_mod
    mov dword [SGX_SIGSTRUCT_ADDRESS + SGX_SIGSTRUCT.exponent], 3

    ; Populate Body2 Fields (+0x384..+0x403)
    mov rdi, SGX_SIGSTRUCT_ADDRESS
    mov dword [rdi + SGX_SIGSTRUCT.miscmask],          0xFFFFFFFF
    mov qword [rdi + SGX_SIGSTRUCT.attributes + 0],    SECS_ATTR_MODE64BIT
    mov qword [rdi + SGX_SIGSTRUCT.attributes + 8],    0x0000000000000007
    mov qword [rdi + SGX_SIGSTRUCT.attributemask + 0], 0xFFFFFFFFFFFFFFFF
    mov qword [rdi + SGX_SIGSTRUCT.attributemask + 8], 0xFFFFFFFFFFFFFFFF
    mov word  [rdi + SGX_SIGSTRUCT.isvprodid],         1
    mov word  [rdi + SGX_SIGSTRUCT.isvsvn],            1

    ; Copy 32B MRENCLAVE Digest -> SIGSTRUCT.enclavehash & EINITTOKEN.mrenclave via YMM0
    vmovdqu ymm0, [SGX_MRENCLAVE_MIRROR]
    vmovdqu [SGX_SIGSTRUCT_ADDRESS + SGX_SIGSTRUCT.enclavehash], ymm0
    vmovdqu [SGX_EINITTOKEN_ADDRESS + SGX_EINITTOKEN.mrenclave], ymm0

    ; AVX2 Pack SIGSTRUCT[0x000..0x07F] (128B) + SIGSTRUCT[0x384..0x403] (128B) -> 256B
    vmovdqu ymm0, [SGX_SIGSTRUCT_ADDRESS + 0x000]
    vmovdqu ymm1, [SGX_SIGSTRUCT_ADDRESS + 0x020]
    vmovdqu ymm2, [SGX_SIGSTRUCT_ADDRESS + 0x040]
    vmovdqu ymm3, [SGX_SIGSTRUCT_ADDRESS + 0x060]
    vmovdqu [SGX_SIG_HASH_INPUT_BUF + 0x00], ymm0
    vmovdqu [SGX_SIG_HASH_INPUT_BUF + 0x20], ymm1
    vmovdqu [SGX_SIG_HASH_INPUT_BUF + 0x40], ymm2
    vmovdqu [SGX_SIG_HASH_INPUT_BUF + 0x60], ymm3

    vmovdqu ymm0, [SGX_SIGSTRUCT_ADDRESS + 0x384]
    vmovdqu ymm1, [SGX_SIGSTRUCT_ADDRESS + 0x3A4]
    vmovdqu ymm2, [SGX_SIGSTRUCT_ADDRESS + 0x3C4]
    vmovdqu ymm3, [SGX_SIGSTRUCT_ADDRESS + 0x3E4]
    vmovdqu [SGX_SIG_HASH_INPUT_BUF + 0x80], ymm0
    vmovdqu [SGX_SIG_HASH_INPUT_BUF + 0xA0], ymm1
    vmovdqu [SGX_SIG_HASH_INPUT_BUF + 0xC0], ymm2
    vmovdqu [SGX_SIG_HASH_INPUT_BUF + 0xE0], ymm3
    vzeroupper

    ; Hash 256-Byte SIGSTRUCT Body -> SGX_SIG_DIGEST_BUF & Sign with RSA-3072
    mov rsi, SGX_SIG_HASH_INPUT_BUF
    mov rcx, 256
    mov rdi, SGX_SIG_DIGEST_BUF
    lea rbp, [rel .ret_hash_sigstruct]
    jmp sha256_compute_flat
.ret_hash_sigstruct:
    lea rbp, [rel .ret_rsa_sign]
    jmp sgx_sign_pkcs1_v15_rsa3072
.ret_rsa_sign:

    ; --------------------------------------------------------------------------
    ; STEP 5: Populate EINITTOKEN (0x0002A000) & Execute ENCLS[EINIT]
    ; --------------------------------------------------------------------------
    mov rdi, SGX_EINITTOKEN_ADDRESS
    mov dword [rdi + SGX_EINITTOKEN.valid],          1
    mov qword [rdi + SGX_EINITTOKEN.attributes + 0], SECS_ATTR_MODE64BIT
    mov qword [rdi + SGX_EINITTOKEN.attributes + 8], 0x0000000000000007

    mov eax, ENCLS_EINIT
    mov rbx, SGX_SIGSTRUCT_ADDRESS
    mov rcx, SGX_EPC_SECS_ADDRESS
    mov rdx, SGX_EINITTOKEN_ADDRESS
    encls
    test eax, eax
    jnz .sgx_einit_failed

    jmp sgx_crypto_init_and_keygen

.sgx_einit_failed:
    cli
    hlt

; ==============================================================================
; UNIFIED HELPER: ENCLS[EADD] + 16x ENCLS[EEXTEND] FOR ANY 4KB EPC PAGE
; Inputs: R12 = Target EPC Address, R13 = Source Staging Page, R14 = SECINFO Flags, RBP = Return
; ==============================================================================
.add_and_measure_epc_page:
    ; 1. Zero 64B SECINFO via AVX2 & Set Page Flags
    vpxor ymm0, ymm0, ymm0
    vmovdqu [SGX_SECINFO_ADDRESS + 0],  ymm0
    vmovdqu [SGX_SECINFO_ADDRESS + 32], ymm0
    mov [SGX_SECINFO_ADDRESS + SGX_SECINFO.flags], r14
    vzeroupper

    ; 2. Populate PAGEINFO & Execute ENCLS[EADD]
    mov rbx, SGX_PAGEINFO_ADDRESS
    mov [rbx + SGX_PAGEINFO.linaddr], r12
    mov [rbx + SGX_PAGEINFO.srcpge],  r13
    mov qword [rbx + SGX_PAGEINFO.secinfo], SGX_SECINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.secs],    SGX_EPC_SECS_ADDRESS

    mov eax, ENCLS_EADD
    mov rcx, r12
    encls

    ; 3. Measure All 16 * 256B Chunks via ENCLS[EEXTEND]
    mov r15d, 16
.eextend_loop:
    mov eax, ENCLS_EEXTEND
    mov rbx, SGX_EPC_SECS_ADDRESS
    mov rcx, r12
    encls
    add r12, 256
    dec r15d
    jnz .eextend_loop
    jmp rbp
