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

    ; 10.1 Verify x2APIC Hardware Support (R8 Bit 53 = Leaf 1 ECX[21])
    bt  r8, 53
    jnc .skip_x2apic_full

    ; 10.2 Switch IA32_APIC_BASE (0x1B) to x2APIC Mode (Bit 11 EN | Bit 10 EXTD)
    mov ecx, IA32_APIC_BASE
    rdmsr
    or  eax, APIC_BASE_X2APIC_ENABLE
    wrmsr

    ; 10.3 Enable x2APIC Unit (0x80F) + Suppress External EOI Broadcast (Bit 12)
    mov ecx, IA32_X2APIC_VERSION
    rdmsr
    mov r15d, eax                           ; Cache Version MSR ([23:16] = Max LVT)
    mov eax, (X2APIC_SIVR_ENABLE_BIT | 0xFF)
    bt  r15d, 24                            ; Bit 24 = EOI-Broadcast Suppression supported?
    jnc .write_sivr
    bts eax, 12                             ; Bit 12 = Zero external EOI bus broadcast
.write_sivr:
    xor edx, edx                            ; Zero EDX ONCE for all remaining x2APIC writes
    mov ecx, IA32_X2APIC_SIVR
    wrmsr

    xor eax, eax
    mov ecx, IA32_X2APIC_TPR                ; Priority = 0 (Zero IRQ masking delay)
    wrmsr
    mov ecx, IA32_X2APIC_ESR                ; Clear APIC Error latches
    wrmsr

    ; 10.4 Mask All Background Noise LVT Vectors (Bit 16 = 1)
    mov eax, X2APIC_LVT_MASKED_BIT          ; 0x00010000
    mov ecx, IA32_X2APIC_LVT_THERMAL
    wrmsr
    mov ecx, IA32_X2APIC_LVT_PMI
    wrmsr
    mov ecx, IA32_X2APIC_LVT_LINT0
    wrmsr
    mov ecx, IA32_X2APIC_LVT_LINT1
    wrmsr
    mov ecx, IA32_X2APIC_LVT_ERROR
    wrmsr

    ; 10.5 Mask CMCI (0x82F) Using Cached Version (Max LVT >= 6)
    shr r15d, 16
    cmp r15b, 6
    jb  .config_apic_timer
    mov ecx, IA32_X2APIC_LVT_CMCI           ; EAX still holds X2APIC_LVT_MASKED_BIT
    wrmsr

    ; 10.6 High-Speed Silicon Timer Setup (TSC-Deadline Primary / Div-by-1 Fallback)
.config_apic_timer:
    bt  r8, 56                              ; Leaf 1 ECX[24] = TSC-Deadline supported?
    jnc .legacy_div1_timer

    ; --- FAST PATH A: Cycle-Exact TSC-Deadline Mode (Vector 0x20, Unmasked) ---
    mov eax, (X2APIC_TIMER_TSC_DEADLINE_MODE | 0x20)
    mov ecx, IA32_X2APIC_LVT_TIMER
    wrmsr

    ; Arm IA32_TSC_DEADLINE (0x6E0): Read current TSC + Delta cycles (e.g. +1,000,000)
    rdtsc                                   ; Returns current 64-bit TSC in EDX:EAX
    add eax, 1000000                        ; Set cycle-exact target delta (adjust as needed)
    adc edx, 0                              ; Propagate carry to upper 32 bits
    mov ecx, IA32_TSC_DEADLINE              ; Writing non-zero EDX:EAX arms the silicon timer!
    wrmsr
    jmp .skip_x2apic_full

    ; --- FAST PATH B: 1:1 Unthrottled Legacy APIC Timer (Divide-by-1 = 0x0B) ---
.legacy_div1_timer:
    mov eax, X2APIC_DIV_BY_1                ; 0x0B = Divide by 1 (Maximum bus clock resolution)
    mov ecx, IA32_X2APIC_DIV_CONF
    wrmsr

    mov eax, 0x20                           ; One-Shot Mode (00b) | Unmasked (Bit 16=0) | Vec 0x20
    mov ecx, IA32_X2APIC_LVT_TIMER
    wrmsr

    mov eax, 1000000                        ; Writing non-zero count starts 1:1 countdown immediately
    mov ecx, IA32_X2APIC_INIT_COUNT
    wrmsr

.skip_x2apic_full:








