; ==============================================================================
; [TSX-MODULE-01] INTEL TSX (TRANSACTIONAL SYNCHRONIZATION EXTENSIONS) ENGINE
; File:         tsx_hardening.asm
; Architecture: x86_64 Bare-Metal / Type-1 Hypervisor (Ring 0 / Ring -1)
; Execution:    Flat, Zero-Stack, Self-Contained
;
; Purpose:
;   1. Queries CPUID Leaf 7.0 (EBX[4] = HLE, EBX[11] = RTM) & Leaf 7.0 EDX[11]
;      (IA32_TSX_CTRL MSR availability) to detect silicon TSX support.
;   2. Unlocks RTM & HLE in IA32_TSX_CTRL (MSR 0x122) if disabled by microcode.
;   3. Locks MSR 0x122 in the Hypervisors 4KB MSR Permission Bitmap (0x0D000)
;      so an untrusted Guest VM cannot disable or alter TSX controls.
;   4. Provides a reusable, zero-stack Hardware Transactional Memory (RTM)
;      critical section (`tsx_atomic_execute`) using XBEGIN / XTEST / XEND
;      with automatic fallback retry counter and explicit XABORT capability.
; ==============================================================================

; --- Architectural MSRs & CPUID Bitmasks ---
MSR_IA32_TSX_CTRL               EQU 0x00000122  ; [R/W] TSX Microcode Control MSR
MSR_IA32_ARCH_CAPABILITIES      EQU 0x0000010A  ; [R/O] Architectural Capabilities (Bit 7 = TSX_CTRL_ENUM)

TSX_CTRL_RTM_DISABLE            EQU (1 << 0)    ; Bit 0: 1 = Force XBEGIN to immediately abort
TSX_CTRL_TSX_CPUID_CLEAR        EQU (1 << 1)    ; Bit 1: 1 = Mask HLE/RTM bits out of CPUID 7.0

; --- RTM XBEGIN Abort Status Bitmasks (Returned in EAX on Transaction Abort) ---
XABORT_EXPLICIT                 EQU (1 << 0)    ; Bit 0: Aborted via XABORT instruction
XABORT_RETRY                    EQU (1 << 1)    ; Bit 1: Transient abort; transaction may succeed on retry
XABORT_CONFLICT                 EQU (1 << 2)    ; Bit 2: Cache-line memory conflict with another core
XABORT_CAPACITY                 EQU (1 << 3)    ; Bit 3: Transactional read/write set exceeded L1 cache capacity
XABORT_DEBUG                    EQU (1 << 4)    ; Bit 4: Debug breakpoint or single-step trap triggered
XABORT_NESTED                   EQU (1 << 5)    ; Bit 5: Abort occurred inside a nested transaction

; --- Hypervisor State Flag (Stored in Free Scratch Pool or Register Flag) ---
TSX_ACTIVE_FLAG_ADDR            EQU 0x0002DF00  ; 8-Byte status flag (1 = Silicon RTM Active, 0 = Fallback)

; ==============================================================================
; PART 1: SILICON TSX DETECTION, MSR 0x122 UNLOCK & VMCS MSR BITMAP LOCKDOWN
; Input:  RBP = Flat Return Address
; ==============================================================================
tsx_init_and_harden:
    mov qword [TSX_ACTIVE_FLAG_ADDR], 0     ; Default to 0 (Unavailable / Fallback mode)

    ; 1.1 Check CPUID Leaf 7, Sub-leaf 0 for HLE (EBX[4]), RTM (EBX[11]) & TSX_CTRL (EDX[11])
    mov eax, 7
    xor ecx, ecx
    cpuid                                   ; Clobbers EAX, EBX, ECX, EDX

    ; Check if IA32_TSX_CTRL (MSR 0x122) is enumerated in EDX[11]
    bt  edx, 11                             ; Bit 11 = TSX_CTRL MSR supported?
    jnc .check_rtm_cpuid_bit

    ; Unlock TSX in IA32_TSX_CTRL (0x122): Clear Bit 0 (RTM_DISABLE) & Bit 1 (TSX_CPUID_CLEAR)
    mov ecx, MSR_IA32_TSX_CTRL
    rdmsr
    and eax, ~(TSX_CTRL_RTM_DISABLE | TSX_CTRL_TSX_CPUID_CLEAR)
    wrmsr

    ; Re-query CPUID 7.0 now that TSX_CPUID_CLEAR is cleared
    mov eax, 7
    xor ecx, ecx
    cpuid

