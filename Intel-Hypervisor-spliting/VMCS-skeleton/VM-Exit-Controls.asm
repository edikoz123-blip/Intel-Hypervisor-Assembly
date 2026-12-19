; ==============================================================================
; 3. VM-EXIT CONTROLS (Host Transition & MSR Save/Load) (VM-Exit-Controls.asm)
; Ordered Strictly by Field Width: 32-Bit -> 64-Bit
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 32-Bit VM-Exit Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VMEXIT_CONTROLS                       EQU 0x0000400C ; Primary VM-Exit Controls
VMCS_CTRL_VMEXIT_MSR_STORE_COUNT                EQU 0x0000400E ; Number of MSRs to Store on VM-Exit
VMCS_CTRL_VMEXIT_MSR_LOAD_COUNT                 EQU 0x00004010 ; Number of MSRs to Load on VM-Exit

; ------------------------------------------------------------------------------
; 2. 64-Bit VM-Exit Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VMEXIT_MSR_STORE_ADDR                 EQU 0x00002006 ; Physical Addr of VM-Exit MSR-Store Area
VMCS_CTRL_VMEXIT_MSR_LOAD_ADDR                  EQU 0x00002008 ; Physical Addr of VM-Exit MSR-Load Area
VMCS_CTRL_SECONDARY_VM_EXIT_CONTROLS            EQU 0x00002044 ; Secondary VM-Exit Controls (64-Bit)

; ------------------------------------------------------------------------------
; 3. Hardware Capability MSR for VM-Exit Controls
; ------------------------------------------------------------------------------
MSR_IA32_VMX_TRUE_EXIT_CTLS                     EQU 0x0000048F ; True VM-Exit Controls Capability MSR (Allowed-0 / Allowed-1)

; ==============================================================================
; VMCS_CTRL_VMEXIT_CONTROLS (0x0000400C) Bitmask Breakdown
; ==============================================================================
; Bits 1:0   - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_SAVE_DEBUG_CONTROLS                   EQU (1 << 2)   ; Bit 2  (0x00000004): Save Guest DR7 & IA32_DEBUGCTL on VM-Exit
; Bits 8:3   - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_HOST_ADDR_SPACE_SIZE                  EQU (1 << 9)   ; Bit 9  (0x00000200): 1 = Host Enters in 64-Bit Long Mode (Mandatory!)
; Bits 11:10 - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_LOAD_IA32_PERF_GLOBAL_CTRL            EQU (1 << 12)  ; Bit 12 (0x00001000): Load Host IA32_PERF_GLOBAL_CTRL on VM-Exit
; Bits 14:13 - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_ACK_INTERRUPT_ON_EXIT                 EQU (1 << 15)  ; Bit 15 (0x00008000): Acknowledge External Interrupt on VM-Exit
; Bits 17:16 - Reserved                 : Must match MSR_IA32_VMX_TRUE_EXIT_CTLS
EXIT_CTRL_SAVE_IA32_PAT                         EQU (1 << 18)  ; Bit 18 (0x00040000): Save Guest IA32_PAT on VM-Exit (Active)
EXIT_CTRL_LOAD_IA32_PAT                         EQU (1 << 19)  ; Bit 19 (0x00080000): Load Host IA32_PAT on VM-Exit (Active)
EXIT_CTRL_SAVE_IA32_EFER                        EQU (1 << 20)  ; Bit 20 (0x00100000): Save Guest IA32_EFER on VM-Exit (Active)
EXIT_CTRL_LOAD_IA32_EFER                        EQU (1 << 21)  ; Bit 21 (0x00200000): Load Host IA32_EFER on VM-Exit (Active)
EXIT_CTRL_SAVE_PREEMPTION_TIMER                 EQU (1 << 22)  ; Bit 22 (0x00400000): Save VMX-Preemption Timer Value on VM-Exit
EXIT_CTRL_CLEAR_IA32_BNDCFGS                    EQU (1 << 23)  ; Bit 23 (0x00800000): Clear IA32_BNDCFGS on VM-Exit
EXIT_CTRL_CONCEAL_VMX_FROM_PT                   EQU (1 << 24)  ; Bit 24 (0x01000000): Conceal VMX Non-Root from Intel Processor Trace
EXIT_CTRL_CLEAR_IA32_RTIT_CTL                   EQU (1 << 25)  ; Bit 25 (0x02000000): Clear IA32_RTIT_CTL on VM-Exit
; Bits 27:26 - Reserved                 : Must be 0
EXIT_CTRL_LOAD_CET_STATE                        EQU (1 << 28)  ; Bit 28 (0x10000000): Load Host CET State on VM-Exit
EXIT_CTRL_LOAD_PKRS                             EQU (1 << 29)  ; Bit 29 (0x20000000): Load Host IA32_PKRS on VM-Exit
; Bit 30     - Reserved                 : Must be 0
EXIT_CTRL_ACTIVATE_SECONDARY_CONTROLS           EQU (1 << 31)  ; Bit 31 (0x80000000): Activate 64-Bit Secondary VM-Exit Controls

