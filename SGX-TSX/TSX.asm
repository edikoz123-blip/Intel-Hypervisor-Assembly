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
