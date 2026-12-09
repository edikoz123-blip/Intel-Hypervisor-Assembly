[bits 64]
; ==============================================================================
; 2. VM-ENTRY CONTROLS (Guest Entry Mode & Event Injection) (VM-Entry-Controls.asm)
; ==============================================================================

; --- 32-Bit VM-Entry Control Fields ---
VMCS_CTRL_VMENTRY_CONTROLS                      EQU 0x00004012 ; Primary VM-Entry Controls
VMCS_CTRL_VMENTRY_MSR_LOAD_COUNT                EQU 0x00004014 ; Number of MSRs to Load on VM-Entry
VMCS_CTRL_VMENTRY_INTERRUPTION_INFO             EQU 0x00004016 ; VM-Entry Interruption-Information Field
VMCS_CTRL_VMENTRY_EXCEPTION_ERROR_CODE          EQU 0x00004018 ; VM-Entry Exception Error Code
VMCS_CTRL_VMENTRY_INSTRUCTION_LENGTH            EQU 0x0000401A ; VM-Entry Instruction Length

; --- 64-Bit VM-Entry Control Fields ---
VMCS_CTRL_VMENTRY_MSR_LOAD_ADDR                 EQU 0x0000200A ; Physical Addr of VM-Entry MSR-Load Area

; --- Essential VM-Entry Control Bitmasks (For RBX Value Alignment) ---
ENTRY_CTRL_LOAD_DEBUG_CONTROLS                  EQU (1 << 2)   ; Load DR7 & IA32_DEBUGCTL on VM-Entry
ENTRY_CTRL_IA32E_MODE_GUEST                     EQU (1 << 9)   ; 1 = Guest Enters in 64-Bit Long Mode (Mandatory!)
ENTRY_CTRL_ENTRY_TO_SMM                         EQU (1 << 10)  ; Entry to SMM
ENTRY_CTRL_DEACTIVATE_DUAL_MONITOR              EQU (1 << 11)  ; Deactivate Dual-Monitor Treatment
ENTRY_CTRL_LOAD_IA32_PERF_GLOBAL_CTRL           EQU (1 << 13)  ; Load Guest IA32_PERF_GLOBAL_CTRL on VM-Entry
ENTRY_CTRL_LOAD_IA32_PAT                        EQU (1 << 14)  ; Load Guest IA32_PAT on VM-Entry
ENTRY_CTRL_LOAD_IA32_EFER                       EQU (1 << 15)  ; Load Guest IA32_EFER on VM-Entry
ENTRY_CTRL_LOAD_IA32_BNDCFGS                    EQU (1 << 16)  ; Load Guest IA32_BNDCFGS on VM-Entry
ENTRY_CTRL_CONCEAL_VMX_FROM_PT                  EQU (1 << 17)  ; Conceal VMX Non-Root from Intel PT
ENTRY_CTRL_LOAD_IA32_RTIT_CTL                   EQU (1 << 18)  ; Load Guest IA32_RTIT_CTL on VM-Entry
ENTRY_CTRL_LOAD_CET_STATE                       EQU (1 << 20)  ; Load Guest CET State on VM-Entry
ENTRY_CTRL_LOAD_PKRS                            EQU (1 << 22)  ; Load Guest IA32_PKRS on VM-Entry














































