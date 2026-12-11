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
; ==============================================================================







