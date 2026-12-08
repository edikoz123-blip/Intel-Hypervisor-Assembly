[bit 64] 
; ==============================================================================
; 2. VM-ENTRY CONTROLS (Guest Entry Mode, Event Injection & Entry MSRs)
; ==============================================================================

; --- 32-Bit VM-Entry Control Fields ---
VMCS_CTRL_VMENTRY_CONTROLS                      EQU 0x00004012
VMCS_CTRL_VMENTRY_MSR_LOAD_COUNT                EQU 0x00004014
VMCS_CTRL_VMENTRY_INTERRUPTION_INFO             EQU 0x00004016
VMCS_CTRL_VMENTRY_EXCEPTION_ERROR_CODE          EQU 0x00004018
VMCS_CTRL_VMENTRY_INSTRUCTION_LENGTH            EQU 0x0000401A

; --- 64-Bit VM-Entry Control Fields ---
VMCS_CTRL_VMENTRY_MSR_LOAD_ADDR                 EQU 0x0000200A















