.check_rtm_cpuid_bit:
    bt  ebx, 11                             ; Bit 11 = Restricted Transactional Memory (RTM: XBEGIN/XEND)
    jnc .lock_tsx_msr_in_bitmap             ; If CPU lacks RTM (e.g., disabled in microcode), skip safely

    mov qword [TSX_ACTIVE_FLAG_ADDR], 1     ; Mark Silicon TSX RTM as Active & Verified

    ; 1.2 Lock IA32_TSX_CTRL (MSR 0x122) in Hypervisor MSR Bitmap (0x0000D000)
    ;     MSR Bitmap Layout (4KB = 4096 Bytes):
    ;       +0x000..+0x3FF (1024B): Read Bitmap for Low MSRs  (0x00000000 - 0x00001FFF)
    ;       +0x800..+0xBFF (1024B): Write Bitmap for Low MSRs (0x00000000 - 0x00001FFF)
    ;     MSR 0x122 = Bit 290 (0x122 = 290 decimal -> Byte offset 36 [290 / 8], Bit 2 [290 % 8])
.lock_tsx_msr_in_bitmap:
    mov rdi, MSR_BITMAP_ADDRESS             ; 0x0000D000
    bts dword [rdi + 0x800 + 36], 2         ; Trap Guest WRMSR to MSR 0x122 (Bit 290 in Write Bitmap)

; ==============================================================================
; PART 2: ZERO-STACK HARDWARE TRANSACTIONAL MEMORY (RTM) CRITICAL SECTION
; Purpose: Executes a sensitive hypervisor update atomically inside CPU L1 cache.
;          If any external core, DMA, debug trap, or interrupt touches the cache
;          line mid-execution, the CPU rolls back ALL memory writes instantly!
;
; Input:   R12 = Target Address to Atomically Update (Example Critical Structure)
;          R13 = New 64-Bit Value to Commit Atomically
;          RBP = Flat Return Address
; ==============================================================================
tsx_atomic_commit_qword:
    cmp qword [TSX_ACTIVE_FLAG_ADDR], 1     ; Is hardware TSX RTM active?
    jne .fallback_atomic_lock               ; Use hardware LOCK XCHG fallback if CPU lacks TSX

    mov ecx, 8                              ; Maximum 8 hardware transaction retry attempts
.tsx_retry_loop:
    ; XBEGIN rel32 (Machine Opcodes: C7 F8 <rel32>)
    ; Enters transactional execution. On ANY abort, CPU restores architectural
    ; registers (except EAX = Abort Status) and jumps directly to .tsx_abort_handler!
    xbegin .tsx_abort_handler

    ; --------------------------------------------------------------------------
    ; [INSIDE HARDWARE TRANSACTION — SPECULATIVE L1 CACHE EXECUTION]
    ; Any write here is invisible to all other cores until XEND succeeds!
    ; --------------------------------------------------------------------------
    xtest                                   ; Hardware sanity check: sets ZF=0 if inside transaction
    jz  .tsx_explicit_abort                 ; Abort if not genuinely inside RTM region

    mov [r12], r13                          ; Speculative write to protected memory address

    xend                                    ; Atomically commit all transactional writes to RAM!
    jmp rbp                                 ; Transaction succeeded cleanly -> Return

.tsx_explicit_abort:
    xabort 0xFF                             ; Trigger explicit abort with code 0xFF

.tsx_abort_handler:
    ; EAX contains hardware abort reason flags (XABORT_RETRY, XABORT_CONFLICT, etc.)
    test eax, XABORT_DEBUG                  ; Was abort caused by a hardware debug/single-step trap?
    jnz .tsx_security_violation             ; Halt or alert hypervisor on debug probing!

    pause                                   ; Brief pipeline relax before retry
    dec ecx
    jnz .tsx_retry_loop                     ; Retry transaction up to 8 times

    ; Fallback if transaction repeatedly aborted due to heavy bus contention
.fallback_atomic_lock:
    xchg [r12], r13                         ; Hardware-locked atomic memory swap fallback
    jmp rbp

.tsx_security_violation:
    ; Hardware debug breakpoint detected inside TSX transaction!
    cli
    hlt
