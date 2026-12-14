; ==============================================================================
; [CRYPTO-MODULE-07] INTEL KEY LOCKER ENGINE (SILICON CHAOS KEYGEN + SEALING)
; File:         07_intel_keylocker.asm
; Architecture: x86_64 Bare-Metal / Ring 0 / Ring -1 (Zero-Stack, Flat Execution)
;
; Purpose:
;   1. Queries CPUID Leaf 7.0 (ECX[23] = KL) & Leaf 0x19 to verify hardware
;      support for Intel Key Locker, LOADIWKEY, and Wide Key Locker (AESKLE).
;   2. Enables CR4.KL (Bit 19) so Key Locker instructions execute without #UD.
;   3. Generates a 256-bit hardware-bound cryptographic key directly inside YMM0
;      (XMM0 + XMM1) using CPUID fingerprint, thermal/voltage sensors, PMU fixed
;      counters, RDSEED thermal noise, and 4-round VAES whitening (Zero RAM touch).
;   4. Loads the 256-bit Internal Wrapping Key (IWKey) into silicon via LOADIWKEY
;      and immediately scrubs XMM0/XMM1/XMM2.
;   5. Seals a 256-bit AES working key into a 64-byte hardware-encrypted Key Handle
;      at KL_SEALED_HANDLE_0_ADDRESS (0x0002B000) via ENCODEKEY256.
; ==============================================================================

; --- Architectural Control Bits & MSRs ---
CR4_KEY_LOCKER_ENABLE           EQU (1 << 19)   ; CR4 Bit 19: Enables Intel Key Locker instructions
MSR_IA32_COPY_LOCAL_TO_PLATFORM EQU 0x00000D91  ; Key Locker Backup Control MSR (if supported)

; --- Key Locker Status Flag (Stored in Free Scratch Pool) ---
KL_ACTIVE_FLAG_ADDR             EQU 0x0002DF08  ; 8-Byte status flag (1 = Key Locker Active, 0 = Unsupported)

