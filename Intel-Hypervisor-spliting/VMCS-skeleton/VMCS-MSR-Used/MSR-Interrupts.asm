; ==============================================================================
;        ESSENTIAL X2APIC INTERRUPT & TIMER MSRs (32-BIT PM & ACCESS MAP)
; ==============================================================================
; Legend:
;   [32-Bit PM: YES] = Works natively in 32-Bit Protected Mode (Ring 0) & 64-Bit
;   [R/O] = Read-Only (WRMSR causes #GP)
;   [R/W] = Read / Write
;   [W/O] = Write-Only (RDMSR causes #GP)
; ==============================================================================

; 1. Core x2APIC Control, Priority & End-of-Interrupt (Zero-MMIO Fast Path):
IA32_X2APIC_APICID                      EQU 0x00000802 ; [32-Bit PM: YES] [R/O] x2APIC ID Register
IA32_X2APIC_TPR                         EQU 0x00000808 ; [32-Bit PM: YES] [R/W] Task Priority Register (0 = Accept All IRQs)
IA32_X2APIC_EOI                         EQU 0x0000080B ; [32-Bit PM: YES] [W/O] End of Interrupt Register (Write 0 to Ack IRQ)
IA32_X2APIC_SIVR                        EQU 0x0000080F ; [32-Bit PM: YES] [R/W] Spurious Interrupt Vector Register (Bit 8 = Enable)
IA32_X2APIC_ESR                         EQU 0x00000828 ; [32-Bit PM: YES] [R/W] Error Status Register (Write 0 to Clear Errors)

; ------------------------------------------------------------------------------
; 2. REMAINING X2APIC PERFORMANCE & THERMAL LVT VECTORS
;    * Essential to mask thermal/PMC interrupts so they never stall your core
; ------------------------------------------------------------------------------
IA32_X2APIC_VERSION                     EQU 0x00000803 ; [32-Bit PM: YES] [R/O] x2APIC Version & Max LVT Entries
IA32_X2APIC_PPR                         EQU 0x0000080A ; [32-Bit PM: YES] [R/O] Processor Priority Register
IA32_X2APIC_LDR                         EQU 0x0000080D ; [32-Bit PM: YES] [R/O] Logical Destination Register
IA32_X2APIC_LVT_CMCI                    EQU 0x0000082F ; [32-Bit PM: YES] [R/W] LVT Corrected Machine Check IRQ
IA32_X2APIC_LVT_THERMAL                 EQU 0x00000833 ; [32-Bit PM: YES] [R/W] LVT Thermal Sensor IRQ (Mask it!)
IA32_X2APIC_LVT_PMI                     EQU 0x00000834 ; [32-Bit PM: YES] [R/W] LVT Performance Monitor IRQ (Mask it!)



; 2. Inter-Processor & Self-Interrupt Injection (Ultra-Fast):
IA32_X2APIC_ICR                         EQU 0x00000830 ; [32-Bit PM: YES] [R/W] Interrupt Command Register (64-Bit EDX:EAX)
IA32_X2APIC_SELF_IPI                    EQU 0x0000083F ; [32-Bit PM: YES] [W/O] Self-IPI Register (Single-WRMSR Self Interrupt)

; 3. Local Vector Table (LVT) & High-Speed Silicon Timer:
IA32_X2APIC_LVT_TIMER                   EQU 0x00000832 ; [32-Bit PM: YES] [R/W] LVT Timer Interrupt Register (Vector & Mode)
IA32_X2APIC_LVT_LINT0                   EQU 0x00000835 ; [32-Bit PM: YES] [R/W] LVT LINT0 Register (Bit 16 = Mask Legacy PIC)
IA32_X2APIC_LVT_LINT1                   EQU 0x00000836 ; [32-Bit PM: YES] [R/W] LVT LINT1 Register (NMI Configuration)
IA32_X2APIC_LVT_ERROR                   EQU 0x00000837 ; [32-Bit PM: YES] [R/W] LVT Error Register
IA32_X2APIC_INIT_COUNT                  EQU 0x00000838 ; [32-Bit PM: YES] [R/W] Initial Count Register (Timer Reload Value)
IA32_X2APIC_CUR_COUNT                   EQU 0x00000839 ; [32-Bit PM: YES] [R/O] Current Count Register
IA32_X2APIC_DIV_CONF                    EQU 0x0000083E ; [32-Bit PM: YES] [R/W] Divide Configuration Register (0x0B = Divide by 1)

; ------------------------------------------------------------------------------
; 2. REMAINING X2APIC PERFORMANCE & THERMAL LVT VECTORS
;    * Essential to mask thermal/PMC interrupts so they never stall your core
; ------------------------------------------------------------------------------
IA32_X2APIC_VERSION                     EQU 0x00000803 ; [32-Bit PM: YES] [R/O] x2APIC Version & Max LVT Entries
IA32_X2APIC_PPR                         EQU 0x0000080A ; [32-Bit PM: YES] [R/O] Processor Priority Register
IA32_X2APIC_LDR                         EQU 0x0000080D ; [32-Bit PM: YES] [R/O] Logical Destination Register
IA32_X2APIC_LVT_CMCI                    EQU 0x0000082F ; [32-Bit PM: YES] [R/W] LVT Corrected Machine Check IRQ
IA32_X2APIC_LVT_THERMAL                 EQU 0x00000833 ; [32-Bit PM: YES] [R/W] LVT Thermal Sensor IRQ (Mask it!)
IA32_X2APIC_LVT_PMI                     EQU 0x00000834 ; [32-Bit PM: YES] [R/W] LVT Performance Monitor IRQ (Mask it!)

; Essential x2APIC Bitmasks:
X2APIC_SIVR_ENABLE_BIT                  EQU (1 << 8)   ; Enable Local APIC Software Bit
X2APIC_LVT_MASKED_BIT                   EQU (1 << 16)  ; Mask Interrupt Entry
X2APIC_TIMER_TSC_DEADLINE_MODE          EQU (2 << 17)  ; Timer Mode 10b = Cycle-Exact TSC-Deadline
X2APIC_DIV_BY_1                         EQU 0x0000000B ; Maximum Timer Clock Resolution (No Division)

IA32_TSC_DEADLINE                       EQU 0x000006E0 ; [32-Bit PM: YES] [R/W] Cycle-Exact TSC Timer Target (EDX:EAX)
X2APIC_SIVR_EOI_SUPPRESS_BIT            EQU (1 << 12)  ; Suppress external I/O APIC EOI broadcast
; ==============================================================================

; ==============================================================================
; [10] X2APIC FULL INTERRUPT & HIGH-RESOLUTION TIMER LOCKDOWN (FLAT, ZERO-GP)
;      Purpose: Switches APIC to MSR mode, suppresses external EOI broadcasts,
;               masks all background LVTs, and arms cycle-exact TSC-Deadline
;               (or 1:1 unthrottled APIC timer fallback).
;
; MSR / REG               | ADDR  | VALUE / ACTION
; ------------------------+-------+---------------------------------------------
; IA32_X2APIC_VERSION     | 0x803 | Read once -> Check EOI-Suppress & Max LVT
; IA32_X2APIC_SIVR        | 0x80F | Bit 8 (Enable) | Bit 12 (EOI Suppress) | 0xFF
; IA32_X2APIC_TPR         | 0x808 | 0x00000000 (Accept all IRQ priority classes)
; IA32_X2APIC_ESR         | 0x828 | 0x00000000 (Clear boot-time APIC error flags)
; IA32_X2APIC_LVT_*       | 82F-37| Bit 16 = 1 (Mask Thermal, PMI, LINT0/1, Err)
; IA32_X2APIC_LVT_TIMER   | 0x832 | TSC-Deadline (10b) OR One-Shot (00b) Vec 0x20
; IA32_TSC_DEADLINE       | 0x6E0 | Target 64-bit TSC cycle (Arms TSC-Deadline)
; IA32_X2APIC_DIV_CONF    | 0x83E | 0x0B (Divide-by-1: Max 1:1 timer clock res)
; IA32_X2APIC_INIT_COUNT  | 0x838 | Reload tick count (Arms 1:1 legacy timer)
; ==============================================================================

    ; --------------------------------------------------------------------------
    ; 10.1 Hardware Feature Verification (R8 Bit 53 = CPUID Leaf 1.0 ECX[21])
    ;      Checks if the physical silicon supports MSR-based x2APIC architecture.
    ;      If running on a legacy CPU without x2APIC, safely bypasses this block.
    ; --------------------------------------------------------------------------
    bt  r8, 53
    jnc .skip_x2apic_full

    ; --------------------------------------------------------------------------
    ; 10.2 Activate x2APIC Mode in IA32_APIC_BASE (MSR 0x0000001B)
    ;      * Bit 11 (0x800) = Global APIC Enable (Turns ON the Local APIC unit)
    ;      * Bit 10 (0x400) = EXTD Mode Enable   (Switches from MMIO to x2APIC MSRs)
    ;      Once WRMSR executes, 0xFEE00000 MMIO is disabled and MSRs 0x800-0x83F unlock.
    ; --------------------------------------------------------------------------
    mov ecx, IA32_APIC_BASE                 ; MSR 0x0000001B
    rdmsr
    or  eax, APIC_BASE_X2APIC_ENABLE        ; Set Bit 11 (EN) | Bit 10 (EXTD) -> 0x0C00
    wrmsr

    ; --------------------------------------------------------------------------
    ; 10.3 Initialize Spurious Interrupt Vector (0x80F) & Suppress Bus Broadcasts
    ;      * Reads IA32_X2APIC_VERSION (0x803) to inspect hardware capabilities:
    ;        - Bits [23:16] = Max LVT Entry index supported by this CPU
    ;        - Bit 24       = EOI-Broadcast Suppression support flag
    ;      * Writes IA32_X2APIC_SIVR (0x80F):
    ;        - Bits [7:0] = 0xFF (Spurious Interrupt IDT Vector)
    ;        - Bit 8      = 1    (Software Enable APIC Unit)
    ;        - Bit 12     = 1    (Suppress external EOI broadcast on system bus)
    ; --------------------------------------------------------------------------
    mov ecx, IA32_X2APIC_VERSION            ; MSR 0x00000803 (Read-Only Capability MSR)
    rdmsr
    mov r15d, eax                           ; Cache Version MSR in R15D for LVT bounds check
    mov eax, (X2APIC_SIVR_ENABLE_BIT | 0xFF); Bit 8 (Enable) | Vector 0xFF
    bt  r15d, 24                            ; Does silicon support EOI-Broadcast Suppression?
    jnc .write_sivr
    bts eax, 12                             ; Bit 12 = Prevent EOI bus traffic leakage
.write_sivr:
    xor edx, edx                            ; Clear upper 32 bits ONCE for all x2APIC WRMSRs
    mov ecx, IA32_X2APIC_SIVR               ; MSR 0x0000080F
    wrmsr

    ; --------------------------------------------------------------------------
    ; 10.4 Clear Task Priority (0x808) & Error Status Register (0x828)
    ;      * TPR = 0: Ensures zero artificial interrupt priority throttling.
    ;      * ESR = 0: Clears any stale APIC bus/checksum error flags from BIOS boot.
    ; --------------------------------------------------------------------------
    xor eax, eax
    mov ecx, IA32_X2APIC_TPR                ; MSR 0x00000808 (Task Priority Register)
    wrmsr
    mov ecx, IA32_X2APIC_ESR                ; MSR 0x00000828 (Error Status Register)
    wrmsr

    ; --------------------------------------------------------------------------
    ; 10.5 Mask All Noisy Hardware Local Vector Table (LVT) Interrupts (Bit 16 = 1)
    ;      * Prevents thermal sensors, performance counters, or legacy LINT pins
    ;        from interrupting Ring -1 crypto routines or creating timing side-channels.
    ;      * Bit 16 (0x00010000) = Interrupt Masked (Hardware silenced).
    ; --------------------------------------------------------------------------
    mov eax, X2APIC_LVT_MASKED_BIT          ; 0x00010000 (Bit 16 = Masked)
    mov ecx, IA32_X2APIC_LVT_THERMAL        ; MSR 0x00000833 (Thermal Sensor IRQ -> Masked)
    wrmsr
    mov ecx, IA32_X2APIC_LVT_PMI            ; MSR 0x00000834 (Performance Monitor IRQ -> Masked)
    wrmsr
    mov ecx, IA32_X2APIC_LVT_LINT0          ; MSR 0x00000835 (Legacy PIC LINT0 Pin -> Masked)
    wrmsr
    mov ecx, IA32_X2APIC_LVT_LINT1          ; MSR 0x00000836 (Legacy NMI LINT1 Pin -> Masked)
    wrmsr
    mov ecx, IA32_X2APIC_LVT_ERROR          ; MSR 0x00000837 (Internal APIC Error IRQ -> Masked)
    wrmsr

    ; --------------------------------------------------------------------------
    ; 10.6 Safe Bounds-Checked Masking of CMCI Vector (MSR 0x0000082F)
    ;      * Corrected Machine Check Interrupt (CMCI) only exists if Max LVT >= 6.
    ;      * Checking R15D[23:16] >= 6 prevents a #GP(0) fault on CPUs/emulators
    ;        (like Bochs) that implement fewer than 7 LVT entries.
    ; --------------------------------------------------------------------------
    shr r15d, 16                            ; Extract Max LVT Entry count from bits [23:16]
    cmp r15b, 6                             ; Is LVT index 6 (CMCI @ 0x82F) implemented?
    jb  .config_apic_timer                  ; Skip 0x82F safely if Max LVT < 6 (Avoids #GP!)
    mov ecx, IA32_X2APIC_LVT_CMCI           ; MSR 0x0000082F (EAX still = 0x00010000 Masked)
    wrmsr

    ; --------------------------------------------------------------------------
    ; 10.7 Cycle-Exact Silicon Timer Arming (TSC-Deadline Primary / Div-by-1 Fallback)
    ;      * Arms a hardware preemptive timer on IDT Vector 0x20 (Unmasked, Bit 16=0)
    ;        so the Hypervisor regains deterministic control every 1,000,000 cycles.
    ; --------------------------------------------------------------------------
.config_apic_timer:
    bt  r8, 56                              ; Check R8 Bit 56 (CPUID 1.0 ECX[24] = TSC-Deadline)
    jnc .legacy_div1_timer                  ; Fallback to 1:1 countdown timer if unsupported

    ; --- FAST PATH A: Hardware TSC-Deadline Mode (Zero drift, exact cycle target) ---
    mov eax, (X2APIC_TIMER_TSC_DEADLINE_MODE | 0x20) ; Mode = 10b (TSC-Deadline) | IDT Vector 0x20
    mov ecx, IA32_X2APIC_LVT_TIMER          ; MSR 0x00000832
    wrmsr

    rdtsc                                   ; Read current 64-bit CPU Time-Stamp Counter (EDX:EAX)
    add eax, 1000000                        ; Schedule exact hardware interrupt +1,000,000 cycles ahead
    adc edx, 0                              ; Propagate 32-bit carry into upper 32 bits (EDX)
    mov ecx, IA32_TSC_DEADLINE              ; MSR 0x000006E0 (Writing non-zero arms timer immediately)
    wrmsr
    jmp .skip_x2apic_full

    ; --- FAST PATH B: Unthrottled 1:1 Legacy APIC Countdown Timer (Fallback) ---
.legacy_div1_timer:
    mov eax, X2APIC_DIV_BY_1                ; 0x0B = Divide by 1 (Full bus clock speed, zero prescaler)
    mov ecx, IA32_X2APIC_DIV_CONF           ; MSR 0x0000083E
    wrmsr

    mov eax, 0x20                           ; One-Shot Mode (00b) | Unmasked (Bit 16=0) | Vector 0x20
    mov ecx, IA32_X2APIC_LVT_TIMER          ; MSR 0x00000832
    wrmsr

    mov eax, 1000000                        ; Load initial 32-bit countdown value (starts immediately)
    mov ecx, IA32_X2APIC_INIT_COUNT         ; MSR 0x00000838
    wrmsr

.skip_x2apic_full:









