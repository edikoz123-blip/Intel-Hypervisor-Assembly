[bits 64]

; ==============================================================================
; Intel x2APIC & TSC Deadline Timer MSR Definitions (MSR-APIC-And-Interrupts.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; SECTION: Local APIC Timer Extension
; ------------------------------------------------------------------------------
IA32_TSC_DEADLINE                       EQU 0x000006E0 ; TSC Deadline Timer Control Register (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Intel x2APIC Architectural Interface Registers Mapped to MSRs
; ------------------------------------------------------------------------------
IA32_X2APIC_APICID                      EQU 0x00000802 ; x2APIC ID Register (R/O - Read Only)
IA32_X2APIC_VERSION                     EQU 0x00000803 ; x2APIC Version Register (R/O)
IA32_X2APIC_TPR                         EQU 0x00000808 ; x2APIC Task Priority Register (R/W)
IA32_X2APIC_PPR                         EQU 0x0000080A ; x2APIC Processor Priority Register (R/O)
IA32_X2APIC_EOI                         EQU 0x0000080B ; x2APIC End of Interrupt Register (W/O - Write Only)
IA32_X2APIC_LDR                         EQU 0x0000080D ; x2APIC Logical Destination Register (R/O)
IA32_X2APIC_SIVR                        EQU 0x0000080F ; x2APIC Spurious Interrupt Vector Register (R/W)

; ------------------------------------------------------------------------------
; SECTION: x2APIC In-Service Registers (ISR)
; ------------------------------------------------------------------------------
IA32_X2APIC_ISR0                        EQU 0x00000810 ; x2APIC In-Service Register Bits 31:0 (R/O)
IA32_X2APIC_ISR1                        EQU 0x00000811 ; x2APIC In-Service Register Bits 63:32 (R/O)
IA32_X2APIC_ISR2                        EQU 0x00000812 ; x2APIC In-Service Register Bits 95:64 (R/O)
IA32_X2APIC_ISR3                        EQU 0x00000813 ; x2APIC In-Service Register Bits 127:96 (R/O)
IA32_X2APIC_ISR4                        EQU 0x00000814 ; x2APIC In-Service Register Bits 159:128 (R/O)
IA32_X2APIC_ISR5                        EQU 0x00000815 ; x2APIC In-Service Register Bits 191:160 (R/O)
IA32_X2APIC_ISR6                        EQU 0x00000816 ; x2APIC In-Service Register Bits 223:192 (R/O)
IA32_X2APIC_ISR7                        EQU 0x00000817 ; x2APIC In-Service Register Bits 255:224 (R/O)

; ------------------------------------------------------------------------------
; SECTION: x2APIC Trigger Mode Registers (TMR)
; ------------------------------------------------------------------------------
IA32_X2APIC_TMR0                        EQU 0x00000818 ; x2APIC Trigger Mode Register Bits 31:0 (R/O)
IA32_X2APIC_TMR1                        EQU 0x00000819 ; x2APIC Trigger Mode Register Bits 63:32 (R/O)
IA32_X2APIC_TMR2                        EQU 0x0000081A ; x2APIC Trigger Mode Register Bits 95:64 (R/O)
IA32_X2APIC_TMR3                        EQU 0x0000081B ; x2APIC Trigger Mode Register Bits 127:96 (R/O)
IA32_X2APIC_TMR4                        EQU 0x0000081C ; x2APIC Trigger Mode Register Bits 159:128 (R/O)
IA32_X2APIC_TMR5                        EQU 0x0000081D ; x2APIC Trigger Mode Register Bits 191:160 (R/O)
IA32_X2APIC_TMR6                        EQU 0x0000081E ; x2APIC Trigger Mode Register Bits 223:192 (R/O)
IA32_X2APIC_TMR7                        EQU 0x0000081F ; x2APIC Trigger Mode Register Bits 255:224 (R/O)

; ------------------------------------------------------------------------------
; SECTION: x2APIC Interrupt Request Registers (IRR)
; ------------------------------------------------------------------------------
IA32_X2APIC_IRR0                        EQU 0x00000820 ; x2APIC Interrupt Request Register Bits 31:0 (R/O)
IA32_X2APIC_IRR1                        EQU 0x00000821 ; x2APIC Interrupt Request Register Bits 63:32 (R/O)
IA32_X2APIC_IRR2                        EQU 0x00000822 ; x2APIC Interrupt Request Register Bits 95:64 (R/O)
IA32_X2APIC_IRR3                        EQU 0x00000823 ; x2APIC Interrupt Request Register Bits 127:96 (R/O)
IA32_X2APIC_IRR4                        EQU 0x00000824 ; x2APIC Interrupt Request Register Bits 159:128 (R/O)
IA32_X2APIC_IRR5                        EQU 0x00000825 ; x2APIC Interrupt Request Register Bits 191:160 (R/O)
IA32_X2APIC_IRR6                        EQU 0x00000826 ; x2APIC Interrupt Request Register Bits 223:192 (R/O)
IA32_X2APIC_IRR7                        EQU 0x00000827 ; x2APIC Interrupt Request Register Bits 255:224 (R/O)

; ------------------------------------------------------------------------------
; SECTION: x2APIC Control, LVT, Counter, and Command Registers
; ------------------------------------------------------------------------------
IA32_X2APIC_ESR                         EQU 0x00000828 ; x2APIC Error Status Register (R/W)
IA32_X2APIC_LVT_CMCI                    EQU 0x0000082F ; x2APIC LVT Corrected Machine Check Interrupt Register (R/W)
IA32_X2APIC_ICR                         EQU 0x00000830 ; x2APIC Interrupt Command Register (R/W - 64-bit combined)
IA32_X2APIC_LVT_TIMER                   EQU 0x00000832 ; x2APIC LVT Timer Interrupt Register (R/W)
IA32_X2APIC_LVT_THERMAL                 EQU 0x00000833 ; x2APIC LVT Thermal Sensor Interrupt Register (R/W)
IA32_X2APIC_LVT_PMI                     EQU 0x00000834 ; x2APIC LVT Performance Monitor Interrupt Register (R/W)
IA32_X2APIC_LVT_LINT0                   EQU 0x00000835 ; x2APIC LVT LINT0 Register (R/W)
IA32_X2APIC_LVT_LINT1                   EQU 0x00000836 ; x2APIC LVT LINT1 Register (R/W)
IA32_X2APIC_LVT_ERROR                   EQU 0x00000837 ; x2APIC LVT Error Register (R/W)
IA32_X2APIC_INIT_COUNT                  EQU 0x00000838 ; x2APIC Initial Count Register (R/W)
IA32_X2APIC_CUR_COUNT                   EQU 0x00000839 ; x2APIC Current Count Register (R/O)
IA32_X2APIC_DIV_CONF                    EQU 0x0000083E ; x2APIC Divide Configuration Register (R/W)
IA32_X2APIC_SELF_IPI                    EQU 0x0000083F ; x2APIC Self IPI Register (W/O - Write Only)

; ------------------------------------------------------------------------------
; SECTION: Time Stamp Counter (TSC) Offset Adjustment
; ------------------------------------------------------------------------------
IA32_TSC_ADJUST                         EQU 0x0000003B ; Per-Logical-Processor TSC Adjust Register (R/W) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Remote Action Request (RAR) Vector & Payload MSRs
; ------------------------------------------------------------------------------
MSR_RAR_CONTROL                         EQU 0x00000237 ; Dynamic Ramp Down / RAR Control Register (R/W) [Thread]
MSR_RAR_ACTION_VECTOR_BASE              EQU 0x00000238 ; Pointer to Physical Base of RAR Action Vector (R/W) [Thread]
MSR_RAR_PAYLOAD_TABLE_BASE              EQU 0x00000239 ; Pointer to Physical Base of RAR Payload Table (R/W) [Thread]
MSR_RAR_INFO                            EQU 0x00000240 ; Architectural RAR System Status Info (R/O) [Thread]

; ------------------------------------------------------------------------------
; SECTION: Intel User-Interrupt (UINTR) Architecture MSRs
; ------------------------------------------------------------------------------
IA32_UINTR_RR                           EQU 0x00000985 ; User Interrupt Request Register (R/W) [Thread]
IA32_UINTR_HANDLER                      EQU 0x00000986 ; User Interrupt Handler Vector Address (R/W) [Thread]
IA32_UINTR_STACKADJUST                  EQU 0x00000987 ; User Interrupt Stack Adjustment Config (R/W) [Thread]
IA32_UINTR_MISC                         EQU 0x00000988 ; User-Interrupt Target-Table Size & Vector (R/W) [Thread]
IA32_UINTR_PD                           EQU 0x00000989 ; User Interrupt Posted Interrupt Descriptor (R/W) [Thread]
IA32_UINTR_TT                           EQU 0x0000098A ; User-Interrupt Target Table Base Address (R/W) [Thread]


















