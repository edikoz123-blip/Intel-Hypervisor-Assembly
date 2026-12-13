; ==============================================================================
; [SGX-FINAL] BARE-METAL SGX STRUCTURE POPULATOR & ENCLAVE BUILDER (FLAT ASM)
; Populates SECS, TCS, SECINFO, PAGEINFO, EINITTOKEN at 0x00026000 - 0x00029FFF,
; then executes ENCLS (ECREATE -> EADD -> EEXTEND -> EINIT) into 0x80000000.
; Note: Requires sgx_sigstruct.bin loaded at 0x00028000 (SGX_SIGSTRUCT_ADDRESS).
; ==============================================================================

sgx_build_and_init_enclave:
    ; 1. Zero-Initialize SGX Staging Area (0x26000 - 0x27FFF: PAGEINFO, SECS, TCS)
    ;    (Preserves 0x28000 where pre-generated SIGSTRUCT is loaded!)
    mov rdi, MEM_SGX_STAGING_BASE           ; 0x00026000
    mov ecx, 1024                           ; 1024 QWORDs = 8192 Bytes (0x26000 - 0x27FFF)
    xor eax, eax
    rep stosq

    ; 2. Populate SECS Template at SGX_SECS_TEMPLATE_ADDRESS (0x00026100)
    mov rdi, SGX_SECS_TEMPLATE_ADDRESS
    mov qword [rdi + SGX_SECS.size], 0x00004000             ; 16KB Virtual Size (Power of 2)
    mov qword [rdi + SGX_SECS.baseaddr], MEM_SGX_EPC_BASE   ; 0x80000000 (Aligned to size)
    mov dword [rdi + SGX_SECS.ssaframesize], 1              ; 1 Page (4KB) for State Save Area
    mov dword [rdi + SGX_SECS.miscselect], 0                ; No extended AEX info
    mov qword [rdi + SGX_SECS.attributes], SECS_ATTR_MODE64BIT ; 0x04 (64-Bit Mode, No Debug!)
    mov qword [rdi + SGX_SECS.xfrm], 0x00000007             ; x87 + SSE + AVX state enabled
    mov word  [rdi + SGX_SECS.isvprodid], 1                 ; Custom Product ID = 1
    mov word  [rdi + SGX_SECS.isvsvn], 1                    ; Custom SVN = 1

    ; 3. Execute ENCLS [ECREATE] -> Creates Encrypted SECS at 0x80000000
    mov rbx, SGX_PAGEINFO_ADDRESS           ; 0x00026000 (32B-aligned)
    mov qword [rbx + SGX_PAGEINFO.linaddr], 0
    mov qword [rbx + SGX_PAGEINFO.srcpge], SGX_SECS_TEMPLATE_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.secinfo], 0
    mov qword [rbx + SGX_PAGEINFO.secs], 0

    mov eax, ENCLS_ECREATE                  ; Leaf 0x00
    mov rcx, SGX_EPC_SECS_ADDRESS           ; 0x80000000
    encls

    ; 4. Populate TCS Template (0x00027000) & Add via ENCLS [EADD] -> 0x80001000
    mov rdi, SGX_TCS_TEMPLATE_ADDRESS
    mov qword [rdi + SGX_TCS.state], 0                      ; Must be 0 (Inactive)
    mov qword [rdi + SGX_TCS.flags], 0                      ; Block debug single-stepping
    mov qword [rdi + SGX_TCS.ossa], 0x00003000              ; SSA Page at Base + 0x3000
    mov dword [rdi + SGX_TCS.cssa], 0
    mov dword [rdi + SGX_TCS.nssa], 1
    mov qword [rdi + SGX_TCS.oentry], 0x00002000            ; Entry RIP = Base + 0x2000 (Code Page!)
    mov dword [rdi + SGX_TCS.fslimit], 0xFFFFFFFF
    mov dword [rdi + SGX_TCS.gslimit], 0xFFFFFFFF

    mov rdx, SGX_SECINFO_ADDRESS            ; 0x00026040 (64B-aligned)
    mov qword [rdx + SGX_SECINFO.flags], SECINFO_PT_TCS     ; Page Type = PT_TCS (0x0100)

    mov rbx, SGX_PAGEINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.linaddr], SGX_EPC_TCS_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.srcpge], SGX_TCS_TEMPLATE_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.secinfo], SGX_SECINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.secs], SGX_EPC_SECS_ADDRESS

    mov eax, ENCLS_EADD                     ; Leaf 0x01
    mov rcx, SGX_EPC_TCS_ADDRESS            ; 0x80001000
    encls

    ; 5. Add Enclave Secret Code Page via ENCLS [EADD] -> 0x80002000
    mov rdx, SGX_SECINFO_ADDRESS
    mov qword [rdx + SGX_SECINFO.flags], (SECINFO_PT_REG | SECINFO_FLAGS_R | SECINFO_FLAGS_X)

    mov rbx, SGX_PAGEINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.linaddr], SGX_EPC_CODE_ADDRESS
    lea rax, [rel enclave_secret_payload]   ; 4KB-aligned source code page
    mov qword [rbx + SGX_PAGEINFO.srcpge], rax
    mov qword [rbx + SGX_PAGEINFO.secinfo], SGX_SECINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.secs], SGX_EPC_SECS_ADDRESS

    mov eax, ENCLS_EADD                     ; Leaf 0x01
    mov rcx, SGX_EPC_CODE_ADDRESS           ; 0x80002000
    encls

    ; 6. Add SSA / Vault Data Page via ENCLS [EADD] -> 0x80003000
    mov rdx, SGX_SECINFO_ADDRESS
    mov qword [rdx + SGX_SECINFO.flags], (SECINFO_PT_REG | SECINFO_FLAGS_R | SECINFO_FLAGS_W)

    mov rbx, SGX_PAGEINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.linaddr], SGX_EPC_DATA_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.srcpge], SGX_TCS_TEMPLATE_ADDRESS ; Clean zeroed 4KB page
    mov qword [rbx + SGX_PAGEINFO.secinfo], SGX_SECINFO_ADDRESS
    mov qword [rbx + SGX_PAGEINFO.secs], SGX_EPC_SECS_ADDRESS

    mov eax, ENCLS_EADD                     ; Leaf 0x01
    mov rcx, SGX_EPC_DATA_ADDRESS           ; 0x80003000
    encls

    ; 7. Measure All 3 EPC Pages (TCS + CODE + DATA = 48 chunks of 256B) via EEXTEND
    mov r14, SGX_EPC_TCS_ADDRESS            ; Start at 0x80001000
    mov r15d, 48                            ; 48 * 256B = 12,288 Bytes (3 full 4KB pages)
