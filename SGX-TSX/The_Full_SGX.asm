[bits 64]
; ==============================================================================
; [SGX-MODULE-01] INTEL SGX SILICON ACTIVATION & LAUNCH CONTROL LOCKDOWN
; File:         sgx_activation.asm
; Architecture: x86_64 Bare-Metal / Type-1 Hypervisor (Ring 0 / Ring -1)
; Execution:    Flat, Zero-Stack, Self-Contained
;
; Purpose:
;   1. Queries CPUID Leaf 7.0 to verify silicon support for Intel SGX (EBX[2])
;      and SGX Flexible Launch Control (EBX[30]).
;   2. Atomically enables and locks VMX + SGX + SGX_LC in IA32_FEATURE_CONTROL
;      (MSR 0x3A) in a single non-reversible hardware commit.
;   3. Re-reads MSR 0x3A to confirm the silicon latched the requested bits.
;   4. Programs the 256-bit SHA-256 hash of your RSA-3072 Launch Public Key (N)
;      into IA32_SGXLEPUBKEYHASH0..3 (MSRs 0x8C..0x8F).
; ==============================================================================

; --- Architectural MSR Addresses ---
MSR_IA32_FEATURE_CONTROL        EQU 0x0000003A  ; [R/W-L] Global VMX & SGX Silicon Feature Control
MSR_IA32_SGXLEPUBKEYHASH0       EQU 0x0000008C  ; [R/W]   SGX Launch Enclave PubKey SHA-256 [63:0]
MSR_IA32_SGXLEPUBKEYHASH1       EQU 0x0000008D  ; [R/W]   SGX Launch Enclave PubKey SHA-256 [127:64]
MSR_IA32_SGXLEPUBKEYHASH2       EQU 0x0000008E  ; [R/W]   SGX Launch Enclave PubKey SHA-256 [191:128]
MSR_IA32_SGXLEPUBKEYHASH3       EQU 0x0000008F  ; [R/W]   SGX Launch Enclave PubKey SHA-256 [255:192]
MSR_IA32_SGX_SVN_STATUS         EQU 0x00000500  ; [R/O]   SGX TCB Microcode Security Version Number

; --- IA32_FEATURE_CONTROL (0x3A) Bitmasks ---
FEAT_CTRL_LOCK_BIT              EQU (1 << 0)    ; Bit 0:  Locks MSR 0x3A until next CPU cold reset
FEAT_CTRL_VMX_OUTSIDE_SMX       EQU (1 << 2)    ; Bit 2:  Enables VMXON outside SMX operation
FEAT_CTRL_BASE_VMX_LOCK         EQU 0x00000005  ; Base:   Bit 0 (Lock) | Bit 2 (VMX Outside SMX)
FEAT_CTRL_SGX_LC_ENABLE         EQU (1 << 17)   ; Bit 17: Unlocks writable IA32_SGXLEPUBKEYHASH0..3
FEAT_CTRL_SGX_ENABLE            EQU (1 << 18)   ; Bit 18: Global SGX Enable (Unlocks ENCLS / ENCLU)

; --- Staging Buffer for 32-Byte SHA-256(N) Launch Key Hash ---
; Placed cleanly inside your SGX staging guard space (0x00026080, 64B-aligned)
SGX_PUBKEY_HASH_BUFFER          EQU (MEM_SGX_STAGING_BASE + 0x0080) ; 0x00026080 (32 Bytes)

; ==============================================================================
; ENTRY POINT: sgx_activate_silicon
; Input:  [SGX_PUBKEY_HASH_BUFFER] = 32-byte SHA-256 digest of RSA-3072 Modulus N
;         (Populated immediately beforehand by sgx_crypto_init_and_keygen)
; Next:   Jumps cleanly to sgx_build_and_init_enclave (ECREATE -> EADD -> EINIT)
; ==============================================================================
sgx_activate_silicon:

    ; --------------------------------------------------------------------------
    ; Step 1: Query CPUID Leaf 7, Sub-leaf 0 (Structured Extended Feature Flags)
    ; --------------------------------------------------------------------------
    mov eax, 7                              ; CPUID Leaf 7: Extended Features
    xor ecx, ecx                            ; Sub-leaf 0
    cpuid                                   ; Output flags returned in EBX, ECX, EDX

    mov r14d, FEAT_CTRL_BASE_VMX_LOCK       ; Mandatory base: Bit 0 (Lock) | Bit 2 (VMX)

    bt  ebx, 2                              ; Check EBX[2]: Does silicon support Intel SGX?
    jnc .commit_feature_control             ; Skip SGX bits if unsupported to prevent #GP(0)
    or  r14d, FEAT_CTRL_SGX_ENABLE          ; Stage Bit 18 (Global SGX Enable)

    bt  ebx, 30                             ; Check EBX[30]: Is SGX Launch Control supported?
    jnc .commit_feature_control             ; Skip Bit 17 if locked to Intels root key
    or  r14d, FEAT_CTRL_SGX_LC_ENABLE       ; Stage Bit 17 (Unlock writable MSRs 0x8C..0x8F)

    ; --------------------------------------------------------------------------
    ; Step 2: Read IA32_FEATURE_CONTROL (0x3A) & Commit Atomic Silicon Lock
    ; --------------------------------------------------------------------------
