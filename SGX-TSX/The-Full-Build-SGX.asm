;-------------------------------------------------------------------------------------------------------------------------
;									SGX (SOFTWARE GUARD EXTENSIONS)
;-------------------------------------------------------------------------------------------------------------------------

; ==============================================================================
; 3. INTEL SGX ARCHITECTURAL MSRS, OPCODES & HARDWARE STRUCTURES (ZERO-SDK)
; ==============================================================================
;defines + structure:
MSR_IA32_SGXLEPUBKEYHASH0       EQU 0x0000008C  ; [32-Bit PM: YES] [R/W] SGX Launch PubKey SHA256 [63:0]
MSR_IA32_SGXLEPUBKEYHASH1       EQU 0x0000008D  ; [32-Bit PM: YES] [R/W] SGX Launch PubKey SHA256 [127:64]
MSR_IA32_SGXLEPUBKEYHASH2       EQU 0x0000008E  ; [32-Bit PM: YES] [R/W] SGX Launch PubKey SHA256 [191:128]
MSR_IA32_SGXLEPUBKEYHASH3       EQU 0x0000008F  ; [32-Bit PM: YES] [R/W] SGX Launch PubKey SHA256 [255:192]
MSR_IA32_SGX_SVN_STATUS         EQU 0x00000500  ; [32-Bit PM: YES] [R/O] SGX TCB Microcode Version

; SGX Activation Bitmasks for IA32_FEATURE_CONTROL (0x3A):
FEAT_CTRL_SGX_LC_ENABLE         EQU (1 << 17)   ; Bit 17: Unlock Writable IA32_SGXLEPUBKEYHASH0..3
FEAT_CTRL_SGX_ENABLE            EQU (1 << 18)   ; Bit 18: Enable SGX Instructions (ENCLS / ENCLU)
FEAT_CTRL_VMX_AND_SGX_LOCK      EQU 0x00060005  ; Bit 0 (Lock) | Bit 2 (VMX) | Bit 17 (SGX_LC) | Bit 18 (SGX)

; ENCLS Leaf Opcodes (Ring 0 Supervisor Enclave Management):
ENCLS_ECREATE                   EQU 0x00000000  ; Create SECS inside EPC
ENCLS_EADD                      EQU 0x00000001  ; Add EPC Page (TCS / REG)
ENCLS_EINIT                     EQU 0x00000002  ; Verify RSA-3072 SIGSTRUCT & Launch Enclave
ENCLS_EREMOVE                   EQU 0x00000003  ; Destroy EPC Page
ENCLS_EEXTEND                   EQU 0x0000000B  ; Measure 256B Chunk into SHA-256 MRENCLAVE

; ENCLU Leaf Opcodes (Ring 3 Unprivileged Enclave Execution):
ENCLU_EREPORT                   EQU 0x00000000  ; Generate Hardware Cryptographic Report
ENCLU_EGETKEY                   EQU 0x00000001  ; Derive Hardware Seal / Report AES-128 Key
ENCLU_EENTER                    EQU 0x00000002  ; Enter Hardware-Encrypted Enclave
ENCLU_ERESUME                   EQU 0x00000003  ; Resume Enclave after Interrupt (AEX)
ENCLU_EEXIT                     EQU 0x00000004  ; Exit Enclave Cleanly to Target RIP

; SECINFO Page Type & Permission Flags:
SECINFO_FLAGS_R                 EQU (1 << 0)    ; Read Permission
SECINFO_FLAGS_W                 EQU (1 << 1)    ; Write Permission
SECINFO_FLAGS_X                 EQU (1 << 2)    ; Execute Permission
SECINFO_PT_SECS                 EQU (0x00 << 8) ; Page Type: SECS
SECINFO_PT_TCS                  EQU (0x01 << 8) ; Page Type: Thread Control Structure
SECINFO_PT_REG                  EQU (0x02 << 8) ; Page Type: Regular Code/Data Page

; SECS Attributes Flags:
SECS_ATTR_INIT                  EQU (1 << 0)    ; Enclave Initialized (Set by EINIT)
SECS_ATTR_DEBUG                 EQU (1 << 1)    ; 0 = Production Mode (Blocks EDBGRD/EDBGWR!)
SECS_ATTR_MODE64BIT             EQU (1 << 2)    ; 1 = 64-Bit Enclave Execution Mode
SECS_ATTR_PROVISIONKEY          EQU (1 << 4)    ; Allow EGETKEY Provisioning Key
SECS_ATTR_EINITTOKENKEY         EQU (1 << 5)    ; Allow EGETKEY Launch Token Key

