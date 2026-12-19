; ==============================================================================
; VM-ENTRY CONTROL FIELDS & BITMASKS (VM-Entry-Controls.asm)
; Ordered Strictly by Field Width: 32-Bit -> 64-Bit
; ==============================================================================

; ------------------------------------------------------------------------------
; 1. 32-Bit VM-Entry Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VMENTRY_CONTROLS                      EQU 0x00004012 ; Primary VM-Entry Controls
VMCS_CTRL_VMENTRY_MSR_LOAD_COUNT                EQU 0x00004014 ; Number of MSRs to Load on VM-Entry
VMCS_CTRL_VMENTRY_INTERRUPTION_INFO             EQU 0x00004016 ; VM-Entry Interruption-Information Field
VMCS_CTRL_VMENTRY_EXCEPTION_ERROR_CODE          EQU 0x00004018 ; VM-Entry Exception Error Code
VMCS_CTRL_VMENTRY_INSTRUCTION_LENGTH            EQU 0x0000401A ; VM-Entry Instruction Length

; ------------------------------------------------------------------------------
; 2. 64-Bit VM-Entry Control Fields
; ------------------------------------------------------------------------------
VMCS_CTRL_VMENTRY_MSR_LOAD_ADDR                 EQU 0x0000200A ; Physical Addr of VM-Entry MSR-Load Area

; ------------------------------------------------------------------------------
; 3. Hardware Capability MSRs for VM-Entry Controls (Allowed-0 / Allowed-1)
; ------------------------------------------------------------------------------
MSR_IA32_VMX_BASIC                              EQU 0x00000480 ; Bit 55: Indicates if TRUE_ENTRY_CTLS is supported
MSR_IA32_VMX_ENTRY_CTLS                         EQU 0x00000484 ; Legacy VM-Entry Controls Capability MSR
MSR_IA32_VMX_TRUE_ENTRY_CTLS                    EQU 0x00000490 ; True VM-Entry Controls Capability MSR (Modern CPUs)

VMX_BASIC_TRUE_CTLS_BIT                         EQU (1 << 23)  ; Bit 23 of EDX (Bit 55 of MSR_IA32_VMX_BASIC)

; ==============================================================================
; VMCS_CTRL_VMENTRY_CONTROLS (0x00004012) Bitmask Breakdown
; ==============================================================================
; Bits 1:0   - Reserved                 : Must match MSR_IA32_VMX_TRUE_ENTRY_CTLS
ENTRY_CTRL_LOAD_DEBUG_CONTROLS                  EQU (1 << 2)   ; Bit 2  (0x00000004): Load DR7 & IA32_DEBUGCTL on VM-Entry
; Bits 8:3   - Reserved                 : Must match MSR_IA32_VMX_TRUE_ENTRY_CTLS
ENTRY_CTRL_IA32E_MODE_GUEST                     EQU (1 << 9)   ; Bit 9  (0x00000200): 1 = Guest Enters in 64-Bit Long Mode (Mandatory!)
ENTRY_CTRL_ENTRY_TO_SMM                         EQU (1 << 10)  ; Bit 10 (0x00000400): Entry to SMM (Keep 0 for Normal Guest)
ENTRY_CTRL_DEACTIVATE_DUAL_MONITOR              EQU (1 << 11)  ; Bit 11 (0x00000800): Deactivate Dual-Monitor Treatment (Keep 0)
; Bit 12     - Reserved                 : Must match MSR_IA32_VMX_TRUE_ENTRY_CTLS
ENTRY_CTRL_LOAD_IA32_PERF_GLOBAL_CTRL           EQU (1 << 13)  ; Bit 13 (0x00002000): Load Guest IA32_PERF_GLOBAL_CTRL on VM-Entry
ENTRY_CTRL_LOAD_IA32_PAT                        EQU (1 << 14)  ; Bit 14 (0x00004000): Load Guest IA32_PAT on VM-Entry (Active)
ENTRY_CTRL_LOAD_IA32_EFER                       EQU (1 << 15)  ; Bit 15 (0x00008000): Load Guest IA32_EFER on VM-Entry (Active)
ENTRY_CTRL_LOAD_IA32_BNDCFGS                    EQU (1 << 16)  ; Bit 16 (0x00010000): Load Guest IA32_BNDCFGS (Intel MPX - Deprecated, Keep 0)
ENTRY_CTRL_CONCEAL_VMX_FROM_PT                  EQU (1 << 17)  ; Bit 17 (0x00020000): Conceal VMX Non-Root from Intel Processor Trace (Stealth)
ENTRY_CTRL_LOAD_IA32_RTIT_CTL                   EQU (1 << 18)  ; Bit 18 (0x00040000): Load Guest IA32_RTIT_CTL on VM-Entry
; Bit 19     - Reserved                 : Must be 0
ENTRY_CTRL_LOAD_CET_STATE                       EQU (1 << 20)  ; Bit 20 (0x00100000): Load Guest CET State (SSP & S_CET) on VM-Entry
; Bit 21     - Reserved                 : Must be 0
ENTRY_CTRL_LOAD_PKRS                            EQU (1 << 22)  ; Bit 22 (0x00400000): Load Guest IA32_PKRS (Supervisor Keys) on VM-Entry
ENTRY_CTRL_LOAD_FRED                            EQU (1 << 23)  ; Bit 23 (0x00800000): Load Guest IA32_FRED MSRs on VM-Entry
; Bits 31:24 - Reserved                 : Must be 0