; --- Pre-Built Configuration Masks ---
EXIT_CTRL_BASE_64BIT_MASK                       EQU (EXIT_CTRL_SAVE_DEBUG_CONTROLS | EXIT_CTRL_HOST_ADDR_SPACE_SIZE | \
                                                     EXIT_CTRL_ACK_INTERRUPT_ON_EXIT | EXIT_CTRL_SAVE_IA32_PAT | \
                                                     EXIT_CTRL_LOAD_IA32_PAT | EXIT_CTRL_SAVE_IA32_EFER | \
                                                     EXIT_CTRL_LOAD_IA32_EFER | EXIT_CTRL_CONCEAL_VMX_FROM_PT)
EXIT_CTRL_FULL_HARDENED_MASK                    EQU (EXIT_CTRL_BASE_64BIT_MASK | EXIT_CTRL_LOAD_CET_STATE | \
                                                     EXIT_CTRL_LOAD_PKRS | EXIT_CTRL_ACTIVATE_SECONDARY_CONTROLS)

;-------------------------------------------------------------------------------------------------------------------------
;                               The code starting here for VM-Exit Controls
;-------------------------------------------------------------------------------------------------------------------------
; rax = VMCS Field Encoding
; rbx = Control Bitmask / Zero Scratch
; rcx = MSR Index (0x48F)
; rdx = MSR Allowed-1 Bits (High 32-Bits)
;-------------------------------------------------------------------------------------------------------------------------
setup_vmexit_controls:
    ; ==========================================================================
    ; 1. 32-Bit VM-Exit Control Fields
    ; ==========================================================================
    mov rbx, EXIT_CTRL_BASE_64BIT_MASK              ; 64-Bit Host + Debug/PAT/EFER + Ack Intr + Stealth
    mov ecx, MSR_IA32_VMX_TRUE_EXIT_CTLS
    rdmsr
    or  ebx, eax                                    ; Force mandatory 1-bits
    and ebx, edx                                    ; Clear unsupported bits
    mov r8d, ebx                                    ; Save final Exit Controls to verify bit 31

    mov rax, VMCS_CTRL_VMEXIT_CONTROLS
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_VMEXIT_MSR_STORE_COUNT
    vmwrite rax, rbx                                ; 0 = No auto-MSR store entries active yet

    mov rax, VMCS_CTRL_VMEXIT_MSR_LOAD_COUNT
    vmwrite rax, rbx                                ; 0 = No auto-MSR load entries active yet

    ; ==========================================================================
    ; 2. 64-Bit VM-Exit Control Fields (Anchored to System Memory Map)
    ; ==========================================================================
    mov rax, VMCS_CTRL_VMEXIT_MSR_STORE_ADDR
    mov rbx, VMCS_EXIT_MSR_STORE_ADDR               ; 0x00038000
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VMEXIT_MSR_LOAD_ADDR
    mov rbx, VMCS_EXIT_MSR_LOAD_ADDR                ; 0x00038100
    vmwrite rax, rbx

    ; Only write Secondary VM-Exit Controls (0x2044) if bit 31 was permitted by hardware/Bochs
    bt r8d, 31
    jnc .skip_secondary_exit
    xor ebx, ebx
    mov rax, VMCS_CTRL_SECONDARY_VM_EXIT_CONTROLS
    vmwrite rax, rbx
.skip_secondary_exit:
