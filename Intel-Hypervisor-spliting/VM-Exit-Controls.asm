[bit 64]
; ==============================================================================
; 3. VM-EXIT CONTROLS (Host Transition, MSR Save/Load & Preemption Timer)
; ==============================================================================

; --- 32-Bit VM-Exit Control Fields ---
VMCS_CTRL_VMEXIT_CONTROLS                       EQU 0x0000400C
VMCS_CTRL_VMEXIT_MSR_STORE_COUNT                EQU 0x0000400E
VMCS_CTRL_VMEXIT_MSR_LOAD_COUNT                 EQU 0x00004010
VMCS_CTRL_VMX_PREEMPTION_TIMER_VALUE            EQU 0x0000482E ; Corrected from 0x4832

; --- 64-Bit VM-Exit Control Fields ---
VMCS_CTRL_VMEXIT_MSR_STORE_ADDR                 EQU 0x00002006
VMCS_CTRL_VMEXIT_MSR_LOAD_ADDR                  EQU 0x00002008
VMCS_CTRL_SECONDARY_VM_EXIT_CONTROLS            EQU 0x00002044













































