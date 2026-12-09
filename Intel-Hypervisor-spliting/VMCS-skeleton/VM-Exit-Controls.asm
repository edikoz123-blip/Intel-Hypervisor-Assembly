[bits 64]
; ==============================================================================
; 3. VM-EXIT CONTROLS (Host Transition & MSR Save/Load) (VM-Exit-Controls.asm)
; ==============================================================================

; --- 32-Bit VM-Exit Control Fields ---
VMCS_CTRL_VMEXIT_CONTROLS                       EQU 0x0000400C ; Primary VM-Exit Controls
VMCS_CTRL_VMEXIT_MSR_STORE_COUNT                EQU 0x0000400E ; Number of MSRs to Store on VM-Exit
VMCS_CTRL_VMEXIT_MSR_LOAD_COUNT                 EQU 0x00004010 ; Number of MSRs to Load on VM-Exit

; --- 64-Bit VM-Exit Control Fields ---
VMCS_CTRL_VMEXIT_MSR_STORE_ADDR                 EQU 0x00002006 ; Physical Addr of VM-Exit MSR-Store Area
VMCS_CTRL_VMEXIT_MSR_LOAD_ADDR                  EQU 0x00002008 ; Physical Addr of VM-Exit MSR-Load Area
VMCS_CTRL_SECONDARY_VM_EXIT_CONTROLS            EQU 0x00002044 ; Secondary VM-Exit Controls (64-Bit)

; --- Essential VM-Exit Control Bitmasks (For RBX Value Alignment) ---
EXIT_CTRL_SAVE_DEBUG_CONTROLS                   EQU (1 << 2)   ; Save DR7 & IA32_DEBUGCTL on VM-Exit
EXIT_CTRL_HOST_ADDR_SPACE_SIZE                  EQU (1 << 9)   ; 1 = Host is in 64-Bit Long Mode (Mandatory!)
EXIT_CTRL_LOAD_IA32_PERF_GLOBAL_CTRL            EQU (1 << 12)  ; Load Host IA32_PERF_GLOBAL_CTRL on VM-Exit
EXIT_CTRL_ACK_INTERRUPT_ON_EXIT                 EQU (1 << 15)  ; Acknowledge External Interrupt on VM-Exit
EXIT_CTRL_SAVE_IA32_PAT                         EQU (1 << 18)  ; Save Guest IA32_PAT on VM-Exit
EXIT_CTRL_LOAD_IA32_PAT                         EQU (1 << 19)  ; Load Host IA32_PAT on VM-Exit
EXIT_CTRL_SAVE_IA32_EFER                        EQU (1 << 20)  ; Save Guest IA32_EFER on VM-Exit
EXIT_CTRL_LOAD_IA32_EFER                        EQU (1 << 21)  ; Load Host IA32_EFER on VM-Exit
EXIT_CTRL_SAVE_PREEMPTION_TIMER                 EQU (1 << 22)  ; Save VMX-Preemption Timer Value on VM-Exit
EXIT_CTRL_CLEAR_IA32_BNDCFGS                    EQU (1 << 23)  ; Clear IA32_BNDCFGS on VM-Exit
EXIT_CTRL_CONCEAL_VMX_FROM_PT                   EQU (1 << 24)  ; Conceal VMX Non-Root from Intel PT
EXIT_CTRL_CLEAR_IA32_RTIT_CTL                   EQU (1 << 25)  ; Clear IA32_RTIT_CTL on VM-Exit
EXIT_CTRL_LOAD_CET_STATE                        EQU (1 << 28)  ; Load Host CET State on VM-Exit
EXIT_CTRL_LOAD_PKRS                             EQU (1 << 29)  ; Load Host IA32_PKRS on VM-Exit













































