; ==============================================================================
; Intel 64-bit & VT-x (VMX) Official MSR Definitions (MSRS-Intel.asm)
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. Architectural & System Security MSRs
; ------------------------------------------------------------------------------
IA32_FEATURE_CONTROL                    EQU 0x0000003A ; BIOS VT-x Enable & Lock Register
IA32_SYSENTER_CS                        EQU 0x00000174 ; Legacy SYSENTER Code Selector
IA32_SYSENTER_ESP                       EQU 0x00000175 ; Legacy SYSENTER Stack Pointer
IA32_SYSENTER_EIP                       EQU 0x00000176 ; Legacy SYSENTER Instruction Pointer
IA32_FRED_CONFIG                        EQU 0x000001D4 ; FRED Ring-0 Event Delivery Config
IA32_PAT                                EQU 0x00000277 ; Page Attribute Table (Cache Policy)
IA32_S_CET                              EQU 0x000006A2 ; Supervisor Control-Flow Enforcement (CET)
IA32_PL0_SSP                            EQU 0x000006A4 ; Ring-0 Shadow Stack Pointer
IA32_INTERRUPT_SSP_TABLE_ADDR           EQU 0x000006A8 ; CET Interrupt Shadow Stack Table
IA32_EFER                               EQU 0xC0000080 ; Extended Feature Enable Register
IA32_STAR                               EQU 0xC0000081 ; SYSCALL/SYSRET Segment Selectors
IA32_LSTAR                              EQU 0xC0000082 ; 64-Bit SYSCALL Target RIP
IA32_CSTAR                              EQU 0xC0000083 ; Compatibility Mode SYSCALL Target
IA32_FMASK                              EQU 0xC0000084 ; SYSCALL RFLAGS Mask
IA32_FS_BASE                            EQU 0xC0000100 ; FS Segment Base Address
IA32_GS_BASE                            EQU 0xC0000101 ; GS Segment Base Address
IA32_KERNEL_GS_BASE                     EQU 0xC0000102 ; SwapGS Kernel Base Address

; ------------------------------------------------------------------------------
; 2. Intel VT-x (VMX) Capability & Control MSRs (Read-Only Hardware Caps)
; ------------------------------------------------------------------------------
IA32_VMX_BASIC                          EQU 0x00000480 ; VMCS Revision ID & Region Size
IA32_VMX_PINBASED_CTLS                  EQU 0x00000481 ; Legacy Pin-Based Controls
IA32_VMX_PROCBASED_CTLS                 EQU 0x00000482 ; Legacy Processor-Based Controls
IA32_VMX_EXIT_CTLS                      EQU 0x00000483 ; Legacy VM-Exit Controls
IA32_VMX_ENTRY_CTLS                     EQU 0x00000484 ; Legacy VM-Entry Controls
IA32_VMX_MISC                           EQU 0x00000485 ; Misc VMX Capabilities (Preemption Timer)
IA32_VMX_CR0_FIXED0                     EQU 0x00000486 ; CR0 Bits Required to be 1 in VMX
IA32_VMX_CR0_FIXED1                     EQU 0x00000487 ; CR0 Bits Allowed to be 1 in VMX
IA32_VMX_CR4_FIXED0                     EQU 0x00000488 ; CR4 Bits Required to be 1 in VMX
IA32_VMX_CR4_FIXED1                     EQU 0x00000489 ; CR4 Bits Allowed to be 1 in VMX
IA32_VMX_VMCS_ENUM                      EQU 0x0000048A ; Highest VMCS Field Index
IA32_VMX_PROCBASED_CTLS2                EQU 0x0000048B ; Secondary Processor-Based Controls (EPT)
IA32_VMX_EPT_VPID_CAP                   EQU 0x0000048C ; EPT & VPID Hardware Capabilities
IA32_VMX_TRUE_PINBASED_CTLS             EQU 0x0000048D ; True Pin-Based Controls (Use if Bit 55=1)
IA32_VMX_TRUE_PROCBASED_CTLS            EQU 0x0000048E ; True Processor-Based Controls
IA32_VMX_TRUE_EXIT_CTLS                 EQU 0x0000048F ; True VM-Exit Controls
IA32_VMX_TRUE_ENTRY_CTLS                EQU 0x00000490 ; True VM-Entry Controls
IA32_VMX_VMFUNC                         EQU 0x00000491 ; Allowed VM Functions (EPTP Switching)
IA32_VMX_PROCBASED_CTLS3                EQU 0x00000492 ; 64-Bit Tertiary Controls Allowed Mask

; ------------------------------------------------------------------------------
; 3. Key MSR Bitmasks & Values
; ------------------------------------------------------------------------------
FEAT_CTRL_LOCK_BIT                      EQU (1 << 0)   ; Lock IA32_FEATURE_CONTROL until Reset
FEAT_CTRL_VMXON_OUTSIDE_SMX             EQU (1 << 2)   ; Enable VMXON outside SMX
FEAT_CTRL_ENABLE_AND_LOCK               EQU 0x00000005 ; Bit 0 | Bit 2

EFER_SCE                                EQU (1 << 0)   ; SYSCALL Enable
EFER_LME                                EQU (1 << 8)   ; Long Mode Enable
EFER_LMA                                EQU (1 << 10)  ; Long Mode Active (Read-Only)
EFER_NXE                                EQU (1 << 11)  ; No-Execute Enable (W^X)
EFER_SECURE_64BIT                       EQU 0x00000901 ; LME | NXE | SCE

PAT_DEFAULT_CLEAN                       EQU 0x0007040600070406 ; Standard WB/WT/UC- Memory Types

; ------------------------------------------------------------------------------
; 4. Side-Channel Mitigations, Physical Sensors & MTRR MSRs
; ------------------------------------------------------------------------------
IA32_SPEC_CTRL                          EQU 0x00000048 ; Speculation Control (IBRS/STIBP/SSBD)
IA32_PRED_CMD                           EQU 0x00000049 ; Prediction Command (IBPB Flush - Write Only)
IA32_PERF_STATUS                        EQU 0x00000198 ; Core Voltage & Frequency Sensor (Read-Only)
IA32_THERM_STATUS                       EQU 0x0000019C ; Core Digital Thermal Sensor (Read-Only)
IA32_MTRR_DEF_TYPE                      EQU 0x000002FF ; Default Memory Type Range Register
MSR_RAPL_POWER_UNIT                     EQU 0x00000606 ; Power/Energy Sensor Units
MSR_PKG_POWER_LIMIT                     EQU 0x00000610 ; Package Power Limit Control
MSR_PP0_ENERGY_STATUS                   EQU 0x00000639 ; Core Energy Counter (Side-Channel Monitor)

; --- Speculation & Sensor Bitmasks ---
SPEC_CTRL_IBRS                          EQU (1 << 0)   ; Indirect Branch Restricted Speculation
SPEC_CTRL_STIBP                         EQU (1 << 1)   ; Single Thread Indirect Branch Predictors
SPEC_CTRL_SSBD                          EQU (1 << 2)   ; Speculative Store Bypass Disable
SPEC_CTRL_FULL_LOCKDOWN                 EQU 0x00000007 ; IBRS | STIBP | SSBD
PRED_CMD_IBPB                           EQU (1 << 0)   ; Indirect Branch Predictor Barrier Flush


