; ==============================================================================
; PART 1: KEY LOCKER SILICON DETECTION, CR4.KL ACTIVATION & KEY SEALING
; Inputs:  R8, R9, R10, R11 = Cached CPUID Silicon Fingerprint
;          RBP              = Flat Return Address
; Output:  64-Byte Sealed AES-256 Handle stored at KL_SEALED_HANDLE_0_ADDRESS (0x0002B000)
; ==============================================================================
keylocker_init_and_seal:
    mov qword [KL_ACTIVE_FLAG_ADDR], 0      ; Default to 0 (Unsupported / Fallback)

    ; 1.1 Check CPUID Leaf 7, Sub-leaf 0, ECX[23] for Intel Key Locker (KL) support
    mov eax, 7
    xor ecx, ecx
    cpuid                                   ; Clobbers EAX, EBX, ECX, EDX
    bt  ecx, 23                             ; Bit 23 = Key Locker supported by silicon?
    jnc .kl_unsupported_exit                ; Abort safely if CPU lacks Key Locker (prevents #UD)

    ; 1.2 Enable CR4.KL (Bit 19) in Control Register 4
    mov rax, cr4
    or  rax, CR4_KEY_LOCKER_ENABLE
    mov cr4, rax

    ; 1.3 Query CPUID Leaf 0x19 (Key Locker Leaf) to confirm AESKLE (EBX[0]) is active
    mov eax, 0x19
    xor ecx, ecx
    cpuid
    bt  ebx, 0                              ; EBX[0] = AESKLE (AES Key Locker instructions enabled)?
    jnc .kl_unsupported_exit

    ; --------------------------------------------------------------------------
    ; PART 2: SILICON CHAOS KEYGEN (ZERO RAM TOUCH -> YMM0 = XMM1:XMM0)
    ; --------------------------------------------------------------------------
    ; 2.1 Non-Linear Mixing of Cached CPUID Fingerprint (R8..R11)
    mov rdx, r8
    xor rdx, r10
    mulx r15, r14, r9                       ; R15:R14 = (R8 ^ R10) * R9
    xor r14, r11
    rorx r15, r15, 29
    xor r14, r15

    ; 2.2 Harvest Thermal (0x19C), Voltage (0x198) & RDTSC (Skip MSRs if in QEMU)
    rdtsc
    shl rdx, 32
    or  rax, rdx
    mov r12, rax                            ; Base jitter = RDTSC

    bt  r8, 63                              ; Bit 63 = Hypervisor/QEMU present?
    jc  .skip_hw_sensors                    ; Prevent #GP in virtualized environments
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

    ; 2.3 Harvest Architectural FIXED_CTR0..1 (0x309-0x30A) & Shut Down PMU Immediately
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

    ; 2.4 Fuse True Thermal Noise (RDSEED with RDRAND fallback) + 4-Round VAES Whitening
.harvest_rdseed:
    mov ecx, 32
.s0:
    rdseed rax
    jc  .s0_ok
    dec ecx
    jnz .s0
    rdrand rax
.s0_ok:
    xor rax, r14
    vmovq xmm0, rax

    mov ecx, 32
.s1:
    rdseed rdx
    jc  .s1_ok
    dec ecx
    jnz .s1
    rdrand rdx
.s1_ok:
    xor rdx, r15
    vpinsrq xmm0, xmm0, rdx, 1

    mov ecx, 32
.s2:
    rdseed rax
    jc  .s2_ok
    dec ecx
    jnz .s2
    rdrand rax
.s2_ok:
    rorx r14, r14, 17
    xor rax, r14
    vmovq xmm1, rax

    mov ecx, 32
.s3:
    rdseed rdx
    jc  .s3_ok
    dec ecx
    jnz .s3
    rdrand rdx
.s3_ok:
    rorx r15, r15, 41
    xor rdx, r15
    vpinsrq xmm1, xmm1, rdx, 1

    ; 4-Round VAES Diffusion -> XMM0 = Low 128-bit Key, XMM1 = High 128-bit Key
    vaesenc xmm0, xmm0, xmm1
    vaesenc xmm1, xmm1, xmm0
    vaesenc xmm0, xmm0, xmm1
    vaesenc xmm1, xmm1, xmm0

    ; --------------------------------------------------------------------------
    ; PART 3: LOAD INTERNAL WRAPPING KEY (LOADIWKEY) & SEAL HANDLE (ENCODEKEY256)
    ; --------------------------------------------------------------------------
    ; 3.1 Generate 128-bit Integrity Key inside XMM2 via RDRAND
.gen_integ_lo:
    rdrand rax
    jnc .gen_integ_lo
    vmovq xmm2, rax
.gen_integ_hi:
    rdrand rdx
    jnc .gen_integ_hi
    vpinsrq xmm2, xmm2, rdx, 1

    ; 3.2 Execute LOADIWKEY (Loads XMM1:XMM0 = 256-bit Encryption Key, XMM2 = 128-bit Integrity Key)
    ;     EAX = 0 (Software-supplied key, Do not randomize in hardware, No backup)
    xor eax, eax
    loadiwkey xmm0, xmm1                    ; Silicon latches IWKey internally (Implicit XMM0/XMM1/XMM2)

    ; 3.3 Generate a Fresh 256-Bit Target AES Data Key in XMM1:XMM0 to Seal into Handle #0
.gen_data_key_0:
    rdrand rax
    jnc .gen_data_key_0
    vmovq xmm0, rax
.gen_data_key_1:
    rdrand rdx
    jnc .gen_data_key_1
    vpinsrq xmm0, xmm0, rdx, 1
.gen_data_key_2:
    rdrand rax
    jnc .gen_data_key_2
    vmovq xmm1, rax
.gen_data_key_3:
    rdrand rdx
    jnc .gen_data_key_3
    vpinsrq xmm1, xmm1, rdx, 1

    ; 3.4 Seal 256-Bit AES Key into Hardware-Encrypted Handle -> XMM0..XMM3 (64 Bytes)
    ;     EAX = 0 (Allow usage in both Ring 0 and Ring 3, no NV backup required)
    xor eax, eax
    encodekey256 eax, eax                   ; Seals XMM1:XMM0 -> Outputs 64B Handle in XMM0..XMM3!

    ; Write 64-Byte Sealed Key Handle to KL_SEALED_HANDLE_0_ADDRESS (0x0002B000, 16B-aligned)
    mov rdi, KL_SEALED_HANDLE_0_ADDRESS
    vmovdqa [rdi + 0x00], xmm0
    vmovdqa [rdi + 0x10], xmm1
    vmovdqa [rdi + 0x20], xmm2
    vmovdqa [rdi + 0x30], xmm3

    ; 3.5 Zero-Scrub All Vector Registers Immediately (Zero Plaintext Key Residue!)
    vpxor ymm0, ymm0, ymm0
    vpxor ymm1, ymm1, ymm1
    vpxor ymm2, ymm2, ymm2
    vpxor ymm3, ymm3, ymm3
    vzeroupper

    mov qword [KL_ACTIVE_FLAG_ADDR], 1      ; Mark Key Locker Engine Active & Armed!

.kl_unsupported_exit:
    jmp rbp

; ==============================================================================
; PART 4: EXAMPLE 128-BIT BLOCK ENCRYPTION USING SEALED HANDLE #0 (AESENC128KL)
; Inputs:  XMM0 = 16-Byte Plaintext Block to Encrypt
;          RBP  = Flat Return Address
; Output:  XMM0 = 16-Byte Encrypted Ciphertext Block (Key never touches RAM!)
; ==============================================================================
keylocker_encrypt_block_256:
    ; Encrypts XMM0 in-place using the 64-byte sealed handle at 0x0002B000
    ; Sets ZF=1 if handle integrity check fails (tampering detected!)
    aesenc256kl xmm0, [KL_SEALED_HANDLE_0_ADDRESS]
    jz  .kl_handle_tampered
    jmp rbp

.kl_handle_tampered:
    cli
    hlt