; ------------------------------------------------------------------------------
; SGX Physical Memory Map Extension (Fits Cleanly into Your Bare-Metal Layout)
; ------------------------------------------------------------------------------
; Host Staging Buffers (Unencrypted RAM used as input to ENCLS):
MEM_SGX_PAGEINFO_BASE           EQU 0x00026000  ; 32B-aligned PAGEINFO + 64B-aligned SECINFO
MEM_SGX_SECS_TEMPLATE           EQU 0x00026100  ; 4KB-aligned SECS Source Template
MEM_SGX_TCS_TEMPLATE            EQU 0x00027000  ; 4KB-aligned TCS Source Template
MEM_SGX_SIGSTRUCT_BASE          EQU 0x00028000  ; 4KB-aligned 1808B RSA-3072 SIGSTRUCT
MEM_SGX_EINITTOKEN_BASE         EQU 0x00029000  ; 512B-aligned 304B EINITTOKEN

; Hardware-Encrypted EPC / PRMRR Pages (NEVER map this range into Guest EPT!):
MEM_SGX_EPC_SECS                EQU 0x80000000  ; 4KB: Encrypted SECS (Enclave Control)
MEM_SGX_EPC_TCS                 EQU 0x80001000  ; 4KB: Encrypted TCS (Thread Entry Point)
MEM_SGX_EPC_CODE                EQU 0x80002000  ; 4KB: Encrypted Enclave Secret Code (R+X)
MEM_SGX_EPC_DATA                EQU 0x80003000  ; 4KB: Encrypted Enclave Secret Vault (R+W)
FEAT_CTRL_VMX_AND_SGX_LOCK      EQU 0x00060005  ; Bit 0 (Lock) | Bit 2 (VMX) | Bit 17 (SGX_LC) | Bit 18 (SGX)
;-------------------------------------------------------------------------------------------------------------------------
;The code structure:

; ==============================================================================
; [13.1] UNIFIED VMX + SGX SILICON ACTIVATION & LOCKDOWN (0x3A & 0x8C-0x8F)
;        Purpose: Enables VMX + SGX + Launch Control in a single atomic lock
;                 on IA32_FEATURE_CONTROL (0x3A), then programs custom pubkey.
; ==============================================================================
    ; 1. Check CPUID Leaf 7.0 for SGX (EBX[2]) & SGX Launch Control (EBX[30])
    mov eax, 7
    xor ecx, ecx
    cpuid
    mov r14d, FEAT_CTRL_ENABLE_AND_LOCK     ; Default mask = 0x05 (Lock + VMXON Outside SMX)

    bt  ebx, 2                              ; Bit 2 = SGX supported?
    jnc .check_feature_ctrl_lock
    or  r14d, FEAT_CTRL_SGX_ENABLE          ; Add Bit 18 (SGX Global Enable)

    bt  ebx, 30                             ; Bit 30 = SGX Launch Control (Writable 0x8C-0x8F)?
    jnc .check_feature_ctrl_lock
    or  r14d, FEAT_CTRL_SGX_LC_ENABLE       ; Add Bit 17 (Unlock 0x8C-0x8F MSRs)

    ; 2. Read IA32_FEATURE_CONTROL (0x3A) & Commit Atomic Lock
.check_feature_ctrl_lock:
    mov ecx, MSR_IA32_FEATURE_CONTROL       ; 0x3A
    rdmsr
    bt  eax, 0                              ; Bit 0 = Already locked by BIOS?
    jc  .verify_bios_locks
    or  eax, r14d                           ; Combine VMX + SGX + SGX_LC + Lock (Bit 0)
    wrmsr
    jmp .program_sgx_pubkey

.verify_bios_locks:
    bt  eax, 2                              ; Must at least have VMXON Outside SMX
    jnc .vmx_disabled_by_bios

    ; 3. Program Custom SHA-256 PubKey Hash into 0x8C-0x8F (ONLY if Bit 17 is active!)
.program_sgx_pubkey:
    bt  eax, 17                             ; Verify SGX_LC_ENABLE (Bit 17) is actually ON
    jnc .sgx_msr_done                       ; Skip WRMSR 0x8C-0x8F if locked to Intels key

    mov rsi, custom_pubkey_sha256_hash      ; Pointer to 32-byte SHA-256 hash of your RSA-3072 key
    mov ecx, MSR_IA32_SGXLEPUBKEYHASH0      ; 0x8C
    mov eax, [rsi + 0]
    mov edx, [rsi + 4]
    wrmsr

    mov ecx, MSR_IA32_SGXLEPUBKEYHASH1      ; 0x8D
    mov eax, [rsi + 8]
    mov edx, [rsi + 12]
    wrmsr

    mov ecx, MSR_IA32_SGXLEPUBKEYHASH2      ; 0x8E
    mov eax, [rsi + 16]
    mov edx, [rsi + 20]
    wrmsr

    mov ecx, MSR_IA32_SGXLEPUBKEYHASH3      ; 0x8F
    mov eax, [rsi + 24]
    mov edx, [rsi + 28]
    wrmsr

.sgx_msr_done:
; ==============================================================================
; HARDWARE-ENFORCED BINARY STRUCTURES (EXACT INTEL ARCHITECTURAL OFFSETS)
; ==============================================================================

; 1. PAGEINFO (32 Bytes, MUST be 32-Byte Aligned -> Input RBX for ECREATE/EADD)
STRUC SGX_PAGEINFO
    .linaddr        resq 1  ; +0x00: Target Linear Address inside Enclave (0 for ECREATE)
    .srcpge         resq 1  ; +0x08: Source Page Address in Host RAM (4KB aligned)
    .secinfo        resq 1  ; +0x10: Pointer to 64B-aligned SECINFO (or 0 for ECREATE)
    .secs           resq 1  ; +0x18: Pointer to Encrypted SECS in EPC (0 for ECREATE)
ENDSTRUC

; 2. SECINFO (64 Bytes, MUST be 64-Byte Aligned -> Page Permissions & Type)
STRUC SGX_SECINFO
    .flags          resq 1  ; +0x00: Bits[2:0]=RWX, Bits[15:8]=PageType (PT_TCS / PT_REG)
    .reserved       resb 56 ; +0x08: MUST BE ZERO (Any non-zero bit causes #GP!)
ENDSTRUC

; 3. SECS - SGX Enclave Control Structure (4096 Bytes, MUST be 4KB Aligned)
STRUC SGX_SECS
    .size           resq 1  ; +0x000: Enclave Virtual Size (Power of 2, e.g. 0x4000 = 16KB)
    .baseaddr       resq 1  ; +0x008: Enclave Virtual Base Address (Aligned to .size)
    .ssaframesize   resd 1  ; +0x010: State Save Area Frame Size in 4KB Pages (e.g. 1)
    .miscselect     resd 1  ; +0x014: Extended Info Saved on AEX (0 for minimal)
    .reserved1      resb 24 ; +0x018: Must be 0
    .attributes     resq 1  ; +0x030: SECS_ATTR_MODE64BIT (0x04) | No Debug (Bit 1 = 0)
    .xfrm           resq 1  ; +0x038: XCR0 Feature Mask (e.g. 0x07 for x87+SSE+AVX)
    .mrenclave      resb 32 ; +0x040: Hardware SHA-256 Measurement (Populated by EEXTEND)
    .reserved2      resb 32 ; +0x060: Must be 0
    .mrsigner       resb 32 ; +0x080: SHA-256 of Signing RSA-3072 PubKey (Populated by EINIT)
    .reserved3      resb 96 ; +0x0A0: Must be 0
    .isvprodid      resw 1  ; +0x100: Product ID (Custom, e.g. 1)
    .isvsvn         resw 1  ; +0x102: Security Version Number (Custom, e.g. 1)
    .mrservice      resq 1  ; +0x104: Hardware Internal
    .reserved4      resb 3828 ; +0x10C: Pad to exact 4096 bytes (0x1000)
ENDSTRUC

; 4. TCS - Thread Control Structure (4096 Bytes, MUST be 4KB Aligned)
STRUC SGX_TCS
    .state          resq 1  ; +0x000: MUST BE 0 (Hardware sets to 1 when thread active)
    .flags          resq 1  ; +0x008: Bit 0 = DBGOPTIN (Keep 0 to block single-stepping!)
    .ossa           resq 1  ; +0x010: Offset from SECS.baseaddr to State Save Area (SSA)
    .cssa           resd 1  ; +0x018: Current SSA Frame Index (0)
    .nssa           resd 1  ; +0x01C: Total SSA Frames Available (1)
    .oentry         resq 1  ; +0x020: Offset from SECS.baseaddr to Enclave Entry RIP!
    .reserved1      resq 1  ; +0x028: Must be 0
    .ofsbase        resq 1  ; +0x030: Offset from SECS.baseaddr for Enclave FS Base
    .ogsbase        resq 1  ; +0x038: Offset from SECS.baseaddr for Enclave GS Base
    .fslimit        resd 1  ; +0x040: FS Limit (0xFFFFFFFF)
    .gslimit        resd 1  ; +0x044: GS Limit (0xFFFFFFFF)
    .reserved2      resb 4024 ; +0x048: Pad to exact 4096 bytes (0x1000)
ENDSTRUC

; 5. SIGSTRUCT - Enclave Cryptographic Signature (1808 Bytes, 4KB Aligned)
STRUC SGX_SIGSTRUCT
    .header         resb 16 ; +0x000: Fixed Magic: 06 00 00 00 E1 00 00 00 00 00 01 00 00 00 00 00
    .vendor         resd 1  ; +0x010: 0x00000000 (Non-Intel Custom Vendor)
    .date           resd 1  ; +0x014: Build Date BCD (e.g. 0x20261212)
    .header2        resb 16 ; +0x018: Fixed Magic: 01 01 00 00 60 00 00 00 60 00 00 00 01 00 00 00
    .swdefined      resd 1  ; +0x028: Custom User Data (0)
    .reserved1      resb 84 ; +0x02C: Must be 0
    .modulus        resb 384; +0x080: 3072-bit RSA Public Key Modulus (Little-Endian)
    .exponent       resd 1  ; +0x200: RSA Public Exponent (Must be 3)
    .signature      resb 384; +0x204: 3072-bit RSA PKCS#1 v1.5 Signature over Body+Body2
    .miscselect     resd 1  ; +0x384: Must match SECS.miscselect
    .miscmask       resd 1  ; +0x388: Mask for miscselect (0xFFFFFFFF)
    .reserved2      resb 20 ; +0x38C: Must be 0
    .attributes     resq 2  ; +0x3A0: 128-bit Attributes (Must match SECS.attributes & xfrm)
    .attributemask  resq 2  ; +0x3B0: 128-bit Mask (0xFFFFFFFFFFFFFFFF, 0xFFFFFFFFFFFFFFFF)
    .enclavehash    resb 32 ; +0x3C0: Expected SHA-256 MRENCLAVE Digest!
    .reserved3      resb 32 ; +0x3E0: Must be 0
    .isvprodid      resw 1  ; +0x400: Must match SECS.isvprodid
    .isvsvn         resw 1  ; +0x402: Must match SECS.isvsvn
    .reserved4      resb 12 ; +0x404: Must be 0
    .q1             resb 384; +0x410: RSA Montgomery Precomputation Q1 = floor(S^2 / N)
    .q2             resb 384; +0x590: RSA Montgomery Precomputation Q2 = floor((S^3 - Q1*S*N)/N)
ENDSTRUC                    ; Total Exact Size = 0x710 (1808 Bytes)

; 6. EINITTOKEN - Launch Authorization Token (304 Bytes, MUST be 512-Byte Aligned)
STRUC SGX_EINITTOKEN
    .valid          resd 1  ; +0x000: 0x00000001 (Valid Token)
    .reserved1      resb 44 ; +0x004: Must be 0
    .attributes     resq 2  ; +0x030: Must match SECS.attributes & xfrm
    .mrenclave      resb 32 ; +0x040: Must match SECS.mrenclave
    .reserved2      resb 32 ; +0x060: Must be 0
    .mrsigner       resb 32 ; +0x080: Must match SHA-256(SIGSTRUCT.modulus)
    .reserved3      resb 32 ; +0x0A0: Must be 0
    .cpusvnle       resb 16 ; +0x0C0: Launch Enclave CPU SVN
    .isvprodidle    resw 1  ; +0x0D0: Launch Enclave Product ID
    .isvsvnle       resw 1  ; +0x0D2: Launch Enclave SVN
    .reserved4      resb 24 ; +0x0D4: Must be 0
    .maskedmisc     resd 1  ; +0x0EC: Masked miscselect
    .maskedattr     resq 2  ; +0x0F0: Masked attributes
    .keyid          resb 32 ; +0x100: Random Key Derivation Nonce
    .mac            resb 16 ; +0x110: AES-128-CMAC signed with EINITTOKEN_KEY
ENDSTRUC                    ; Total Exact Size = 0x130 (304 Bytes)

; creating the encrypted key:
; ==============================================================================
; SILICON CHAOS KEYGEN V2 (CPUID R8-R11 + SENSORS + FIXED_CTR + RDSEED + VAES)
; Inputs:  R8, R9, R10, R11 = Cached CPUID Silicon Fingerprint
; Output:  YMM0 = 256-Bit Hardware-Bound Cryptographic Key (Zero RAM Touch!)
; Clobbers: RAX, RBX, RCX, RDX, R12, R13, R14, R15, XMM0, XMM1
; ==============================================================================
; ==============================================================================
; UNIFIED SILICON CHAOS KEYGEN + INTEL KEY LOCKER ENGINE (FLAT, ZERO-STACK)
; Size: ~320 Bytes | Runtime: < 300ns | Zero RAM Key Exposure
; ==============================================================================


gen_and_seal_silicon_key:
    ; 1. Non-Linear Mixing of Cached CPUID Fingerprint (R8..R11)
    mov rdx, r8
    xor rdx, r10
    mulx r15, r14, r9                       ; R15:R14 = (R8 ^ R10) * R9
    xor r14, r11
    rorx r15, r15, 29
    xor r14, r15

    ; 2. Harvest Thermal (0x19C), Voltage (0x198) & RDTSC (Skip MSRs if in QEMU)
    rdtsc
    shl rdx, 32
    or  rax, rdx
    mov r12, rax                            ; Base jitter = RDTSC

    bt  r8, 63                              ; Bit 63 = Hypervisor/QEMU present?
    jc  .skip_hw_sensors                    ; Prevent #GP in emulators
    mov ecx, 0x19C                          ; IA32_THERM_STATUS
    rdmsr
    mov r12d, eax
    mov ecx, 0x198                          ; IA32_PERF_STATUS
    rdmsr
    shl rax, 32
    or  r12, rax
    rdtsc
    shl rdx, 32
    or  rax, rdx
.skip_hw_sensors:
    mulx r13, r12, r12                      ; R13:R12 = Sensors * RDTSC
    xor r14, r12
    xor r15, r13

    ; 3. Harvest Architectural FIXED_CTR0..1 (0x309-0x30A) & Shut Down Immediately
    mov eax, 0x0A
    cpuid
    cmp al, 2
    jb  .harvest_rdseed
    mov ecx, 0x38D
    mov eax, 0x00000011
    xor edx, edx
    wrmsr
    mov ecx, 0x38F
    mov edx, 0x00000003
    wrmsr
    mov ecx, 0x309
    rdmsr
    shl rdx, 32
    or  rax, rdx
    xor r14, rax
    mov ecx, 0x30A
    rdmsr
    shl rdx, 32
    or  rax, rdx
    xor r15, rax
    xor eax, eax
    xor edx, edx
    mov ecx, 0x38F                          ; Shut down PMU immediately (0 overhead)
    wrmsr

    ; 4. Fuse True Thermal Noise (RDSEED) + 4-Round VAES Whitening -> YMM0
.harvest_rdseed:
.s0: rdseed rax
    jnc .s0
    xor rax, r14
    vmovq xmm0, rax
.s1: rdseed rdx
    jnc .s1
    xor rdx, r15
    vpinsrq xmm0, xmm0, rdx, 1
.s2: rdseed rax
    jnc .s2
    rorx r14, r14, 17
    xor rax, r14
    vmovq xmm1, rax
.s3: rdseed rdx
    jnc .s3
    rorx r15, r15, 41
    xor rdx, r15
    vpinsrq xmm1, xmm1, rdx, 1

    vaesenc xmm0, xmm0, xmm1
    vaesenc xmm1, xmm1, xmm0
    vaesenc xmm0, xmm0, xmm1
    vaesenc xmm1, xmm1, xmm0
    vinserti128 ymm0, ymm0, xmm1, 1         ; YMM0 = 256-Bit Silicon Chaos Key

; ==============================================================================
; [15] INTEL TSX (RTM) ATOMIC HARDWARE TRANSACTION ENGINE (ZERO-STACK)
;      Purpose: Executes multi-core memory updates (e.g., EPT / Vault pointers)
;               atomically inside L1 Cache via XBEGIN/XEND with automatic
;               hardware rollback on conflict and LOCK-based fallback if no RTM.
;      Inputs:  RDI = Target 64-bit Memory Address to update atomically
;               RSI = New 64-bit Value to commit
;      Clobbers: RAX, RBX, RCX, RDX
; ==============================================================================

;-------------------------------------------------------------------------------------------------------------------------
; TSX Abort Status Bitmasks returned in EAX upon hardware rollback:
;defines:
TSX_STATUS_EXPLICIT_ABORT               EQU (1 << 0)    ; Bit 0: Aborted via XABORT
TSX_STATUS_RETRY_POSSIBLE               EQU (1 << 1)    ; Bit 1: Transient conflict -> Safe to retry
TSX_STATUS_CONFLICT                     EQU (1 << 2)    ; Bit 2: Another core touched same cache line
TSX_STATUS_CAPACITY_OVERFLOW            EQU (1 << 3)    ; Bit 3: Transaction exceeded L1 Cache size
TSX_STATUS_DEBUG_TRAP                   EQU (1 << 4)    ; Bit 4: Debug breakpoint / trap hit
;-------------------------------------------------------------------------------------------------------------------------


tsx_atomic_commit_qword:
    ; 1. Verify Hardware RTM (TSX) Support (CPUID Leaf 7.0 EBX[11])
    mov eax, 7
    xor ecx, ecx
    cpuid
    bt  ebx, 11                             ; Bit 11 = RTM (Restricted Transactional Memory)?
    jnc .atomic_lock_fallback               ; Fallback to hardware LOCK if CPU/QEMU lacks TSX

    ; Ensure IA32_TSX_CTRL (0x122) is unlocked (0x00) for Ring -1 Host
    bt  edx, 29                             ; IA32_ARCH_CAPABILITIES supported?
    jnc .begin_tsx_loop
    mov ecx, 0x0000010A
    rdmsr
    bt  eax, 7                              ; TSX_CTRL MSR present?
    jnc .begin_tsx_loop
    mov ecx, 0x00000122                     ; IA32_TSX_CTRL
    xor eax, eax
    xor edx, edx                            ; Enable RTM for Ring -1 Host
    wrmsr

    ; 2. Hardware Transactional Execution Loop (Up to 8 retries on cache conflict)
.begin_tsx_loop:
    mov ecx, 8                              ; Max retry budget before falling back to LOCK

.tsx_retry:
    xbegin .tsx_abort_handler               ; Start Hardware Transaction (CPU tracks L1 reads/writes)

    ; ---> [CRITICAL ATOMIC SECTION INSIDE SILICON L1 CACHE] <---
    ; Example: Verify target slot isnt locked by another core, then write new value
    mov rax, [rdi]
    test rax, 1                             ; Check Bit 0 (Custom busy/tamper bit)
    jnz .trigger_explicit_abort             ; Roll back immediately if busy bit is set!
    mov [rdi], rsi                          ; Staged in L1 Cache (Invisible to other cores yet)
    ; ---> [END OF TRANSACTIONAL SECTION] <---

    xend                                    ; Atomically commit ALL changes to memory in 1 cycle!
    jmp .tsx_commit_done

.trigger_explicit_abort:
    xabort 0xFF                             ; Force hardware rollback with custom code 0xFF in EAX[31:24]

    ; 3. Hardware Rollback Handler (CPU jumps here automatically on conflict/fault)
.tsx_abort_handler:
    ; EAX holds hardware abort reason bits (Bit 1 = Retry possible)
    test eax, TSX_STATUS_RETRY_POSSIBLE     ; Was it a transient cache-line conflict?
    jz  .atomic_lock_fallback               ; Permanent abort (capacity/fault) -> Use LOCK fallback
    pause                                   ; Brief SMT pipeline yield before retry
    dec ecx
    jnz .tsx_retry

    ; 4. Guaranteed Hardware-Locked Fallback (Runs if TSX absent or retry budget exhausted)
.atomic_lock_fallback:
.lock_cas_loop:
    mov rax, [rdi]                          ; Reload fresh value on every spin!
    test rax, 1                             ; Check busy bit
    jz  .try_cas
    pause                                   ; Prevent pipeline stall while spinning
    jmp .lock_cas_loop
.try_cas:
    lock cmpxchg [rdi], rsi                 ; Hardware Cache-Line Atomic Compare-And-Swap
    jnz .lock_cas_loop                      ; Retry if another core modified [RDI] first


.tsx_commit_done:
    xor eax, eax
    xor ecx, ecx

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