.commit_feature_control:
    mov ecx, MSR_IA32_FEATURE_CONTROL       ; Select MSR 0x3A
    rdmsr                                   ; EAX = Low 32 bits, EDX = High 32 bits

    bt  eax, 0                              ; Check Bit 0: Did BIOS already lock MSR 0x3A?
    jc  .verify_latched_features            ; If locked (CF=1), WRMSR 0x3A would cause #GP(0)!

    or  eax, r14d                           ; Merge VMX + SGX + SGX_LC + Lock bits into EAX
    wrmsr                                   ; Atomically enable & lock features until cold reset

    ; Re-read MSR 0x3A to verify silicon latched all requested bits
    mov ecx, MSR_IA32_FEATURE_CONTROL
    rdmsr

    ; --------------------------------------------------------------------------
    ; Step 3: Verify Mandatory VMX & SGX Hardware Activation States
    ; --------------------------------------------------------------------------
.verify_latched_features:
    bt  eax, 2                              ; Confirm Bit 2 (VMX Outside SMX) is active
    jnc .sgx_fatal_vmx_disabled             ; Abort if BIOS permanently disabled VMX

    bt  eax, 18                             ; Confirm Bit 18 (SGX Global Enable) is active
    jnc .sgx_activation_complete            ; If SGX is disabled by BIOS, skip key MSRs safely

    ; --------------------------------------------------------------------------
    ; Step 4: Program 256-Bit SHA-256 Launch Public Key Hash into MSRs 0x8C..0x8F
    ;         HARDWARE INVARIANT: Bit 17 (SGX_LC_ENABLE) MUST be 1, or WRMSR
    ;         to 0x8C..0x8F will immediately raise a #GP(0) fault!
    ; --------------------------------------------------------------------------
    bt  eax, 17                             ; Verify Bit 17 (SGX_LC_ENABLE) is latched ON
    jnc .sgx_activation_complete            ; Skip if Launch Control is locked to Intels key

    mov rsi, SGX_PUBKEY_HASH_BUFFER         ; Point RSI to 32-byte SHA-256(N) digest

    ; Write Bits [63:0] -> IA32_SGXLEPUBKEYHASH0 (0x8C)
    mov ecx, MSR_IA32_SGXLEPUBKEYHASH0
    mov eax, [rsi + 0]                      ; Low DWORD  [31:0]
    mov edx, [rsi + 4]                      ; High DWORD [63:32]
    wrmsr

    ; Write Bits [127:64] -> IA32_SGXLEPUBKEYHASH1 (0x8D)
    mov ecx, MSR_IA32_SGXLEPUBKEYHASH1
    mov eax, [rsi + 8]                      ; Low DWORD  [95:64]
    mov edx, [rsi + 12]                     ; High DWORD [127:96]
    wrmsr

    ; Write Bits [191:128] -> IA32_SGXLEPUBKEYHASH2 (0x8E)
    mov ecx, MSR_IA32_SGXLEPUBKEYHASH2
    mov eax, [rsi + 16]                     ; Low DWORD  [159:128]
    mov edx, [rsi + 20]                     ; High DWORD [191:160]
    wrmsr

    ; Write Bits [255:192] -> IA32_SGXLEPUBKEYHASH3 (0x8F)
    mov ecx, MSR_IA32_SGXLEPUBKEYHASH3
    mov eax, [rsi + 24]                     ; Low DWORD  [223:192]
    mov edx, [rsi + 28]                     ; High DWORD [255:224]
    wrmsr

.sgx_activation_complete:
    ; Silicon VMX + SGX + Launch Control is now verified, locked, and armed.
    jmp sgx_build_and_init_enclave          ; Proceed directly to ECREATE -> EADD -> EINIT

.sgx_fatal_vmx_disabled:
    cli
    hlt

; ==============================================================================
; HARDWARE-ENFORCED BINARY STRUCTURES (EXACT INTEL ARCHITECTURAL OFFSETS)
; ==============================================================================

; 1. PAGEINFO (32 Bytes, MUST be 32-Byte Aligned -> Input RBX for ECREATE/EADD)
STRUC SGX_PAGEINFO
    .linaddr        resq 1      ; +0x00: Target Linear Address inside Enclave (0 for ECREATE)
    .srcpge         resq 1      ; +0x08: Source Page Address in Host RAM (Strictly 4KB aligned)
    .secinfo        resq 1      ; +0x10: Pointer to 64B-aligned SECINFO (or 0 for ECREATE)
    .secs           resq 1      ; +0x18: Pointer to Encrypted SECS in EPC (0 for ECREATE)
ENDSTRUC                        ; Total Exact Size = 0x20 (32 Bytes)

; 2. SECINFO (64 Bytes, MUST be 64-Byte Aligned -> Page Permissions & Type)
STRUC SGX_SECINFO
    .flags          resq 1      ; +0x00: Bits[2:0]=RWX, Bits[15:8]=PageType (PT_SECS / PT_TCS / PT_REG)
    .reserved       resb 56     ; +0x08: MUST BE ZERO (Any non-zero bit causes immediate #GP!)
ENDSTRUC                        ; Total Exact Size = 0x40 (64 Bytes)

; 3. SECS - SGX Enclave Control Structure (4096 Bytes, MUST be 4KB Aligned)
STRUC SGX_SECS
    .size           resq 1      ; +0x000: Enclave Virtual Size (Power of 2, e.g., 0x4000 = 16KB)
    .baseaddr       resq 1      ; +0x008: Enclave Virtual Base Address (Must be aligned to .size)
    .ssaframesize   resd 1      ; +0x010: State Save Area Frame Size in 4KB Pages (e.g., 1)
    .miscselect     resd 1      ; +0x014: Extended Info Saved on AEX (0 for minimal)
    .reserved1      resb 24     ; +0x018: MUST BE ZERO
    .attributes     resq 1      ; +0x030: SECS_ATTR_MODE64BIT (0x04) | No Debug (Bit 1 = 0)
    .xfrm           resq 1      ; +0x038: XCR0 Feature Mask (e.g., 0x07 for x87 + SSE + AVX)
    .mrenclave      resb 32     ; +0x040: Hardware SHA-256 Measurement (Populated by ECREATE/EADD/EEXTEND)
    .reserved2      resb 32     ; +0x060: MUST BE ZERO
    .mrsigner       resb 32     ; +0x080: SHA-256 of Signing RSA-3072 PubKey (Populated by EINIT)
    .reserved3      resb 96     ; +0x0A0: MUST BE ZERO
    .isvprodid      resw 1      ; +0x100: Product ID (Custom, e.g., 1)
    .isvsvn         resw 1      ; +0x102: Security Version Number (Custom, e.g., 1)
    .reserved4      resb 3836   ; +0x104: [FIXED] MUST BE ZERO — Pads SECS to exact 4096 bytes (0x1000)
ENDSTRUC                        ; Total Exact Size = 0x1000 (4096 Bytes)

; 4. TCS - Thread Control Structure (4096 Bytes, MUST be 4KB Aligned)
STRUC SGX_TCS
    .state          resq 1      ; +0x000: MUST BE 0 (Hardware sets to 1 when thread active)
    .flags          resq 1      ; +0x008: Bit 0 = DBGOPTIN (Keep 0 to block single-stepping!)
    .ossa           resq 1      ; +0x010: Offset from SECS.baseaddr to State Save Area (SSA)
    .cssa           resd 1      ; +0x018: Current SSA Frame Index (0) 
    .nssa           resd 1      ; +0x01C: Total SSA Frames Available (1)
    .oentry         resq 1      ; +0x020: Offset from SECS.baseaddr to Enclave Entry RIP
    .reserved1      resq 1      ; +0x028: MUST BE ZERO
    .ofsbase        resq 1      ; +0x030: Offset from SECS.baseaddr for Enclave FS Base
    .ogsbase        resq 1      ; +0x038: Offset from SECS.baseaddr for Enclave GS Base
    .fslimit        resd 1      ; +0x040: FS Limit (0xFFFFFFFF)
    .gslimit        resd 1      ; +0x044: GS Limit (0xFFFFFFFF)
    .reserved2      resb 4024   ; +0x048: MUST BE ZERO — Pads TCS to exact 4096 bytes (0x1000)
ENDSTRUC                        ; Total Exact Size = 0x1000 (4096 Bytes)

; 5. SIGSTRUCT - Enclave Cryptographic Signature (1808 Bytes, 4KB Aligned)
STRUC SGX_SIGSTRUCT
    .header         resb 16     ; +0x000: Fixed Magic: 06 00 00 00 E1 00 00 00 00 00 01 00 00 00 00 00
    .vendor         resd 1      ; +0x010: 0x00000000 (Non-Intel Custom Vendor)
    .date           resd 1      ; +0x014: Build Date BCD (e.g., 0x20261214)
    .header2        resb 16     ; +0x018: Fixed Magic: 01 01 00 00 60 00 00 00 60 00 00 00 01 00 00 00
    .swdefined      resd 1      ; +0x028: Custom User Data (0)
    .reserved1      resb 84     ; +0x02C: MUST BE ZERO
    .modulus        resb 384    ; +0x080: 3072-bit RSA Public Key Modulus (Little-Endian)
    .exponent       resd 1      ; +0x200: RSA Public Exponent (Must be 3)
    .signature      resb 384    ; +0x204: 3072-bit RSA PKCS#1 v1.5 Signature over Body+Body2
    .miscselect     resd 1      ; +0x384: Must match SECS.miscselect
    .miscmask       resd 1      ; +0x388: Mask for miscselect (0xFFFFFFFF)
    .reserved2      resb 20     ; +0x38C: MUST BE ZERO
    .attributes     resq 2      ; +0x3A0: 128-bit Attributes (Must match SECS.attributes & xfrm)
    .attributemask  resq 2      ; +0x3B0: 128-bit Mask (0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF)
    .enclavehash    resb 32     ; +0x3C0: Expected SHA-256 MRENCLAVE Digest
    .reserved3      resb 32     ; +0x3E0: MUST BE ZERO
    .isvprodid      resw 1      ; +0x400: Must match SECS.isvprodid
    .isvsvn         resw 1      ; +0x402: Must match SECS.isvsvn
    .reserved4      resb 12     ; +0x404: MUST BE ZERO
    .q1             resb 384    ; +0x410: RSA Montgomery Precomputation Q1 = floor(S^2 / N)
    .q2             resb 384    ; +0x590: RSA Montgomery Precomputation Q2 = floor((S^3 - Q1*S*N)/N)
ENDSTRUC                        ; Total Exact Size = 0x710 (1808 Bytes)

; 6. EINITTOKEN - Launch Authorization Token (304 Bytes, MUST be 512-Byte Aligned)
STRUC SGX_EINITTOKEN
    .valid          resd 1      ; +0x000: 0x00000001 (Valid Token)
    .reserved1      resb 44     ; +0x004: MUST BE ZERO
    .attributes     resq 2      ; +0x030: Must match SECS.attributes & xfrm
    .mrenclave      resb 32     ; +0x040: Must match SECS.mrenclave
    .reserved2      resb 32     ; +0x060: MUST BE ZERO
    .mrsigner       resb 32     ; +0x080: Must match SHA-256(SIGSTRUCT.modulus)
    .reserved3      resb 32     ; +0x0A0: MUST BE ZERO
    .cpusvnle       resb 16     ; +0x0C0: Launch Enclave CPU SVN
    .isvprodidle    resw 1      ; +0x0D0: Launch Enclave Product ID
    .isvsvnle       resw 1      ; +0x0D2: Launch Enclave SVN
    .reserved4      resb 24     ; +0x0D4: MUST BE ZERO
    .maskedmisc     resd 1      ; +0x0EC: Masked miscselect
    .maskedattr     resq 2      ; +0x0F0: Masked attributes
    .keyid          resb 32     ; +0x100: Random Key Derivation Nonce
    .mac            resb 16     ; +0x110: AES-128-CMAC signed with EINITTOKEN_KEY
ENDSTRUC                        ; Total Exact Size = 0x130 (304 Bytes)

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

; ==============================================================================
; [SGX-MODULE-05] RING 0 -> RING 3 TRAMPOLINE & ENCLU [EENTER / EEXIT] EXECUTION
; File:         05_sgx_enter_ring3.asm
; Architecture: x86_64 Bare-Metal / Type-1 Hypervisor (Ring 0 <-> Ring 3)
;
; Execution Flow:
;   1. Arms TSS.RSP0 (0x00030000) so Ring 3 -> Ring 0 INT 0x80 transitions cleanly.
;   2. Drops privilege from Ring 0 (CPL=0) to Ring 3 (CPL=3) via IRETQ.
;   3. Executes ENCLU[EENTER] (EAX=2) targeting TCS at 0x80001000.
;   4. Runs secret payload inside hardware-encrypted EPC (0x80002000).
;   5. Exits enclave cleanly via ENCLU[EEXIT] (EAX=4) to .enclave_clean_exit.
;   6. Triggers INT 0x80 (IDT Gate 0x80, DPL=3) to return control back to Ring 0.
;
; Hardware Prerequisites (Must be configured in GDT/IDT/Page Tables before entry):
;   * GDT Selectors: 0x1B (Ring 3 Data, DPL=3) & 0x23 (Ring 3 64-Bit Code, DPL=3).
;   * Page Tables: U/S Bit (Bit 2 = 1) set on .ring3_enclave_launcher, 0x2E000
;     (Ring 3 Stack), and 0x80000000..0x80003FFF (EPC Virtual Range).
;   * IDT Gate 0x80: Interrupt Gate pointing to `sgx_ring0_return_gate` with DPL=3.
; ==============================================================================

; --- Privilege Transition Constants & Stack Boundaries ---
GDT_RING3_DATA_SEL              EQU (0x18 | 3)  ; 0x1B: Ring 3 Data Segment Selector (RPL=3)
GDT_RING3_CODE64_SEL            EQU (0x20 | 3)  ; 0x23: Ring 3 64-Bit Code Segment Selector (RPL=3)
RING3_TEMP_STACK_TOP            EQU 0x0002F000  ; Top of 4KB Ring 3 Stack Page (0x2E000 - 0x2EFFF)
RING0_RETURN_STACK_TOP          EQU 0x00030000  ; Top of 4KB Ring 0 TSS.RSP0 Page (0x2F000 - 0x2FFFF)

; --- ENCLU Leaf Constants (Ring 3 Unprivileged Enclave Instructions) ---
ENCLU_EENTER                    EQU 0x00000002  ; Enter Hardware-Encrypted Enclave
ENCLU_ERESUME                   EQU 0x00000003  ; Resume Enclave after Asynchronous Exit (AEX)
ENCLU_EEXIT                     EQU 0x00000004  ; Exit Enclave Cleanly to Target RIP

; ==============================================================================
; STEP 1: RING 0 -> RING 3 PRIVILEGE DROP TRAMPOLINE
; ==============================================================================
sgx_enter_enclave_trampoline:
    ; 1.1 Arm TSS.RSP0 (Offset +0x04 in 64-bit TSS) for Ring 3 -> Ring 0 INT 0x80
    mov qword [TSS_BASE_ADDRESS + 4], RING0_RETURN_STACK_TOP

    ; 1.2 Build 5-QWORD Hardware IRETQ Frame at RING0_RETURN_STACK_TOP - 40
    mov rsp, (RING0_RETURN_STACK_TOP - 40)
    lea rax, [rel .ring3_enclave_launcher]
    mov [rsp + 0], rax                      ; Target RIP (Ring 3 Launcher)
    mov qword [rsp + 8], GDT_RING3_CODE64_SEL ; Target CS (0x23)
    mov qword [rsp + 16], 0x0000000000000002  ; RFLAGS (Reserved Bit 1 = 1, IF = 0)
    mov qword [rsp + 24], RING3_TEMP_STACK_TOP; Target RSP (16-Byte Aligned Ring 3 Stack)
    mov qword [rsp + 32], GDT_RING3_DATA_SEL  ; Target SS (0x1B)

    ; 1.3 Transition CPU from CPL=0 to CPL=3
    iretq

; ==============================================================================
; STEP 2: RING 3 LAUNCHER, EENTER & ASYNCHRONOUS EXIT (AEP) HANDLER (CPL = 3)
; ==============================================================================
ALIGN 16
.ring3_enclave_launcher:
    endbr64                                 ; Mandatory CET/IBT landing pad for IRETQ
    mov eax, ENCLU_EENTER                   ; Leaf 0x02 = EENTER
    mov rbx, SGX_EPC_TCS_ADDRESS            ; RBX = Virtual Address of TCS (0x80001000)
    lea rcx, [rel .sgx_aep_handler]         ; RCX = Asynchronous Exit Pointer (AEP)
    lea rdx, [rel .enclave_clean_exit]      ; RDX = Clean Return RIP for EEXIT (Preserved across EENTER)
    enclu                                   ; Enter Silicon-Encrypted SGX Enclave!

; Enclave jumps directly here upon executing ENCLU[EEXIT]
ALIGN 16
.enclave_clean_exit:
    endbr64                                 ; Mandatory CET/IBT landing pad for EEXIT
    int 0x80                                ; Invoke Ring 0 Return Gate (IDT[0x80], DPL=3)

; Asynchronous Exit Pointer (CPU jumps here if an interrupt/exception forces AEX)
ALIGN 16
.sgx_aep_handler:
    endbr64                                 ; Mandatory CET/IBT landing pad for AEX
    mov eax, ENCLU_ERESUME                  ; Leaf 0x03 = ERESUME
    mov rbx, SGX_EPC_TCS_ADDRESS            ; Virtual Address of TCS (0x80001000)
    lea rcx, [rel .sgx_aep_handler]         ; Keep AEP pointed here
    enclu                                   ; Re-enter encrypted enclave execution

; ==============================================================================
; STEP 3: RING 0 RETURN GATE HANDLER (IDT VECTOR 0x80, DPL = 3)
;         Restores flat Ring 0 execution after enclave finishes its work.
; ==============================================================================
ALIGN 16
sgx_ring0_return_gate:
    endbr64                                 ; Mandatory CET/IBT landing pad for IDT vector
    ; CPU automatically switched RSP to TSS.RSP0 (0x00030000) and pushed 40-byte frame.
    ; Discard the Ring 3 interrupt frame cleanly and continue flat Ring 0 hypervisor flow!
    mov rsp, RING0_RETURN_STACK_TOP
    jmp sgx_post_enclave_continue           ; Continue to next hypervisor stage (e.g. VMCS / VMLAUNCH)

; ==============================================================================
; STEP 4: INSIDE-ENCLAVE SECRET CODE PAYLOAD (4KB Page -> EPC 0x80002000)
;         Executes 100% encrypted inside CPU Silicon MEE Cache!
; ==============================================================================
ALIGN 4096
enclave_secret_payload:
    endbr64                                 ; Mandatory CET/IBT landing pad for TCS.oentry!

    ; Register state upon EENTER:
    ;   RBX = AEP (.sgx_aep_handler)  <-- Never use for EEXIT!
    ;   RCX = CSSA (Current SSA Frame Index = 0)
    ;   RDX = Caller Clean Exit RIP (.enclave_clean_exit)
    mov r10, rdx                            ; Save clean exit target RIP in R10

    ; Set private stack pointer inside encrypted EPC Data Page (0x80003000 - 0x80003FFF)
    mov rsp, (SGX_EPC_DATA_ADDRESS + 0x0800)

    ; --------------------------------------------------------------------------
    ; [SECURE VAULT EXECUTION ZONE — ZERO PLAINTEXT RAM EXPOSURE]
    ; Example: Write verified secret signature/magic into encrypted EPC Data Vault
    ; --------------------------------------------------------------------------
    mov rax, 0x5347585F5641554C             ; "SGX_VAUL"
    mov [SGX_EPC_DATA_ADDRESS + 0x000], rax
    mov rax, 0x545F414354495645             ; "T_ACTIVE"
    mov [SGX_EPC_DATA_ADDRESS + 0x008], rax

    ; Scrub temporary registers before exiting enclave
    xor eax, eax
    xor rsp, rsp

    ; --------------------------------------------------------------------------
    ; Cleanly Exit Enclave & Jump to .enclave_clean_exit (in R10)
    ; --------------------------------------------------------------------------
    mov rbx, r10                            ; Target RIP outside enclave for EEXIT
    mov eax, ENCLU_EEXIT                    ; Leaf 0x04 = EEXIT
    enclu                                   ; Exit enclave & flush enclave CPU state!

times 4096 - ($ - enclave_secret_payload) db 0x90
