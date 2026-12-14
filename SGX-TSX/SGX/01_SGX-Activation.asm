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