.sgx_extend_loop:
    mov eax, ENCLS_EEXTEND                  ; Leaf 0x0B
    mov rbx, SGX_EPC_SECS_ADDRESS           ; 0x80000000
    mov rcx, r14
    encls
    add r14, 256
    dec r15d
    jnz .sgx_extend_loop

    ; 8. Prepare Minimal EINITTOKEN (0x00029000) & Activate via ENCLS [EINIT]
    mov rdi, SGX_EINITTOKEN_ADDRESS         ; 0x00029000 (512B-aligned)
    mov ecx, 38                             ; 38 QWORDs = 304 Bytes
    xor eax, eax
    rep stosq
    mov dword [SGX_EINITTOKEN_ADDRESS], 1   ; .valid = 1 (Bypassed when PubKey == 0x8C-0x8F)

    mov eax, ENCLS_EINIT                    ; Leaf 0x02
    mov rbx, SGX_SIGSTRUCT_ADDRESS          ; 0x00028000 (1808B RSA-3072 Signed SIGSTRUCT)
    mov rcx, SGX_EPC_SECS_ADDRESS           ; 0x80000000
    mov rdx, SGX_EINITTOKEN_ADDRESS         ; 0x00029000
    encls                                   ; EAX == 0 -> Enclave Cryptographically Verified!
    test eax, eax
    jnz .sgx_init_error

    ; ---> SGX ENCLAVE IS NOW 100% BUILT, SIGNED & LOCKED IN SILICON! <---
    jmp .sgx_build_complete

.sgx_init_error:
    ; EAX holds exact Intel SGX error code (e.g. 2 = Invalid SIGSTRUCT, 16 = Invalid Measurement)
    cli
    hlt

.sgx_build_complete: