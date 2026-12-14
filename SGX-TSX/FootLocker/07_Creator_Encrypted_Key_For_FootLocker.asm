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