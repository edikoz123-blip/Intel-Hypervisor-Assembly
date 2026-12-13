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