; --- Pre-Built Configuration Masks ---
ENTRY_CTRL_BASE_64BIT_MASK                      EQU (ENTRY_CTRL_LOAD_DEBUG_CONTROLS | ENTRY_CTRL_IA32E_MODE_GUEST | \
                                                     ENTRY_CTRL_LOAD_IA32_PAT | ENTRY_CTRL_LOAD_IA32_EFER | \
                                                     ENTRY_CTRL_CONCEAL_VMX_FROM_PT)
ENTRY_CTRL_FULL_HARDENED_MASK                   EQU (ENTRY_CTRL_BASE_64BIT_MASK | ENTRY_CTRL_LOAD_CET_STATE | \
                                                     ENTRY_CTRL_LOAD_PKRS | ENTRY_CTRL_LOAD_FRED)

;-------------------------------------------------------------------------------------------------------------------------
;                               The code starting here for VM-Entry Controls
;-------------------------------------------------------------------------------------------------------------------------
; rax = VMCS Field Encoding
; rbx = Control Bitmask / Zero Scratch
; rcx = MSR Index
; rdx = MSR High 32-Bits (Allowed-1 Mask)
;-------------------------------------------------------------------------------------------------------------------------
setup_vmentry_controls:
    ; ==========================================================================
    ; 1. 32-Bit VM-Entry Control Fields
    ; ==========================================================================
    ; Adjust against Hardware TRUE_ENTRY_CTLS (Forces mandatory reserved 1-bits)
    mov rbx, ENTRY_CTRL_BASE_64BIT_MASK
    mov ecx, MSR_IA32_VMX_TRUE_ENTRY_CTLS
    rdmsr
    or  ebx, eax                                    ; Force mandatory 1-bits
    and ebx, edx                                    ; Clear unsupported bits

    mov rax, VMCS_CTRL_VMENTRY_CONTROLS
    vmwrite rax, rbx

    xor ebx, ebx
    mov rax, VMCS_CTRL_VMENTRY_MSR_LOAD_COUNT
    vmwrite rax, rbx                                ; 0 = No auto-MSR load entries active yet

    mov rax, VMCS_CTRL_VMENTRY_INTERRUPTION_INFO
    vmwrite rax, rbx                                ; Bit 31 = 0 (No pending event injection)

    mov rax, VMCS_CTRL_VMENTRY_EXCEPTION_ERROR_CODE
    vmwrite rax, rbx

    mov rax, VMCS_CTRL_VMENTRY_INSTRUCTION_LENGTH
    vmwrite rax, rbx

    ; ==========================================================================
    ; 2. 64-Bit VM-Entry Control Fields
    ; ==========================================================================
    mov rax, VMCS_CTRL_VMENTRY_MSR_LOAD_ADDR
    mov rbx, VMCS_ENTRY_MSR_LOAD_ADDR               ; 0x00038200 (Anchored to System Memory Map)
    vmwrite rax, rbx
